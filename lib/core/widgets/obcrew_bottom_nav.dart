import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/entities/partner_type.dart';
import '../theme/app_colors.dart';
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
            // IMPORTANT: Do NOT wrap the navbar in RepaintBoundary or an
            // active Opacity saveLayer when t == 0, otherwise
            // _RenderBlendMask's BlendMode.difference blends against a
            // transparent offscreen layer instead of the scrolling body below.
            final bar = SizedBox(
              height: 64,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.textPrimary.withValues(alpha: 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Layer 1: Transparent blurred glass shell
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.white.withValues(alpha: 0.05),
                                Colors.transparent,
                                Colors.white.withValues(alpha: 0.06),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.65),
                              width: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Layer 2: Sliding lime pill + reactive BlendMode.difference tabs
                    if (child != null) child,
                  ],
                ),
              ),
            );

            return IgnorePointer(
              ignoring: t > 0.05,
              child: navOpacity < 1.0
                  ? Opacity(opacity: navOpacity, child: bar)
                  : bar,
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
                    top: 6,
                    bottom: 6,
                    left: safeIndex * slotWidth + 4,
                    width: slotWidth - 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.brandPrimary.withValues(alpha: 0.96),
                            AppColors.brandPrimary.withValues(alpha: 0.82),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.65),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.brandPrimary.withValues(alpha: 0.25),
                            blurRadius: 8,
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
                          child: _buildNavItem(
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
    final itemColor = isSelected ? AppColors.brandContrast : Colors.black;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap(index);
      },
      child: Center(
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
                  color: itemColor,
                  size: 22,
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
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: itemColor,
                ),
                child: Text(label, maxLines: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavTabSpec {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _NavTabSpec({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}
