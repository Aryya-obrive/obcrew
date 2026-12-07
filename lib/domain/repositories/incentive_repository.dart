import '../entities/incentive_models.dart';

abstract class IncentiveRepository {
  Future<List<IncentiveBonus>> getActiveIncentives();
  Future<List<IncentiveHistoryItem>> getIncentiveHistory();
  Future<List<LeaderboardDriver>> getLeaderboard();
}

