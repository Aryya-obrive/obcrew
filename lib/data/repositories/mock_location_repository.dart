import 'dart:async';
import '../../domain/entities/location_models.dart';
import '../../domain/repositories/location_repository.dart';

/// Deterministic, offline implementation of [LocationRepository] used by
/// automated tests and the app when no Google Maps API key is configured.
///
/// Simulates a driver departing from Vasna Toll Plaza, Ahmedabad and slowly
/// heading north-east toward S.G. Highway (the mock pickup point). Each tick
/// advances the coordinates by a small delta so the map marker visibly moves.
class MockLocationRepository implements LocationRepository {
  static const _ahmedabadLat = 23.0167;
  static const _ahmedabadLng = 72.5520;

  /// Emits one fix every [_tickInterval] regardless of distance moved.
  static const _tickInterval = Duration(seconds: 2);

  /// How far the mock driver moves per tick in degrees (~5 m increments).
  static const _latStep = 0.000045;
  static const _lngStep = 0.000060;

  double _lat = _ahmedabadLat;
  double _lng = _ahmedabadLng;
  double _heading = 48.0; // heading north-east (48°)
  Timer? _timer;
  StreamController<DriverLocation>? _controller;

  @override
  Stream<DriverLocation> getDriverLocationStream({
    int distanceFilterMetres = 5,
  }) {
    _cleanup();
    _lat = _ahmedabadLat;
    _lng = _ahmedabadLng;
    _controller = StreamController<DriverLocation>.broadcast();

    // Emit first fix immediately so the map renders before the first tick.
    _controller!.add(_current());

    _timer = Timer.periodic(_tickInterval, (_) {
      _lat += _latStep;
      _lng += _lngStep;
      // Gradually rotate heading (simulating turns)
      _heading = (_heading + 0.8) % 360;
      if (!(_controller?.isClosed ?? true)) {
        _controller!.add(_current());
      }
    });

    return _controller!.stream;
  }

  @override
  Future<DriverLocation> getCurrentLocation() async {
    return DriverLocation(
      latitude: _ahmedabadLat,
      longitude: _ahmedabadLng,
      heading: _heading,
      speed: 0,
      accuracy: 5.0,
      timestamp: DateTime.now(),
    );
  }

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermissionStatus> checkPermission() async =>
      LocationPermissionStatus.granted;

  @override
  Future<LocationPermissionStatus> requestPermission() async =>
      LocationPermissionStatus.granted;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  void dispose() => _cleanup();

  // ── Helpers ──────────────────────────────────────────────────────────────

  DriverLocation _current() => DriverLocation(
        latitude: _lat,
        longitude: _lng,
        heading: _heading,
        speed: 8.3, // ~30 km/h
        accuracy: 4.0,
        timestamp: DateTime.now(),
      );

  void _cleanup() {
    _timer?.cancel();
    _timer = null;
    _controller?.close();
    _controller = null;
  }
}

