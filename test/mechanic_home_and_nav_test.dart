import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/core/widgets/obcrew_bottom_nav.dart';
import 'package:obcrew_app/domain/entities/mechanic_dashboard_data.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';
import 'package:obcrew_app/screens/home/main_shell_screen.dart';
import 'package:obcrew_app/screens/mechanic/home/mechanic_home_screen.dart';

void main() {
  group('Mechanic Dashboard Domain Unit Tests', () {
    test('MechanicDashboardData initializes with mock values', () {
      final data = MechanicDashboardData.mock();
      expect(data.partnerName, 'Nikhil');
      expect(data.rating, 4.8);
      expect(data.totalJobsCount, 350);
      expect(data.todayEarnings, 2450.00);
      expect(data.weekEarnings, 12680.00);
      expect(data.milestone.progressFraction, '15/20');
      expect(data.milestone.progressRatio, 0.75);
      expect(data.overviewMetrics.completedJobs.value, 5);
      expect(data.overviewMetrics.onlineDuration.value, '7h 15m');
      expect(data.overviewMetrics.formattedEarnings, '₹2450');
    });
  });

  group('ObcrewBottomNav Role Adaptability Tests', () {
    testWidgets('renders 5 tabs for Driver', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: ObcrewBottomNav(
              currentIndex: 0,
              partnerType: PartnerType.driver,
              onTap: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Jobs'), findsOneWidget);
      expect(find.text('My Trips'), findsOneWidget);
      expect(find.text('Earnings'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Billing'), findsNothing);
      expect(find.text('Messages'), findsNothing);
    });

    testWidgets('renders 5 tabs for Mechanic with Messages removed', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: ObcrewBottomNav(
              currentIndex: 0,
              partnerType: PartnerType.mechanic,
              onTap: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Jobs'), findsOneWidget);
      expect(find.text('Billing'), findsOneWidget);
      expect(find.text('Earnings'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Messages'), findsNothing);
    });
  });

  group('MechanicHomeScreen Widget Tests', () {
    testWidgets('renders all 8 sections and handles toggles cleanly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MechanicHomeScreen(partnerName: 'Nikhil'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. App Bar
      expect(find.text('OBCREW'), findsOneWidget);

      // 2. Profile Header
      expect(find.text('Good Morning, Nikhil'), findsOneWidget);
      expect(find.text('4.8'), findsNWidgets(2)); // in header + overview
      expect(find.text('350 Trips'), findsOneWidget);
      expect(find.text('View Profile'), findsOneWidget);
      expect(find.text('Offline'), findsOneWidget);

      // Toggle Online status
      await tester.tap(find.text('Offline'));
      await tester.pumpAndSettle();
      expect(find.text('Online'), findsOneWidget);

      // 3. Earnings Hero Card
      expect(find.text('Total Earnings'), findsOneWidget);
      expect(find.text('₹ 2,450.00'), findsOneWidget);
      expect(find.text('This Week'), findsOneWidget);
      expect(find.text('₹ 12,680.00'), findsOneWidget);

      // Toggle Privacy Mask
      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pumpAndSettle();
      expect(find.text('₹ ••••••'), findsNWidgets(2));

      // 4. Milestone Banner
      expect(find.text("Great going! You're on a roll."), findsOneWidget);
      expect(find.text('15/20'), findsOneWidget);

      // 5. Today's Overview
      expect(find.text("Today's Overview"), findsOneWidget);
      expect(find.text('7h 15m'), findsOneWidget);
      expect(find.text('Online Time'), findsOneWidget);
      expect(find.text('₹2450'), findsOneWidget);

      // 6. Get Nearby Service Requests
      expect(find.text('Get Nearby\nService Requests'), findsOneWidget);
      expect(find.text('Go Offline'), findsOneWidget); // since we toggled online above

      // 7. Quick Actions
      expect(find.text('Job Request'), findsOneWidget);
      expect(find.text('My Services'), findsOneWidget);
      expect(find.text('Create Bill'), findsOneWidget);
      expect(find.text('Inventory Request'), findsOneWidget);
      expect(find.text('Service History'), findsOneWidget);

      // 8. Refer & Earn
      expect(find.text('Refer & Earn'), findsOneWidget);
    });
  });

  group('MainShellScreen with Mechanic PartnerType', () {
    testWidgets('navigates between 5 tabs seamlessly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MainShellScreen(
              partnerType: PartnerType.mechanic,
              partnerName: 'Nikhil',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially on Home (index 0)
      expect(find.text('Good Morning, Nikhil'), findsOneWidget);

      // Tap Tab 1: Jobs
      await tester.tap(find.text('Jobs'));
      await tester.pumpAndSettle();
      expect(find.text('Nearby (3)'), findsOneWidget);

      // Tap Tab 2: Billing
      await tester.tap(find.text('Billing'));
      await tester.pumpAndSettle();
      expect(find.text('All Bills'), findsOneWidget);

      // Verify Messages tab is not in bottom nav
      expect(find.text('Messages'), findsNothing);
    });
  });
}

