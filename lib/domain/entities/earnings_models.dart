enum TransactionType {
  credit,
  debit;

  String get displayName => this == TransactionType.credit ? 'Credit' : 'Debit';
}

enum EarningsPeriod {
  daily,
  weekly,
  monthly,
  yearly;

  String get displayName {
    switch (this) {
      case EarningsPeriod.daily:
        return 'Daily';
      case EarningsPeriod.weekly:
        return 'Weekly';
      case EarningsPeriod.monthly:
        return 'Monthly';
      case EarningsPeriod.yearly:
        return 'Yearly';
    }
  }
}

/// Single transaction entry (Trip Earning or Bank Withdrawal)
class EarningsTransaction {
  final String id;
  final String title;
  final String timestamp;
  final double amount;
  final TransactionType type;
  final String status;

  const EarningsTransaction({
    required this.id,
    required this.title,
    required this.timestamp,
    required this.amount,
    required this.type,
    required this.status,
  });

  bool get isDebit => type == TransactionType.debit;

  String get formattedAmount {
    final fixed = amount.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+(\d)(?!\d))(\.\d+)?'),
      (Match m) => '${m[1]},',
    );
    final sign = isDebit ? '-₹ ' : '₹ ';
    return '$sign$whole.${parts[1]}';
  }

  EarningsTransaction copyWith({
    String? id,
    String? title,
    String? timestamp,
    double? amount,
    TransactionType? type,
    String? status,
  }) {
    return EarningsTransaction(
      id: id ?? this.id,
      title: title ?? this.title,
      timestamp: timestamp ?? this.timestamp,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'timestamp': timestamp,
        'amount': amount,
        'type': type.name,
        'status': status,
      };

  factory EarningsTransaction.fromJson(Map<String, dynamic> json) {
    return EarningsTransaction(
      id: json['id'] as String? ?? 'TXN-0000',
      title: json['title'] as String? ?? 'Trip Earnings',
      timestamp: json['timestamp'] as String? ?? '16 May 2026, 10:30 AM',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      type: json['type'] == 'debit' ? TransactionType.debit : TransactionType.credit,
      status: json['status'] as String? ?? 'Credit',
    );
  }
}

/// Data point for interactive earnings chart
class ChartDataPoint {
  final String label;
  final String fullLabel;
  final double amount;
  final int volume;
  final bool isHighlight;

  const ChartDataPoint({
    required this.label,
    required this.fullLabel,
    required this.amount,
    required this.volume,
    this.isHighlight = false,
  });

  String get formattedAmount {
    final fixed = amount.toStringAsFixed(amount.truncateToDouble() == amount ? 0 : 2);
    final parts = fixed.split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+(\d)(?!\d))(\.\d+)?'),
      (Match m) => '${m[1]},',
    );
    return parts.length > 1 ? '₹ $whole.${parts[1]}' : '₹ $whole';
  }

  ChartDataPoint copyWith({
    String? label,
    String? fullLabel,
    double? amount,
    int? volume,
    bool? isHighlight,
  }) {
    return ChartDataPoint(
      label: label ?? this.label,
      fullLabel: fullLabel ?? this.fullLabel,
      amount: amount ?? this.amount,
      volume: volume ?? this.volume,
      isHighlight: isHighlight ?? this.isHighlight,
    );
  }

  Map<String, dynamic> toJson() => {
        'label': label,
        'fullLabel': fullLabel,
        'amount': amount,
        'volume': volume,
        'isHighlight': isHighlight,
      };

  factory ChartDataPoint.fromJson(Map<String, dynamic> json) {
    return ChartDataPoint(
      label: json['label'] as String? ?? '',
      fullLabel: json['fullLabel'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      volume: (json['volume'] as num?)?.toInt() ?? 0,
      isHighlight: json['isHighlight'] as bool? ?? false,
    );
  }
}

/// Aggregate Earnings Telemetry Model
class EarningsData {
  final String partnerId;
  final double estimatedFare;
  final double totalEarnings;
  final double thisWeekEarnings;
  final EarningsPeriod selectedPeriod;
  final String selectedDateRange;
  final List<ChartDataPoint> chartPoints;
  final List<EarningsTransaction> transactions;
  final WalletData? wallet;
  final List<WalletEarningItem>? walletHistory;

  const EarningsData({
    required this.partnerId,
    required this.estimatedFare,
    required this.totalEarnings,
    required this.thisWeekEarnings,
    this.selectedPeriod = EarningsPeriod.weekly,
    this.selectedDateRange = '11 May - 17 May 2026',
    this.chartPoints = const [],
    required this.transactions,
    this.wallet,
    this.walletHistory,
  });

