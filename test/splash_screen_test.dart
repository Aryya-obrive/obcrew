import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/screens/splash_screen/splash_screen.dart';

void main() {
  group('SplashScreen widget tests', () {
    testWidgets('renders all brand elements matching OBPark reference design',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SplashScreen(
              duration: Duration(seconds: 10), // long duration so it doesn't auto-navigate
            ),
          ),
        ),
      );

      // Verify fade and scale animations start
      await tester.pump(const Duration(milliseconds: 100));

      // 1. Verify Background Image asset
      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);
      final Image bgImage = tester.widget(imageFinder);
      expect((bgImage.image as AssetImage).assetName,
          'assets/images/splash_screen.jpg');

      // 2. Verify Center OBCREW SVG Logo
      final svgFinder = find.byType(SvgPicture);
      expect(svgFinder, findsOneWidget);

      // 3. Verify Brand Name "OBCREW"
      expect(find.text('OBCREW'), findsOneWidget);

      // 4. Verify Bottom Taglines
      expect(find.text('DRIVE. FIX. MOVE'), findsOneWidget);
      expect(find.text('Powered by AI/AR'), findsOneWidget);

      // Let animations finish
      await tester.pump(const Duration(milliseconds: 1000));
    });

    testWidgets('auto-navigates to next screen after duration',
        (tester) async {
      final mockNextScreen = Scaffold(
        body: const Center(child: Text('Next Screen Reached')),
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: SplashScreen(
              duration: const Duration(milliseconds: 500),
              nextScreen: mockNextScreen,
            ),
          ),
        ),
      );

      // Initially on splash
      expect(find.text('OBCREW'), findsOneWidget);
      expect(find.text('Next Screen Reached'), findsNothing);

      // Advance timer
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      // Navigated to next screen
      expect(find.text('Next Screen Reached'), findsOneWidget);
      expect(find.text('OBCREW'), findsNothing);
    });

    testWidgets('navigates immediately on tap', (tester) async {
      final mockNextScreen = Scaffold(
        body: const Center(child: Text('Next Screen Reached')),
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: SplashScreen(
              duration: const Duration(seconds: 10),
              nextScreen: mockNextScreen,
            ),
          ),
        ),
      );

      expect(find.text('OBCREW'), findsOneWidget);
      expect(find.text('Next Screen Reached'), findsNothing);

      // Tap to skip
      await tester.tap(find.byType(SplashScreen));
      await tester.pumpAndSettle();

      // Immediately navigated
      expect(find.text('Next Screen Reached'), findsOneWidget);
    });
  });
}
