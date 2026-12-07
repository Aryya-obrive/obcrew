import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/data/repositories/mock_incentive_repository.dart';
import 'package:obcrew_app/screens/incentives/incentives_screen.dart';

void main() {
  group('Incentives Domain & Repository Tests', () {
    test('MockIncentiveRepository loads valid bonuses and progress ratio',
        () async {
      final repo = MockIncentiveRepository();
      final active = await repo.getActiveIncentives();
      expect(active.length, 2);

      final weekly = active.firstWhere((b) => b.id == 'inc-weekly-bonus');
      expect(weekly.progressFraction, '2/3');
      expect(weekly.progressRatio, closeTo(0.66, 0.02));

      final history = await repo.getIncentiveHistory();
      expect(history.isNotEmpty, true);

      final leaderboard = await repo.getLeaderboard();
      expect(leaderboard.length, 10);
      expect(leaderboard.any((d) => d.isCurrentUser && d.rank == 6), true);
    });
  });

  group('IncentivesScreen Widget Tests', () {
    testWidgets('renders hero banner, active cards, and switches tabs',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: IncentivesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // App bar
      expect(find.text('Incentives'), findsOneWidget);

      // Hero banner
      expect(find.text('Drive More.\nEarn More.'), findsOneWidget);

      // Filter pills
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Leaderboard'), findsOneWidget);

      // Active tab cards
      expect(find.text('Weekly Trip Bonus'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);
      expect(find.text('Top Performer Reward'), findsOneWidget);
      expect(find.text('Your Rank: #6'), findsOneWidget);

      // Switch to History tab
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      expect(find.text('Weekend Rush Bonus'), findsOneWidget);
      expect(find.text('+₹ 500'), findsOneWidget);

      // Switch to Leaderboard tab
      await tester.tap(find.text('Leaderboard'));
      await tester.pumpAndSettle();

      expect(find.text('Nikhil Sharma (You)'), findsOneWidget);
      expect(find.text('#6'), findsOneWidget);

      // Note card
      expect(find.text('Incentives are updated weekly.'), findsOneWidget);
    });
  });
}
