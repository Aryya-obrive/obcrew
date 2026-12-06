import '../entities/earnings_models.dart';
import '../entities/partner_type.dart';

/// Contract defining real-time and REST earnings operations
abstract class EarningsRepository {
  /// Fetches earnings telemetry snapshot for partner
  Future<EarningsData> getEarnings({
    required String partnerId,
    EarningsPeriod period = EarningsPeriod.weekly,
    int offset = 0,
    PartnerType partnerType = PartnerType.driver,
  });

  /// Real-time stream of live earnings, payouts, and incoming transactions
  Stream<EarningsData> watchEarnings({
    required String partnerId,
  });

  /// Requests a balance withdrawal to the partner's linked bank account
  Future<bool> requestBankWithdrawal({
    required String partnerId,
    required double amount,
  });

  /// Refreshes earnings data from backend
  Future<EarningsData> refreshEarnings({
    required String partnerId,
    EarningsPeriod period = EarningsPeriod.weekly,
    int offset = 0,
    PartnerType partnerType = PartnerType.driver,
  });
}

