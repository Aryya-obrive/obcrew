import 'dart:async';
import '../../domain/entities/earnings_models.dart';
import '../../domain/entities/partner_type.dart';
import '../../domain/repositories/earnings_repository.dart';

/// Production-ready mock implementation for Earnings telemetry.
/// Broadcasts real-time events on withdrawals or new trip earnings.
class MockEarningsRepository implements EarningsRepository {
  EarningsData? _currentData;
  final StreamController<EarningsData> _streamController =
      StreamController<EarningsData>.broadcast();

  static const List<EarningsTransaction> _driverTransactions = [
    EarningsTransaction(
      id: 'TXN-9041',
      title: 'Trip Earnings',
      timestamp: '16 May 2026, 10:30 AM',
      amount: 1250.00,
      type: TransactionType.credit,
      status: 'Credit',
    ),
    EarningsTransaction(
      id: 'TXN-9042',
      title: 'Trip Earnings',
      timestamp: '16 May 2026, 10:30 AM',
      amount: 1250.00,
      type: TransactionType.credit,
      status: 'Credit',
    ),
    EarningsTransaction(
      id: 'TXN-9043',
      title: 'Trip Earnings',
      timestamp: '16 May 2026, 10:30 AM',
      amount: 1250.00,
      type: TransactionType.credit,
      status: 'Credit',
    ),
    EarningsTransaction(
      id: 'TXN-9044',
      title: 'Withdrawal to Bank',
      timestamp: '16 May 2026, 10:30 AM',
      amount: 3250.00,
      type: TransactionType.debit,
      status: 'Debit',
    ),
    EarningsTransaction(
      id: 'TXN-9045',
      title: 'Trip Earnings',
      timestamp: '16 May 2026, 10:30 AM',
      amount: 1250.00,
      type: TransactionType.credit,
      status: 'Credit',
    ),
  ];

  static const List<EarningsTransaction> _mechanicTransactions = [
    EarningsTransaction(
      id: 'TXN-8812',
      title: 'Periodic Maintenance Service',
      timestamp: '16 May 2026, 11:15 AM',
      amount: 2450.00,
      type: TransactionType.credit,
      status: 'Credit',
    ),
    EarningsTransaction(
      id: 'TXN-8813',
      title: 'Brake Pad Replacement & Inspection',
      timestamp: '16 May 2026, 02:40 PM',
      amount: 1850.00,
      type: TransactionType.credit,
      status: 'Credit',
    ),
    EarningsTransaction(
      id: 'TXN-8814',
      title: 'Withdrawal to Bank',
      timestamp: '15 May 2026, 06:20 PM',
      amount: 3250.00,
      type: TransactionType.debit,
      status: 'Debit',
    ),
    EarningsTransaction(
      id: 'TXN-8815',
      title: 'Engine Diagnostic & Scan',
      timestamp: '15 May 2026, 01:10 PM',
      amount: 1200.00,
      type: TransactionType.credit,
      status: 'Credit',
    ),
    EarningsTransaction(
      id: 'TXN-8816',
      title: 'Battery Jumpstart & Health Check',
      timestamp: '14 May 2026, 04:30 PM',
      amount: 850.00,
      type: TransactionType.credit,
      status: 'Credit',
    ),
  ];

