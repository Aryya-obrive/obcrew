import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/referral/referral_data.dart';

class ReferralNotifier extends Notifier<ReferralData> {
  @override
  ReferralData build() {
    return const ReferralData();
  }

  Future<void> copyCodeToClipboard() async {
    await Clipboard.setData(ClipboardData(text: state.referralCode));
  }

  Future<void> copyLinkToClipboard() async {
    await Clipboard.setData(ClipboardData(text: state.referralLink));
  }
}

final referralProvider =
    NotifierProvider<ReferralNotifier, ReferralData>(ReferralNotifier.new);

