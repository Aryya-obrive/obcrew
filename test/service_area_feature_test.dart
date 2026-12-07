import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/data/repositories/mock_service_area_repository.dart';
import 'package:obcrew_app/screens/service_area/service_area_screen.dart';

void main() {
  group('Service Area Domain & Repository Tests', () {
    test('MockServiceAreaRepository provides valid cities and details', () async {
      final repo = MockServiceAreaRepository();
      final cities = await repo.getSupportedCities();
      expect(cities.isNotEmpty, true);
      expect(cities.any((c) => c.name == 'Bangalore'), true);

      final details = await repo.getServiceAreaDetails('blr');
      expect(details.city.name, 'Bangalore');
      expect(details.categories.length, 5);
      expect(details.coverageHours.length, 2);
    });

    test('Request area expansion succeeds', () async {
      final repo = MockServiceAreaRepository();
      final result =
          await repo.requestAreaExpansion(locationName: 'Whitefield East');
      expect(result, true);
    });
  });

  group('ServiceAreaScreen Widget Tests', () {
    testWidgets('renders all Figma components cleanly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ServiceAreaScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // App bar
      expect(find.text('Service Area'), findsOneWidget);

      // City selector
      expect(find.text('Bangalore, Karnataka'), findsOneWidget);

      // Status card
      expect(find.text('Currently Active in Your Area'), findsOneWidget);
      expect(
        find.text('You can accept trips in this region.'),
        findsOneWidget,
      );

      // Service Coverage section
      expect(find.text('Service Coverage'), findsOneWidget);
      expect(find.text('City Area'), findsOneWidget);
      expect(find.text('Airport Zones'), findsOneWidget);
      expect(find.text('Shopping malls'), findsOneWidget);
      expect(find.text('Hospitals'), findsOneWidget);
      expect(find.text('Railway Stations'), findsOneWidget);

      // Coverage hours cards
      expect(find.text('8:00 AM - 11:00 AM (Daily)'), findsOneWidget);

      // Expand your area card
      expect(find.text('Expand your area'), findsOneWidget);

      // Tapping expand your area opens dialog
      await tester.tap(find.text('Expand your area'));
      await tester.pumpAndSettle();

      expect(find.text('Expand Operational Area'), findsOneWidget);
      expect(find.text('Submit'), findsOneWidget);

      // Close dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Expand Operational Area'), findsNothing);
    });
  });
}
