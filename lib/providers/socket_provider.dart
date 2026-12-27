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
import 'notification_provider.dart';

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
  Future<void> _syncChain = Future<void>.value();

  @override
  void build() {
    ref.onDispose(() => unawaited(_disposeAll()));

    final userId = ref.watch(authNotifierProvider.select((s) => s.user?.id));
    final userRole = ref.watch(authNotifierProvider.select((s) => s.user?.role));
    final isOnline = ref.watch(dutyStateProvider.select((s) => s.isOnline));
    final locationPermission = ref.watch(locationPermissionProvider);
    final activeJobId = ref.watch(
      activeBookingProvider.select(
        (s) => (s.booking != null && s.booking!.status.isActive)
            ? s.booking!.id
            : null,
      ),
    );

    if (userId == null || userId.isEmpty) {
      _enqueueSync(_disposeAll);
      return;
    }

    _activeCrewId = userId;
    _activeJobId = activeJobId;

    _enqueueSync(() => _syncConnections(
          crewId: userId,
          crewRole: userRole,
          shouldStreamLocation: isOnline || activeJobId != null,
          hasLocationPermission:
              locationPermission == LocationPermissionStatus.granted,
        ));
  }

  /// Triggers FCM permission + device-token registration explicitly
  /// (e.g. after onboarding/location permission completes or going Online).
  Future<void> syncPushNotifications({bool requestPermissions = true}) async {
    await PushNotificationService.syncAndListen(
      ref,
      requestPermissions: requestPermissions,
    );
  }

  void _enqueueSync(Future<void> Function() task) {
    _syncChain = _syncChain.then((_) => task()).catchError((_) {});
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
    required String? crewRole,
    required bool shouldStreamLocation,
    required bool hasLocationPermission,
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
        onAnyNotification: () {
          unawaited(ref.read(notificationProvider.notifier).loadNotifications());
        },
        onConnected: () {
          unawaited(ref.read(myBookingsProvider.notifier).refresh());
        },
      );
      unawaited(
        PushNotificationService.syncAndListen(
          ref,
          requestPermissions: false,
        ),
      );
    }

    if (shouldStreamLocation) {
      _wasStreamingLocation = true;
      _locationSocket.connect(
        crewId: effectiveCrewId,
        accessToken: token,
        onConnected: () {
          final loc = _lastLocation;
          if (loc != null) {
            _emitPing(loc);
          } else if (hasLocationPermission) {
            ref
                .read(locationRepositoryProvider)
                .getCurrentLocation()
                .then((fresh) {
              _lastLocation = fresh;
              _emitPing(fresh);
            }).catchError((_) {});
          }
        },
      );
      if (hasLocationPermission) {
        _startLocationStreaming();
      } else {
        debugPrint(
          '[OBCrew GPS] Online/active ($crewRole), awaiting location permission before starting GPS stream.',
        );
      }
    } else {
      await _stopLocationStreamingWithOffline();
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
        _gpsSub?.cancel();
        _gpsSub = null;
      },
      onDone: () {
        _gpsSub = null;
      },
    );

    // Keep Redis GEO 15-second TTL heartbeat alive even while stationary.
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      final loc = _lastLocation;
      if (loc != null) {
        _emitPing(loc);
      } else if (ref.read(locationPermissionProvider) ==
          LocationPermissionStatus.granted) {
        locationRepo.getCurrentLocation().then((fresh) {
          _lastLocation = fresh;
          _emitPing(fresh);
        }).catchError((_) {});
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

  Future<void> _stopLocationStreamingWithOffline() async {
    _gpsSub?.cancel();
    _gpsSub = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    if (_wasStreamingLocation) {
      _wasStreamingLocation = false;
      _locationSocket.emitGoOffline();
      // Allow the WebSocket frame to flush before tearing down the socket.
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
    _locationSocket.disconnect();
  }

  Future<void> _disposeAll() async {
    await _stopLocationStreamingWithOffline();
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
