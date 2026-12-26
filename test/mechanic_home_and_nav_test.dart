import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/core/widgets/obcrew_bottom_nav.dart';
import 'package:obcrew_app/domain/entities/mechanic_dashboard_data.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';

void main() {
  group('Mechanic Dashboard Domain Unit Tests', () {
    test('MechanicDashboardData initializes with neutral zeroed values', () {
      final data = MechanicDashboardData.mock();
      expect(data.partnerName, 'Partner');
      expect(data.rating, 0.0);
      expect(data.totalJobsCount, 0);
      expect(data.todayEarnings, 0.0);
      expect(data.weekEarnings, 0.0);
      expect(data.milestone.progressFraction, '0/0');
      expect(data.milestone.progressRatio, 0.0);
      expect(data.overviewMetrics.completedJobs.value, 0);
      expect(data.overviewMetrics.onlineDuration.value, 'Offline');
      expect(data.overviewMetrics.formattedEarnings, '₹0');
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
}

