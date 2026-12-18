import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary & Brand Palette
  static const Color brandLime = Color(0xFFD5E24A);
  static const Color onBrandLime = Color(0xFF2A2720);
  static const Color brandTeal = Color(0xFF2A2720);
  static const Color primary = Color(0xFF2A2720);
  static const Color primaryDeep = Color(0xFF2A2720);
  static const Color primaryRich = Color(0xFF101817);
  static const Color primaryDark = Color(0xFF101817);
  static const Color primaryMedium = Color(0xFF2A2720);
  static const Color primaryLight = Color(0xFF2A2720);
  static const Color secondarySurface = Color(0xFF839D92);
  static const Color primarySoftBg = Color(0x38839D92);
  static const Color accentLime = Color(0xFFD5E24A);
  static const Color accentMint = Color(0xFFD5E24A);

  // Card & Background Colors
  static const Color background = Color(0xFFFFFFFF);
  static const Color scaffoldCanvas = Color(0xFFD0DDD4);
  static const Color darkBackground = Color(0xFF101817);
  static const Color cardBorder = Color(0xFFA3B197);
  static const Color cardBorderSelected = Color(0xFF2A2720);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardBgSelected = Color(0x38839D92);

  // Frosted Sage-Glass Surface Tokens (Home & App-Wide Cards)
  static const Color frostedCardStart = Color(0xB8FFFFFF); // white @ 0.72
  static const Color frostedCardEnd = Color(0xDBEAF2EF); // #EAF2EF @ 0.86
  static const Color frostedCardBorder = Color(0xD6FFFFFF); // white @ 0.84
  static const Color frostedFieldFill = Color(0xA6FFFFFF); // white @ 0.65
  static const Color frostedDivider = Color(0x52839D92); // #839D92 @ 0.32

  /// Canonical sage-frosted card decoration matching the Home dashboard.
  static BoxDecoration frostedDecoration({
    double radius = 20,
    bool selected = false,
    double startAlpha = 0.72,
    double endAlpha = 0.86,
    Color? borderColor,
    double? borderWidth,
  }) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: selected
            ? [
                brandLime.withValues(alpha: 0.22),
                Colors.white.withValues(alpha: 0.84),
              ]
            : [
                Colors.white.withValues(alpha: startAlpha),
                const Color(0xFFEAF2EF).withValues(alpha: endAlpha),
              ],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ??
            (selected
                ? brandTeal
                : Colors.white.withValues(alpha: 0.84)),
        width: borderWidth ?? (selected ? 1.6 : 1.1),
      ),
      boxShadow: [
        BoxShadow(
          color: textPrimary.withValues(alpha: selected ? 0.10 : 0.06),
          blurRadius: selected ? 18 : 16,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  // Semantic Status Colors
  static const Color success = Color(0xFF23865A);
  static const Color warning = Color(0xFFE99A35);
  static const Color error = Color(0xFFD94B45);

  // Badge & Interactive Highlights
  static const Color iconBadgeBg = Color(0x38839D92);
  static const Color iconColor = Color(0xFF2A2720);
  static const Color checkmarkGreen = Color(0xFF23865A);
  static const Color stepActive = Color(0xFF2A2720);
  static const Color stepInactive = Color(0xFFA3B197);
  static const Color stepTextInactive = Color(0xFF78857F);

  // Banner & Watermark
  static const Color noticeBannerBg = Color(0x38839D92);
  static const Color noticeShieldBg = Color(0x38839D92);
  static const Color watermarkGreen = Color(0x38839D92);
  static const Color watermarkShield = Color(0xFFA3B197);

  // Typography Colors
  static const Color textPrimary = Color(0xFF263431);
  static const Color textSecondary = Color(0xFF78857F);
  static const Color textBrandMuted = Color(0xFF78857F);
  static const Color textMuted = Color(0xFF78857F);
  static const Color textLight = Color(0xFF78857F);

  // Reusable Gradients & Shadows
  static const LinearGradient primaryBannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandLime, Color(0xFFC6D43B)],
  );

  static const LinearGradient richBannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandLime, Color(0xFFCAD840), Color(0xFFBAC930)],
  );

  static final List<BoxShadow> primaryCardShadow = [
    BoxShadow(
      color: primary.withValues(alpha: 0.24),
      blurRadius: 14,
      offset: const Offset(0, 6),
    ),
  ];

  static final List<BoxShadow> subtleCardShadow = [
    BoxShadow(
      color: primary.withValues(alpha: 0.05),
      blurRadius: 10,
      offset: const Offset(0, 3),
    ),
  ];
}