  EarningsData _generateData({
    required String partnerId,
    required EarningsPeriod period,
    required int offset,
    required PartnerType partnerType,
  }) {
    final isDriver = partnerType == PartnerType.driver;
    final now = DateTime(2026, 5, 16);

    String dateRange;
    List<ChartDataPoint> points;
    double periodTotal = 0.0;

    switch (period) {
      case EarningsPeriod.daily:
        final targetDate = now.add(Duration(days: offset));
        final dayName = _getDayName(targetDate.weekday);
        final monthName = _getMonthName(targetDate.month);
        dateRange = offset == 0
            ? 'Today, ${targetDate.day} $monthName ${targetDate.year}'
            : offset == -1
                ? 'Yesterday, ${targetDate.day} $monthName ${targetDate.year}'
                : '$dayName, ${targetDate.day} $monthName ${targetDate.year}';

        if (isDriver) {
          final baseAmounts = [150.0, 480.0, 320.0, 650.0, 850.0, 550.0];
          final baseTrips = [1, 2, 1, 3, 4, 2];
          final times = ['6 AM', '9 AM', '12 PM', '3 PM', '6 PM', '9 PM'];
          final fullTimes = [
            '06:00 AM - 09:00 AM',
            '09:00 AM - 12:00 PM',
            '12:00 PM - 03:00 PM',
            '03:00 PM - 06:00 PM',
            '06:00 PM - 09:00 PM',
            '09:00 PM - 12:00 AM',
          ];
          points = List.generate(times.length, (i) {
            final mult = (1.0 + (offset % 5) * 0.08);
            final amt = (baseAmounts[i] * mult).roundToDouble();
            final vol = baseTrips[i];
            periodTotal += amt;
            return ChartDataPoint(
              label: times[i],
              fullLabel: fullTimes[i],
              amount: amt,
              volume: vol,
              isHighlight: i == 4,
            );
          });
        } else {
          final baseAmounts = [450.0, 1200.0, 750.0, 1600.0, 950.0, 450.0];
          final baseJobs = [1, 2, 1, 2, 1, 1];
          final times = ['9 AM', '11 AM', '1 PM', '3 PM', '5 PM', '7 PM'];
          final fullTimes = [
            '09:00 AM - 11:00 AM',
            '11:00 AM - 01:00 PM',
            '01:00 PM - 03:00 PM',
            '03:00 PM - 05:00 PM',
            '05:00 PM - 07:00 PM',
            '07:00 PM - 09:00 PM',
          ];
          points = List.generate(times.length, (i) {
            final mult = (1.0 + (offset % 5) * 0.08);
            final amt = (baseAmounts[i] * mult).roundToDouble();
            final vol = baseJobs[i];
            periodTotal += amt;
            return ChartDataPoint(
              label: times[i],
              fullLabel: fullTimes[i],
              amount: amt,
              volume: vol,
              isHighlight: i == 3,
            );
          });
        }
        break;

      case EarningsPeriod.weekly:
        final startDay = 11 + (offset * 7);
        final endDay = 17 + (offset * 7);
        dateRange = '$startDay May - $endDay May 2026';

        final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
        final dayNames = [
          'Monday, $startDay May',
          'Tuesday, ${startDay + 1} May',
          'Wednesday, ${startDay + 2} May',
          'Thursday, ${startDay + 3} May',
          'Friday, ${startDay + 4} May',
          'Saturday, ${startDay + 5} May',
          'Sunday, $endDay May',
        ];

        if (isDriver) {
          final baseAmounts = [1450.0, 1850.0, 1200.0, 2450.0, 1950.0, 2800.0, 980.0];
          final baseTrips = [5, 6, 4, 8, 7, 9, 3];
          points = List.generate(7, (i) {
            final mult = (1.0 + (offset % 3) * 0.05);
            final amt = (baseAmounts[i] * mult).roundToDouble();
            final vol = baseTrips[i];
            periodTotal += amt;
            return ChartDataPoint(
              label: days[i],
              fullLabel: dayNames[i],
              amount: amt,
              volume: vol,
              isHighlight: i == 3,
            );
          });
        } else {
          final baseAmounts = [2200.0, 3100.0, 1850.0, 3600.0, 2900.0, 4200.0, 1400.0];
          final baseJobs = [3, 4, 2, 5, 4, 6, 2];
          points = List.generate(7, (i) {
            final mult = (1.0 + (offset % 3) * 0.06);
            final amt = (baseAmounts[i] * mult).roundToDouble();
            final vol = baseJobs[i];
            periodTotal += amt;
            return ChartDataPoint(
              label: days[i],
              fullLabel: dayNames[i],
              amount: amt,
              volume: vol,
              isHighlight: i == 3,
            );
          });
        }
        break;

      case EarningsPeriod.monthly:
        final monthIdx = 5 + offset;
        final monthYear = DateTime(2026, monthIdx);
        final mName = _getMonthName(monthYear.month);
        dateRange = '$mName ${monthYear.year}';

        final weeks = ['W1', 'W2', 'W3', 'W4'];
        final weekNames = [
          'Week 1 (1 - 7 $mName)',
          'Week 2 (8 - 14 $mName)',
          'Week 3 (15 - 21 $mName)',
          'Week 4 (22 - 28 $mName)',
        ];

        if (isDriver) {
          final baseAmounts = [9800.0, 12680.0, 11400.0, 10200.0];
          final baseTrips = [32, 41, 37, 33];
          points = List.generate(4, (i) {
            final amt = baseAmounts[i];
            final vol = baseTrips[i];
            periodTotal += amt;
            return ChartDataPoint(
              label: weeks[i],
              fullLabel: weekNames[i],
              amount: amt,
              volume: vol,
              isHighlight: i == 1,
            );
          });
        } else {
          final baseAmounts = [14500.0, 18900.0, 16800.0, 15200.0];
          final baseJobs = [22, 29, 26, 24];
          points = List.generate(4, (i) {
            final amt = baseAmounts[i];
            final vol = baseJobs[i];
            periodTotal += amt;
            return ChartDataPoint(
              label: weeks[i],
              fullLabel: weekNames[i],
              amount: amt,
              volume: vol,
              isHighlight: i == 1,
            );
          });
        }
        break;

      case EarningsPeriod.yearly:
        final year = 2026 + offset;
        dateRange = '$year';

        final months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
        ];
        if (isDriver) {
          final baseAmounts = [
            38000.0, 42500.0, 46000.0, 49200.0, 52400.0, 48000.0,
            44000.0, 47500.0, 51000.0, 54200.0, 58000.0, 62500.0,
          ];
          final baseTrips = [120, 135, 148, 156, 168, 152, 140, 150, 162, 172, 185, 198];
          points = List.generate(12, (i) {
            final amt = baseAmounts[i];
            final vol = baseTrips[i];
            periodTotal += amt;
            return ChartDataPoint(
              label: months[i],
              fullLabel: '${months[i]} $year',
              amount: amt,
              volume: vol,
              isHighlight: i == 4,
            );
          });
        } else {
          final baseAmounts = [
            54000.0, 58000.0, 62000.0, 65500.0, 71000.0, 66000.0,
            63000.0, 68500.0, 74000.0, 78000.0, 82000.0, 89500.0,
          ];
          final baseJobs = [85, 92, 98, 104, 112, 105, 99, 108, 116, 122, 128, 140];
          points = List.generate(12, (i) {
            final amt = baseAmounts[i];
            final vol = baseJobs[i];
            periodTotal += amt;
            return ChartDataPoint(
              label: months[i],
              fullLabel: '${months[i]} $year',
              amount: amt,
              volume: vol,
              isHighlight: i == 4,
            );
          });
        }
        break;
    }

