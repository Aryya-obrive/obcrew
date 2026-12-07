import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/partner_type.dart';

class PartnerSelectionNotifier extends Notifier<PartnerType?> {
  @override
  PartnerType? build() => null;

  void select(PartnerType type) {
    state = type;
  }

  void clear() {
    state = null;
  }
}

final partnerSelectionProvider =
    NotifierProvider<PartnerSelectionNotifier, PartnerType?>(
  PartnerSelectionNotifier.new,
);
