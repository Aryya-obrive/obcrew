import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Represents the driver's real-time GPS location from the device.
///
/// All fields are production-ready and match the data emitted by the
/// Geolocator package. The [MockLocationRepository] supplies demo values
/// using the same structure so tests require zero code changes at
/// swap-over time.
class DriverLocation {
  /// Latitude in decimal degrees.
  final double latitude;

  /// Longitude in decimal degrees.
  final double longitude;

  /// Compass bearing in degrees (0° = North, clockwise). Used to rotate
  /// the vehicle marker on the map.
  final double heading;

  /// Speed in metres per second. 0.0 when stationary.
  final double speed;

  /// Estimated horizontal accuracy of the position in metres.
  final double accuracy;

  /// Timestamp when this fix was recorded on the device.
  final DateTime timestamp;

  const DriverLocation({
    required this.latitude,
    required this.longitude,
    this.heading = 0.0,
    this.speed = 0.0,
    this.accuracy = 0.0,
    required this.timestamp,
  });

  /// Convenience accessor for use with [google_maps_flutter].
  LatLng get latLng => LatLng(latitude, longitude);

  /// Returns a copy of this object with the provided fields overridden.
  DriverLocation copyWith({
    double? latitude,
    double? longitude,
    double? heading,
    double? speed,
    double? accuracy,
    DateTime? timestamp,
  }) {
    return DriverLocation(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      heading: heading ?? this.heading,
      speed: speed ?? this.speed,
      accuracy: accuracy ?? this.accuracy,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  String toString() =>
      'DriverLocation(lat: $latitude, lng: $longitude, heading: $heading°, '
      'speed: ${speed.toStringAsFixed(1)} m/s, acc: ${accuracy.toStringAsFixed(1)} m)';
}

/// The current state of the device location permission.
///
/// Maps directly from [geolocator.LocationPermission] to a domain-level
/// enum so the UI layer has no dependency on geolocator internals.
enum LocationPermissionStatus {
  /// Location services are disabled at the OS level (e.g. airplane mode).
  serviceDisabled,

  /// Permission has never been requested or was dismissed without an answer.
  notDetermined,

  /// User granted permission (while-in-use or always).
  granted,

  /// User denied permission but it can still be requested again.
  denied,

  /// User permanently denied — must be redirected to Settings.
  permanentlyDenied,
}

/// Trip route context supplied alongside an incoming job request.
///
/// In the demo phase, [polylinePoints] is left empty and the map draws a
/// straight line between pickup and dropoff. When a real Directions API
/// integration is added, this list will carry the decoded geometry.
class JobRouteCoordinates {
  /// The driver's position when the job is dispatched.
  final LatLng driverPosition;

  /// Where the driver must pick up the passenger / vehicle.
  final LatLng pickup;

  /// Where the driver must drop off the passenger / vehicle.
  final LatLng dropoff;

  /// Human-readable pickup label (e.g. "S.G. Highway, Ahmedabad").
  final String pickupLabel;

  /// Human-readable dropoff label (e.g. "Vadodara Railway Station").
  final String dropoffLabel;

  /// Ordered route waypoints from [pickup] to [dropoff].
  /// Empty list produces a straight-line polyline.
  final List<LatLng> polylinePoints;

  const JobRouteCoordinates({
    required this.driverPosition,
    required this.pickup,
    required this.dropoff,
    this.pickupLabel = 'Pickup Point',
    this.dropoffLabel = 'Dropoff Point',
    this.polylinePoints = const [],
  });

  /// Returns the camera-fitting bounds for driver + pickup + dropoff.
  LatLngBounds get bounds {
    final lats = [
      driverPosition.latitude,
      pickup.latitude,
      dropoff.latitude,
    ];
    final lngs = [
      driverPosition.longitude,
      pickup.longitude,
      dropoff.longitude,
    ];
    return LatLngBounds(
      southwest: LatLng(
        lats.reduce((a, b) => a < b ? a : b),
        lngs.reduce((a, b) => a < b ? a : b),
      ),
      northeast: LatLng(
        lats.reduce((a, b) => a > b ? a : b),
        lngs.reduce((a, b) => a > b ? a : b),
      ),
    );
  }

  /// All polyline points: driver → pickup → (waypoints) → dropoff.
  List<LatLng> get fullPolyline => [
        driverPosition,
        if (polylinePoints.isNotEmpty) ...polylinePoints else pickup,
        dropoff,
      ];
}

