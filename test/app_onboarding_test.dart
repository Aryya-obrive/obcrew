import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/screens/app_onboarding/app_onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppOnboardingScreen widget tests', () {
    testWidgets('renders all 3 onboarding slides and handles navigation correctly',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockNextScreen = Scaffold(
        body: const Center(child: Text('KYC Screen Reached')),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AppOnboardingScreen(
            nextScreen: mockNextScreen,
          ),
        ),
      );

      // --- SLIDE 1: DRIVE ---
      expect(find.text('DRIVE'), findsOneWidget);
      expect(find.textContaining('book a\ntrusted driver'), findsOneWidget);
      expect(find.text('SKIP'), findsOneWidget);
      expect(find.text('NEXT'), findsOneWidget);
      expect(find.text('Get Started'), findsNothing);

      // Tap NEXT -> Advance to Slide 2
      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();

      // --- SLIDE 2: FIX ---
      expect(find.text('FIX'), findsOneWidget);
      expect(find.textContaining('doorstep'), findsOneWidget);
      expect(find.text('SKIP'), findsOneWidget);
      expect(find.text('NEXT'), findsOneWidget);
      expect(find.text('Get Started'), findsNothing);

      // Tap NEXT -> Advance to Slide 3
      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();

      // --- SLIDE 3: MOVE ---
      expect(find.text('MOVE'), findsOneWidget);
      expect(find.textContaining('effortlessly'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);

      // Tap Get Started -> Navigates to KYC screen
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      expect(find.text('KYC Screen Reached'), findsOneWidget);
      expect(find.text('MOVE'), findsNothing);
    });

    testWidgets('SKIP button immediately navigates to next screen',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockNextScreen = Scaffold(
        body: const Center(child: Text('KYC Screen Reached')),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AppOnboardingScreen(
            nextScreen: mockNextScreen,
          ),
        ),
      );

      // Tap SKIP from first slide
      expect(find.text('SKIP'), findsOneWidget);
      await tester.tap(find.text('SKIP'));
      await tester.pumpAndSettle();

      expect(find.text('KYC Screen Reached'), findsOneWidget);
      expect(find.text('DRIVE'), findsNothing);
    });
  });
}
