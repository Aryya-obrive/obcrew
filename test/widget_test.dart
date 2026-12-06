import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:obcrew_app/core/widgets/obcrew_bottom_nav.dart';
import 'package:obcrew_app/main.dart';
import 'package:obcrew_app/screens/onboarding_kyc/choose_partner_type_screen.dart';

void main() {
  testWidgets('Full onboarding flow: Step 1 -> Step 2 -> Step 3 -> Verification -> Home Dashboard',
      (WidgetTester tester) async {
    // Set a large enough surface size so all items fit cleanly in test
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: OBCrewApp(home: ChoosePartnerTypeScreen()),
      ),
    );

    // Verify Step 1
    expect(find.textContaining('Choose Your'), findsOneWidget);
    expect(find.textContaining('Partner Type'), findsOneWidget);
    expect(find.text("I'M A DRIVER"), findsOneWidget);
    expect(find.text("I'M A MECHANIC"), findsOneWidget);

    // 1. Tap Driver Card -> Navigates to Step 2
    await tester.tap(find.text("I'M A DRIVER"));
    await tester.pumpAndSettle();

    // Verify Step 2 Page elements for Driver
    expect(find.textContaining("Let's Get to"), findsOneWidget);
    expect(find.text("I'M A DRIVER"), findsOneWidget);
    expect(find.text("Change"), findsOneWidget);
    expect(find.text("Your Information is safe with OBCREW"), findsOneWidget);
    expect(find.text("Continue"), findsOneWidget);

    // 2. Fill form on Step 2 and continue to Step 3
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter Full Name'),
      'Rajesh',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter your email address'),
      'rajesh@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone Number'),
      '9876543210',
    );
    await tester.ensureVisible(find.text("Continue"));
    await tester.tap(find.text("Continue"));
    await tester.pumpAndSettle();

    // Verify Step 3: Verify Your Documents
    expect(find.text("Verify Your\nDocuments"), findsOneWidget);
    expect(find.text('Required Documents'), findsOneWidget);
    expect(find.text('Aadhaar card'), findsOneWidget);
    expect(find.text('Pan card'), findsOneWidget);
    expect(find.text('Driving License'), findsOneWidget);
    expect(find.text('Bank Account'), findsOneWidget);
    expect(find.text('Profile Photo'), findsOneWidget);
    expect(find.text('Submit for verification'), findsOneWidget);

    // 3. Test validation when mandatory uploads are missing
    await tester.ensureVisible(find.text("Submit for verification"));
    await tester.tap(find.text("Submit for verification"));
    await tester.pumpAndSettle();
    expect(find.text('Missing Documents'), findsOneWidget);

    // Dismiss missing documents dialog
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // 4. Upload all 5 mandatory documents
    final uploadFinder = find.text('Upload');
    for (int i = 0; i < 5; i++) {
      await tester.ensureVisible(uploadFinder.first);
      await tester.tap(uploadFinder.first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take Photo'));
      await tester.pumpAndSettle();
    }

    // Verify all 5 documents are marked as UPLOADED
    expect(find.text('UPLOADED'), findsNWidgets(5));

    // 5. Submit for verification -> Navigates to VerificationInProgressScreen
    await tester.ensureVisible(find.text("Submit for verification"));
    await tester.tap(find.text("Submit for verification"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Verify Verification In Progress Screen
    expect(find.textContaining('Verification'), findsWidgets);
    expect(find.text("Under Review"), findsNWidgets(2));
    expect(find.text("Estimated time: 24 - 48 hours"), findsOneWidget);
    expect(find.text("What happens next?"), findsOneWidget);
    expect(find.text("Document Verification"), findsOneWidget);
    expect(find.text("Background Check"), findsOneWidget);
    expect(find.text("Account Approval"), findsOneWidget);
    expect(find.text("Need help with a trip?"), findsOneWidget);
    expect(find.text("Contact Support"), findsOneWidget);

    // 6. Fast-forward timer simulation: auto-ticks and redirects to Home Screen
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    // Verify Home Screen (Dashboard) is now active!
    final hour = DateTime.now().hour;
    final expectedGreeting = (hour >= 5 && hour < 12)
        ? 'Good Morning'
        : (hour >= 12 && hour < 17)
            ? 'Good Afternoon'
            : 'Good Evening';
    expect(find.text('OBCREW'), findsOneWidget);
    expect(find.text('$expectedGreeting, Rajesh 👋'), findsOneWidget);
    expect(find.text("Total Earnings"), findsOneWidget);
    expect(find.text('₹ 2,450.00'), findsOneWidget);
    expect(find.text('5 Trips Completed'), findsOneWidget);
    expect(find.text('This Week'), findsOneWidget);
    expect(find.text('₹ 12,680.00'), findsOneWidget);
    expect(find.text('23 Trips'), findsOneWidget);
    expect(find.text("Today's Overview"), findsOneWidget);
    expect(find.text("Trip Completed"), findsOneWidget);
    expect(find.text("Online Time"), findsOneWidget);
    expect(find.text("Rating"), findsOneWidget);
    expect(find.text("Go Online"), findsAtLeastNWidgets(1));
    expect(find.text("Quick Actions"), findsOneWidget);
    expect(find.text("My Vehicle"), findsOneWidget);

    // 7. Verify Universal Bottom Navigation Bar
    expect(find.byType(ObcrewBottomNav), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Jobs'), findsOneWidget);
    expect(find.text('My Trips'), findsOneWidget);
    expect(find.text('Earnings'), findsNWidgets(3)); // Metric card + Quick Action + bottom nav
    expect(find.text('Profile'), findsOneWidget);

    // Verify NO Messages tab exists!
    expect(find.text('Messages'), findsNothing);
    expect(find.text('Massage'), findsNothing);

    // 8. Test Tab Switching
    // Switch to Jobs tab
    await tester.tap(find.text('Jobs'));
    await tester.pumpAndSettle();
    expect(find.text('New Job Request'), findsOneWidget);
    expect(find.text('One Way Trip'), findsOneWidget);
    expect(find.text('₹ 1,250.00'), findsOneWidget);
    expect(find.text('144 Km'), findsOneWidget);
    expect(find.text('2h 15m'), findsOneWidget);
    expect(find.text('Vehicle Type'), findsOneWidget);
    expect(find.text('Sedan'), findsOneWidget);
    expect(find.text('Passenger'), findsOneWidget);
    expect(find.text('Trip Type'), findsOneWidget);
    expect(find.text('Payment Method'), findsOneWidget);
    expect(find.text('Pro Tip'), findsOneWidget);
    expect(find.text('DECLINE'), findsOneWidget);
    expect(find.text('ACCEPT TRIP'), findsOneWidget);

    // Test Accept action on Jobs screen
    await tester.tap(find.text('ACCEPT TRIP'));
    await tester.pumpAndSettle();
    expect(find.text('Trip Accepted!'), findsOneWidget);
    expect(find.text('START NAVIGATION'), findsOneWidget);
    await tester.tap(find.text('START NAVIGATION'));
    await tester.pumpAndSettle();

    // Switch to My Trips tab
    await tester.tap(find.text('My Trips'));
    await tester.pumpAndSettle();
    expect(find.text('My Trips'), findsOneWidget); // Bottom nav label
    expect(find.text('My Trip'), findsOneWidget); // AppBar title
    expect(find.text('All Trips'), findsOneWidget);
    expect(find.text('Upcoming'), findsNWidgets(3)); // Tab + Metric label + Trip badge
    expect(find.text('Completed'), findsNWidgets(4)); // Tab + Metric label + 2 Trip badges
    expect(find.text('Cancelled'), findsNWidgets(3)); // Tab + Metric label + Trip badge

    // Metric cards
    expect(find.text('350'), findsOneWidget);
    expect(find.text('325'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);

    // Incentive banner
    expect(find.text('Keep going, Rajesh!'), findsOneWidget);
    expect(find.text('Complete 5 more trips this week and earn ₹500 extra bonus.'), findsOneWidget);

    // Trip details & route points
    expect(find.text('Today, 16 May 2026'), findsOneWidget);
    expect(find.text('S.G. Highway, Ahmedabad'), findsWidgets);
    expect(find.text('Vadodara Station'), findsWidgets);
    expect(find.text('₹ 1,250.00'), findsWidgets);
    expect(find.text('Need help with a trip?'), findsOneWidget);
    expect(find.text('Contact Support'), findsOneWidget);

    // Test tapping a trip card to open dedicated Trip Completed Screen
    await tester.tap(find.text('S.G. Highway, Ahmedabad').first);
    await tester.pumpAndSettle();
    expect(find.text('Trip Completed!'), findsOneWidget);
    expect(find.text('Great Job, Rajesh!'), findsOneWidget);
    expect(find.text('Trip ID'), findsOneWidget);
    expect(find.text('Earnings Breakdown'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    // Test tab filtering: switch to Cancelled tab
    await tester.tap(find.text('Cancelled').first);
    await tester.pumpAndSettle();
    expect(find.text('Cancelled'), findsNWidgets(3)); // Tab + Metric label + 1 Trip badge
    expect(find.text('Completed'), findsNWidgets(2)); // Tab + Metric label (no trip badges)

    // Switch back to All Trips
    await tester.tap(find.text('All Trips'));
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsNWidgets(4)); // All trips restored

    // Switch to Earnings tab
    await tester.tap(find.text('Earnings').last);
    await tester.pumpAndSettle();
    expect(find.text('Earnings'), findsNWidgets(2)); // AppBar title + Bottom nav label
    expect(find.text('Estimated Fare'), findsOneWidget);
    expect(find.text('Total Earning'), findsOneWidget);
    expect(find.text('This Week'), findsOneWidget);
    expect(find.text('₹ 1,250.00'), findsWidgets);
    expect(find.text('₹ 500'), findsOneWidget);
    expect(find.text('Withdraw'), findsOneWidget);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('Yearly'), findsOneWidget);
    expect(find.text('11 May - 17 May 2026'), findsOneWidget);
    expect(find.text('Recent Transactions'), findsOneWidget);
    expect(find.text('Trip Earnings'), findsWidgets);
    expect(find.text('Withdrawal to Bank'), findsOneWidget);
    expect(find.text('-₹ 3,250.00'), findsOneWidget);

    // Test Withdraw modal
    await tester.tap(find.text('Withdraw'));
    await tester.pumpAndSettle();
    expect(find.text('Withdraw to Bank'), findsOneWidget);
    expect(find.text('Available for Withdrawal'), findsOneWidget);
    expect(find.text('CONFIRM WITHDRAWAL'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Test Transaction Details modal
    await tester.tap(find.text('Withdrawal to Bank'));
    await tester.pumpAndSettle();
    expect(find.text('Transaction ID'), findsOneWidget);
    expect(find.text('DOWNLOAD RECEIPT'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Switch to Profile tab
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Driver Partner ID: OBPDRV12856'), findsOneWidget);
    expect(find.text('4.8'), findsWidgets);
    expect(find.text('(235 Trips)'), findsOneWidget);
    expect(find.text('Gold'), findsOneWidget);
    expect(find.text('Partner Level'), findsOneWidget);
    expect(find.text('2+ Years'), findsOneWidget);
    expect(find.text('Experience Level'), findsOneWidget);

    // 4-column telemetry card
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

    // Settings menu list
    expect(find.text('Personal Information'), findsOneWidget);
    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('Verified'), findsWidgets);
    expect(find.text('Bank Account'), findsOneWidget);
    expect(find.text('•••• 2567'), findsOneWidget);
    expect(find.text('Earning & Payouts'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('Safety Center'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);

    // Test Personal Information modal
    await tester.tap(find.text('Personal Information'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Partner Profile'), findsOneWidget);
    expect(find.text('SAVE CHANGES'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Test Logout confirmation dialog
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm Logout'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Switch back to Home tab
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('OBCREW'), findsOneWidget);

    // Test "View Profile" link on Home screen smoothly switches to Profile Tab
    expect(find.text('View Profile'), findsOneWidget);
    await tester.tap(find.text('View Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Driver Partner ID: OBPDRV12856'), findsOneWidget);
  });
}
