import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../domain/entities/earnings_models.dart';
import '../../domain/entities/partner_type.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/earnings_repository.dart';
import 'http_auth_repository.dart';

/// Real HTTP implementation of EarningsRepository.
/// Integrates:
///  - GET /crew/wallet (balance, lifetime earnings, pending payout)
///  - GET /crew/wallet/history (booking-wise net earnings and platform fee)
class HttpEarningsRepository implements EarningsRepository {
  final http.Client _client;
  final AuthRepository _authRepository;
  final String _baseUrl;

  EarningsData? _latestData;
  final StreamController<EarningsData> _streamController =
      StreamController<EarningsData>.broadcast();

  List<WalletEarningItem>? _cachedHistory;
  WalletData? _cachedWallet;
  DateTime? _lastFetchTime;

  DateTime? get lastFetchTime => _lastFetchTime;

  /// Clears in-memory earnings/wallet cache (e.g. when switching accounts).
  void clearCache() {
    _latestData = null;
    _cachedHistory = null;
    _cachedWallet = null;
    _lastFetchTime = null;
  }

  HttpEarningsRepository({
    http.Client? client,
    AuthRepository? authRepository,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _authRepository = authRepository ?? HttpAuthRepository(),
        _baseUrl = baseUrl ?? 'https://api.obpark.in';

  /// Returns authorization headers, refreshing token if needed.
  Future<Map<String, String>> _getHeaders({bool withJson = true}) async {
    final token = await _authRepository.getSavedAccessToken();
    return {
      if (withJson) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /// Performs a 401-retry GET request.
  Future<http.Response> _get(Uri uri) async {
    var headers = await _getHeaders(withJson: false);
    var response = await _client
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 401) {
      final newTokens = await _authRepository.refreshToken();
      if (newTokens != null) {
        headers['Authorization'] = 'Bearer ${newTokens.accessToken}';
        response = await _client
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 15));
      }
    }
    return response;
  }

  @override
  Future<EarningsData> getEarnings({
    required String partnerId,
    EarningsPeriod period = EarningsPeriod.weekly,
    int offset = 0,
    PartnerType partnerType = PartnerType.driver,
  }) async {
    return await _fetchFromBackend(
      partnerId: partnerId,
      period: period,
      offset: offset,
      partnerType: partnerType,
    );
  }

  @override
  Future<EarningsData> refreshEarnings({
    required String partnerId,
    EarningsPeriod period = EarningsPeriod.weekly,
    int offset = 0,
    PartnerType partnerType = PartnerType.driver,
  }) async {
    final data = await _fetchFromBackend(
      partnerId: partnerId,
      period: period,
      offset: offset,
      partnerType: partnerType,
    );
    _streamController.add(data);
    return data;
  }

  @override
  Stream<EarningsData> watchEarnings({
    required String partnerId,
  }) {
    if (_latestData != null) {
      scheduleMicrotask(() {
        if (!_streamController.isClosed && _latestData != null) {
          _streamController.add(_latestData!);
        }
      });
    } else {
      // Trigger initial load asynchronously
      scheduleMicrotask(() => getEarnings(partnerId: partnerId));
    }
    return _streamController.stream;
  }

  @override
  Future<bool> requestBankWithdrawal({
    required String partnerId,
    required double amount,
  }) async {
    if (_latestData == null) return false;
    final currentPending = _latestData!.wallet?.pendingBalance ?? _latestData!.estimatedFare;
    if (amount <= 0 || amount > currentPending) {
      return false;
    }

    // Simulate debit on local state until backend withdrawal endpoint is deployed
    final updatedWallet = _latestData!.wallet != null
        ? WalletData(
            pendingBalance: (currentPending - amount).clamp(0.0, double.infinity),
            pendingJobCount: _latestData!.wallet!.pendingJobCount,
            totalPaidOut: _latestData!.wallet!.totalPaidOut + amount,
            lifetimeEarnings: _latestData!.wallet!.lifetimeEarnings,
            bankAccountMasked: _latestData!.wallet!.bankAccountMasked,
            serviceType: _latestData!.wallet!.serviceType,
            crewProfileId: _latestData!.wallet!.crewProfileId,
            fullName: _latestData!.wallet!.fullName,
          )
        : null;

    final withdrawalTxn = EarningsTransaction(
      id: 'TXN-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      title: 'Withdrawal to Bank',
      timestamp: 'Just now',
      amount: amount,
      type: TransactionType.debit,
      status: 'Debit',
    );

    _latestData = _latestData!.copyWith(
      estimatedFare: (currentPending - amount).clamp(0.0, double.infinity),
      wallet: updatedWallet,
      transactions: [withdrawalTxn, ..._latestData!.transactions],
    );

    _streamController.add(_latestData!);
    return true;
  }

  void dispose() {
    _streamController.close();
  }

  Future<EarningsData> _fetchFromBackend({
    required String partnerId,
    required EarningsPeriod period,
    required int offset,
    required PartnerType partnerType,
  }) async {
    try {
      final walletUri = Uri.parse('$_baseUrl/crew/wallet');
      final historyUri = Uri.parse('$_baseUrl/crew/wallet/history');

      final responses = await Future.wait([
        _get(walletUri),
        _get(historyUri),
      ]);

      final walletRes = responses[0];
      final historyRes = responses[1];

      WalletData? walletData;
      if (walletRes.statusCode == 200) {
        final decoded = jsonDecode(walletRes.body) as Map<String, dynamic>;
        walletData = WalletData.fromJson(decoded);
      }

      List<WalletEarningItem> historyItems = [];
      if (historyRes.statusCode == 200) {
        final decoded = jsonDecode(historyRes.body);
        final List<dynamic> list = decoded is List
            ? decoded
            : (decoded is Map<String, dynamic>
                ? (decoded['earnings'] as List<dynamic>? ??
                    decoded['items'] as List<dynamic>? ??
                    decoded['history'] as List<dynamic>? ??
                    decoded['data'] as List<dynamic>? ??
                    [])
                : []);
        historyItems = list
            .whereType<Map<String, dynamic>>()
            .map(WalletEarningItem.fromJson)
            .toList();
      }

      // Convert history to UI transactions
      final transactions = historyItems.map((h) => h.toEarningsTransaction()).toList();

      // Calculate this week's earnings
      final now = DateTime.now();
      final monday = now.subtract(Duration(days: now.weekday - 1));
      final startOfWeek = DateTime(monday.year, monday.month, monday.day);
      final endOfWeek = startOfWeek.add(const Duration(days: 7));

      double thisWeekSum = 0.0;
      for (final item in historyItems) {
        if (item.completedAt != null &&
            item.completedAt!.isAfter(startOfWeek) &&
            item.completedAt!.isBefore(endOfWeek)) {
          thisWeekSum += item.netEarnings;
        }
      }

      // Build period-based chart points from history
      final chartPoints = _buildChartPoints(
        period: period,
        offset: offset,
        history: historyItems,
        now: now,
      );

      final dateRange = _calculateDateRange(period, offset, now);

      final double pendingBalance = walletData?.pendingBalance ??
          (historyItems.isNotEmpty
              ? historyItems.fold<double>(0.0, (double sum, i) => sum + i.netEarnings)
              : 0.0);

      final double lifetimeEarnings = walletData?.lifetimeEarnings ??
          (historyItems.isNotEmpty
              ? historyItems.fold<double>(0.0, (double sum, i) => sum + i.netEarnings)
              : 0.0);

      _cachedHistory = historyItems;
      _cachedWallet = walletData;
      _lastFetchTime = DateTime.now();

      final data = EarningsData(
        partnerId: partnerId,
        estimatedFare: pendingBalance,
        totalEarnings: lifetimeEarnings,
        thisWeekEarnings: thisWeekSum > 0 ? thisWeekSum : pendingBalance,
        selectedPeriod: period,
        selectedDateRange: dateRange,
        chartPoints: chartPoints,
        transactions: transactions,
        wallet: walletData,
        walletHistory: historyItems,
      );

      _latestData = data;
      return data;
    } catch (_) {
      if (_latestData != null) return _latestData!;
      return EarningsData.initial();
    }
  }

  /// Calculates an instant 0ms [EarningsData] snapshot using locally cached history.
  EarningsData? getCachedEarnings({
    required String partnerId,
    required EarningsPeriod period,
    required int offset,
    required PartnerType partnerType,
  }) {
    if (_cachedHistory == null && _latestData?.walletHistory != null) {
      _cachedHistory = _latestData!.walletHistory;
    }
    if (_cachedWallet == null && _latestData?.wallet != null) {
      _cachedWallet = _latestData!.wallet;
    }
    if (_cachedHistory == null) return null;

    final now = DateTime.now();
    final historyItems = _cachedHistory!;
    final transactions = historyItems.map((h) => h.toEarningsTransaction()).toList();

    final monday = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeek = DateTime(monday.year, monday.month, monday.day);
    final endOfWeek = startOfWeek.add(const Duration(days: 7));

    double thisWeekSum = 0.0;
    for (final item in historyItems) {
      if (item.completedAt != null &&
          item.completedAt!.isAfter(startOfWeek) &&
          item.completedAt!.isBefore(endOfWeek)) {
        thisWeekSum += item.netEarnings;
      }
    }

    final chartPoints = _buildChartPoints(
      period: period,
      offset: offset,
      history: historyItems,
      now: now,
    );
    final dateRange = _calculateDateRange(period, offset, now);

    final double pendingBalance = _cachedWallet?.pendingBalance ??
        (historyItems.isNotEmpty
            ? historyItems.fold<double>(0.0, (double sum, i) => sum + i.netEarnings)
            : 0.0);

    final double lifetimeEarnings = _cachedWallet?.lifetimeEarnings ??
        (historyItems.isNotEmpty
            ? historyItems.fold<double>(0.0, (double sum, i) => sum + i.netEarnings)
            : 0.0);

    final instantData = EarningsData(
      partnerId: partnerId,
      estimatedFare: pendingBalance,
      totalEarnings: lifetimeEarnings,
      thisWeekEarnings: thisWeekSum > 0 ? thisWeekSum : pendingBalance,
      selectedPeriod: period,
      selectedDateRange: dateRange,
      chartPoints: chartPoints,
      transactions: transactions,
      wallet: _cachedWallet,
      walletHistory: historyItems,
    );

    _latestData = instantData;
    return instantData;
  }

  String _calculateDateRange(EarningsPeriod period, int offset, DateTime now) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    switch (period) {
      case EarningsPeriod.daily:
        final target = now.add(Duration(days: offset));
        final dayName = _getDayName(target.weekday);
        final monthName = months[target.month - 1];
        if (offset == 0) return 'Today, ${target.day} $monthName ${target.year}';
        if (offset == -1) return 'Yesterday, ${target.day} $monthName ${target.year}';
        return '$dayName, ${target.day} $monthName ${target.year}';

      case EarningsPeriod.weekly:
        final currentMonday = now.subtract(Duration(days: now.weekday - 1));
        final targetMonday = currentMonday.add(Duration(days: offset * 7));
        final targetSunday = targetMonday.add(const Duration(days: 6));
        final m1 = months[targetMonday.month - 1];
        final m2 = months[targetSunday.month - 1];
        return m1 == m2
            ? '${targetMonday.day} - ${targetSunday.day} $m1 ${targetMonday.year}'
            : '${targetMonday.day} $m1 - ${targetSunday.day} $m2 ${targetSunday.year}';

      case EarningsPeriod.monthly:
        final targetMonth = DateTime(now.year, now.month + offset, 1);
        return '${months[targetMonth.month - 1]} ${targetMonth.year}';

      case EarningsPeriod.yearly:
        return '${now.year + offset}';
    }
  }

