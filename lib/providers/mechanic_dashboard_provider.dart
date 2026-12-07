import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/mock_mechanic_dashboard_repository.dart';
import '../domain/entities/mechanic_dashboard_data.dart';
import '../domain/repositories/mechanic_dashboard_repository.dart';
import 'duty_provider.dart';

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

class MechanicDashboardNotifier extends Notifier<MechanicDashboardData> {
  StreamSubscription<MechanicDashboardData>? _subscription;

  @override
  MechanicDashboardData build() {
    ref.onDispose(() {
      _subscription?.cancel();
    });

    final repo = ref.watch(mechanicDashboardRepositoryProvider);
    final initial = MechanicDashboardData.mock();

    _subscription?.cancel();
    _subscription = repo
        .watchDashboardData(partnerName: initial.partnerName)
        .listen((updated) {
      final currentDutyOnline = ref.read(dutyStateProvider).isOnline;
      state = updated.copyWith(isOnline: currentDutyOnline);
    });

    return initial;
  }

  void setPartnerName(String name) {
    if (name.trim().isNotEmpty && name != state.partnerName) {
      state = state.copyWith(partnerName: name);
    }
  }

  Future<void> toggleOnlineStatus() async {
    // Delegate to live DutyNotifier which dispatches PATCH /crew/duty-status
    await ref.read(dutyStateProvider.notifier).toggleDutyStatus();
  }

  Future<void> refresh() async {
    final repo = ref.read(mechanicDashboardRepositoryProvider);
    final fresh = await repo.getDashboardData(partnerName: state.partnerName);
    final currentDutyOnline = ref.read(dutyStateProvider).isOnline;
    state = fresh.copyWith(isOnline: currentDutyOnline);
  }
}

final mechanicDashboardProvider =
    NotifierProvider<MechanicDashboardNotifier, MechanicDashboardData>(
  MechanicDashboardNotifier.new,
);
