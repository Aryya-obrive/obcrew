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
    return const IncentiveState(
      activeBonuses: [],
      historyItems: [],
      leaderboard: [],
      isLoading: false,
    );
  }

  Future<void> loadIncentives() async {
    state = const IncentiveState(
      activeBonuses: [],
      historyItems: [],
      leaderboard: [],
      isLoading: false,
    );
  }
}

final incentiveProvider =
    NotifierProvider<IncentiveNotifier, IncentiveState>(
  IncentiveNotifier.new,
);