    final double estimated = (periodTotal * 0.45).roundToDouble();
    final double weekAmt = isDriver ? 12680.0 : 19250.0;
    final double totalAmt = isDriver ? 54850.0 : 86400.0;

    return EarningsData(
      partnerId: partnerId,
      estimatedFare: estimated > 0 ? estimated : 1250.0,
      totalEarnings: totalAmt,
      thisWeekEarnings: weekAmt,
      selectedPeriod: period,
      selectedDateRange: dateRange,
      chartPoints: points,
      transactions: isDriver ? _driverTransactions : _mechanicTransactions,
    );
  }

  static String _getDayName(int weekday) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[(weekday - 1) % 7];
  }

  static String _getMonthName(int month) {
    const names = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return names[(month - 1) % 12];
  }

  @override
  Future<EarningsData> getEarnings({
    required String partnerId,
    EarningsPeriod period = EarningsPeriod.weekly,
    int offset = 0,
    PartnerType partnerType = PartnerType.driver,
  }) async {
    await Future.delayed(const Duration(milliseconds: 50));
    final data = _generateData(
      partnerId: partnerId,
      period: period,
      offset: offset,
      partnerType: partnerType,
    );
    _currentData = data;
    return data;
  }

  @override
  Stream<EarningsData> watchEarnings({
    required String partnerId,
  }) async* {
    yield _currentData ??
        _generateData(
          partnerId: partnerId,
          period: EarningsPeriod.weekly,
          offset: 0,
          partnerType: PartnerType.driver,
        );
    yield* _streamController.stream;
  }

  @override
  Future<bool> requestBankWithdrawal({
    required String partnerId,
    required double amount,
  }) async {
    await Future.delayed(const Duration(milliseconds: 150));
    final current = _currentData ??
        _generateData(
          partnerId: partnerId,
          period: EarningsPeriod.weekly,
          offset: 0,
          partnerType: PartnerType.driver,
        );
    final newTx = EarningsTransaction(
      id: 'TXN-${DateTime.now().millisecondsSinceEpoch % 10000}',
      title: 'Withdrawal to Bank',
      timestamp: 'Today, Just now',
      amount: amount,
      type: TransactionType.debit,
      status: 'Debit',
    );

    final updated = current.copyWith(
      estimatedFare: (current.estimatedFare - amount).clamp(0.0, double.infinity),
      transactions: [newTx, ...current.transactions],
    );
    _currentData = updated;
    _streamController.add(updated);
    return true;
  }

  @override
  Future<EarningsData> refreshEarnings({
    required String partnerId,
    EarningsPeriod period = EarningsPeriod.weekly,
    int offset = 0,
    PartnerType partnerType = PartnerType.driver,
  }) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final current = _generateData(
      partnerId: partnerId,
      period: period,
      offset: offset,
      partnerType: partnerType,
    );
    _currentData = current;
    _streamController.add(current);
    return current;
  }

  void dispose() {
    _streamController.close();
  }
}

