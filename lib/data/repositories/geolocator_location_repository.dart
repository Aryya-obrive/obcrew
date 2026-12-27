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
  bool _streamHasErrored = false;

  @override
  Stream<DriverLocation> getDriverLocationStream({
    int distanceFilterMetres = 5,
  }) {
    if (_controller != null &&
        !_controller!.isClosed &&
        _positionSubscription != null &&
        !_streamHasErrored) {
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

    _positionSubscription?.cancel();
    _positionSubscription = null;
    _streamHasErrored = false;
    _controller?.close();
    final controller = StreamController<DriverLocation>.broadcast();
    _controller = controller;

    // Verify permission & location service before starting native GPS stream
    // so a pre-permission call does not permanently wedge _positionSubscription.
    Future<void>(() async {
      try {
        final serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (controller.isClosed) return;
        if (!serviceEnabled) {
          _streamHasErrored = true;
          controller.addError(const OBLocationServiceDisabledException());
          return;
        }

        final permission = await Geolocator.checkPermission();
        if (controller.isClosed) return;
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          _streamHasErrored = true;
          controller.addError(
            OBPermissionDeniedException(
              isPermanent: permission == LocationPermission.deniedForever,
            ),
          );
          return;
        }

        _positionSubscription = Geolocator.getPositionStream(
          locationSettings: AndroidSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: distanceFilterMetres,
            intervalDuration: const Duration(seconds: 3),
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationText:
                  'OBCREW is tracking your location for active jobs.',
              notificationTitle: 'OBCREW Live Navigation',
              enableWakeLock: true,
            ),
          ),
        ).listen(
          (Position position) {
            _lastKnown = _fromPosition(position);
            if (!controller.isClosed) {
              controller.add(_lastKnown!);
            }
          },
          onError: (Object error) {
            _streamHasErrored = true;
            _positionSubscription?.cancel();
            _positionSubscription = null;
            if (!controller.isClosed) {
              controller.addError(error);
            }
          },
          onDone: () {
            _positionSubscription = null;
          },
        );

        try {
          final lastKnown = await Geolocator.getLastKnownPosition();
          if (lastKnown != null && !controller.isClosed) {
            _lastKnown = _fromPosition(lastKnown);
            controller.add(_lastKnown!);
          }
        } catch (_) {}

        try {
          final current = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
            ),
          );
          if (!controller.isClosed) {
            _lastKnown = _fromPosition(current);
            controller.add(_lastKnown!);
          }
        } catch (_) {}
      } catch (error) {
        _streamHasErrored = true;
        if (!controller.isClosed) {
          controller.addError(error);
        }
      }
    });

    return controller.stream;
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
