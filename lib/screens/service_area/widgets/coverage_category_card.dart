import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/service_area_models.dart';

class CoverageCategoryCard extends StatelessWidget {
  final CoverageCategoryItem category;

  const CoverageCategoryCard({
    super.key,
    required this.category,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: AppColors.frostedDecoration(radius: 18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            category.icon,
            size: 22,
            color: const Color(0xFF2A2720),
          ),
          const SizedBox(height: 5),
          Text(
            category.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 9,
              color: Color(0xFF263431),
              fontWeight: FontWeight.w600,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

