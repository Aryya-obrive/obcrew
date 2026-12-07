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
    this.partnerName = 'Nikhil',
    this.rating = 4.8,
    this.totalJobsCount = 350,
    this.isOnline = false,
    this.todayEarnings = 2450.00,
    this.todayJobsCompleted = 5,
    this.weekEarnings = 12680.00,
    this.weekJobsCompleted = 23,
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
      partnerName: 'Nikhil',
      rating: 4.8,
      totalJobsCount: 350,
      isOnline: false,
      todayEarnings: 2450.00,
      todayJobsCompleted: 5,
      weekEarnings: 12680.00,
      weekJobsCompleted: 23,
      milestone: MechanicMilestoneData(
        remainingTrips: 5,
        bonusAmount: 250,
        completedTrips: 15,
        targetTrips: 20,
      ),
      overviewMetrics: MechanicOverviewMetrics(
        completedJobs: MechanicMetricValue<int>(
          value: 5,
          deltaText: '20% vs yesterday',
        ),
        onlineDuration: MechanicMetricValue<String>(
          value: '7h 15m',
          deltaText: '15% vs yesterday',
        ),
        earnings: MechanicMetricValue<double>(
          value: 2450.00,
          deltaText: '18% vs yesterday',
        ),
        rating: MechanicMetricValue<double>(
          value: 4.8,
          deltaText: '0.2% vs yesterday',
        ),
      ),
      referralMaxBonus: 1000.0,
    );
  }
}
