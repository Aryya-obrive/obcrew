import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';
import 'package:obcrew_app/screens/onboarding_kyc/verification_in_progress_screen.dart';

void main() {
  group('VerificationInProgressScreen Stepper Responsiveness & Alignment Tests', () {
    final resolutions = [
      const Size(320, 640), // Small mobile viewport
      const Size(360, 740), // Typical compact Android device (user screenshot)
      const Size(375, 812), // iPhone SE / Mini
      const Size(390, 844), // iPhone 12/13/14
      const Size(412, 915), // Large Android
      const Size(768, 1024), // Tablet
    ];

    for (final size in resolutions) {
      testWidgets(
          'Renders stepper labels cleanly without word splitting or overflow on ${size.width}x${size.height}',
          (WidgetTester tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: VerificationInProgressScreen(
                partnerType: PartnerType.driver,
                partnerName: 'Rajesh',
                enableSimulation: true,
              ),
            ),
          ),
        );
        await tester.pump();

        // 1. Initial State: _activeStep = 2 (Under Review active)
        expect(tester.takeException(), isNull);
        expect(find.text('Submitted'), findsOneWidget);
        expect(find.text('Today, 10:30 AM'), findsOneWidget);
        expect(find.text('Under Review'), findsNWidgets(2));
        expect(find.text('Verification'), findsWidgets);
        expect(find.text('In Progress'), findsWidgets);
        expect(find.text('Approval'), findsWidgets);
        expect(find.text('Pending'), findsOneWidget);

        // 2. Advance to Stage 2: _activeStep = 3 (Verification In Progress active)
        await tester.pump(const Duration(milliseconds: 1400));
        expect(tester.takeException(), isNull);
        expect(find.text('Verification'), findsWidgets);
        expect(find.text('In Progress'), findsWidgets);

        // 3. Advance to Stage 3: _activeStep = 4 (Approval Pending active)
        await tester.pump(const Duration(milliseconds: 1400));
        expect(tester.takeException(), isNull);
        expect(find.text('Approval'), findsWidgets);
        expect(find.text('Pending'), findsOneWidget);
      });
    }

    testWidgets(
        'Blocks back navigation via PopScope and hides Simulate Approval button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: VerificationInProgressScreen(
              partnerType: PartnerType.driver,
              partnerName: 'Rajesh',
              enableSimulation: true,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Simulate Approval (Unlock Dashboard)'), findsNothing);
      expect(find.text('Check Review Status'), findsOneWidget);

      final popScope = tester.widget<PopScope>(find.byType(PopScope));
      expect(popScope.canPop, isFalse);
    });
  });
}

