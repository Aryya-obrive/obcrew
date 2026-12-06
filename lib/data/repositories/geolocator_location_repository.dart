import 'dart:async';
import 'package:geolocator/geolocator.dart'
    hide LocationServiceDisabledException, PermissionDeniedException;
import 'package:permission_handler/permission_handler.dart' as ph;
import '../../domain/entities/location_models.dart';
import '../../domain/repositories/location_repository.dart';

/// Production implementation of [LocationRepository] backed by the
/// [geolocator] package (which uses native GPS APIs on Android & iOS).
///
/// **Battery optimisation:** A [distanceFilter] of 5 metres ensures the stream
/// only fires when the driver actually moves, reducing CPU/GPS wake-ups.
///
/// **Background mode:** The [foregroundNotificationConfig] keeps GPS active
/// while the driver is actively on a job, even if the app is minimised.
class GeolocatorLocationRepository implements LocationRepository {
  StreamController<DriverLocation>? _controller;
  StreamSubscription<Position>? _positionSubscription;
  DriverLocation? _lastKnown;

  @override
  Stream<DriverLocation> getDriverLocationStream({
    int distanceFilterMetres = 5,
  }) {
    if (_controller != null &&
        !_controller!.isClosed &&
        _positionSubscription != null) {
      if (_lastKnown != null) {
        final cached = _lastKnown!;
        Future.microtask(() {
          if (!(_controller?.isClosed ?? true)) {
            _controller?.add(cached);
          }
        });
      }
      return _controller!.stream;
    }

    _controller?.close();
    _controller = StreamController<DriverLocation>.broadcast();

    // Emit last known & immediate current position right away so the map
    // centers on the driver immediately instead of waiting for 5m movement.
    Future<void>(() async {
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null && !(_controller?.isClosed ?? true)) {
          _lastKnown = _fromPosition(lastKnown);
          _controller?.add(_lastKnown!);
        }
      } catch (_) {}

      try {
        final current = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        );
        if (!(_controller?.isClosed ?? true)) {
          _lastKnown = _fromPosition(current);
          _controller?.add(_lastKnown!);
        }
      } catch (_) {}
    });

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterMetres,
        intervalDuration: const Duration(seconds: 3),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationText: 'OBCREW is tracking your location for active jobs.',
          notificationTitle: 'OBCREW Live Navigation',
          enableWakeLock: true,
        ),
      ),
    ).listen(
      (Position position) {
        _lastKnown = _fromPosition(position);
        _controller?.add(_lastKnown!);
      },
      onError: (Object error) {
        _controller?.addError(error);
      },
    );

    return _controller!.stream;
  }

  @override
  Future<DriverLocation> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const OBLocationServiceDisabledException();
    }

    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw OBPermissionDeniedException(
        isPermanent: permission == LocationPermission.deniedForever,
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
    return _fromPosition(position);
  }

  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermissionStatus> checkPermission() async {
    final perm = await Geolocator.checkPermission();
    return _mapPermission(perm);
  }

  @override
  Future<LocationPermissionStatus> requestPermission() async {
    final perm = await Geolocator.requestPermission();
    return _mapPermission(perm);
  }

  @override
  Future<bool> openLocationSettings() => ph.openAppSettings();

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _controller?.close();
    _controller = null;
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  DriverLocation _fromPosition(Position p) => DriverLocation(
        latitude: p.latitude,
        longitude: p.longitude,
        heading: p.heading,
        speed: p.speed,
        accuracy: p.accuracy,
        timestamp: p.timestamp,
      );

  LocationPermissionStatus _mapPermission(LocationPermission p) {
    switch (p) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        return LocationPermissionStatus.granted;
      case LocationPermission.denied:
        return LocationPermissionStatus.denied;
      case LocationPermission.deniedForever:
        return LocationPermissionStatus.permanentlyDenied;
      case LocationPermission.unableToDetermine:
        return LocationPermissionStatus.notDetermined;
    }
  }
}
