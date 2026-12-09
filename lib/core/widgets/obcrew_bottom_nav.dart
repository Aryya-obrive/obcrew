import 'package:flutter/material.dart';
import '../../domain/entities/partner_type.dart';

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

  static const Color _selectedColor = Color(0xFF074139);
  static const Color _unselectedColor = Color(0xFF757575);

  @override
  Widget build(BuildContext context) {
    final isMechanic = partnerType == PartnerType.mechanic;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: Color(0xFFBDBDBD), width: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: isMechanic ? _buildMechanicRow() : _buildDriverRow(),
        ),
      ),
    );
  }

  // ── Driver: 5 Tabs ────────────────────────────────────────────────────────
  Widget _buildDriverRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.center,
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
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.center,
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
    final color = isSelected ? _selectedColor : _unselectedColor;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSelected ? activeIcon : icon,
            color: color,
            size: 26,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Microgramma',
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriverEarningsItem({required int index}) {
    final isSelected = currentIndex == index;
    final color = isSelected ? _selectedColor : _unselectedColor;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: isSelected ? _selectedColor : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: color,
                width: 1.6,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              '₹',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : _unselectedColor,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Earnings',
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Microgramma',
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
