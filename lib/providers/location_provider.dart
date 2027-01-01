import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../data/repositories/geolocator_location_repository.dart';
import '../domain/entities/location_models.dart';
import '../domain/repositories/location_repository.dart';

// ── Repository Selection ──────────────────────────────────────────────────────

/// Provides the production [GeolocatorLocationRepository] backed by native GPS.
final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  final repo = GeolocatorLocationRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

// ── Permission State ──────────────────────────────────────────────────────────

/// Manages OS location permission state and user-facing permission requests.
class LocationPermissionNotifier
    extends Notifier<LocationPermissionStatus> {
  @override
  LocationPermissionStatus build() {
    _checkOnBuild();
    return LocationPermissionStatus.notDetermined;
  }

  Future<void> _checkOnBuild() async {
    final repo = ref.read(locationRepositoryProvider);
    final serviceEnabled = await repo.isLocationServiceEnabled();
    if (!serviceEnabled) {
      state = LocationPermissionStatus.serviceDisabled;
      return;
    }
    state = await repo.checkPermission();
  }

  /// Refreshes cached GPS/permission state (e.g. on app resume from OS settings).
  Future<void> refreshStatus() async {
    await _checkOnBuild();
  }

  /// Prompts the OS permission dialog and updates state with the result.
  Future<void> request() async {
    final repo = ref.read(locationRepositoryProvider);
    state = await repo.requestPermission();
  }

  /// Opens app settings (used for permanently-denied or GPS-off states).
  Future<void> openSettings() async {
    final repo = ref.read(locationRepositoryProvider);
    await repo.openLocationSettings();
    // Recheck permission after returning from settings.
    state = await repo.checkPermission();
  }
}

final locationPermissionProvider =
    NotifierProvider<LocationPermissionNotifier, LocationPermissionStatus>(
  LocationPermissionNotifier.new,
);

// ── Live Driver Location Stream ───────────────────────────────────────────────

/// Auto-disposing stream provider emitting [DriverLocation] every time the
/// driver moves ≥5 metres. Uses Riverpod's [StreamProvider] so the UI receives
/// an [AsyncValue<DriverLocation>] (loading / data / error) with zero manual
/// subscription handling.
final driverLocationStreamProvider =
    StreamProvider.autoDispose<DriverLocation>((ref) {
  final permission = ref.watch(locationPermissionProvider);
  final repo = ref.watch(locationRepositoryProvider);
  if (permission != LocationPermissionStatus.granted) {
    return const Stream.empty();
  }
  return repo.getDriverLocationStream(distanceFilterMetres: 5);
});

// ── Job Route Context (Demo Phase) ────────────────────────────────────────────

/// Static demo route for the incoming job card.
///
/// Pickup:  S.G. Highway, Ahmedabad  (23.0490° N, 72.5078° E)
/// Dropoff: Vadodara Railway Station  (22.3149° N, 73.1893° E)
///
/// When the backend dispatches real trip geometry, swap out this provider
/// for a NetworkJobRouteProvider that fetches decoded polyline waypoints.
final demoJobRouteProvider = Provider.autoDispose<JobRouteCoordinates>((ref) {
  final locationAsync = ref.watch(driverLocationStreamProvider);
  final driverPos = locationAsync.value?.latLng ??
      const LatLng(23.0167, 72.5520); // Ahmedabad default

  return JobRouteCoordinates(
    driverPosition: driverPos,
    pickup: const LatLng(23.0490, 72.5078),
    dropoff: const LatLng(22.3149, 73.1893),
    pickupLabel: 'S.G. Highway, Ahmedabad',
    dropoffLabel: 'Vadodara Railway Station',
  );
});
