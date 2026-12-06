import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/referral/referral_data.dart';
import 'package:obcrew_app/screens/referral/refer_and_earn_screen.dart';

void main() {
  group('ReferralData Unit Tests', () {
    test('initializes default values matching requirements', () {
      const data = ReferralData();
      expect(data.referralCode, 'OBCREW-NK942');
      expect(data.maxBonusPerReferral, 1000.0);
      expect(data.totalReferrals, 5);
      expect(data.successfulReferrals, 2);
      expect(data.totalEarned, 2000.0);
      expect(data.formattedTotalEarned, '₹2,000');
      expect(data.formattedPerReferralBonus, '₹1,000');
      expect(data.recentReferrals.length, 3);
    });
  });

  group('ReferAndEarnScreen Widget Tests', () {
    testWidgets('renders all sections and information from reference image',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ReferAndEarnScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. AppBar
      expect(find.text('Refer & Earn'), findsOneWidget);

      // 2. Hero Banner
      expect(find.text('Refer Friends\nEarn Rewards'), findsOneWidget);
      expect(
        find.text('Share OBCrew and get\nup to ₹1,000 for each friend!'),
        findsOneWidget,
      );

      // 3. Incentive Showcase Card
      expect(find.text('Community Referral'), findsOneWidget);
      expect(find.text('₹1,000'), findsOneWidget);
      expect(find.text('per referral'), findsOneWidget);

      // 4. "How It Works?" Section
      expect(find.text('How It Works?'), findsOneWidget);
      expect(find.text('Share your referral link'), findsOneWidget);
      expect(find.text('They register and book a service.'), findsOneWidget);
      expect(find.text('You earn rewards!'), findsOneWidget);

      // 5. Referral Code Card
      expect(find.text('YOUR REFERRAL CODE'), findsOneWidget);
      expect(find.text('OBCREW-NK942'), findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);

      // 6. Share Button
      expect(find.text('Share Referral Link'), findsOneWidget);

      // 7. Referral Stats Card
      expect(find.text('Your Referral Stats'), findsOneWidget);
      expect(find.text('Total Referrals'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Successful'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Earned'), findsOneWidget);
      expect(find.text('₹2,000'), findsOneWidget);

      // 8. Need Help? Card
      expect(find.text('Need Help?'), findsOneWidget);
      expect(find.text('Contact Support'), findsOneWidget);
    });

    testWidgets('copy referral code shows feedback snackbar', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ReferAndEarnScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Copy
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();

      expect(find.text('Referral code copied to clipboard!'), findsOneWidget);
    });

    testWidgets('tap Share Referral Link shows share feedback snackbar',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ReferAndEarnScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Share
      await tester.tap(find.text('Share Referral Link'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Referral link copied! Share with your friends on WhatsApp or SMS.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('tap Need Help opens support modal', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ReferAndEarnScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Need Help card
      await tester.tap(find.text('Contact Support'));
      await tester.pumpAndSettle();

      expect(find.text('Referral Support Desk'), findsOneWidget);
      expect(find.text('Direct Helpline'), findsOneWidget);

      // Close modal
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    });
  });
}

