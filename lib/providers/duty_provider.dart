import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/repositories/http_duty_repository.dart';
import '../domain/entities/agency_invite.dart';
import '../domain/repositories/duty_repository.dart';
import 'auth_provider.dart';
import 'dashboard_provider.dart';
import 'mechanic_dashboard_provider.dart';

/// Dependency injection provider for [DutyRepository].
final dutyRepositoryProvider = Provider<DutyRepository>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  return HttpDutyRepository(authRepository: authRepo);
});

/// Immutable UI state for Duty Status
class DutyState {
  final bool isOnline;
  final bool isLoading;
  final String? errorMessage;

  const DutyState({
    this.isOnline = false,
    this.isLoading = false,
    this.errorMessage,
  });

  DutyState copyWith({
    bool? isOnline,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DutyState(
      isOnline: isOnline ?? this.isOnline,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Notifier managing live partner duty toggle (PATCH /crew/duty-status)
class DutyNotifier extends Notifier<DutyState> {
  @override
  DutyState build() {
    final userId = ref.watch(authNotifierProvider.select((s) => s.user?.id));
    if (userId == null || userId.isEmpty) {
      return const DutyState();
    }
    // Initial fetch of duty status scheduled after build completes
    Future.microtask(() => _restoreCachedAndFetch());
    return const DutyState();
  }

  Future<void> _restoreCachedAndFetch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getBool('obcrew_cached_is_online');
      if (cached != null) {
        state = state.copyWith(isOnline: cached);
        _syncDashboardStates(cached);
      }
    } catch (_) {}
    await fetchDutyStatus();
  }

  /// Fetches the latest online status from live backend profile
  Future<void> fetchDutyStatus() async {
    final repo = ref.read(dutyRepositoryProvider);
    try {
      final isOnline = await repo.getDutyStatus();
      state = state.copyWith(isOnline: isOnline, clearError: true);

      // Synchronize with driver and mechanic dashboard state
      _syncDashboardStates(isOnline);

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('obcrew_cached_is_online', isOnline);
      } catch (_) {}
    } catch (_) {}
  }

  /// Toggles operational duty status against live server
  Future<bool> toggleDutyStatus() async {
    final nextStatus = !state.isOnline;
    final previousStatus = state.isOnline;

    // Optimistic UI update
    state = state.copyWith(
      isOnline: nextStatus,
      isLoading: true,
      clearError: true,
    );
    _syncDashboardStates(nextStatus);

    final repo = ref.read(dutyRepositoryProvider);
    try {
      final confirmedStatus = await repo.setDutyStatus(isOnline: nextStatus);
      state = state.copyWith(
        isOnline: confirmedStatus,
        isLoading: false,
        clearError: true,
      );
      _syncDashboardStates(confirmedStatus);

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('obcrew_cached_is_online', confirmedStatus);
      } catch (_) {}

      return true;
    } catch (e) {
      // Revert to previous status on error
      state = state.copyWith(
        isOnline: previousStatus,
        isLoading: false,
        errorMessage: e.toString().replaceFirst('AuthException: ', ''),
      );
      _syncDashboardStates(previousStatus);
      return false;
    }
  }

  void _syncDashboardStates(bool isOnline) {
    // Sync Driver Dashboard
    try {
      final driverData = ref.read(dashboardProvider);
      if (driverData.isOnline != isOnline) {
        ref.read(dashboardProvider.notifier).state =
            driverData.copyWith(isOnline: isOnline);
      }
    } catch (_) {}

    // Sync Mechanic Dashboard
    try {
      final mechanicData = ref.read(mechanicDashboardProvider);
      if (mechanicData.isOnline != isOnline) {
        ref.read(mechanicDashboardProvider.notifier).state =
            mechanicData.copyWith(isOnline: isOnline);
      }
    } catch (_) {}
  }
}

final dutyStateProvider = NotifierProvider<DutyNotifier, DutyState>(
  DutyNotifier.new,
);

/// Immutable UI state for Agency Invitations
class AgencyInvitesState {
  final List<AgencyInvite> items;
  final bool isLoading;
  final String? errorMessage;

  const AgencyInvitesState({
    this.items = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  AgencyInvitesState copyWith({
    List<AgencyInvite>? items,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AgencyInvitesState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Notifier managing pending agency fleet invitations (GET /crew/agency-invites)
class AgencyInvitesNotifier extends Notifier<AgencyInvitesState> {
  @override
  AgencyInvitesState build() {
    Future.microtask(() => loadInvites());
    return const AgencyInvitesState(isLoading: true);
  }

  Future<void> loadInvites() async {
    final repo = ref.read(dutyRepositoryProvider);
    try {
      final items = await repo.getAgencyInvites();
      state = AgencyInvitesState(items: items, isLoading: false);
    } catch (e) {
      state = AgencyInvitesState(
        items: const [],
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Responds to a specific invitation (ACCEPT or DECLINE)
  Future<bool> respondToInvite({
    required String inviteId,
    required bool accept,
  }) async {
    final repo = ref.read(dutyRepositoryProvider);
    final success = await repo.respondToAgencyInvite(
      inviteId: inviteId,
      accept: accept,
    );

    if (success) {
      final updated = state.items.where((i) => i.id != inviteId).toList();
      state = state.copyWith(items: updated);
    }
    return success;
  }
}

final agencyInvitesProvider =
    NotifierProvider<AgencyInvitesNotifier, AgencyInvitesState>(
  AgencyInvitesNotifier.new,
);
