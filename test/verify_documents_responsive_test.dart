import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';
import 'package:obcrew_app/screens/onboarding_kyc/verify_documents_screen.dart';

void main() {
  group('VerifyDocumentsScreen Responsiveness & Overflow Tests', () {
    final resolutions = [
      const Size(320, 640), // Smallest mobile viewport
      const Size(360, 740), // Typical compact Android device (user screenshot)
      const Size(375, 812), // iPhone SE / Mini
      const Size(390, 844), // iPhone 12/13/14
      const Size(412, 915), // Large Android (Pixel 7 / Galaxy S23)
      const Size(768, 1024), // Tablet
    ];

    for (final size in resolutions) {
      testWidgets('Renders and uploads all documents without overflow on ${size.width}x${size.height}',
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
              home: VerifyDocumentsScreen(
                partnerType: PartnerType.driver,
                partnerName: 'Rajesh',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify initial render has no errors
        expect(tester.takeException(), isNull);
        expect(find.text('Required Documents'), findsOneWidget);

        // Upload all 5 documents to trigger the 'UPLOADED ✓' state as in user screenshot
        final uploadFinder = find.text('Upload');
        for (int i = 0; i < 5; i++) {
          await tester.ensureVisible(uploadFinder.first);
          await tester.tap(uploadFinder.first);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Take Photo'));
          await tester.pumpAndSettle();
        }

        // Verify all 5 documents display UPLOADED without ANY overflow
        expect(find.text('UPLOADED'), findsNWidgets(5));
        expect(tester.takeException(), isNull);
      });
    }
  });
}

