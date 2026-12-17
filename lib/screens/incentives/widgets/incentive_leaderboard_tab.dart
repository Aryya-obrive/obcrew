import 'package:flutter/material.dart';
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
    return Column(
      children: drivers.map((driver) {
        final isSelf = driver.isCurrentUser;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSelf ? const Color(0xFFE8F6F2) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelf
                  ? const Color(0xFF2A2720)
                  : const Color(0x38839D92),
              width: isSelf ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2A2720).withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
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

