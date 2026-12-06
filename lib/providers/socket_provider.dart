import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/services/crew_socket_service.dart';
import '../data/services/push_notification_service.dart';
import '../domain/entities/location_models.dart';
import 'auth_provider.dart';
import 'booking_provider.dart';
import 'duty_provider.dart';
import 'location_provider.dart';

/// Coordinates real-time Socket.IO connections for:
/// 1. `NEW_JOB_OFFER` alerts from `ob-park-backend` (`notification:alert`).
/// 2. Live driver GPS pings to `obpark-maps` (`/location` -> `crew:location_ping`)
///    whenever the partner is Online or has an active trip.
class CrewSocketCoordinator extends Notifier<void> {
  final CrewNotificationSocketService _notificationSocket =
      CrewNotificationSocketService();
  final CrewLocationSocketService _locationSocket = CrewLocationSocketService();

  StreamSubscription<DriverLocation>? _gpsSub;
  Timer? _heartbeatTimer;
  DriverLocation? _lastLocation;
  String? _activeCrewId;
  String? _activeJobId;
  bool _wasStreamingLocation = false;

  @override
  void build() {
    ref.onDispose(_disposeAll);

    final userId = ref.watch(authNotifierProvider.select((s) => s.user?.id));
    final isOnline = ref.watch(dutyStateProvider.select((s) => s.isOnline));
    final activeJobId = ref.watch(
      activeBookingProvider.select(
        (s) => (s.booking != null && s.booking!.status.isActive)
            ? s.booking!.id
            : null,
      ),
    );

    if (userId == null || userId.isEmpty) {
      Future.microtask(_disposeAll);
      return;
    }

    _activeCrewId = userId;
    _activeJobId = activeJobId;

    Future.microtask(() => _syncConnections(
          crewId: userId,
          shouldStreamLocation: isOnline || activeJobId != null,
        ));
  }

  Map<String, dynamic> _decodeJwtClaims(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return {};
      final normalized = base64Url.normalize(parts[1]);
      final payload = utf8.decode(base64Url.decode(normalized));
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return {};
  }

  Future<void> _syncConnections({
    required String crewId,
    required bool shouldStreamLocation,
  }) async {
    final token = await ref.read(authRepositoryProvider).getSavedAccessToken();
    var effectiveCrewId = crewId;
    if (token != null && token.isNotEmpty) {
      final claims = _decodeJwtClaims(token);
      final jwtSub = (claims['sub'] ?? claims['userId'])?.toString().trim();
      if (jwtSub != null && jwtSub.isNotEmpty && jwtSub != crewId) {
        debugPrint(
          '[OBCrew Socket] Healing mismatched crewId: profile=$crewId -> jwtSub=$jwtSub',
        );
        effectiveCrewId = jwtSub;
        _activeCrewId = effectiveCrewId;
      }
      _notificationSocket.connect(
        userId: effectiveCrewId,
        accessToken: token,
        onNewJobOffer: (offer) {
          ref.read(activeBookingProvider.notifier).receiveJobOffer(offer);
        },
        onQuoteStatusChanged: (alert) {
          ref.read(activeBookingProvider.notifier).handleQuoteStatusAlert(alert);
        },
      );
      unawaited(PushNotificationService.syncAndListen(ref));
    }

    if (shouldStreamLocation) {
      _wasStreamingLocation = true;
      _locationSocket.connect(crewId: effectiveCrewId, accessToken: token);
      _startLocationStreaming();
    } else {
      if (_wasStreamingLocation) {
        _wasStreamingLocation = false;
        _locationSocket.emitGoOffline();
      }
      _stopLocationStreaming();
    }
  }

  void _startLocationStreaming() {
    if (_gpsSub != null) return;

    final locationRepo = ref.read(locationRepositoryProvider);

    // Send an immediate ping if permission/GPS is already available.
    locationRepo.getCurrentLocation().then((loc) {
      _lastLocation = loc;
      _emitPing(loc);
    }).catchError((Object e) {
      debugPrint('[OBCrew GPS] Initial location unavailable: $e');
    });

    _gpsSub = locationRepo
        .getDriverLocationStream(distanceFilterMetres: 5)
        .listen(
      (loc) {
        _lastLocation = loc;
        _emitPing(loc);
      },
      onError: (Object e) {
        debugPrint('[OBCrew GPS] Location stream error: $e');
      },
    );

    // Keep Redis GEO 15-second TTL heartbeat alive even while stationary.
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      final loc = _lastLocation;
      if (loc != null) {
        _emitPing(loc);
      }
    });
  }

  void _emitPing(DriverLocation loc) {
    final crewId = _activeCrewId;
    if (crewId == null || crewId.isEmpty) return;
    _locationSocket.emitLocationPing(
      crewId: crewId,
      location: loc,
      jobId: _activeJobId,
    );
  }

  void _stopLocationStreaming() {
    _gpsSub?.cancel();
    _gpsSub = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _locationSocket.disconnect();
  }

  void _disposeAll() {
    if (_wasStreamingLocation) {
      _wasStreamingLocation = false;
      _locationSocket.emitGoOffline();
    }
    _stopLocationStreaming();
    _notificationSocket.disconnect();
    unawaited(PushNotificationService.disposeListeners());
    _lastLocation = null;
    _activeCrewId = null;
    _activeJobId = null;
  }
}

final crewSocketCoordinatorProvider =
    NotifierProvider<CrewSocketCoordinator, void>(
  CrewSocketCoordinator.new,
);
