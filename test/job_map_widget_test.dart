import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:obcrew_app/data/repositories/mock_location_repository.dart';
import 'package:obcrew_app/domain/entities/location_models.dart';
import 'package:obcrew_app/screens/jobs/widgets/map_permission_fallback_card.dart';

void main() {
  group('Location Domain & Mock Repository Unit Tests', () {
    test('DriverLocation calculates latLng and formats properly', () {
      final loc = DriverLocation(
        latitude: 23.0167,
        longitude: 72.5520,
        heading: 90.0,
        speed: 10.5,
        accuracy: 3.2,
        timestamp: DateTime(2026, 11, 1),
      );

      expect(loc.latLng.latitude, 23.0167);
      expect(loc.latLng.longitude, 72.5520);
      expect(loc.heading, 90.0);
      expect(loc.toString(), contains('DriverLocation'));

      final updated = loc.copyWith(heading: 180.0, speed: 15.0);
      expect(updated.heading, 180.0);
      expect(updated.speed, 15.0);
      expect(updated.latitude, 23.0167);
    });

    test('JobRouteCoordinates bounds and fullPolyline computations', () {
      const route = JobRouteCoordinates(
        driverPosition: LatLng(23.0167, 72.5520),
        pickup: LatLng(23.0490, 72.5078),
        dropoff: LatLng(22.3149, 73.1893),
        pickupLabel: 'S.G. Highway',
        dropoffLabel: 'Vadodara Station',
      );

      final bounds = route.bounds;
      expect(bounds.southwest.latitude, lessThanOrEqualTo(bounds.northeast.latitude));
      expect(bounds.southwest.longitude, lessThanOrEqualTo(bounds.northeast.longitude));

      final polyline = route.fullPolyline;
      expect(polyline.length, 3);
      expect(polyline.first, const LatLng(23.0167, 72.5520));
      expect(polyline.last, const LatLng(22.3149, 73.1893));
    });

    test('MockLocationRepository emits sequential coordinates along trajectory', () async {
      final repo = MockLocationRepository();
      addTearDown(repo.dispose);

      final isEnabled = await repo.isLocationServiceEnabled();
      expect(isEnabled, isTrue);

      final permission = await repo.checkPermission();
      expect(permission, LocationPermissionStatus.granted);

      final current = await repo.getCurrentLocation();
      expect(current.latitude, 23.0167);
      expect(current.longitude, 72.5520);

      final stream = repo.getDriverLocationStream();
      final firstFix = await stream.first;
      expect(firstFix.latitude, closeTo(23.0167, 0.001));
      expect(firstFix.longitude, closeTo(72.5520, 0.001));
    });
  });

  group('Map Controls & Fallback Widgets Tests', () {
    testWidgets('MapPermissionFallbackCard displays correct messaging for denied state', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 360,
                height: 270,
                child: MapPermissionFallbackCard(
                  status: LocationPermissionStatus.denied,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Location Required'), findsOneWidget);
      expect(find.text('Enable Location'), findsOneWidget);
      expect(find.byIcon(Icons.location_on_outlined), findsOneWidget);
    });

    testWidgets('MapPermissionFallbackCard displays correct messaging for GPS disabled', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 360,
                height: 270,
                child: MapPermissionFallbackCard(
                  status: LocationPermissionStatus.serviceDisabled,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('GPS Disabled'), findsOneWidget);
      expect(find.text('Open Settings'), findsOneWidget);
      expect(find.byIcon(Icons.gps_off_rounded), findsOneWidget);
    });
  });
}
