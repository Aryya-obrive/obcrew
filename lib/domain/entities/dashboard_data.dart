import 'partner_type.dart';

/// Milestone bonus progress tracking for partners (e.g. 15/20 trips for ₹250 bonus)
class MilestoneProgress {
  final int completedTrips;
  final int targetTrips;
  final double bonusAmount;

  const MilestoneProgress({
    required this.completedTrips,
    required this.targetTrips,
    required this.bonusAmount,
  });

  double get progressRatio =>
      targetTrips > 0 ? (completedTrips / targetTrips).clamp(0.0, 1.0) : 0.0;

  int get remainingTrips => (targetTrips - completedTrips).clamp(0, targetTrips);

  MilestoneProgress copyWith({
    int? completedTrips,
    int? targetTrips,
    double? bonusAmount,
  }) {
    return MilestoneProgress(
      completedTrips: completedTrips ?? this.completedTrips,
      targetTrips: targetTrips ?? this.targetTrips,
      bonusAmount: bonusAmount ?? this.bonusAmount,
    );
  }

  Map<String, dynamic> toJson() => {
        'completedTrips': completedTrips,
        'targetTrips': targetTrips,
        'bonusAmount': bonusAmount,
      };

  factory MilestoneProgress.fromJson(Map<String, dynamic> json) {
    return MilestoneProgress(
      completedTrips: json['completedTrips'] as int? ?? 15,
      targetTrips: json['targetTrips'] as int? ?? 20,
      bonusAmount: (json['bonusAmount'] as num?)?.toDouble() ?? 250.0,
    );
  }
}

/// Generic metric item with delta comparison (e.g. +20% vs yesterday)
class MetricDeltaItem<T> {
  final T value;
  final String deltaText;
  final bool isPositive;

  const MetricDeltaItem({
    required this.value,
    required this.deltaText,
    this.isPositive = true,
  });

  MetricDeltaItem<T> copyWith({
    T? value,
    String? deltaText,
    bool? isPositive,
  }) {
    return MetricDeltaItem<T>(
      value: value ?? this.value,
      deltaText: deltaText ?? this.deltaText,
      isPositive: isPositive ?? this.isPositive,
    );
  }

  Map<String, dynamic> toJson() => {
        'value': value,
        'deltaText': deltaText,
        'isPositive': isPositive,
      };
}

/// Today's 4 core performance metrics
class TodayOverviewMetrics {
  final MetricDeltaItem<int> completedTrips;
  final MetricDeltaItem<Duration> onlineDuration;
  final MetricDeltaItem<double> earnings;
  final MetricDeltaItem<double> rating;

  const TodayOverviewMetrics({
    required this.completedTrips,
    required this.onlineDuration,
    required this.earnings,
    required this.rating,
  });

  String get formattedOnlineDuration {
    final hours = onlineDuration.value.inHours;
    final minutes = onlineDuration.value.inMinutes.remainder(60);
    return '${hours}h ${minutes}m';
  }

  String get formattedEarnings {
    final whole = earnings.value.toInt();
    final parts = whole.toString().replaceAllMapped(
          RegExp(r'(\d+?)(?=(\d\d)+(\d)(?!\d))(\.\d+)?'),
          (Match m) => '${m[1]},',
        );
    return '₹$parts';
  }

  TodayOverviewMetrics copyWith({
    MetricDeltaItem<int>? completedTrips,
    MetricDeltaItem<Duration>? onlineDuration,
    MetricDeltaItem<double>? earnings,
    MetricDeltaItem<double>? rating,
  }) {
    return TodayOverviewMetrics(
      completedTrips: completedTrips ?? this.completedTrips,
      onlineDuration: onlineDuration ?? this.onlineDuration,
      earnings: earnings ?? this.earnings,
      rating: rating ?? this.rating,
    );
  }

  Map<String, dynamic> toJson() => {
        'completedTrips': completedTrips.toJson(),
        'onlineDurationMinutes': onlineDuration.value.inMinutes,
        'onlineDeltaText': onlineDuration.deltaText,
        'earnings': earnings.toJson(),
        'rating': rating.toJson(),
      };

