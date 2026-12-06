import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/http_earnings_repository.dart';
import '../domain/entities/earnings_models.dart';
import '../domain/entities/partner_type.dart';
import '../domain/repositories/earnings_repository.dart';
import 'auth_provider.dart';

/// Dependency injection provider for the earnings repository.
/// Watches authenticated user ID so switching accounts creates a clean repository with zero stale cache.
final earningsRepositoryProvider = Provider<EarningsRepository>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  ref.watch(authNotifierProvider.select((s) => s.user?.id));
  final repo = HttpEarningsRepository(authRepository: authRepo);
  ref.onDispose(() {
    repo.clearCache();
    repo.dispose();
  });
  return repo;
});

/// Reactive Notifier managing real-time earnings telemetry and payouts
class EarningsNotifier extends Notifier<EarningsData> {
  StreamSubscription<EarningsData>? _subscription;
  PartnerType _partnerType = PartnerType.driver;
  int _offset = 0;

  int get offset => _offset;
  PartnerType get partnerType => _partnerType;

  @override
  EarningsData build() {
    ref.onDispose(() {
      _subscription?.cancel();
    });

    final repo = ref.watch(earningsRepositoryProvider);
    final authState = ref.watch(authNotifierProvider);
    final userId = authState.user?.id;
    final initial = EarningsData.initial();

    if (userId == null || userId.isEmpty) {
      return initial;
    }

    final partnerId = authState.user?.phoneNumber ?? userId;

    _subscription?.cancel();
    _subscription = repo.watchEarnings(partnerId: partnerId).listen((data) {
      state = data;
    });

    // Proactively fetch real wallet data on mount
    Future.microtask(() => refresh());

    return initial;
  }

  /// Sets whether the active user is a Driver or Mechanic
  void setPartnerType(PartnerType type) {
    if (_partnerType == type) return;
    _partnerType = type;
    _fetchAndEmit();
  }

  /// Changes the active analytics timeframe (Daily, Weekly, Monthly, Yearly)
  void setPeriod(EarningsPeriod period) {
    _offset = 0;
    _emitCachedOrFetch(period: period);
  }

  /// Moves date range back (previous day, week, month, year)
  void previousPeriod() {
    _offset--;
    _emitCachedOrFetch();
  }

  /// Moves date range forward (next day, week, month, year)
  void nextPeriod() {
    _offset++;
    _emitCachedOrFetch();
  }

  /// Sets specific offset directly
  void setOffset(int offset) {
    if (_offset == offset) return;
    _offset = offset;
    _emitCachedOrFetch();
  }

  void _emitCachedOrFetch({EarningsPeriod? period}) {
    final targetPeriod = period ?? state.selectedPeriod;
    final repo = ref.read(earningsRepositoryProvider);
    final authState = ref.read(authNotifierProvider);
    final partnerId = authState.user?.id ?? authState.user?.phoneNumber ?? state.partnerId;

    if (repo is HttpEarningsRepository) {
      final instant = repo.getCachedEarnings(
        partnerId: partnerId,
        period: targetPeriod,
        offset: _offset,
        partnerType: _partnerType,
      );
      if (instant != null) {
        state = instant;
      }
    }

    _fetchAndEmit(period: targetPeriod);
  }

  Future<void> _fetchAndEmit({EarningsPeriod? period}) async {
    final targetPeriod = period ?? state.selectedPeriod;
    final repo = ref.read(earningsRepositoryProvider);
    final authState = ref.read(authNotifierProvider);
    final partnerId = authState.user?.id ?? authState.user?.phoneNumber ?? state.partnerId;

    final updated = await repo.refreshEarnings(
      partnerId: partnerId,
      period: targetPeriod,
      offset: _offset,
      partnerType: _partnerType,
    );
    state = updated;
  }

  /// Dispatches a bank withdrawal request
  Future<bool> withdraw(double amount) async {
    final repo = ref.read(earningsRepositoryProvider);
    final authState = ref.read(authNotifierProvider);
    final partnerId = authState.user?.id ?? authState.user?.phoneNumber ?? state.partnerId;

    return await repo.requestBankWithdrawal(
      partnerId: partnerId,
      amount: amount,
    );
  }

  /// Pull-to-refresh
  Future<void> refresh() async {
    final repo = ref.read(earningsRepositoryProvider);
    final authState = ref.read(authNotifierProvider);
    final partnerId = authState.user?.id ?? authState.user?.phoneNumber ?? state.partnerId;

    final refreshed = await repo.refreshEarnings(
      partnerId: partnerId,
      period: state.selectedPeriod,
      offset: _offset,
      partnerType: _partnerType,
    );
    state = refreshed;
  }
}

final earningsProvider = NotifierProvider<EarningsNotifier, EarningsData>(
  EarningsNotifier.new,
);