  String get formattedEstimatedFare => _formatRupee(estimatedFare);
  String get formattedTotalEarnings => _formatRupee(totalEarnings);
  String get formattedThisWeekEarnings => '₹ ${thisWeekEarnings.toInt()}';
  String get formattedPendingBalance => _formatRupee(wallet?.pendingBalance ?? estimatedFare);
  String get formattedLifetimeEarnings => _formatRupee(wallet?.lifetimeEarnings ?? totalEarnings);

  double get maxChartAmount {
    if (chartPoints.isEmpty) return 1.0;
    final max = chartPoints.map((p) => p.amount).reduce((a, b) => a > b ? a : b);
    return max > 0 ? max : 1.0;
  }

  double get totalPeriodAmount {
    if (chartPoints.isEmpty) return 0.0;
    return chartPoints.fold(0.0, (sum, p) => sum + p.amount);
  }

  int get totalPeriodVolume {
    if (chartPoints.isEmpty) return 0;
    return chartPoints.fold(0, (sum, p) => sum + p.volume);
  }

  static String _formatRupee(double amount) {
    final fixed = amount.toStringAsFixed(2);
    final parts = fixed.split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+(\d)(?!\d))(\.\d+)?'),
      (Match m) => '${m[1]},',
    );
    return '₹ $whole.${parts[1]}';
  }

  EarningsData copyWith({
    String? partnerId,
    double? estimatedFare,
    double? totalEarnings,
    double? thisWeekEarnings,
    EarningsPeriod? selectedPeriod,
    String? selectedDateRange,
    List<ChartDataPoint>? chartPoints,
    List<EarningsTransaction>? transactions,
    WalletData? wallet,
    List<WalletEarningItem>? walletHistory,
  }) {
    return EarningsData(
      partnerId: partnerId ?? this.partnerId,
      estimatedFare: estimatedFare ?? this.estimatedFare,
      totalEarnings: totalEarnings ?? this.totalEarnings,
      thisWeekEarnings: thisWeekEarnings ?? this.thisWeekEarnings,
      selectedPeriod: selectedPeriod ?? this.selectedPeriod,
      selectedDateRange: selectedDateRange ?? this.selectedDateRange,
      chartPoints: chartPoints ?? this.chartPoints,
      transactions: transactions ?? this.transactions,
      wallet: wallet ?? this.wallet,
      walletHistory: walletHistory ?? this.walletHistory,
    );
  }

  Map<String, dynamic> toJson() => {
        'partnerId': partnerId,
        'estimatedFare': estimatedFare,
        'totalEarnings': totalEarnings,
        'thisWeekEarnings': thisWeekEarnings,
        'selectedPeriod': selectedPeriod.name,
        'selectedDateRange': selectedDateRange,
        'chartPoints': chartPoints.map((p) => p.toJson()).toList(),
        'transactions': transactions.map((t) => t.toJson()).toList(),
        if (wallet != null) 'wallet': wallet!.toJson(),
        if (walletHistory != null)
          'walletHistory': walletHistory!.map((h) => h.toJson()).toList(),
      };

  factory EarningsData.fromJson(Map<String, dynamic> json) {
    return EarningsData(
      partnerId: json['partnerId'] as String? ?? 'OBP-CREW',
      estimatedFare: (json['estimatedFare'] as num?)?.toDouble() ?? 0.0,
      totalEarnings: (json['totalEarnings'] as num?)?.toDouble() ?? 0.0,
      thisWeekEarnings: (json['thisWeekEarnings'] as num?)?.toDouble() ?? 0.0,
      selectedPeriod: EarningsPeriod.values.firstWhere(
        (p) => p.name == json['selectedPeriod'],
        orElse: () => EarningsPeriod.weekly,
      ),
      selectedDateRange: json['selectedDateRange'] as String? ?? '11 May - 17 May 2026',
      chartPoints: (json['chartPoints'] as List<dynamic>?)
              ?.map((item) => ChartDataPoint.fromJson(item as Map<String, dynamic>))
              .toList() ??
          const [],
      transactions: (json['transactions'] as List<dynamic>?)
              ?.map((item) => EarningsTransaction.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
      wallet: json['wallet'] != null
          ? WalletData.fromJson(json['wallet'] as Map<String, dynamic>)
          : null,
      walletHistory: (json['walletHistory'] as List<dynamic>?)
          ?.map((h) => WalletEarningItem.fromJson(h as Map<String, dynamic>))
          .toList(),
    );
  }

  factory EarningsData.initial() {
    return const EarningsData(
      partnerId: 'OBP-CREW',
      estimatedFare: 0.00,
      totalEarnings: 0.00,
      thisWeekEarnings: 0.00,
      selectedPeriod: EarningsPeriod.weekly,
      selectedDateRange: 'This Week',
      chartPoints: [
        ChartDataPoint(label: 'M', fullLabel: 'Monday', amount: 0.0, volume: 0),
        ChartDataPoint(label: 'T', fullLabel: 'Tuesday', amount: 0.0, volume: 0),
        ChartDataPoint(label: 'W', fullLabel: 'Wednesday', amount: 0.0, volume: 0),
        ChartDataPoint(label: 'T', fullLabel: 'Thursday', amount: 0.0, volume: 0),
        ChartDataPoint(label: 'F', fullLabel: 'Friday', amount: 0.0, volume: 0),
        ChartDataPoint(label: 'S', fullLabel: 'Saturday', amount: 0.0, volume: 0),
        ChartDataPoint(label: 'S', fullLabel: 'Sunday', amount: 0.0, volume: 0),
      ],
      transactions: [],
    );
  }
}

