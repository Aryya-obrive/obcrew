import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../domain/entities/booking_models.dart';
import '../../domain/entities/location_models.dart';
import '../repositories/http_auth_repository.dart';

typedef CrewSocketFactory = io.Socket Function(
  String url,
  Map<dynamic, dynamic> options,
);

bool _isSocketAuthError(dynamic err) {
  final msg = (err ?? '').toString().toLowerCase();
  return msg.contains('unauthorized') ||
      msg.contains('401') ||
      msg.contains('jwt') ||
      msg.contains('token') ||
      msg.contains('auth') ||
      msg.contains('forbidden');
}

Future<String?> _defaultRefreshSocketToken() async {
  try {
    final tokens = await HttpAuthRepository().refreshToken();
    return tokens?.accessToken;
  } catch (_) {
    return null;
  }
}

Map<String, dynamic>? _extractNotificationData(Map<String, dynamic> payload) {
  final raw = payload['data'] ?? payload['metadata'];
  if (raw is Map) return Map<String, dynamic>.from(raw);
  if (raw is String && raw.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
  }
  return null;
}

/// Parses a `notification:new` / `notification:alert` payload into a [BookingItem] when
/// `type == 'NEW_JOB_OFFER'`. Returns `null` for other notification types or
/// malformed payloads without a booking ID.
BookingItem? parseNewJobOfferNotification(dynamic rawPayload) {
  if (rawPayload is! Map) return null;
  final payload = Map<String, dynamic>.from(rawPayload);
  final type = (payload['type'] as String? ?? '').toUpperCase();
  if (type != 'NEW_JOB_OFFER') return null;

  final data = _extractNotificationData(payload);
  if (data == null) return null;

  final bookingId =
      (data['bookingId'] as String?)?.trim() ??
      (data['id'] as String?)?.trim() ??
      '';
  if (bookingId.isEmpty) return null;

  double? toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  int? toInt(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  return BookingItem(
    id: bookingId,
    bookingCode: data['bookingCode'] as String?,
    status: BookingStatus.dispatched,
    serviceType: BookingServiceType.fromString(data['serviceType'] as String?),
    pickupAddress: data['pickupAddress'] as String?,
    pickupLat: toDouble(data['pickupLat']),
    pickupLng: toDouble(data['pickupLng']),
    dropoffAddress: data['dropoffAddress'] as String?,
    dropoffLat: toDouble(data['dropoffLat']),
    dropoffLng: toDouble(data['dropoffLng']),
    distanceKm: toDouble(data['distanceKm']),
    durationMinutes: toInt(data['durationMinutes']),
    fare: BookingFare.fromJson(data),
    createdAt: DateTime.now(),
  );
}

class QuoteStatusAlert {
  final String bookingId;
  final String status;
  final String? rejectionReason;
  final String? quoteId;

  const QuoteStatusAlert({
    required this.bookingId,
    required this.status,
    this.rejectionReason,
    this.quoteId,
  });
}

/// Parses a `notification:alert` (or FCM data) payload for mechanic quote
/// approval/rejection updates (e.g. `QUOTE_APPROVED`, `QUOTE_REJECTED`).
QuoteStatusAlert? parseQuoteStatusNotification(dynamic rawPayload) {
  if (rawPayload is! Map) return null;
  final payload = Map<String, dynamic>.from(rawPayload);
  final type = (payload['type'] ?? payload['eventType'] ?? '')
      .toString()
      .toUpperCase();
  if (type == 'NEW_JOB_OFFER') return null;

  final rawData = _extractNotificationData(payload) ?? payload;

  String? resolvedStatus;
  if (type.contains('QUOTE_APPROVED') ||
      type == 'REPAIR_QUOTE_APPROVED' ||
      rawData['status']?.toString().toUpperCase() == 'APPROVED') {
    resolvedStatus = 'APPROVED';
  } else if (type.contains('QUOTE_REJECTED') ||
      type == 'REPAIR_QUOTE_REJECTED' ||
      rawData['status']?.toString().toUpperCase() == 'REJECTED') {
    resolvedStatus = 'REJECTED';
  } else if (type.contains('QUOTE') && rawData['status'] != null) {
    resolvedStatus = rawData['status'].toString().toUpperCase();
  }

  if (resolvedStatus == null || resolvedStatus.isEmpty) return null;

  final bookingId = (rawData['bookingId'] ??
          payload['bookingId'] ??
          rawData['jobId'] ??
          '')
      .toString()
      .trim();
  if (bookingId.isEmpty) return null;

  final reason = (rawData['rejectionReason'] ??
          rawData['rejectReason'] ??
          rawData['reason'] ??
          payload['rejectionReason'])
      ?.toString()
      .trim();

  return QuoteStatusAlert(
    bookingId: bookingId,
    status: resolvedStatus,
    rejectionReason: (reason != null && reason.isNotEmpty) ? reason : null,
    quoteId: (rawData['quoteId'] ?? rawData['id'])?.toString(),
  );
}

/// Builds the `crew:location_ping` payload expected by `obpark-maps` `/location`.
Map<String, dynamic> buildLocationPingPayload({
  required String crewId,
  required DriverLocation location,
  String? jobId,
  DateTime? timestamp,
}) {
  return {
    'crewId': crewId,
    'latitude': location.latitude,
    'longitude': location.longitude,
    'heading': location.heading,
    'speed': location.speed,
    if (jobId != null && jobId.isNotEmpty) 'jobId': jobId,
    'timestamp': (timestamp ?? DateTime.now()).toUtc().toIso8601String(),
  };
}

/// Manages the Socket.IO connection to `ob-park-backend` for real-time
/// `notification:alert` (`NEW_JOB_OFFER`) events.
class CrewNotificationSocketService {
  final CrewSocketFactory _socketFactory;
  final Future<String?> Function() _refreshToken;

  io.Socket? _socket;
  String? _connectedToken;
  String? _connectedUserId;
  bool _refreshInFlight = false;
  DateTime? _lastRefreshAt;
  void Function(BookingItem offer)? _onNewJobOffer;
  void Function(QuoteStatusAlert alert)? _onQuoteStatusChanged;
  VoidCallback? _onAnyNotification;
  VoidCallback? _onConnected;

  CrewNotificationSocketService({
    CrewSocketFactory? socketFactory,
    Future<String?> Function()? onUnauthorizedRefresh,
  })  : _socketFactory = socketFactory ?? io.io,
        _refreshToken = onUnauthorizedRefresh ?? _defaultRefreshSocketToken;

  bool get isConnected => _socket?.connected == true;

  String get _backendBaseUrl {
    if (dotenv.isInitialized) {
      final url = dotenv.maybeGet('OBPARK_API_BASE_URL')?.trim();
      if (url != null && url.isNotEmpty) return url;
    }
    return 'https://api.obpark.in';
  }

  /// Ensures an initialized notification socket is connected after app resume.
  /// Returns `true` if already connected, or `false` if a connect/reconnect
  /// is needed (or no socket has been initialized yet).
  bool ensureConnected() {
    final socket = _socket;
    if (socket == null) return false;
    if (socket.connected) return true;
    debugPrint('[OBCrew Socket] ensureConnected -> reconnecting /notifications');
    socket.connect();
    return false;
  }

  void connect({
    required String userId,
    required String accessToken,
    required void Function(BookingItem offer) onNewJobOffer,
    void Function(QuoteStatusAlert alert)? onQuoteStatusChanged,
    VoidCallback? onAnyNotification,
    VoidCallback? onConnected,
  }) {
    if (userId.isEmpty || accessToken.isEmpty) return;
    _onNewJobOffer = onNewJobOffer;
    _onQuoteStatusChanged = onQuoteStatusChanged;
    _onAnyNotification = onAnyNotification;
    _onConnected = onConnected;

    if (_socket != null &&
        _connectedToken == accessToken &&
        _connectedUserId == userId &&
        (_socket!.connected || _socket!.active)) {
      return;
    }

    disconnect();
    _connectedToken = accessToken;
    _connectedUserId = userId;
    _onNewJobOffer = onNewJobOffer;
    _onQuoteStatusChanged = onQuoteStatusChanged;
    _onAnyNotification = onAnyNotification;
    _onConnected = onConnected;

    final base = _backendBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final socket = _socketFactory(
      '$base/notifications',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setQuery({'userId': userId})
          .setAuth({'token': accessToken})
          .setExtraHeaders({'Authorization': 'Bearer $accessToken'})
          .enableReconnection()
          .build(),
    );

    socket.onConnect((_) {
      debugPrint(
        '[OBCrew Socket] Connected to /notifications gateway (userId=$userId)',
      );
      _onConnected?.call();
    });

    socket.onConnectError((err) async {
      debugPrint('[OBCrew Socket] Notification connect_error: $err');
      if (!_isSocketAuthError(err) || _refreshInFlight) return;
      final now = DateTime.now();
      if (_lastRefreshAt != null &&
          now.difference(_lastRefreshAt!) < const Duration(seconds: 5)) {
        return;
      }
      _refreshInFlight = true;
      _lastRefreshAt = now;
      try {
        final freshToken = await _refreshToken();
        if (freshToken != null && freshToken.isNotEmpty && _socket == socket) {
          _connectedToken = freshToken;
          socket.auth = {'token': freshToken};
          final extraHeaders = socket.io.options?['extraHeaders'];
          if (extraHeaders is Map) {
            extraHeaders['Authorization'] = 'Bearer $freshToken';
          }
          socket.connect();
        }
      } finally {
        _refreshInFlight = false;
      }
    });

    socket.onDisconnect((reason) {
      debugPrint('[OBCrew Socket] Notification disconnected: $reason');
    });

    socket.onReconnect((_) {
      debugPrint('[OBCrew Socket] Notification reconnected (userId=$userId)');
      _onConnected?.call();
    });

    socket.on('notification:error', (err) {
      debugPrint('[OBCrew Socket] notification:error=$err');
    });

    socket.onAny((event, data) {
      debugPrint('[OBCrew Socket] notification event=$event data=$data');
    });

    final recentNotificationKeys = <String>[];
    final recentOfferTimestamps = <String, DateTime>{};
    bool markSeenIfNew(String key) {
      if (key.isEmpty) return true;
      if (recentNotificationKeys.contains(key)) return false;
      recentNotificationKeys.add(key);
      if (recentNotificationKeys.length > 50) {
        recentNotificationKeys.removeAt(0);
      }
      return true;
    }

    bool isDuplicateOfferBurst(String offerId) {
      final now = DateTime.now();
      recentOfferTimestamps.removeWhere(
        (_, seenAt) => now.difference(seenAt) >= const Duration(seconds: 8),
      );
      if (recentOfferTimestamps.containsKey(offerId)) {
        return true;
      }
      recentOfferTimestamps[offerId] = now;
      return false;
    }

    void handleNotification(dynamic raw) {
      if (raw is Map && raw['id'] != null) {
        if (!markSeenIfNew('id:${raw['id']}')) return;
      }
      final offer = parseNewJobOfferNotification(raw);
      if (offer != null) {
        if (isDuplicateOfferBurst(offer.id)) return;
        debugPrint('[OBCrew Socket] Received NEW_JOB_OFFER: ${offer.shortId}');
        _onNewJobOffer?.call(offer);
        return;
      }
      final quoteAlert = parseQuoteStatusNotification(raw);
      if (quoteAlert != null && _onQuoteStatusChanged != null) {
        if (!markSeenIfNew('quote:${quoteAlert.bookingId}:${quoteAlert.status}')) {
          return;
        }
        debugPrint(
          '[OBCrew Socket] Received quote status ${quoteAlert.status} for ${quoteAlert.bookingId}',
        );
        _onQuoteStatusChanged?.call(quoteAlert);
      }
    }

    socket.on('notification:new', (raw) {
      debugPrint('[OBCrew Socket] notification:new raw=$raw');
      _onAnyNotification?.call();
      handleNotification(raw);
    });

    socket.on('notification:alert', (raw) {
      debugPrint('[OBCrew Socket] notification:alert raw=$raw');
      _onAnyNotification?.call();
      handleNotification(raw);
    });

    socket.on('NEW_JOB_OFFER', (raw) {
      debugPrint('[OBCrew Socket] NEW_JOB_OFFER raw=$raw');
      handleNotification(raw);
    });

    _socket = socket;
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
    _connectedToken = null;
    _connectedUserId = null;
    _onNewJobOffer = null;
    _onQuoteStatusChanged = null;
    _onAnyNotification = null;
    _onConnected = null;
  }
}

/// Manages the Socket.IO connection to `obpark-maps` `/location` namespace
/// and emits `crew:location_ping` telemetry for Redis GEO & live job tracking.
class CrewLocationSocketService {
  final CrewSocketFactory _socketFactory;
  final Future<String?> Function() _refreshToken;

  io.Socket? _socket;
  String? _connectedCrewId;
  String? _connectedToken;
  bool _refreshInFlight = false;
  DateTime? _lastRefreshAt;
  VoidCallback? _onConnected;

  CrewLocationSocketService({
    CrewSocketFactory? socketFactory,
    Future<String?> Function()? onUnauthorizedRefresh,
  })  : _socketFactory = socketFactory ?? io.io,
        _refreshToken = onUnauthorizedRefresh ?? _defaultRefreshSocketToken;

  bool get isConnected => _socket?.connected == true;

  String get _mapsBaseUrl {
    if (dotenv.isInitialized) {
      final url = dotenv.maybeGet('MAPS_SERVICE_URL')?.trim();
      if (url != null && url.isNotEmpty) return url;
    }
    return 'https://maps.obpark.in';
  }

  /// Ensures an initialized location socket is connected after app resume.
  bool ensureConnected() {
    final socket = _socket;
    if (socket == null) return false;
    if (socket.connected) return true;
    debugPrint('[OBCrew Socket] ensureConnected -> reconnecting /location');
    socket.connect();
    return false;
  }

  void connect({
    required String crewId,
    String? accessToken,
    VoidCallback? onConnected,
  }) {
    if (crewId.isEmpty) return;
    _onConnected = onConnected;
    if (_socket != null &&
        _connectedCrewId == crewId &&
        _connectedToken == accessToken &&
        (_socket!.connected || _socket!.active)) {
      return;
    }

    disconnect();
    _connectedCrewId = crewId;
    _connectedToken = accessToken;
    _onConnected = onConnected;

    final builder = io.OptionBuilder()
        .setTransports(['websocket'])
        .setQuery({'crewId': crewId})
        .enableReconnection();

    if (accessToken != null &&
        accessToken.isNotEmpty &&
        accessToken.split('.').length == 3) {
      builder.setAuth({'token': accessToken});
      builder.setExtraHeaders({'Authorization': 'Bearer $accessToken'});
    }

    final socket = _socketFactory('$_mapsBaseUrl/location', builder.build());

    socket.onConnect((_) {
      debugPrint('[OBCrew Socket] Connected to $_mapsBaseUrl/location (crewId=$crewId)');
      _onConnected?.call();
    });

    socket.onReconnect((_) {
      debugPrint('[OBCrew Socket] Location reconnected (crewId=$crewId)');
      _onConnected?.call();
    });

    socket.onConnectError((err) async {
      debugPrint('[OBCrew Socket] Location connect_error: $err');
      if (!_isSocketAuthError(err) || _refreshInFlight) return;
      final now = DateTime.now();
      if (_lastRefreshAt != null &&
          now.difference(_lastRefreshAt!) < const Duration(seconds: 5)) {
        return;
      }
      _refreshInFlight = true;
      _lastRefreshAt = now;
      try {
        final freshToken = await _refreshToken();
        if (freshToken != null && freshToken.isNotEmpty && _socket == socket) {
          _connectedToken = freshToken;
          socket.auth = {'token': freshToken};
          final extraHeaders = socket.io.options?['extraHeaders'];
          if (extraHeaders is Map) {
            extraHeaders['Authorization'] = 'Bearer $freshToken';
          }
          socket.connect();
        }
      } finally {
        _refreshInFlight = false;
      }
    });

    socket.onDisconnect((reason) {
      debugPrint('[OBCrew Socket] Location disconnected: $reason');
    });

    socket.on('location:ack', (data) {
      debugPrint('[OBCrew Socket] location:ack $data');
    });

    socket.on('crew:offline_ack', (data) {
      debugPrint('[OBCrew Socket] crew:offline_ack $data');
    });

    socket.onAny((event, data) {
      if (event != 'location:ack' && event != 'crew:offline_ack') {
        debugPrint('[OBCrew Socket] location event=$event data=$data');
      }
    });

    _socket = socket;
  }

  void emitLocationPing({
    required String crewId,
    required DriverLocation location,
    String? jobId,
  }) {
    final socket = _socket;
    if (socket == null || !socket.connected) return;
    final payload = buildLocationPingPayload(
      crewId: crewId,
      location: location,
      jobId: jobId,
    );
    debugPrint(
      '[OBCrew Socket] emit crew:location_ping crewId=$crewId lat=${location.latitude} lng=${location.longitude}',
    );
    socket.emit('crew:location_ping', payload);
  }

  /// Notifies `obpark-maps` that this crew member is going offline cleanly.
  void emitGoOffline() {
    final socket = _socket;
    if (socket == null || !socket.connected) return;
    debugPrint('[OBCrew Socket] emit crew:go_offline');
    socket.emit('crew:go_offline', const <String, dynamic>{});
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
    _connectedCrewId = null;
    _connectedToken = null;
    _onConnected = null;
  }
}
