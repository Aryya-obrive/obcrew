import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';
import 'package:obcrew_app/domain/entities/location_models.dart';
import 'package:obcrew_app/providers/booking_provider.dart';
import 'package:obcrew_app/providers/location_provider.dart';
import 'package:obcrew_app/screens/jobs/widgets/incoming_job_offer_dialog.dart';
import 'package:obcrew_app/screens/jobs/widgets/job_interactive_map_widget.dart';
import 'package:obcrew_app/screens/mechanic/billing/mechanic_billing_screen.dart';
import 'package:obcrew_app/screens/mechanic/jobs/mechanic_jobs_screen.dart';

class _StubMyBookingsNotifier extends MyBookingsNotifier {
  final MyBookingsState _initial;
  _StubMyBookingsNotifier(this._initial);

  @override
  MyBookingsState build() => _initial;

  @override
  Future<void> refresh() async {}
}

class _StubLocationPermissionNotifier extends LocationPermissionNotifier {
  @override
  LocationPermissionStatus build() => LocationPermissionStatus.granted;
}

void main() {
  group('Animated Job Offer Popup, Mechanic Map & Sorted Billing Tests', () {
    testWidgets('IncomingJobOfferDialog renders Mechanic request and triggers View Map',
        (tester) async {
      var viewMapTapped = false;
      const offer = BookingItem(
        id: 'bk-offer-1',
        bookingCode: 'OB-MECH-1001',
        status: BookingStatus.dispatched,
        serviceType: BookingServiceType.mechanic,
        pickupAddress: 'GS Road, Guwahati',
        distanceKm: 3.4,
        durationMinutes: 12,
        fare: BookingFare(estimatedFare: 400.0),
        vehicle: BookingVehicle(make: 'Maruti', model: 'Swift'),
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: IncomingJobOfferDialog(
                booking: offer,
                onViewMap: () => viewMapTapped = true,
                onAccepted: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('NEW SERVICE REQUEST'), findsOneWidget);
      expect(find.text('OB-MECH-1001'), findsOneWidget);
      expect(find.text('GS Road, Guwahati'), findsOneWidget);
      expect(find.text('Maruti Swift'), findsOneWidget);
      expect(find.text('3.4 km'), findsOneWidget);
      expect(find.text('12 min'), findsOneWidget);
      expect(find.text('ACCEPT JOB'), findsOneWidget);

      await tester.tap(find.text('View Map'));
      await tester.pumpAndSettle();
      expect(viewMapTapped, isTrue);
    });

    testWidgets('MechanicJobsScreen embeds JobInteractiveMapWidget and omits COMPLETED JOBS',
        (tester) async {
      final completed = BookingItem(
        id: 'bk-done-1',
        bookingCode: 'OB-MECH-DONE',
        status: BookingStatus.completed,
        serviceType: BookingServiceType.mechanic,
        pickupAddress: 'Beltola, Guwahati',
        fare: const BookingFare(estimatedFare: 250.0, finalFare: 1200.0),
        completedAt: DateTime(2026, 12, 5, 10, 0),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            myBookingsProvider.overrideWith(
              () => _StubMyBookingsNotifier(
                MyBookingsState(bookings: [completed]),
              ),
            ),
            driverLocationStreamProvider.overrideWith(
              (ref) => const Stream<DriverLocation>.empty(),
            ),
            locationPermissionProvider.overrideWith(
              () => _StubLocationPermissionNotifier(),
            ),
          ],
          child: const MaterialApp(home: MechanicJobsScreen()),
        ),
      );
      await tester.pump();

      expect(find.byType(JobInteractiveMapWidget), findsOneWidget);
      expect(find.text('COMPLETED JOBS'), findsNothing);
    });

    testWidgets('MechanicBillingScreen shows Completed Jobs tab and sorts completed bookings',
        (tester) async {
      final olderJob = BookingItem(
        id: 'bk-old',
        bookingCode: 'OB-MECH-OLD',
        status: BookingStatus.completed,
        serviceType: BookingServiceType.mechanic,
        pickupAddress: 'Older Location',
        fare: const BookingFare(estimatedFare: 250.0, finalFare: 600.0),
        completedAt: DateTime(2026, 12, 4, 10, 0),
      );
      final newerJob = BookingItem(
        id: 'bk-new',
        bookingCode: 'OB-MECH-NEW',
        status: BookingStatus.completed,
        serviceType: BookingServiceType.mechanic,
        pickupAddress: 'Newer Location',
        fare: const BookingFare(estimatedFare: 250.0, finalFare: 2000.0),
        completedAt: DateTime(2026, 12, 5, 11, 0),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            myBookingsProvider.overrideWith(
              () => _StubMyBookingsNotifier(
                MyBookingsState(bookings: [olderJob, newerJob]),
              ),
            ),
          ],
          child: const MaterialApp(home: MechanicBillingScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Completed Jobs'), findsOneWidget);
      await tester.tap(find.text('Completed Jobs'));
      await tester.pumpAndSettle();

      expect(find.text('OB-MECH-NEW'), findsOneWidget);
      expect(find.text('OB-MECH-OLD'), findsOneWidget);

      // Default newest-first: OB-MECH-NEW appears above OB-MECH-OLD
      final newPos = tester.getTopLeft(find.text('OB-MECH-NEW')).dy;
      final oldPos = tester.getTopLeft(find.text('OB-MECH-OLD')).dy;
      expect(newPos, lessThan(oldPos));
    });
  });
}
