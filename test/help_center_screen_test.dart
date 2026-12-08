import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/help/help_topic.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';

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
}
