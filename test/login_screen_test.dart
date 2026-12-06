import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/screens/auth/login_screen.dart';
import 'package:obcrew_app/screens/app_onboarding/app_onboarding_screen.dart';

void main() {
  group('LoginScreen Widget Tests', () {
    testWidgets('renders all brand elements, hero artwork and auth options',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );

      // Verify Brand Header (Logo Image + Typography)
      expect(find.byType(Image), findsWidgets);
      expect(find.text('Welcome to OBCREW'), findsOneWidget);
      expect(find.text('Your journey starts here.'), findsOneWidget);

      // Verify "Sign in to continue"
      expect(find.text('Sign in to continue'), findsOneWidget);

      // Verify the 3 authentication buttons requested by user
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue with Apple'), findsOneWidget);
      expect(find.text('Continue with Mobile Number'), findsOneWidget);

      // Verify OR divider
      expect(find.text('OR'), findsOneWidget);

      // Verify Email input and Continue with Email button
      expect(find.text('Enter your email address'), findsOneWidget);
      expect(find.text('Continue with Email'), findsOneWidget);

      // Verify Terms and Privacy Policy footer
      expect(find.textContaining('Terms of Service'), findsOneWidget);
      expect(find.textContaining('Privacy Policy'), findsOneWidget);
    });

    testWidgets('switches to mobile number mode and validates phone input',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );

      // Tap "Continue with Mobile Number"
      await tester.tap(find.text('Continue with Mobile Number'));
      await tester.pumpAndSettle();

      // Verify UI switched to Mobile mode
      expect(find.text('+91'), findsOneWidget);
      expect(find.textContaining('93627 361xx'), findsOneWidget);
      expect(find.text('Continue with Mobile'), findsOneWidget);

      // Tap submit with empty field -> shows validation error
      await tester.tap(find.text('Continue with Mobile'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter your mobile number'), findsOneWidget);

      // Enter incomplete number (< 10 digits)
      await tester.enterText(find.byType(TextField), '93627');
      await tester.tap(find.text('Continue with Mobile'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter a valid 10-digit mobile number'), findsOneWidget);
    });

    testWidgets('email validation error when submitting empty or invalid email',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );

      // Tap submit with empty email
      await tester.tap(find.text('Continue with Email'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter your email address'), findsOneWidget);

      // Enter invalid email
      await tester.enterText(find.byType(TextField), 'invalidemail');
      await tester.tap(find.text('Continue with Email'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter a valid email address'), findsOneWidget);
    });

    testWidgets('submitting valid email navigates to destination',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const mockDestination = Scaffold(
        body: Center(child: Text('Partner Type Screen Reached')),
      );

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(nextScreen: mockDestination),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'rajesh.driver@obcrew.com');
      await tester.tap(find.text('Continue with Email'));
      await tester.pumpAndSettle();

      expect(find.text('Partner Type Screen Reached'), findsOneWidget);
    });

    testWidgets('AppOnboardingScreen transitions to LoginScreen when Get Started tapped',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: AppOnboardingScreen(),
          ),
        ),
      );

      // Navigate from slide 1 to 2
      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();

      // Navigate from slide 2 to 3
      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();

      // Slide 3: MOVE
      expect(find.text('MOVE'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);

      // Tap Get Started -> Transitions to LoginScreen!
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome to OBCREW'), findsOneWidget);
      expect(find.text('Sign in to continue'), findsOneWidget);
    });
  });
}

