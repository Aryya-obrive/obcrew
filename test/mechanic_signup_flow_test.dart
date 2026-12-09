import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/core/widgets/partner_icons.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';
import 'package:obcrew_app/screens/onboarding_kyc/partner_profile_details_screen.dart';
import 'package:obcrew_app/screens/onboarding_kyc/verification_in_progress_screen.dart';
import 'package:obcrew_app/screens/onboarding_kyc/verify_documents_screen.dart';

void main() {
  group('Mechanic Sign Up & KYC Flow Widget Tests', () {
    testWidgets(
        'Step 2: PartnerProfileDetailsScreen renders Mechanic profile & fields correctly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: PartnerProfileDetailsScreen(
              partnerType: PartnerType.mechanic,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Heading & Mechanic Badge
      expect(find.text("Let's Get to\nknow you"), findsOneWidget);
      expect(find.text("I'M A MECHANIC"), findsOneWidget);
      expect(find.text("Change"), findsOneWidget);
      expect(find.byType(MechanicAvatarBadge), findsOneWidget);

      // Form Fields
      expect(find.text('Enter Full Name'), findsOneWidget);
      expect(find.text('Enter your email address'), findsOneWidget);
      expect(find.text('Phone Number'), findsOneWidget);
      expect(find.text('City'), findsOneWidget);
      expect(find.text('State'), findsOneWidget);

      // Trust Banner & Continue Button
      expect(find.text('Your Information is safe with OBCREW'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets(
        'Step 3: VerifyDocumentsScreen renders required documents for Mechanic',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: VerifyDocumentsScreen(
              partnerType: PartnerType.mechanic,
              partnerName: 'Amit',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Heading
      expect(find.text('Verify Your\nDocuments'), findsOneWidget);
      expect(find.text('Your document are 100% secure.'), findsOneWidget);

      // Mechanic Documents
      expect(find.text('Aadhaar card'), findsOneWidget);
      expect(find.text('Pan card'), findsOneWidget);
      expect(find.text('Skill Certificate'), findsOneWidget);
      expect(find.text('Workshop Registration'), findsOneWidget);
      expect(find.text('Bank Account'), findsOneWidget);
      expect(find.text('Profile Photo'), findsOneWidget);

      // Notice card & Submit Button
      expect(find.text('Verification usually take 24 - 48 hours'), findsOneWidget);
      expect(find.text('Submit for verification'), findsOneWidget);
    });

    testWidgets(
        'Step 4: VerificationInProgressScreen renders Under Review stages for Mechanic',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: VerificationInProgressScreen(
              partnerType: PartnerType.mechanic,
              partnerName: 'Amit',
            ),
          ),
        ),
      );
      await tester.pump();

      // Header & Review Card
      expect(find.text('Verification\nIn Progress'), findsOneWidget);
      expect(find.text('Under Review'), findsNWidgets(2));
      expect(find.text('Estimated time: 24 - 48 hours'), findsOneWidget);

      // 3 Stages Checklist
      expect(find.text('Document Verification'), findsOneWidget);
      expect(find.text('Background Check'), findsOneWidget);
      expect(find.text('Account Approval'), findsOneWidget);

      // Bottom Support
      expect(find.text('Need help with a trip?'), findsOneWidget);
      expect(find.text('Contact Support'), findsOneWidget);
    });
  });
}
