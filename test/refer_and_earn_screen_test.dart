import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/referral/referral_data.dart';

void main() {
  group('ReferralData Unit Tests', () {
    test('initializes default values matching requirements', () {
      const data = ReferralData();
      expect(data.referralCode, '');
      expect(data.hasReferralCode, false);
      expect(data.maxBonusPerReferral, 1000.0);
      expect(data.totalReferrals, 0);
      expect(data.successfulReferrals, 0);
      expect(data.totalEarned, 0.0);
      expect(data.formattedTotalEarned, '₹0');
      expect(data.formattedPerReferralBonus, '₹1,000');
      expect(data.recentReferrals, isEmpty);
    });
  });
}
