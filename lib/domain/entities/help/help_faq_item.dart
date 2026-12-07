import '../partner_type.dart';

class HelpFaqItem {
  final String id;
  final String topicId;
  final String question;
  final String answer;
  final PartnerType? roleApplicability; // null means applicable to both

  const HelpFaqItem({
    required this.id,
    required this.topicId,
    required this.question,
    required this.answer,
    this.roleApplicability,
  });
}

