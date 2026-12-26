import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/referral/referral_data.dart';
import 'auth_provider.dart';

class ReferralNotifier extends Notifier<ReferralData> {
  @override
  ReferralData build() {
    ref.watch(authNotifierProvider.select((s) => s.user?.id));
    return const ReferralData();
  }

  Future<bool> copyCodeToClipboard() async {
    if (!state.hasReferralCode) return false;
    await Clipboard.setData(ClipboardData(text: state.referralCode));
    return true;
  }

  Future<bool> copyLinkToClipboard() async {
    if (!state.hasReferralLink) return false;
    await Clipboard.setData(ClipboardData(text: state.referralLink));
    return true;
  }
}

final referralProvider =
    NotifierProvider<ReferralNotifier, ReferralData>(ReferralNotifier.new);

