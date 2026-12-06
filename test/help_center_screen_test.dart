import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/help/help_topic.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';
import 'package:obcrew_app/screens/help/help_center_screen.dart';

void main() {
  group('HelpTopic Domain Unit Tests', () {
    test('returns 6 structured topics for Driver', () {
      final topics = HelpTopic.getTopicsForRole(PartnerType.driver);
      expect(topics.length, 6);
      expect(topics[0].title, 'Getting Started');
      expect(topics[1].title, 'Trip & Earnings');
      expect(topics[2].title, 'Service Area');
      expect(topics[3].title, 'Incentives');
      expect(topics[4].title, 'Account & Profile');
      expect(topics[5].title, 'Technical Issues');
    });

    test('adapts topics contextually for Mechanic', () {
      final topics = HelpTopic.getTopicsForRole(PartnerType.mechanic);
      expect(topics.length, 6);
      expect(topics[0].title, 'Getting Started');
      expect(topics[1].title, 'Jobs & Billing');
      expect(topics[1].subtitle, 'FAQs about service jobs and invoices.');
    });
  });

  group('HelpCenterScreen Widget Tests', () {
    testWidgets('renders all visual sections and information from design',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: HelpCenterScreen(partnerType: PartnerType.driver),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. AppBar
      expect(find.text('Help Center'), findsOneWidget);

      // 2. Hero Banner
      expect(find.text('How can we\nhelp you?'), findsOneWidget);
      expect(
        find.text('Find answers, get support and resolve issues.'),
        findsOneWidget,
      );

      // 3. Search Bar
      expect(find.text('Search for help...'), findsOneWidget);

      // 4. Popular Topics Heading & Cards
      expect(find.text('Popular Topics'), findsOneWidget);
      expect(find.text('Getting Started'), findsOneWidget);
      expect(find.text('Trip & Earnings'), findsOneWidget);
      expect(find.text('Service Area'), findsOneWidget);
      expect(find.text('Incentives'), findsOneWidget);
      expect(find.text('Account & Profile'), findsOneWidget);
      expect(find.text('Technical Issues'), findsOneWidget);

      // 5. Need More Help? Card
      expect(find.text('Need More Help?'), findsOneWidget);
      expect(find.text('Our support team is here for you.'), findsOneWidget);
      expect(find.text('Contact Support'), findsOneWidget);
    });

    testWidgets('real-time search filters topics and restores upon clearing',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: HelpCenterScreen(partnerType: PartnerType.driver),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Search for GPS
      await tester.enterText(find.byType(TextField), 'GPS');
      await tester.pumpAndSettle();

      expect(find.text('Technical Issues'), findsOneWidget);
      expect(find.text('Getting Started'), findsNothing);

      // Clear search via clear button
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Getting Started'), findsOneWidget);
      expect(find.text('Trip & Earnings'), findsOneWidget);
    });

    testWidgets('tapping a topic opens FAQ detail sheet with expandable accordion',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: HelpCenterScreen(partnerType: PartnerType.driver),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap on Getting Started topic
      await tester.tap(find.text('Getting Started'));
      await tester.pumpAndSettle();

      // Check detail sheet opened
      expect(
        find.text('How do I go online and start accepting trips?'),
        findsOneWidget,
      );

      // Tap question to expand
      await tester.tap(
        find.text('How do I go online and start accepting trips?'),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Toggle the "Go Online" switch'),
        findsOneWidget,
      );

      // Close modal
      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pumpAndSettle();
    });

    testWidgets('Contact Support modal allows raising a ticket',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: HelpCenterScreen(partnerType: PartnerType.driver),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Contact Support button
      await tester.tap(find.text('Contact Support'));
      await tester.pumpAndSettle();

      expect(find.text('OBCrew Support Desk'), findsOneWidget);
      expect(find.text('Call Partner Helpline'), findsOneWidget);
      expect(find.text('WhatsApp Partner Desk'), findsOneWidget);
      expect(find.text('Submit Ticket / Request Callback'), findsOneWidget);

      // Tap Submit Ticket / Request Callback
      await tester.tap(find.text('Submit Ticket / Request Callback'));
      await tester.pumpAndSettle();

      expect(find.text('Raise Support Ticket'), findsOneWidget);
      expect(find.text('Select Issue Category'), findsOneWidget);

      // Enter subject and description
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. Fare discrepancy on trip #TR-8821'),
        'Trip Fare Delay',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Explain the issue in detail...'),
        'Need assistance with settlement of trip #8821.',
      );
      await tester.pumpAndSettle();

      // Submit ticket
      await tester.tap(find.text('Submit Ticket'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      // Verified snackbar
      expect(find.textContaining('submitted! Our support team'), findsOneWidget);
    });
  });
}
