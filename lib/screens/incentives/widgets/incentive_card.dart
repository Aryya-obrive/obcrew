import 'package:flutter/material.dart';
import '../../../domain/entities/incentive_models.dart';

class IncentiveCard extends StatelessWidget {
  final IncentiveBonus bonus;

  const IncentiveCard({
    super.key,
    required this.bonus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0x38839D92),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        children: [
          // Top row: Empty left, "Upcoming" badge on right
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  bonus.badgeText,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF23865A),
                  ),
                ),
              ),
            ],
          ),

          // Center Icon: Briefcase in soft mint circle
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Color(0x38839D92),
              shape: BoxShape.circle,
            ),
            child: Icon(
              bonus.icon,
              color: const Color(0xFF2A2720),
              size: 24,
            ),
          ),
          const SizedBox(height: 12),

          // Title
          Text(
            bonus.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 6),

          // Description
          Text(
            bonus.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 10.5,
              color: Color(0xFF78857F),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),

          // Either Progress Bar OR Rank Pill
          if (bonus.hasProgressBar) ...[
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: 8,
                      child: LinearProgressIndicator(
                        value: bonus.progressRatio,
                        backgroundColor: const Color(0x38839D92),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF2A2720),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  bonus.progressFraction,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF263431),
                  ),
                ),
              ],
            ),
          ] else if (bonus.rankText != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F6F2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.work_outline_rounded,
                    size: 15,
                    color: Color(0xFF2A2720),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    bonus.rankText!,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF263431),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

