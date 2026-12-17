import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import 'gift_box_artwork.dart';

class IncentiveHeroBanner extends StatelessWidget {
  const IncentiveHeroBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: AppColors.primaryBannerGradient,
        boxShadow: AppColors.primaryCardShadow,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left Text Column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Drive More.\nEarn More.',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                    height: 1.25,
                    letterSpacing: 0.2,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Complete trips and unlock\nexciting incentives!',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    color: Color(0xFF2A2720),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),

          // Right 3D Gift Box Visual
          const GiftBoxArtwork(size: 88),
        ],
      ),
    );
  }
}

