import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/entities/partner_type.dart';
import 'liquid_glass_bottom_sheet.dart';

/// Bottom scroll clearance for tab bodies inside [MainShellScreen] so the
/// final card or action scrolls cleanly above the floating [ObcrewBottomNav].
double obcrewNavBottomPadding(BuildContext context, {double extra = 20}) {
  return MediaQuery.of(context).padding.bottom + 76 + extra;
}

/// Floating glassmorphic bottom navigation bar with a smooth sliding indicator.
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

  static const Color _selectedColor = Color(0xFF2A2720);
  static const Color _selectedPillColor = Color(0xFFD5E24A);
  static const Color _unselectedColor = Color(0xFF78857F);
  static const Duration _animDuration = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final isMechanic = partnerType == PartnerType.mechanic;
    final items = isMechanic ? _mechanicItems : _driverItems;
    final safeIndex = currentIndex.clamp(0, items.length - 1);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: ValueListenableBuilder<double>(
          valueListenable: obcrewNavMorphProgress,
          builder: (context, morph, child) {
            final t = morph.clamp(0.0, 1.0);
            final navOpacity = (1.0 - t * 3.5).clamp(0.0, 1.0);
            final borderColor = Color.lerp(
              Colors.white.withValues(alpha: 0.88),
              _selectedPillColor.withValues(alpha: 0.82),
              t,
            )!;
            return IgnorePointer(
              ignoring: t > 0.05,
              child: Opacity(
                opacity: navOpacity,
                child: Container(
                      height: 66,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2A2720)
                                .withValues(alpha: 0.14 * (1.0 - t)),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                stops: const [0.0, 0.48, 1.0],
                                colors: [
                                  Colors.white.withValues(alpha: 0.80),
                                  Colors.white.withValues(alpha: 0.58),
                                  const Color(0xFFEAF2EF)
                                      .withValues(alpha: 0.68),
                                ],
                              ),
                              border: Border.all(
                                color: borderColor,
                                width: 1.3,
                              ),
                            ),
                            child: child,
                          ),
                        ),
                      ),
                    ),
              ),
            );
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              final slotWidth = constraints.maxWidth / items.length;
              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Smooth sliding lime highlight pill
                  AnimatedPositioned(
                    duration: _animDuration,
                    curve: Curves.easeOutCubic,
                    left: slotWidth * safeIndex + 3,
                    top: 0,
                    bottom: 0,
                    width: slotWidth - 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            _selectedPillColor.withValues(alpha: 0.96),
                            _selectedPillColor.withValues(alpha: 0.82),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.65),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _selectedColor.withValues(alpha: 0.12),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Tab items row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (int i = 0; i < items.length; i++)
                        Expanded(
                          child: items[i].isEarningsCircle
                              ? _buildDriverEarningsItem(
                                  index: i,
                                  isSelected: safeIndex == i,
                                )
                              : _buildNavItem(
                                  index: i,
                                  label: items[i].label,
                                  icon: items[i].icon,
                                  activeIcon: items[i].activeIcon,
                                  isSelected: safeIndex == i,
                                ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  static const List<_NavTabSpec> _driverItems = [
    _NavTabSpec(
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    _NavTabSpec(
      label: 'Jobs',
      icon: Icons.work_outline_rounded,
      activeIcon: Icons.work_rounded,
    ),
    _NavTabSpec(
      label: 'My Trips',
      icon: Icons.format_list_bulleted_rounded,
      activeIcon: Icons.format_list_bulleted_rounded,
    ),
    _NavTabSpec(
      label: 'Earnings',
      icon: Icons.currency_rupee_rounded,
      activeIcon: Icons.currency_rupee_rounded,
      isEarningsCircle: true,
    ),
    _NavTabSpec(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  static const List<_NavTabSpec> _mechanicItems = [
    _NavTabSpec(
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    _NavTabSpec(
      label: 'Jobs',
      icon: Icons.work_outline_rounded,
      activeIcon: Icons.work_rounded,
    ),
    _NavTabSpec(
      label: 'Billing',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
    ),
    _NavTabSpec(
      label: 'Earnings',
      icon: Icons.currency_rupee_rounded,
      activeIcon: Icons.currency_rupee_rounded,
    ),
    _NavTabSpec(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData activeIcon,
    required bool isSelected,
  }) {
    final color = isSelected ? _selectedColor : _unselectedColor;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap(index);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: isSelected ? 1.08 : 1.0,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutBack,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                isSelected ? activeIcon : icon,
                key: ValueKey('${index}_$isSelected'),
                color: color,
                size: 23,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
              child: Text(label, maxLines: 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriverEarningsItem({
    required int index,
    required bool isSelected,
  }) {
    final color = isSelected ? _selectedColor : _unselectedColor;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap(index);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: isSelected ? 1.08 : 1.0,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: _animDuration,
              curve: Curves.easeOutCubic,
              width: 23,
              height: 23,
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
                  color: isSelected ? _selectedPillColor : _unselectedColor,
                  height: 1.1,
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
              child: const Text('Earnings', maxLines: 1),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTabSpec {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isEarningsCircle;

  const _NavTabSpec({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.isEarningsCircle = false,
  });
}
