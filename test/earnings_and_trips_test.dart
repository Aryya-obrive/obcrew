import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';
import 'package:obcrew_app/domain/entities/trip_models.dart';
import 'package:obcrew_app/screens/earnings/earnings_tab_screen.dart';
import 'package:obcrew_app/screens/my_trips/my_trips_screen.dart';
import 'package:obcrew_app/screens/my_trips/trip_completed_screen.dart';

void main() {
  group('EarningsTabScreen Widget Tests', () {
    testWidgets('renders all metric cards, period tabs, and transaction items', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: EarningsTabScreen(partnerType: PartnerType.driver),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header & top summary cards
      expect(find.text('Earnings'), findsOneWidget);
      expect(find.text('Estimated Fare'), findsOneWidget);
      expect(find.text('Total Earning'), findsOneWidget);
      expect(find.text('This Week'), findsOneWidget);
      expect(find.text('Withdraw'), findsOneWidget);

      // Period selector tabs
      expect(find.text('Daily'), findsOneWidget);
      expect(find.text('Weekly'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('Yearly'), findsOneWidget);

      // Date range navigator
      expect(find.text('11 May - 17 May 2026'), findsOneWidget);

      // Recent Transactions
      expect(find.text('Recent Transactions'), findsOneWidget);
      expect(find.text('Trip Earnings'), findsWidgets);
      expect(find.text('Withdrawal to Bank'), findsOneWidget);
      expect(find.text('-₹ 3,250.00'), findsOneWidget);

      // Open Withdraw modal
      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();
      expect(find.text('Withdraw to Bank'), findsOneWidget);
      expect(find.text('Available for Withdrawal'), findsOneWidget);
      expect(find.text('CONFIRM WITHDRAWAL'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Open Transaction details modal
      await tester.tap(find.text('Withdrawal to Bank').first);
      await tester.pumpAndSettle();
      expect(find.text('Transaction ID'), findsOneWidget);
      expect(find.text('DOWNLOAD RECEIPT'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
    });
  });

  group('TripCompletedScreen Widget Tests', () {
    testWidgets('renders hero celebration, trip route, 4-metric summary, and actions', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      final details = TripCompletedDetails.initial(partnerName: 'Nikhil');

      await tester.pumpWidget(
        MaterialApp(
          home: TripCompletedScreen(
            details: details,
            partnerType: PartnerType.driver,
            partnerName: 'Nikhil',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Hero celebration
      expect(find.text('Trip Completed!'), findsOneWidget);
      expect(find.text('Great Job, Nikhil!'), findsOneWidget);
      expect(find.text("You've earned"), findsOneWidget);
      expect(find.text('₹ 1,250.00'), findsWidgets);

      // Route and Trip ID
      expect(find.text('Trip ID'), findsOneWidget);
      expect(find.text('OBCREW264'), findsOneWidget);
      expect(find.text('Pickup'), findsOneWidget);
      expect(find.text('Drop'), findsOneWidget);
      expect(find.text('One Way - Sedan'), findsOneWidget);

      // 4-Column Trip summary
      expect(find.text('114 Km'), findsOneWidget);
      expect(find.text('2h 15m'), findsOneWidget);
      expect(find.text('1,250'), findsOneWidget);
      expect(find.text('Cash'), findsOneWidget);

      // Earnings breakdown
      expect(find.text('Earnings Breakdown'), findsOneWidget);
      expect(find.text('Trip Fare'), findsNWidgets(2)); // In 4-metric summary + Earnings breakdown
      expect(find.text('Platform Fee'), findsOneWidget);
      expect(find.text('-₹ 100.00'), findsOneWidget);
      expect(find.text('You Earned'), findsOneWidget);

      // Rate experience & helpful actions
      expect(find.text('Rate your experience'), findsOneWidget);
      expect(find.text('Helpful Actions'), findsOneWidget);
      expect(find.text('Invoice\nDownload'), findsOneWidget);
      expect(find.text('Help\nCenter'), findsOneWidget);
      expect(find.text('Save\nLocation'), findsOneWidget);
      expect(find.text('Report an\nissue'), findsOneWidget);

      // Bottom incentive banner
      expect(find.text('Keep it up, Nikhil'), findsOneWidget);
      expect(find.text('15/20'), findsOneWidget);
    });
  });

  group('MyTripsScreen Widget Tests', () {
    testWidgets('renders telemetry metrics, tabs, incentive banner, and navigates to details', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MyTripsScreen(
              partnerType: PartnerType.driver,
              partnerName: 'Rajesh',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // AppBar and Tabs
      expect(find.text('My Trip'), findsOneWidget);
      expect(find.text('All Trips'), findsOneWidget);
      expect(find.text('Upcoming'), findsNWidgets(3)); // Tab + Metric + 1 Trip card
      expect(find.text('Completed'), findsNWidgets(4)); // Tab + Metric + 2 Trip cards
      expect(find.text('Cancelled'), findsNWidgets(3)); // Tab + Metric + 1 Trip card

      // Telemetry Cards
      expect(find.text('350'), findsOneWidget);
      expect(find.text('325'), findsOneWidget);
      expect(find.text('18'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);

      // Motivation banner
      expect(find.text('Keep going, Rajesh!'), findsOneWidget);

      // Date group header
      expect(find.text('Today, 16 May 2026'), findsOneWidget);
      expect(find.text('4 Trips'), findsOneWidget);

      // Tap card to navigate to TripCompletedScreen
      await tester.tap(find.text('S.G. Highway, Ahmedabad').first);
      await tester.pumpAndSettle();

      expect(find.text('Trip Completed!'), findsOneWidget);
      expect(find.text('Trip ID'), findsOneWidget);

      // Pop back
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      expect(find.text('My Trip'), findsOneWidget);

      // Switch to Cancelled filter
      await tester.tap(find.text('Cancelled').first);
      await tester.pumpAndSettle();

      expect(find.text('Cancelled'), findsNWidgets(3)); // Tab + Metric + 1 Trip card
      expect(find.text('1 Trips'), findsOneWidget);

      // Switch to Upcoming filter
      await tester.tap(find.text('Upcoming').first);
      await tester.pumpAndSettle();
      expect(find.text('1 Trips'), findsOneWidget);

      // Switch back to All Trips
      await tester.tap(find.text('All Trips'));
      await tester.pumpAndSettle();
      expect(find.text('4 Trips'), findsOneWidget);

      // Support card
      expect(find.text('Need help with a trip?'), findsOneWidget);
      expect(find.text('Contact Support'), findsOneWidget);
    });
  });
}