/// Represents live wallet telemetry returned by GET /crew/wallet
class WalletData {
  final double pendingBalance;
  final double processingBalance;
  final int pendingJobCount;
  final double totalPaidOut;
  final double lifetimeEarnings;
  final String? bankAccountMasked;
  final String? serviceType;
  final String? crewProfileId;
  final String? fullName;

  const WalletData({
    required this.pendingBalance,
    this.processingBalance = 0.0,
    required this.pendingJobCount,
    required this.totalPaidOut,
    required this.lifetimeEarnings,
    this.bankAccountMasked,
    this.serviceType,
    this.crewProfileId,
    this.fullName,
  });

  String get formattedPendingBalance => _formatRupee(pendingBalance);
  String get formattedProcessingBalance => _formatRupee(processingBalance);
  String get formattedLifetimeEarnings => _formatRupee(lifetimeEarnings);
  String get formattedTotalPaidOut => _formatRupee(totalPaidOut);

  static String _formatRupee(double amount) {
    final fixed = amount.toStringAsFixed(2);
    final parts = fixed.split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+(\d)(?!\d))(\.\d+)?'),
      (Match m) => '${m[1]},',
    );
    return '₹ $whole.${parts[1]}';
  }

  factory WalletData.fromJson(Map<String, dynamic> json) {
    final wallet = json['wallet'] as Map<String, dynamic>? ?? json;
    final crewProfile = json['crewProfile'] as Map<String, dynamic>?;

    return WalletData(
      pendingBalance: ((wallet['pendingBalance'] ?? wallet['pendingPayout'] ?? wallet['currentBalance']) as num?)?.toDouble() ?? 0.0,
      processingBalance: (wallet['processingBalance'] as num?)?.toDouble() ?? 0.0,
      pendingJobCount: (wallet['pendingJobCount'] as num?)?.toInt() ?? 0,
      totalPaidOut: ((wallet['totalPaidOut'] ?? wallet['totalPaid']) as num?)?.toDouble() ?? 0.0,
      lifetimeEarnings: ((wallet['lifetimeEarnings'] ?? wallet['totalEarned']) as num?)?.toDouble() ?? 0.0,
      bankAccountMasked: crewProfile?['bankAccountMasked'] as String? ??
          wallet['bankAccountMasked'] as String?,
      serviceType: crewProfile?['serviceType'] as String? ??
          wallet['serviceType'] as String?,
      crewProfileId: crewProfile?['id'] as String? ??
          wallet['crewProfileId'] as String?,
      fullName: crewProfile?['fullName'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'pendingBalance': pendingBalance,
        'processingBalance': processingBalance,
        'pendingJobCount': pendingJobCount,
        'totalPaidOut': totalPaidOut,
        'lifetimeEarnings': lifetimeEarnings,
        if (bankAccountMasked != null) 'bankAccountMasked': bankAccountMasked,
        if (serviceType != null) 'serviceType': serviceType,
        if (crewProfileId != null) 'crewProfileId': crewProfileId,
        if (fullName != null) 'fullName': fullName,
      };
}

/// Single booking earnings item returned by GET /crew/wallet/history
class WalletEarningItem {
  final String earningId;
  final String? bookingId;
  final String bookingCode;
  final String serviceType;
  final String? pickupAddress;
  final DateTime? completedAt;
  final double totalFare;
  final double platformFee;
  final double netEarnings;
  final bool isPaidOut;
  final DateTime? paidOutAt;
  final String? payoutReference;

  const WalletEarningItem({
    required this.earningId,
    this.bookingId,
    required this.bookingCode,
    required this.serviceType,
    this.pickupAddress,
    this.completedAt,
    required this.totalFare,
    required this.platformFee,
    required this.netEarnings,
    required this.isPaidOut,
    this.paidOutAt,
    this.payoutReference,
  });

  static double _parseAmount(dynamic val) {
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val.trim()) ?? 0.0;
    return 0.0;
  }

  /// True when this ledger entry corresponds to the given booking ID or code.
  bool matchesBooking({
    required String id,
    String? code,
    String? shortId,
  }) {
    final candidates = {
      if (bookingId != null && bookingId!.trim().isNotEmpty)
        bookingId!.trim(),
      if (bookingCode.trim().isNotEmpty && bookingCode != 'OB-0000')
        bookingCode.trim(),
    };
    if (candidates.contains(id)) return true;
    if (code != null && code.trim().isNotEmpty && candidates.contains(code.trim())) {
      return true;
    }
    if (shortId != null &&
        shortId.trim().isNotEmpty &&
        candidates.contains(shortId.trim())) {
      return true;
    }
    return false;
  }

  String get formattedNetEarnings => '₹ ${netEarnings.toStringAsFixed(2)}';
  String get formattedTotalFare => '₹ ${totalFare.toStringAsFixed(2)}';
  String get formattedPlatformFee => '₹ ${platformFee.toStringAsFixed(2)}';

  EarningsTransaction toEarningsTransaction() {
    String formattedTime = 'Just now';
    if (completedAt != null) {
      final dt = completedAt!.toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      final min = dt.minute.toString().padLeft(2, '0');
      formattedTime = '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hour:$min $ampm';
    }

    final displayTitle = serviceType.isNotEmpty
        ? '${serviceType[0]}${serviceType.substring(1).toLowerCase()} Service ($bookingCode)'
        : 'Trip Earning ($bookingCode)';

    return EarningsTransaction(
      id: bookingCode,
      title: displayTitle,
      timestamp: formattedTime,
      amount: netEarnings,
      type: TransactionType.credit,
      status: isPaidOut ? 'Paid Out' : 'Pending Payout',
    );
  }

  factory WalletEarningItem.fromJson(Map<String, dynamic> json) {
    final nestedBooking = json['booking'] is Map
        ? Map<String, dynamic>.from(json['booking'] as Map)
        : null;
    final rawBookingId =
        (json['bookingId'] ?? nestedBooking?['id'])?.toString();
    final rawBookingCode =
        (json['bookingCode'] ?? nestedBooking?['bookingCode'])?.toString();

    return WalletEarningItem(
      earningId: json['earningId'] as String? ?? json['id'] as String? ?? '',
      bookingId: rawBookingId,
      bookingCode: (rawBookingCode != null && rawBookingCode.trim().isNotEmpty)
          ? rawBookingCode.trim()
          : (rawBookingId != null && rawBookingId.trim().isNotEmpty
              ? rawBookingId.trim()
              : 'OB-0000'),
      serviceType: (json['serviceType'] ?? nestedBooking?['serviceType'])
              ?.toString() ??
          'DRIVER',
      pickupAddress:
          (json['pickupAddress'] ?? nestedBooking?['pickupAddress'])?.toString(),
      completedAt: (json['completedAt'] ?? json['createdAt']) != null
          ? DateTime.tryParse((json['completedAt'] ?? json['createdAt']) as String)
          : null,
      totalFare: _parseAmount(json['totalFare'] ?? json['grossFare']),
      platformFee:
          _parseAmount(json['platformFee'] ?? json['platformCommission']),
      netEarnings:
          _parseAmount(json['netEarnings'] ?? json['netCrewEarning']),
      isPaidOut: json['isPaidOut'] as bool? ??
          (json['settlementStatus']?.toString().toUpperCase() == 'PAID'),
      paidOutAt: json['paidOutAt'] != null
          ? DateTime.tryParse(json['paidOutAt'] as String)
          : null,
      payoutReference: json['payoutReference'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'earningId': earningId,
        if (bookingId != null) 'bookingId': bookingId,
        'bookingCode': bookingCode,
        'serviceType': serviceType,
        if (pickupAddress != null) 'pickupAddress': pickupAddress,
        if (completedAt != null) 'completedAt': completedAt?.toIso8601String(),
        'totalFare': totalFare,
        'platformFee': platformFee,
        'netEarnings': netEarnings,
        'isPaidOut': isPaidOut,
        if (paidOutAt != null) 'paidOutAt': paidOutAt?.toIso8601String(),
        if (payoutReference != null) 'payoutReference': payoutReference,
      };
}

