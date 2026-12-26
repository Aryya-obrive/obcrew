class MechanicMetricValue<T> {
  final T value;
  final String deltaText;
  final bool isPositive;

  const MechanicMetricValue({
    required this.value,
    required this.deltaText,
    this.isPositive = true,
  });
}

class MechanicMilestoneData {
  final int remainingTrips;
  final double bonusAmount;
  final int completedTrips;
  final int targetTrips;

  const MechanicMilestoneData({
    required this.remainingTrips,
    required this.bonusAmount,
    required this.completedTrips,
    required this.targetTrips,
  });

  double get progressRatio {
    if (targetTrips <= 0) return 0.0;
    return (completedTrips / targetTrips).clamp(0.0, 1.0);
  }

  String get progressFraction => '$completedTrips/$targetTrips';
}

class MechanicOverviewMetrics {
  final MechanicMetricValue<int> completedJobs;
  final MechanicMetricValue<String> onlineDuration;
  final MechanicMetricValue<double> earnings;
  final MechanicMetricValue<double> rating;

  const MechanicOverviewMetrics({
    required this.completedJobs,
    required this.onlineDuration,
    required this.earnings,
    required this.rating,
  });

  String get formattedEarnings =>
      '₹${earnings.value.toInt()}';
}

class MechanicDashboardData {
  final String partnerName;
  final double rating;
  final int totalJobsCount;
  final bool isOnline;
  final double todayEarnings;
  final int todayJobsCompleted;
  final double weekEarnings;
  final int weekJobsCompleted;
  final MechanicMilestoneData milestone;
  final MechanicOverviewMetrics overviewMetrics;
  final double referralMaxBonus;

  const MechanicDashboardData({
    this.partnerName = 'Partner',
    this.rating = 0.0,
    this.totalJobsCount = 0,
    this.isOnline = false,
    this.todayEarnings = 0.0,
    this.todayJobsCompleted = 0,
    this.weekEarnings = 0.0,
    this.weekJobsCompleted = 0,
    required this.milestone,
    required this.overviewMetrics,
    this.referralMaxBonus = 1000.0,
  });

  static String _formatAmount(double value) {
    final str = value.toStringAsFixed(2);
    final parts = str.split('.');
    String intPart = parts[0];
    if (intPart.length > 3) {
      final lastThree = intPart.substring(intPart.length - 3);
      final remaining = intPart.substring(0, intPart.length - 3);
      final formattedRemaining = remaining.replaceAllMapped(
        RegExp(r'(\d)(?=(\d{2})+(?!\d))'),
        (Match m) => '${m[1]},',
      );
      intPart = '$formattedRemaining,$lastThree';
    }
    return '$intPart.${parts[1]}';
  }

  String get formattedTodayEarnings => '₹ ${_formatAmount(todayEarnings)}';

  String get formattedWeekEarnings => '₹ ${_formatAmount(weekEarnings)}';

  MechanicDashboardData copyWith({
    String? partnerName,
    double? rating,
    int? totalJobsCount,
    bool? isOnline,
    double? todayEarnings,
    int? todayJobsCompleted,
    double? weekEarnings,
    int? weekJobsCompleted,
    MechanicMilestoneData? milestone,
    MechanicOverviewMetrics? overviewMetrics,
    double? referralMaxBonus,
  }) {
    return MechanicDashboardData(
      partnerName: partnerName ?? this.partnerName,
      rating: rating ?? this.rating,
      totalJobsCount: totalJobsCount ?? this.totalJobsCount,
      isOnline: isOnline ?? this.isOnline,
      todayEarnings: todayEarnings ?? this.todayEarnings,
      todayJobsCompleted: todayJobsCompleted ?? this.todayJobsCompleted,
      weekEarnings: weekEarnings ?? this.weekEarnings,
      weekJobsCompleted: weekJobsCompleted ?? this.weekJobsCompleted,
      milestone: milestone ?? this.milestone,
      overviewMetrics: overviewMetrics ?? this.overviewMetrics,
      referralMaxBonus: referralMaxBonus ?? this.referralMaxBonus,
    );
  }

  factory MechanicDashboardData.mock() {
    return const MechanicDashboardData(
      partnerName: 'Partner',
      rating: 0.0,
      totalJobsCount: 0,
      isOnline: false,
      todayEarnings: 0.0,
      todayJobsCompleted: 0,
      weekEarnings: 0.0,
      weekJobsCompleted: 0,
      milestone: MechanicMilestoneData(
        remainingTrips: 0,
        bonusAmount: 0,
        completedTrips: 0,
        targetTrips: 0,
      ),
      overviewMetrics: MechanicOverviewMetrics(
        completedJobs: MechanicMetricValue<int>(
          value: 0,
          deltaText: 'Today',
        ),
        onlineDuration: MechanicMetricValue<String>(
          value: 'Offline',
          deltaText: 'Status',
        ),
        earnings: MechanicMetricValue<double>(
          value: 0.0,
          deltaText: 'Today',
        ),
        rating: MechanicMetricValue<double>(
          value: 0.0,
          deltaText: 'Live',
        ),
      ),
      referralMaxBonus: 1000.0,
    );
  }
}
