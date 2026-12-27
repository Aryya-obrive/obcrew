import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'obcrew_pressable.dart';

/// Standard OBPARK-synced utility AppBar featuring `40x40` circular neumorphic
/// back & action buttons and a centered `HelveticaNeue` title on `#F4F6F5`.
class UtilityAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final bool showBackButton;

  const UtilityAppBar({
    super.key,
    required this.title,
    this.onBack,
    this.actions,
    this.showBackButton = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            if (showBackButton)
              NeumorphicCircleButton(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: onBack ?? () => Navigator.of(context).maybePop(),
              )
            else
              const SizedBox(width: 40),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brandContrast,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            if (actions != null && actions!.isNotEmpty)
              Row(mainAxisSize: MainAxisSize.min, children: actions!)
            else
              const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }
}

/// 40x40 circular neumorphic header action button (Back / Support / Filter / History).
class NeumorphicCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final int badgeCount;
  final double iconSize;

  const NeumorphicCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.badgeCount = 0,
    this.iconSize = 19,
  });

  @override
  Widget build(BuildContext context) {
    return ObcrewPressable(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: AppColors.neumorphicDecoration(isCircle: true),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: iconSize,
              color: AppColors.brandContrast,
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              top: 2,
              right: 2,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
