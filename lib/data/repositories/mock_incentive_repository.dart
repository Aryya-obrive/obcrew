import 'package:flutter/material.dart';
import '../../domain/entities/incentive_models.dart';
import '../../domain/repositories/incentive_repository.dart';

class MockIncentiveRepository implements IncentiveRepository {
  @override
  Future<List<IncentiveBonus>> getActiveIncentives() async {
    return const [
      IncentiveBonus(
        id: 'inc-weekly-bonus',
        title: 'Weekly Trip Bonus',
        description: 'Complete 5 Trips this week and get a bonus of ₹ 250.',
        badgeText: 'Upcoming',
        rewardAmount: 250,
        currentProgress: 2,
        targetProgress: 3,
        hasProgressBar: true,
        icon: Icons.work_outline_rounded,
      ),
      IncentiveBonus(
        id: 'inc-top-performer',
        title: 'Top Performer Reward',
        description:
            'Be among the top 10 drivers this month and win ₹ 1,000 rewards.',
        badgeText: 'Upcoming',
        rewardAmount: 1000,
        rankText: 'Your Rank: #6',
        hasProgressBar: false,
        icon: Icons.work_outline_rounded,
      ),
    ];
  }

  @override
  Future<List<IncentiveHistoryItem>> getIncentiveHistory() async {
    return const [
      IncentiveHistoryItem(
        id: 'hist-1',
        title: 'Weekend Rush Bonus',
        date: '28 Oct 2026',
        amount: 500,
        isPaid: true,
      ),
      IncentiveHistoryItem(
        id: 'hist-2',
        title: 'Milestone 50 Trips Bonus',
        date: '21 Oct 2026',
        amount: 750,
        isPaid: true,
      ),
      IncentiveHistoryItem(
        id: 'hist-3',
        title: 'Diwali Festive Reward',
        date: '14 Oct 2026',
        amount: 1200,
        isPaid: true,
      ),
      IncentiveHistoryItem(
        id: 'hist-4',
        title: 'Airport Surge Incentive',
        date: '07 Oct 2026',
        amount: 350,
        isPaid: true,
      ),
    ];
  }

  @override
  Future<List<LeaderboardDriver>> getLeaderboard() async {
    return const [
      LeaderboardDriver(
        rank: 1,
        name: 'Rajesh Kumar',
        completedTrips: 48,
        bonusEarned: 2400,
        avatarInitials: 'RK',
      ),
      LeaderboardDriver(
        rank: 2,
        name: 'Amit Verma',
        completedTrips: 44,
        bonusEarned: 2000,
        avatarInitials: 'AV',
      ),
      LeaderboardDriver(
        rank: 3,
        name: 'Suresh Patel',
        completedTrips: 41,
        bonusEarned: 1800,
        avatarInitials: 'SP',
      ),
      LeaderboardDriver(
        rank: 4,
        name: 'Vikram Singh',
        completedTrips: 39,
        bonusEarned: 1500,
        avatarInitials: 'VS',
      ),
      LeaderboardDriver(
        rank: 5,
        name: 'Pradeep Nair',
        completedTrips: 37,
        bonusEarned: 1200,
        avatarInitials: 'PN',
      ),
      LeaderboardDriver(
        rank: 6,
        name: 'Nikhil Sharma (You)',
        completedTrips: 35,
        bonusEarned: 1000,
        isCurrentUser: true,
        avatarInitials: 'NS',
      ),
      LeaderboardDriver(
        rank: 7,
        name: 'Manoj Joshi',
        completedTrips: 32,
        bonusEarned: 800,
        avatarInitials: 'MJ',
      ),
      LeaderboardDriver(
        rank: 8,
        name: 'Karthik R',
        completedTrips: 30,
        bonusEarned: 600,
        avatarInitials: 'KR',
      ),
      LeaderboardDriver(
        rank: 9,
        name: 'Deepak Yadav',
        completedTrips: 28,
        bonusEarned: 500,
        avatarInitials: 'DY',
      ),
      LeaderboardDriver(
        rank: 10,
        name: 'Rohit Gupta',
        completedTrips: 26,
        bonusEarned: 400,
        avatarInitials: 'RG',
      ),
    ];
  }
}