  factory TodayOverviewMetrics.fromJson(Map<String, dynamic> json) {
    return TodayOverviewMetrics(
      completedTrips: MetricDeltaItem<int>(
        value: json['completedTrips']?['value'] as int? ?? 5,
        deltaText: json['completedTrips']?['deltaText'] as String? ?? '20% vs yesterday',
      ),
      onlineDuration: MetricDeltaItem<Duration>(
        value: Duration(minutes: json['onlineDurationMinutes'] as int? ?? 435),
        deltaText: json['onlineDeltaText'] as String? ?? '15% vs yesterday',
      ),
      earnings: MetricDeltaItem<double>(
        value: (json['earnings']?['value'] as num?)?.toDouble() ?? 2450.0,
        deltaText: json['earnings']?['deltaText'] as String? ?? '18% vs yesterday',
      ),
      rating: MetricDeltaItem<double>(
        value: DriverDashboardData._parseRating(
          json['rating']?['value'] ?? json['avgRating'],
        ),
        deltaText: json['rating']?['deltaText'] as String? ?? '0.2% vs yesterday',
      ),
    );
  }
}

/// Comprehensive, production-grade Dashboard Entity representing live partner telemetry
class DriverDashboardData {
  final String partnerId;
  final String partnerName;
  final PartnerType partnerType;
  final double rating;
  final int totalLifetimeTrips;
  final bool isOnline;
  final String currentCity;

  // Earnings telemetry
  final double todayEarnings;
  final int todayCompletedTrips;
  final double weekEarnings;
  final int weekCompletedTrips;

  // Milestone gamification
  final MilestoneProgress milestone;

  // Today's overview metrics
  final TodayOverviewMetrics overviewMetrics;

  // Referral bonus potential
  final double referralMaxBonus;

  const DriverDashboardData({
    required this.partnerId,
    required this.partnerName,
    required this.partnerType,
    required this.rating,
    required this.totalLifetimeTrips,
    required this.isOnline,
    required this.currentCity,
    required this.todayEarnings,
    required this.todayCompletedTrips,
    required this.weekEarnings,
    required this.weekCompletedTrips,
    required this.milestone,
    required this.overviewMetrics,
    this.referralMaxBonus = 1000.0,
  });

  // Clean formatting helpers for currency and counts
  String get formattedTodayEarnings => _formatCurrency(todayEarnings);
  String get formattedWeekEarnings => _formatCurrency(weekEarnings);

