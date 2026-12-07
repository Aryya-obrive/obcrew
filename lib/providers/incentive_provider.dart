import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/mock_incentive_repository.dart';
import '../domain/entities/incentive_models.dart';
import '../domain/repositories/incentive_repository.dart';

final incentiveRepositoryProvider = Provider<IncentiveRepository>((ref) {
  return MockIncentiveRepository();
});

class IncentiveSelectedTabNotifier extends Notifier<IncentiveFilterTab> {
  @override
  IncentiveFilterTab build() => IncentiveFilterTab.active;

  void selectTab(IncentiveFilterTab tab) {
    state = tab;
  }
}

final incentiveSelectedTabProvider =
    NotifierProvider<IncentiveSelectedTabNotifier, IncentiveFilterTab>(
  IncentiveSelectedTabNotifier.new,
);

class IncentiveState {
  final List<IncentiveBonus> activeBonuses;
  final List<IncentiveHistoryItem> historyItems;
  final List<LeaderboardDriver> leaderboard;
  final bool isLoading;

  const IncentiveState({
    this.activeBonuses = const [],
    this.historyItems = const [],
    this.leaderboard = const [],
    this.isLoading = false,
  });

  IncentiveState copyWith({
    List<IncentiveBonus>? activeBonuses,
    List<IncentiveHistoryItem>? historyItems,
    List<LeaderboardDriver>? leaderboard,
    bool? isLoading,
  }) {
    return IncentiveState(
      activeBonuses: activeBonuses ?? this.activeBonuses,
      historyItems: historyItems ?? this.historyItems,
      leaderboard: leaderboard ?? this.leaderboard,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class IncentiveNotifier extends Notifier<IncentiveState> {
  @override
  IncentiveState build() {
    loadIncentives();
    return const IncentiveState(isLoading: true);
  }

  Future<void> loadIncentives() async {
    final repo = ref.read(incentiveRepositoryProvider);
    final results = await Future.wait([
      repo.getActiveIncentives(),
      repo.getIncentiveHistory(),
      repo.getLeaderboard(),
    ]);

    state = IncentiveState(
      activeBonuses: results[0] as List<IncentiveBonus>,
      historyItems: results[1] as List<IncentiveHistoryItem>,
      leaderboard: results[2] as List<LeaderboardDriver>,
      isLoading: false,
    );
  }
}

final incentiveProvider =
    NotifierProvider<IncentiveNotifier, IncentiveState>(
  IncentiveNotifier.new,
);
