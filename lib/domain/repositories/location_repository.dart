import '../entities/location_models.dart';

/// Contract defining how the application obtains real-time GPS data and
/// manages OS location permissions.
///
/// The concrete implementations are:
/// - [GeolocatorLocationRepository] — production, backed by the device GPS.
/// - [MockLocationRepository]       — deterministic playback for testing.
///
/// No concrete dependency (geolocator, permission_handler, etc.) may appear
/// in this file. All types are from the domain layer only.
abstract class LocationRepository {
  /// Emits a new [DriverLocation] every time the device moves by at least
  /// [distanceFilterMetres] metres.
  ///
  /// The stream completes only when the caller cancels the subscription.
  /// Implementations MUST emit an error if location services are disabled or
  /// permission is denied after the stream is active.
  Stream<DriverLocation> getDriverLocationStream({
    int distanceFilterMetres = 5,
  });

  /// Returns a single best-available GPS fix synchronously.
  ///
  /// May throw [LocationServiceDisabledException] or
  /// [PermissionDeniedException] if the preconditions are not met.
  Future<DriverLocation> getCurrentLocation();

  /// Returns [true] when the device GPS hardware/service is active.
  Future<bool> isLocationServiceEnabled();

  /// Returns the current permission status without prompting the user.
  Future<LocationPermissionStatus> checkPermission();

  /// Requests the OS permission dialog if not already granted/denied.
  ///
  /// Returns the resulting [LocationPermissionStatus] after the prompt.
  Future<LocationPermissionStatus> requestPermission();

  /// Opens the device's app-settings screen so the user can manually
  /// grant a permanently-denied permission.
  Future<bool> openLocationSettings();

  /// Releases any open streams or timers. Called by the Riverpod provider
  /// via [ref.onDispose].
  void dispose();
}

/// Thrown when the OS location service (GPS) is turned off.
class OBLocationServiceDisabledException implements Exception {
  final String message;

  const OBLocationServiceDisabledException([
    this.message = 'Location services are disabled on this device.',
  ]);

  @override
  String toString() => 'OBLocationServiceDisabledException: $message';
}

/// Thrown when the app does not have permission to access device location.
class OBPermissionDeniedException implements Exception {
  final bool isPermanent;
  final String message;

  const OBPermissionDeniedException({
    this.isPermanent = false,
    this.message = 'Location permission was denied.',
  });

  @override
  String toString() =>
      'OBPermissionDeniedException(permanent: $isPermanent): $message';
}
