import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/mock_dashboard_repository.dart';
import '../domain/entities/dashboard_data.dart';
import '../domain/entities/partner_type.dart';
import '../domain/repositories/dashboard_repository.dart';
import 'duty_provider.dart';

/// Dependency injection provider for the dashboard repository.
/// For production, simply override this provider with HttpDashboardRepository or WebSocketDashboardRepository.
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

/// Real-time Dashboard State Notifier managing live partner telemetry
class DashboardNotifier extends Notifier<DriverDashboardData> {
  StreamSubscription<DriverDashboardData>? _subscription;

  @override
  DriverDashboardData build() {
    ref.onDispose(() {
      _subscription?.cancel();
    });

    final repo = ref.watch(dashboardRepositoryProvider);
    final initial = DriverDashboardData.initial();

    // Attach real-time telemetry stream
    _subscription?.cancel();
    _subscription = repo
        .watchDashboardData(
          partnerId: initial.partnerId,
          partnerName: initial.partnerName,
        )
        .listen((updatedTelemetry) {
      state = updatedTelemetry;
    });

    return initial;
  }

  /// Configures the active partner credentials from authentication/onboarding
  void setPartner({
    required String name,
    required PartnerType type,
  }) {
    if (state.partnerName == name && state.partnerType == type) return;

    final repo = ref.read(dashboardRepositoryProvider);
    final updated = state.copyWith(
      partnerName: name.trim().isNotEmpty ? name.trim() : 'Nikhil',
      partnerType: type,
    );
    state = updated;

    // Resubscribe stream with active credentials
    _subscription?.cancel();
    _subscription = repo
        .watchDashboardData(
          partnerId: updated.partnerId,
          partnerName: updated.partnerName,
        )
        .listen((liveData) {
      final currentDutyOnline = ref.read(dutyStateProvider).isOnline;
      state = liveData.copyWith(isOnline: currentDutyOnline);
    });
  }

  /// Toggles dispatch online/offline availability in real time
  Future<void> toggleOnlineStatus() async {
    // Delegate to live DutyNotifier which dispatches PATCH /crew/duty-status
    await ref.read(dutyStateProvider.notifier).toggleDutyStatus();
  }

  /// Pull-to-refresh action triggering live data resync
  Future<void> refresh() async {
    final repo = ref.read(dashboardRepositoryProvider);
    final refreshed = await repo.refreshDashboard(partnerId: state.partnerId);
    final currentDutyOnline = ref.read(dutyStateProvider).isOnline;
    state = refreshed.copyWith(isOnline: currentDutyOnline);
  }

  /// Receives real-time trip completion or fare adjustment from WebSockets
  void onIncomingTripCompleted({
    required double tripFare,
  }) {
    final newTodayEarnings = state.todayEarnings + tripFare;
    final newWeekEarnings = state.weekEarnings + tripFare;
    final newTodayTrips = state.todayCompletedTrips + 1;
    final newWeekTrips = state.weekCompletedTrips + 1;
    final newMilestoneTrips = state.milestone.completedTrips + 1;

    state = state.copyWith(
      todayEarnings: newTodayEarnings,
      todayCompletedTrips: newTodayTrips,
      weekEarnings: newWeekEarnings,
      weekCompletedTrips: newWeekTrips,
      milestone: state.milestone.copyWith(completedTrips: newMilestoneTrips),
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