  List<ChartDataPoint> _buildChartPoints({
    required EarningsPeriod period,
    required int offset,
    required List<WalletEarningItem> history,
    required DateTime now,
  }) {
    switch (period) {
      case EarningsPeriod.weekly:
        final currentMonday = now.subtract(Duration(days: now.weekday - 1));
        final targetMonday = currentMonday.add(Duration(days: offset * 7));
        final labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
        const fullDayNames = [
          'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
        ];

        return List.generate(7, (i) {
          final dayDate = targetMonday.add(Duration(days: i));
          double dayEarnings = 0.0;
          int count = 0;

          for (final h in history) {
            if (h.completedAt != null) {
              final local = h.completedAt!.toLocal();
              if (local.year == dayDate.year &&
                  local.month == dayDate.month &&
                  local.day == dayDate.day) {
                dayEarnings += h.netEarnings;
                count++;
              }
            }
          }

          final isToday = now.year == dayDate.year &&
              now.month == dayDate.month &&
              now.day == dayDate.day;

          return ChartDataPoint(
            label: labels[i],
            fullLabel: '${fullDayNames[i]}, ${dayDate.day}',
            amount: dayEarnings,
            volume: count,
            isHighlight: isToday,
          );
        });

      case EarningsPeriod.daily:
        final targetDate = now.add(Duration(days: offset));
        final times = ['6 AM', '9 AM', '12 PM', '3 PM', '6 PM', '9 PM'];
        final fullTimes = [
          '06:00 AM - 09:00 AM',
          '09:00 AM - 12:00 PM',
          '12:00 PM - 03:00 PM',
          '03:00 PM - 06:00 PM',
          '06:00 PM - 09:00 PM',
          '09:00 PM - 12:00 AM',
        ];

        return List.generate(times.length, (i) {
          final startHour = 6 + (i * 3);
          final endHour = startHour + 3;
          double slotEarnings = 0.0;
          int slotCount = 0;

          for (final h in history) {
            if (h.completedAt != null) {
              final local = h.completedAt!.toLocal();
              if (local.year == targetDate.year &&
                  local.month == targetDate.month &&
                  local.day == targetDate.day) {
                if (local.hour >= startHour && local.hour < endHour) {
                  slotEarnings += h.netEarnings;
                  slotCount++;
                }
              }
            }
          }

          return ChartDataPoint(
            label: times[i],
            fullLabel: fullTimes[i],
            amount: slotEarnings,
            volume: slotCount,
            isHighlight: now.hour >= startHour && now.hour < endHour && offset == 0,
          );
        });

      case EarningsPeriod.monthly:
        final targetMonth = DateTime(now.year, now.month + offset, 1);
        final weeks = ['W1', 'W2', 'W3', 'W4'];
        return List.generate(4, (i) {
          final startDay = 1 + (i * 7);
          final endDay = (startDay + 6).clamp(1, 31);
          double weekEarnings = 0.0;
          int count = 0;

          for (final h in history) {
            if (h.completedAt != null) {
              final local = h.completedAt!.toLocal();
              if (local.year == targetMonth.year &&
                  local.month == targetMonth.month &&
                  local.day >= startDay &&
                  local.day <= endDay) {
                weekEarnings += h.netEarnings;
                count++;
              }
            }
          }

          return ChartDataPoint(
            label: weeks[i],
            fullLabel: 'Days $startDay-$endDay',
            amount: weekEarnings,
            volume: count,
            isHighlight: now.year == targetMonth.year &&
                now.month == targetMonth.month &&
                now.day >= startDay &&
                now.day <= endDay,
          );
        });

      case EarningsPeriod.yearly:
        final targetYear = now.year + offset;
        final monthLabels = [
          'J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'
        ];
        const monthNames = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
        ];

        return List.generate(12, (i) {
          final monthIndex = i + 1;
          double monthEarnings = 0.0;
          int count = 0;

          for (final h in history) {
            if (h.completedAt != null) {
              final local = h.completedAt!.toLocal();
              if (local.year == targetYear && local.month == monthIndex) {
                monthEarnings += h.netEarnings;
                count++;
              }
            }
          }

          return ChartDataPoint(
            label: monthLabels[i],
            fullLabel: monthNames[i],
            amount: monthEarnings,
            volume: count,
            isHighlight: now.year == targetYear && now.month == monthIndex,
          );
        });
    }
  }

  String _getDayName(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Monday';
      case DateTime.tuesday:
        return 'Tuesday';
      case DateTime.wednesday:
        return 'Wednesday';
      case DateTime.thursday:
        return 'Thursday';
      case DateTime.friday:
        return 'Friday';
      case DateTime.saturday:
        return 'Saturday';
      case DateTime.sunday:
        return 'Sunday';
      default:
        return '';
    }
  }
}
