import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/mock_dashboard_repository.dart';
import '../domain/entities/dashboard_data.dart';
import '../domain/entities/partner_type.dart';
import '../domain/repositories/dashboard_repository.dart';
import 'booking_provider.dart';
import 'duty_provider.dart';
import 'earnings_provider.dart';
import 'profile_provider.dart';

/// Dependency injection provider kept for backwards compatibility.
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final repo = MockDashboardRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

/// Privacy state notifier for masking earnings on home screen (e.g. ₹ ••••••)
class EarningsPrivacyNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() {
    state = !state;
  }
}

final earningsPrivacyProvider =
    NotifierProvider<EarningsPrivacyNotifier, bool>(
  EarningsPrivacyNotifier.new,
);

/// Real-time Dashboard State Notifier derived from live backend providers
/// (Profile, Wallet/Earnings, Bookings, and Duty Status).
class DashboardNotifier extends Notifier<DriverDashboardData> {
  PartnerType _partnerType = PartnerType.driver;
  String? _nameOverride;

  @override
  DriverDashboardData build() {
    final profile = ref.watch(profileProvider);
    final earnings = ref.watch(earningsProvider);
    final bookingsState = ref.watch(myBookingsProvider);
    final dutyOnline = ref.watch(dutyStateProvider.select((s) => s.isOnline));

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));

    final completedBookings = bookingsState.completedBookings;
    final todayCompleted = completedBookings.where((b) {
      final dt = b.completedAt ?? b.createdAt;
      return dt != null && !dt.toLocal().isBefore(todayStart);
    }).length;
    final weekCompleted = completedBookings.where((b) {
      final dt = b.completedAt ?? b.createdAt;
      return dt != null && !dt.toLocal().isBefore(weekStart);
    }).length;

    final todayEarnings = (earnings.walletHistory ?? const [])
        .where((w) {
          final dt = w.completedAt;
          return dt != null && !dt.toLocal().isBefore(todayStart);
        })
        .fold<double>(0.0, (sum, w) => sum + w.netEarnings);

    final lifetimeTrips = completedBookings.isNotEmpty
        ? completedBookings.length
        : profile.telemetry.totalTrips;

    final resolvedName = (_nameOverride != null && _nameOverride!.isNotEmpty)
        ? _nameOverride!
        : (profile.fullName.trim().isNotEmpty ? profile.fullName.trim() : 'Partner');

    return DriverDashboardData(
      partnerId: profile.partnerId,
      partnerName: resolvedName,
      partnerType: _partnerType,
      rating: profile.rating,
      totalLifetimeTrips: lifetimeTrips,
      isOnline: dutyOnline,
      currentCity: profile.city,
      todayEarnings: todayEarnings,
      todayCompletedTrips: todayCompleted,
      weekEarnings: earnings.thisWeekEarnings,
      weekCompletedTrips: weekCompleted,
      milestone: const MilestoneProgress(
        completedTrips: 0,
        targetTrips: 0,
        bonusAmount: 0.0,
      ),
      overviewMetrics: TodayOverviewMetrics(
        completedTrips: MetricDeltaItem<int>(
          value: todayCompleted,
          deltaText: 'Today',
        ),
        onlineDuration: MetricDeltaItem<Duration>(
          value: Duration.zero,
          deltaText: dutyOnline ? 'Active' : 'Offline',
        ),
        earnings: MetricDeltaItem<double>(
          value: todayEarnings,
          deltaText: 'Today',
        ),
        rating: MetricDeltaItem<double>(
          value: profile.rating,
          deltaText: profile.ratingTripsCount > 0
              ? '${profile.ratingTripsCount} rated'
              : 'Live',
        ),
      ),
      referralMaxBonus: 1000.0,
    );
  }

  /// Configures the active partner credentials from authentication/onboarding
  void setPartner({
    required String name,
    required PartnerType type,
  }) {
    final cleaned = name.trim();
    _partnerType = type;
    if (cleaned.isNotEmpty && cleaned != 'Nikhil' && cleaned != 'Partner') {
      _nameOverride = cleaned;
    }
    state = state.copyWith(
      partnerName: _nameOverride ?? state.partnerName,
      partnerType: type,
    );
  }

  /// Toggles dispatch online/offline availability in real time
  Future<void> toggleOnlineStatus() async {
    await ref.read(dutyStateProvider.notifier).toggleDutyStatus();
  }

  /// Pull-to-refresh action triggering live backend resync
  Future<void> refresh() async {
    await Future.wait([
      ref.read(profileProvider.notifier).refreshProfile(),
      ref.read(earningsProvider.notifier).refresh(),
      ref.read(myBookingsProvider.notifier).refresh(),
    ]);
  }

  /// Receives real-time trip completion or fare adjustment from WebSockets
  void onIncomingTripCompleted({
    required double tripFare,
  }) {
    final newTodayEarnings = state.todayEarnings + tripFare;
    final newWeekEarnings = state.weekEarnings + tripFare;
    final newTodayTrips = state.todayCompletedTrips + 1;
    final newWeekTrips = state.weekCompletedTrips + 1;

    state = state.copyWith(
      todayEarnings: newTodayEarnings,
      todayCompletedTrips: newTodayTrips,
      weekEarnings: newWeekEarnings,
      weekCompletedTrips: newWeekTrips,
      totalLifetimeTrips: state.totalLifetimeTrips + 1,
      overviewMetrics: state.overviewMetrics.copyWith(
        completedTrips: state.overviewMetrics.completedTrips.copyWith(
          value: newTodayTrips,
        ),
        earnings: state.overviewMetrics.earnings.copyWith(
          value: newTodayEarnings,
        ),
      ),
    );
  }
}

/// Global provider for real-time driver dashboard telemetry
final dashboardProvider =
    NotifierProvider<DashboardNotifier, DriverDashboardData>(
  DashboardNotifier.new,
);
