import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/mock_mechanic_dashboard_repository.dart';
import '../domain/entities/mechanic_dashboard_data.dart';
import '../domain/repositories/mechanic_dashboard_repository.dart';
import 'booking_provider.dart';
import 'duty_provider.dart';
import 'earnings_provider.dart';
import 'profile_provider.dart';

final mechanicDashboardRepositoryProvider =
    Provider<MechanicDashboardRepository>((ref) {
  final repo = MockMechanicDashboardRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

class MechanicEarningsPrivacyNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() {
    state = !state;
  }
}

final mechanicEarningsPrivacyProvider =
    NotifierProvider<MechanicEarningsPrivacyNotifier, bool>(
  MechanicEarningsPrivacyNotifier.new,
);

/// Real-time Mechanic Dashboard Notifier derived from live backend providers
/// (Profile, Wallet/Earnings, Bookings, and Duty Status).
class MechanicDashboardNotifier extends Notifier<MechanicDashboardData> {
  String? _nameOverride;

  @override
  MechanicDashboardData build() {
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

    final lifetimeJobs = completedBookings.isNotEmpty
        ? completedBookings.length
        : profile.telemetry.totalTrips;

    final resolvedName = (_nameOverride != null && _nameOverride!.isNotEmpty)
        ? _nameOverride!
        : (profile.fullName.trim().isNotEmpty ? profile.fullName.trim() : 'Partner');

    return MechanicDashboardData(
      partnerName: resolvedName,
      rating: profile.rating,
      totalJobsCount: lifetimeJobs,
      isOnline: dutyOnline,
      todayEarnings: todayEarnings,
      todayJobsCompleted: todayCompleted,
      weekEarnings: earnings.thisWeekEarnings,
      weekJobsCompleted: weekCompleted,
      milestone: const MechanicMilestoneData(
        remainingTrips: 0,
        bonusAmount: 0,
        completedTrips: 0,
        targetTrips: 0,
      ),
      overviewMetrics: MechanicOverviewMetrics(
        completedJobs: MechanicMetricValue<int>(
          value: todayCompleted,
          deltaText: 'Today',
        ),
        onlineDuration: MechanicMetricValue<String>(
          value: dutyOnline ? 'Online' : 'Offline',
          deltaText: dutyOnline ? 'Active' : 'Offline',
        ),
        earnings: MechanicMetricValue<double>(
          value: todayEarnings,
          deltaText: 'Today',
        ),
        rating: MechanicMetricValue<double>(
          value: profile.rating,
          deltaText: profile.ratingTripsCount > 0
              ? '${profile.ratingTripsCount} rated'
              : 'Live',
        ),
      ),
      referralMaxBonus: 1000.0,
    );
  }

  void setPartnerName(String name) {
    final cleaned = name.trim();
    if (cleaned.isNotEmpty && cleaned != 'Nikhil' && cleaned != 'Partner') {
      _nameOverride = cleaned;
      state = state.copyWith(partnerName: cleaned);
    }
  }

  Future<void> toggleOnlineStatus() async {
    await ref.read(dutyStateProvider.notifier).toggleDutyStatus();
  }

  Future<void> refresh() async {
    await Future.wait([
      ref.read(profileProvider.notifier).refreshProfile(),
      ref.read(earningsProvider.notifier).refresh(),
      ref.read(myBookingsProvider.notifier).refresh(),
    ]);
  }
}

final mechanicDashboardProvider =
    NotifierProvider<MechanicDashboardNotifier, MechanicDashboardData>(
  MechanicDashboardNotifier.new,
);
