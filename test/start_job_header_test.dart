import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/core/widgets/start_job/mechanic_torque_header.dart';
import 'package:obcrew_app/core/widgets/start_job/seat_belt_ride_header.dart';
import 'package:obcrew_app/core/widgets/start_job/start_job_header_shell.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';
import 'package:obcrew_app/providers/start_job_banner_provider.dart';

void main() {
  setUp(() {
    StartJobPlaybackRegistry.resetForTest();
  });

  group('Deterministic CustomPainter Stills', () {
    const sampleProgress = <double>[0.1, 0.3, 0.5, 0.76, 0.9];

    testWidgets('SeatBeltPainter renders stills at r = 0.1, 0.3, 0.5, 0.76, 0.9',
        (tester) async {
      for (final r in sampleProgress) {
        final state = SeatBeltState.fromProgress(r);
        expect(state.locked, r >= 0.75);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 390,
                height: StartJobHeaderShell.stripHeight,
                child: CustomPaint(painter: SeatBeltPainter(state)),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets(
        'TorqueWrenchPainter renders stills at r = 0.1, 0.3, 0.5, 0.76, 0.9',
        (tester) async {
      for (final r in sampleProgress) {
        final state = TorqueWrenchState.fromProgress(r);
        expect(state.isLocked, r >= 0.75);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 390,
                height: StartJobHeaderShell.stripHeight,
                child: CustomPaint(painter: TorqueWrenchPainter(state)),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('SeatBeltRideHeader Latch, Auto-Dismiss & Play-Once', () {
    testWidgets('transitions label at latch >= 0.75 and auto-dismisses once',
        (tester) async {
      var dismissedCount = 0;
      var tapCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SeatBeltRideHeader(
              bookingId: 'drv-101',
              customerName: 'Aarav',
              bookingCode: 'OB-DRV-101',
              onTap: () => tapCount++,
              onDismissed: () => dismissedCount++,
            ),
          ),
        ),
      );

      // Initial state before latch (r < 0.75)
      expect(find.text('Buckling in...'), findsOneWidget);
      expect(find.text('Aarav • OB-DRV-101'), findsOneWidget);

      // Tapping header invokes onTap
      await tester.tap(find.byType(SeatBeltRideHeader));
      expect(tapCount, 1);

      // Advance past 75% of 1900ms (~1450ms) -> latched!
      await tester.pump(const Duration(milliseconds: 1480));
      expect(find.text('Buckled in, trip started'), findsOneWidget);
      expect(dismissedCount, 0);

      // Complete story (450ms left) + hold (1100ms) + dismiss anim (440ms)
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 1120));
      await tester.pumpAndSettle();

      expect(dismissedCount, 1);
      expect(StartJobPlaybackRegistry.hasPlayed('driver_start_drv-101'), true);

      // Re-mounting same booking key must NOT replay
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SeatBeltRideHeader(
              bookingId: 'drv-101',
              customerName: 'Aarav',
              bookingCode: 'OB-DRV-101',
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Buckling in...'), findsNothing);
      expect(find.text('Buckled in, trip started'), findsNothing);
    });
  });

  group('MechanicTorqueHeader Latch, Auto-Dismiss & Play-Once', () {
    testWidgets('transitions label at latch >= 0.75 and auto-dismisses once',
        (tester) async {
      var dismissedCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MechanicTorqueHeader(
              bookingId: 'mech-202',
              customerName: 'Rohan',
              bookingCode: 'OB-MECH-202',
              onDismissed: () => dismissedCount++,
            ),
          ),
        ),
      );

      expect(find.text('Locking torque...'), findsOneWidget);
      expect(find.text('Rohan • OB-MECH-202'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1480));
      expect(find.text('Torque locked, repair started'), findsOneWidget);
      expect(dismissedCount, 0);

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 1120));
      await tester.pumpAndSettle();

      expect(dismissedCount, 1);
      expect(StartJobPlaybackRegistry.hasPlayed('mech_start_mech-202'), true);
    });
  });

  group('StartJobBannerNotifier Play-Once Unit Tests', () {
    test('generates role-specific onceKey and ignores duplicate triggers', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      const driverBooking = BookingItem(
        id: 'b-driver-1',
        bookingCode: 'OB-DRV-1',
        status: BookingStatus.inProgress,
        serviceType: BookingServiceType.driver,
        fare: BookingFare(estimatedFare: 500),
      );

      final notifier = container.read(startJobBannerProvider.notifier);
      notifier.triggerForBooking(driverBooking);
      final first = container.read(startJobBannerProvider);
      expect(first, isNotNull);
      expect(first!.onceKey, 'driver_start_b-driver-1');
      expect(first.partnerType, PartnerType.driver);

      notifier.dismissCurrent();
      expect(container.read(startJobBannerProvider), isNull);
      expect(StartJobPlaybackRegistry.hasPlayed('driver_start_b-driver-1'), true);

      // Re-triggering same booking does nothing
      notifier.triggerForBooking(driverBooking);
      expect(container.read(startJobBannerProvider), isNull);
    });
  });
}
