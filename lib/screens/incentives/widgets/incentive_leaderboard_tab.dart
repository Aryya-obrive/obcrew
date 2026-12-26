import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/incentive_models.dart';

class IncentiveLeaderboardTab extends StatelessWidget {
  final List<LeaderboardDriver> drivers;

  const IncentiveLeaderboardTab({
    super.key,
    required this.drivers,
  });

  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:
        return const Color(0xFFE99A35);
      case 2:
        return const Color(0xFF78857F);
      case 3:
        return const Color(0xFFE99A35);
      default:
        return const Color(0xFF2A2720);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (drivers.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        decoration: AppColors.frostedDecoration(radius: 20),
        child: const Column(
          children: [
            Icon(
              Icons.leaderboard_rounded,
              size: 36,
              color: Color(0xFF78857F),
            ),
            SizedBox(height: 10),
            Text(
              'Leaderboard coming soon',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2A2720),
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Live partner rankings will appear here once enabled.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 12,
                color: Color(0xFF78857F),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: drivers.map((driver) {
        final isSelf = driver.isCurrentUser;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: AppColors.frostedDecoration(
            radius: 18,
            selected: isSelf,
          ),
          child: Row(
            children: [
              // Rank Number / Badge
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isSelf
                      ? const Color(0xFF2A2720)
                      : _getRankColor(driver.rank).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '#${driver.rank}',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isSelf ? Colors.white : _getRankColor(driver.rank),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Avatar Initials
              CircleAvatar(
                radius: 16,
                backgroundColor: isSelf
                    ? const Color(0xFF2A2720)
                    : const Color(0xFFA3B197),
                child: Text(
                  driver.avatarInitials,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Driver Name & Completed Trips
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      driver.name,
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 14,
                        fontWeight: isSelf ? FontWeight.w900 : FontWeight.w700,
                        color: isSelf
                            ? const Color(0xFF2A2720)
                            : const Color(0xFF263431),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${driver.completedTrips} trips this month',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 9.5,
                        color: Color(0xFF78857F),
                      ),
                    ),
                  ],
                ),
              ),

              // Bonus Earned
              Text(
                '₹ ${driver.bonusEarned.toStringAsFixed(0)}',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isSelf
                      ? const Color(0xFF2A2720)
                      : const Color(0xFF2A2720),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

