import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/referral/referral_data.dart';

void main() {
  group('ReferralData Unit Tests', () {
    test('initializes default values matching requirements', () {
      const data = ReferralData();
      expect(data.referralCode, 'OBCREW-NK942');
      expect(data.maxBonusPerReferral, 1000.0);
      expect(data.totalReferrals, 5);
      expect(data.successfulReferrals, 2);
      expect(data.totalEarned, 2000.0);
      expect(data.formattedTotalEarned, '₹2,000');
      expect(data.formattedPerReferralBonus, '₹1,000');
      expect(data.recentReferrals.length, 3);
    });
  });
}