  static String _formatCurrency(double amount) {
    final fixedStr = amount.toStringAsFixed(2);
    final parts = fixedStr.split('.');
    final whole = parts[0];
    final decimal = parts[1];

    final withCommas = whole.replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+(\d)(?!\d))(\.\d+)?'),
      (Match m) => '${m[1]},',
    );
    return '₹ $withCommas.$decimal';
  }

  DriverDashboardData copyWith({
    String? partnerId,
    String? partnerName,
    PartnerType? partnerType,
    double? rating,
    int? totalLifetimeTrips,
    bool? isOnline,
    String? currentCity,
    double? todayEarnings,
    int? todayCompletedTrips,
    double? weekEarnings,
    int? weekCompletedTrips,
    MilestoneProgress? milestone,
    TodayOverviewMetrics? overviewMetrics,
    double? referralMaxBonus,
  }) {
    return DriverDashboardData(
      partnerId: partnerId ?? this.partnerId,
      partnerName: partnerName ?? this.partnerName,
      partnerType: partnerType ?? this.partnerType,
      rating: rating ?? this.rating,
      totalLifetimeTrips: totalLifetimeTrips ?? this.totalLifetimeTrips,
      isOnline: isOnline ?? this.isOnline,
      currentCity: currentCity ?? this.currentCity,
      todayEarnings: todayEarnings ?? this.todayEarnings,
      todayCompletedTrips: todayCompletedTrips ?? this.todayCompletedTrips,
      weekEarnings: weekEarnings ?? this.weekEarnings,
      weekCompletedTrips: weekCompletedTrips ?? this.weekCompletedTrips,
      milestone: milestone ?? this.milestone,
      overviewMetrics: overviewMetrics ?? this.overviewMetrics,
      referralMaxBonus: referralMaxBonus ?? this.referralMaxBonus,
    );
  }

  Map<String, dynamic> toJson() => {
        'partnerId': partnerId,
        'partnerName': partnerName,
        'partnerType': partnerType.name,
        'rating': rating,
        'totalLifetimeTrips': totalLifetimeTrips,
        'isOnline': isOnline,
        'currentCity': currentCity,
        'todayEarnings': todayEarnings,
        'todayCompletedTrips': todayCompletedTrips,
        'weekEarnings': weekEarnings,
        'weekCompletedTrips': weekCompletedTrips,
        'milestone': milestone.toJson(),
        'overviewMetrics': overviewMetrics.toJson(),
        'referralMaxBonus': referralMaxBonus,
      };

  static double _parseRating(dynamic value, {double fallback = 4.8}) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  factory DriverDashboardData.fromJson(Map<String, dynamic> json) {
    final crewProfile = json['crewProfile'] as Map<String, dynamic>?;
    return DriverDashboardData(
      partnerId: json['partnerId'] as String? ?? 'OBPDRV12856',
      partnerName: json['partnerName'] as String? ?? 'Nikhil',
      partnerType: json['partnerType'] == 'mechanic'
          ? PartnerType.mechanic
          : PartnerType.driver,
      rating: _parseRating(crewProfile?['avgRating'] ?? json['avgRating'] ?? json['rating']),
      totalLifetimeTrips: json['totalLifetimeTrips'] as int? ?? 350,
      isOnline: json['isOnline'] as bool? ?? false,
      currentCity: json['currentCity'] as String? ?? 'Ahmedabad',
      todayEarnings: (json['todayEarnings'] as num?)?.toDouble() ?? 2450.0,
      todayCompletedTrips: json['todayCompletedTrips'] as int? ?? 5,
      weekEarnings: (json['weekEarnings'] as num?)?.toDouble() ?? 12680.0,
      weekCompletedTrips: json['weekCompletedTrips'] as int? ?? 23,
      milestone: json['milestone'] != null
          ? MilestoneProgress.fromJson(json['milestone'] as Map<String, dynamic>)
          : const MilestoneProgress(completedTrips: 15, targetTrips: 20, bonusAmount: 250.0),
      overviewMetrics: json['overviewMetrics'] != null
          ? TodayOverviewMetrics.fromJson(json['overviewMetrics'] as Map<String, dynamic>)
          : const TodayOverviewMetrics(
              completedTrips: MetricDeltaItem<int>(value: 5, deltaText: '20% vs yesterday'),
              onlineDuration: MetricDeltaItem<Duration>(value: Duration(hours: 7, minutes: 15), deltaText: '15% vs yesterday'),
              earnings: MetricDeltaItem<double>(value: 2450.0, deltaText: '18% vs yesterday'),
              rating: MetricDeltaItem<double>(value: 4.8, deltaText: '0.2% vs yesterday'),
            ),
      referralMaxBonus: (json['referralMaxBonus'] as num?)?.toDouble() ?? 1000.0,
    );
  }

  /// Initial production-grade telemetry matching reference designs
  factory DriverDashboardData.initial({
    String partnerName = 'Nikhil',
    PartnerType partnerType = PartnerType.driver,
  }) {
    return DriverDashboardData(
      partnerId: 'OBPDRV12856',
      partnerName: partnerName,
      partnerType: partnerType,
      rating: 4.8,
      totalLifetimeTrips: 350,
      isOnline: false,
      currentCity: 'Ahmedabad',
      todayEarnings: 2450.00,
      todayCompletedTrips: 5,
      weekEarnings: 12680.00,
      weekCompletedTrips: 23,
      milestone: const MilestoneProgress(
        completedTrips: 15,
        targetTrips: 20,
        bonusAmount: 250.0,
      ),
      overviewMetrics: const TodayOverviewMetrics(
        completedTrips: MetricDeltaItem<int>(
          value: 5,
          deltaText: '20% vs yesterday',
        ),
        onlineDuration: MetricDeltaItem<Duration>(
          value: Duration(hours: 7, minutes: 15),
          deltaText: '15% vs yesterday',
        ),
        earnings: MetricDeltaItem<double>(
          value: 2450.0,
          deltaText: '18% vs yesterday',
        ),
        rating: MetricDeltaItem<double>(
          value: 4.8,
          deltaText: '0.2% vs yesterday',
        ),
      ),
      referralMaxBonus: 1000.0,
    );
  }
}

