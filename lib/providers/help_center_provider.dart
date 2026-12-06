import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/help/help_topic.dart';
import '../domain/entities/partner_type.dart';

class HelpCenterState {
  final PartnerType partnerType;
  final String searchQuery;
  final List<HelpTopic> topics;
  final bool isSubmittingTicket;
  final String? lastSubmittedTicketId;

  const HelpCenterState({
    required this.partnerType,
    this.searchQuery = '',
    required this.topics,
    this.isSubmittingTicket = false,
    this.lastSubmittedTicketId,
  });

  List<HelpTopic> get filteredTopics {
    if (searchQuery.trim().isEmpty) return topics;
    final query = searchQuery.trim().toLowerCase();

    return topics.where((topic) {
      final matchesTopic = topic.title.toLowerCase().contains(query) ||
          topic.subtitle.toLowerCase().contains(query);

      final matchesFaq = topic.faqs.any((faq) =>
          faq.question.toLowerCase().contains(query) ||
          faq.answer.toLowerCase().contains(query));

      return matchesTopic || matchesFaq;
    }).toList();
  }

  HelpCenterState copyWith({
    PartnerType? partnerType,
    String? searchQuery,
    List<HelpTopic>? topics,
    bool? isSubmittingTicket,
    String? lastSubmittedTicketId,
  }) {
    return HelpCenterState(
      partnerType: partnerType ?? this.partnerType,
      searchQuery: searchQuery ?? this.searchQuery,
      topics: topics ?? this.topics,
      isSubmittingTicket: isSubmittingTicket ?? this.isSubmittingTicket,
      lastSubmittedTicketId:
          lastSubmittedTicketId ?? this.lastSubmittedTicketId,
    );
  }
}

class HelpCenterNotifier extends Notifier<HelpCenterState> {
  @override
  HelpCenterState build() {
    const defaultRole = PartnerType.driver;
    return HelpCenterState(
      partnerType: defaultRole,
      topics: HelpTopic.getTopicsForRole(defaultRole),
    );
  }

  void setRole(PartnerType role) {
    if (state.partnerType != role) {
      state = state.copyWith(
        partnerType: role,
        topics: HelpTopic.getTopicsForRole(role),
      );
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<String> submitSupportTicket({
    required String category,
    required String subject,
    required String description,
  }) async {
    state = state.copyWith(isSubmittingTicket: true);
    await Future.delayed(const Duration(milliseconds: 600));

    final ticketId =
        '#TKT-${DateTime.now().millisecondsSinceEpoch.toString().substring(8, 12)}';

    state = state.copyWith(
      isSubmittingTicket: false,
      lastSubmittedTicketId: ticketId,
    );

    return ticketId;
  }
}

final helpCenterProvider =
    NotifierProvider<HelpCenterNotifier, HelpCenterState>(
  HelpCenterNotifier.new,
);

