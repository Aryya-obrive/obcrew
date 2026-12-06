import 'package:flutter/material.dart';
import '../../domain/entities/partner_type.dart';
import '../theme/app_colors.dart';

/// Standard bottom navigation bar used consistently across OBCREW.
/// Adaptable based on [PartnerType]:
/// - Driver (5 Tabs): Home (0), Jobs (1), My Trips (2), Earnings (3), Profile (4).
/// - Mechanic (5 Tabs): Home (0), Jobs (1), Billing (2), Earnings (3), Profile (4).
class ObcrewBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final PartnerType partnerType;

  const ObcrewBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.partnerType = PartnerType.driver,
  });

  @override
  Widget build(BuildContext context) {
    final isMechanic = partnerType == PartnerType.mechanic;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: AppColors.cardBorder, width: 0.9),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: isMechanic ? _buildMechanicRow() : _buildDriverRow(),
        ),
      ),
    );
  }

  // ── Driver: 5 Tabs ────────────────────────────────────────────────────────
  Widget _buildDriverRow() {
    return Row(
      children: [
        Expanded(
          child: _buildNavItem(
            index: 0,
            label: 'Home',
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
          ),
        ),
        Expanded(
          child: _buildNavItem(
            index: 1,
            label: 'Jobs',
            icon: Icons.work_outline_rounded,
            activeIcon: Icons.work_rounded,
          ),
        ),
        Expanded(
          child: _buildNavItem(
            index: 2,
            label: 'My Trips',
            icon: Icons.format_list_bulleted_rounded,
            activeIcon: Icons.format_list_bulleted_rounded,
          ),
        ),
        Expanded(
          child: _buildDriverEarningsItem(index: 3),
        ),
        Expanded(
          child: _buildNavItem(
            index: 4,
            label: 'Profile',
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
          ),
        ),
      ],
    );
  }

  // ── Mechanic: 5 Tabs ──────────────────────────────────────────────────────
  Widget _buildMechanicRow() {
    return Row(
      children: [
        Expanded(
          child: _buildNavItem(
            index: 0,
            label: 'Home',
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
          ),
        ),
        Expanded(
          child: _buildNavItem(
            index: 1,
            label: 'Jobs',
            icon: Icons.work_outline_rounded,
            activeIcon: Icons.work_rounded,
          ),
        ),
        Expanded(
          child: _buildNavItem(
            index: 2,
            label: 'Billing',
            icon: Icons.receipt_long_rounded,
            activeIcon: Icons.receipt_long_rounded,
          ),
        ),
        Expanded(
          child: _buildNavItem(
            index: 3,
            label: 'Earnings',
            icon: Icons.bar_chart_rounded,
            activeIcon: Icons.bar_chart_rounded,
          ),
        ),
        Expanded(
          child: _buildNavItem(
            index: 4,
            label: 'Profile',
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
          ),
        ),
      ],
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData activeIcon,
  }) {
    final isSelected = currentIndex == index;
    final color = isSelected ? AppColors.primary : AppColors.textMuted;

    return InkWell(
      onTap: () => onTap(index),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primarySoftBg : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isSelected ? activeIcon : icon,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: 'Michroma',
                  fontSize: 9,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDriverEarningsItem({required int index}) {
    final isSelected = currentIndex == index;
    final color = isSelected ? AppColors.primary : AppColors.textMuted;

    return InkWell(
      onTap: () => onTap(index),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primarySoftBg : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                width: 21,
                height: 21,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.textMuted,
                    width: 1.4,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '₹',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : AppColors.textMuted,
                    height: 1.1,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Earnings',
                maxLines: 1,
                style: TextStyle(
                  fontFamily: 'Michroma',
                  fontSize: 9,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
