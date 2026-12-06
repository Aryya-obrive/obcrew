import 'package:flutter/material.dart';

enum IncentiveFilterTab {
  active,
  history,
  leaderboard,
}

class IncentiveBonus {
  final String id;
  final String title;
  final String description;
  final String badgeText;
  final double rewardAmount;
  final int currentProgress;
  final int targetProgress;
  final String? rankText; // e.g. "Your Rank: #6"
  final bool hasProgressBar;
  final IconData icon;

  const IncentiveBonus({
    required this.id,
    required this.title,
    required this.description,
    this.badgeText = 'Upcoming',
    required this.rewardAmount,
    this.currentProgress = 0,
    this.targetProgress = 0,
    this.rankText,
    this.hasProgressBar = false,
    this.icon = Icons.work_outline_rounded,
  });

  double get progressRatio {
    if (targetProgress <= 0) return 0.0;
    return (currentProgress / targetProgress).clamp(0.0, 1.0);
  }

  String get progressFraction => '$currentProgress/$targetProgress';
}

class IncentiveHistoryItem {
  final String id;
  final String title;
  final String date;
  final double amount;
  final bool isPaid;

  const IncentiveHistoryItem({
    required this.id,
    required this.title,
    required this.date,
    required this.amount,
    this.isPaid = true,
  });

  String get formattedAmount => '+₹ ${amount.toStringAsFixed(0)}';
}

class LeaderboardDriver {
  final int rank;
  final String name;
  final int completedTrips;
  final double bonusEarned;
  final bool isCurrentUser;
  final String avatarInitials;

  const LeaderboardDriver({
    required this.rank,
    required this.name,
    required this.completedTrips,
    required this.bonusEarned,
    this.isCurrentUser = false,
    required this.avatarInitials,
  });
}

