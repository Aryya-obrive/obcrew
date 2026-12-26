class ReferredUser {
  final String id;
  final String name;
  final String role; // 'Driver' or 'Mechanic'
  final String dateFormatted;
  final bool isCompleted;
  final double rewardAmount;

  const ReferredUser({
    required this.id,
    required this.name,
    required this.role,
    required this.dateFormatted,
    required this.isCompleted,
    this.rewardAmount = 1000.0,
  });
}

class ReferralData {
  final String referralCode;
  final String referralLink;
  final double maxBonusPerReferral;
  final int totalReferrals;
  final int successfulReferrals;
  final double totalEarned;
  final List<ReferredUser> recentReferrals;

  const ReferralData({
    this.referralCode = '',
    this.referralLink = '',
    this.maxBonusPerReferral = 1000.0,
    this.totalReferrals = 0,
    this.successfulReferrals = 0,
    this.totalEarned = 0.0,
    this.recentReferrals = const [],
  });

  bool get hasReferralCode => referralCode.trim().isNotEmpty;
  bool get hasReferralLink => referralLink.trim().isNotEmpty;

  String get formattedTotalEarned =>
      '₹${totalEarned.toInt().toString().replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (Match m) => '${m[1]},',
          )}';

  String get formattedPerReferralBonus =>
      '₹${maxBonusPerReferral.toInt().toString().replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (Match m) => '${m[1]},',
          )}';

  ReferralData copyWith({
    String? referralCode,
    String? referralLink,
    double? maxBonusPerReferral,
    int? totalReferrals,
    int? successfulReferrals,
    double? totalEarned,
    List<ReferredUser>? recentReferrals,
  }) {
    return ReferralData(
      referralCode: referralCode ?? this.referralCode,
      referralLink: referralLink ?? this.referralLink,
      maxBonusPerReferral: maxBonusPerReferral ?? this.maxBonusPerReferral,
      totalReferrals: totalReferrals ?? this.totalReferrals,
      successfulReferrals: successfulReferrals ?? this.successfulReferrals,
      totalEarned: totalEarned ?? this.totalEarned,
      recentReferrals: recentReferrals ?? this.recentReferrals,
    );
  }
}

