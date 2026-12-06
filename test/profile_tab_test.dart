import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';
import 'package:obcrew_app/screens/home/main_shell_screen.dart';
import 'package:obcrew_app/screens/profile/profile_tab_screen.dart';

void main() {
  group('ProfileTabScreen Widget Tests', () {
    testWidgets('renders brand app bar, profile hero card, telemetry card, and menu items', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: ProfileTabScreen(
                partnerType: PartnerType.driver,
                partnerName: 'Nikhil Pathak',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Brand AppBar
      expect(find.text('OBCREW'), findsOneWidget);

      // Hero Card elements
      expect(find.text('Nikhil Pathak'), findsOneWidget);
      expect(find.text('Driver Partner ID: OBPDRV12856'), findsOneWidget);
      expect(find.text('4.8'), findsWidgets);
      expect(find.text('(235 Trips)'), findsOneWidget);
      expect(find.text('Gold'), findsOneWidget);
      expect(find.text('Partner Level'), findsOneWidget);
      expect(find.text('2+ Years'), findsOneWidget);
      expect(find.text('Experience Level'), findsOneWidget);

      // 4-Column Telemetry Card
      expect(find.text('114 Km'), findsOneWidget);
      expect(find.text('Wallet Balance'), findsOneWidget);
      expect(find.text('Withdraw'), findsOneWidget);
      expect(find.text('28'), findsOneWidget);
      expect(find.text('Total Trips'), findsOneWidget);
      expect(find.text('View Trips'), findsOneWidget);
      expect(find.text('Ratings'), findsOneWidget);
      expect(find.text('View Reviews'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('Completion'), findsOneWidget);
      expect(find.text('View Stats'), findsOneWidget);

      // Menu List
      expect(find.text('Personal Information'), findsOneWidget);
      expect(find.text('Documents'), findsOneWidget);
      expect(find.text('Bank Account'), findsOneWidget);
      expect(find.text('•••• 2567'), findsOneWidget);
      expect(find.text('Earning & Payouts'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Help & Support'), findsOneWidget);
      expect(find.text('Safety Center'), findsOneWidget);
      expect(find.text('Logout'), findsOneWidget);

      // Tap View Reviews
      await tester.tap(find.text('View Reviews'));
      await tester.pumpAndSettle();
      expect(find.text('Polite & Punctual'), findsOneWidget);
      await tester.tapAt(const Offset(20, 20)); // Dismiss modal
      await tester.pumpAndSettle();

      // Tap View Stats
      await tester.tap(find.text('View Stats'));
      await tester.pumpAndSettle();
      expect(find.text('Zero unexcused cancellations this month. Eligible for top-tier weekly bonuses.'), findsOneWidget);
      await tester.tapAt(const Offset(20, 20)); // Dismiss modal
      await tester.pumpAndSettle();

      // Tap Safety Center
      await tester.tap(find.text('Safety Center'));
      await tester.pumpAndSettle();
      expect(find.text('Partner Safety Center'), findsOneWidget);
      expect(find.text('Emergency SOS Button'), findsOneWidget);
      await tester.tapAt(const Offset(20, 20)); // Dismiss modal
      await tester.pumpAndSettle();

      // Tap Logout
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Logout'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    testWidgets('clicking View Profile on Home Dashboard navigates directly to Profile Tab', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MainShellScreen(
              partnerType: PartnerType.driver,
              partnerName: 'Nikhil Pathak',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Currently on Home screen
      expect(find.text('View Profile'), findsOneWidget);

      // Tap View Profile
      await tester.tap(find.text('View Profile'));
      await tester.pumpAndSettle();

      // Should now be on Profile tab
      expect(find.text('Driver Partner ID: OBPDRV12856'), findsOneWidget);
      expect(find.text('114 Km'), findsOneWidget);
      expect(find.text('Wallet Balance'), findsOneWidget);
    });

    testWidgets('tapping back button on Profile Tab navigates back to Home screen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MainShellScreen(
              partnerType: PartnerType.driver,
              partnerName: 'Nikhil Pathak',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to Profile tab
      await tester.tap(find.text('View Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Driver Partner ID: OBPDRV12856'), findsOneWidget);

      // Tap the back button
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      // Should now be back on Home screen
      expect(find.text('View Profile'), findsOneWidget);
    });
  });
}

