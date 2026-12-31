import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary & Brand Palette (Synced with OBPARK)
  static const Color brandLime = Color(0xFFD5E24A);
  static const Color brandPrimary = Color(0xFFD5E24A);
  static const Color onBrandLime = Color(0xFF2A2720);
  static const Color brandContrast = Color(0xFF2A2720);
  static const Color brandTeal = Color(0xFF2A2720);
  static const Color primary = Color(0xFF2A2720);
  static const Color primaryDeep = Color(0xFF2A2720);
  static const Color primaryRich = Color(0xFF101817);
  static const Color primaryDark = Color(0xFF101817);
  static const Color primaryMedium = Color(0xFF2A2720);
  static const Color primaryLight = Color(0xFF2A2720);
  static const Color formCard = Color(0xFFEAF2EF);
  static const Color formBorder = Color(0xFFD5E1DC);
  static const Color secondarySurface = Color(0xFFEAF2EF);
  static const Color primarySoftBg = Color(0xFFEAF2EF);
  static const Color accentLime = Color(0xFFD5E24A);
  static const Color accentMint = Color(0xFFD5E24A);

  // Card & Background Colors
  static const Color background = Color(0xFFF8FAF5);
  static const Color scaffoldCanvas = Color(0xFFF8FAF5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color darkBackground = Color(0xFF101817);
  static const Color border = Color(0xFFA3B197);
  static const Color cardBorder = Color(0xFFA3B197);
  static const Color cardBorderSelected = Color(0xFF2A2720);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardBgSelected = Color(0xFFEAF2EF);

  // Frosted & Glass Surface Tokens
  static const Color frostedCardStart = Color(0xB8FFFFFF);
  static const Color frostedCardEnd = Color(0xDBEAF2EF);
  static const Color frostedCardBorder = Color(0xD6FFFFFF);
  static const Color frostedFieldFill = Color(0xFFFFFFFF);
  static const Color frostedDivider = Color(0x52839D92); // #839D92 @ 0.32

  /// Canonical Neumorphic Card / Search / Circle Button decoration (12px sharp edge).
  static BoxDecoration neumorphicDecoration({
    double radius = 12,
    bool isCircle = false,
    bool selected = false,
  }) {
    if (selected) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            brandPrimary.withValues(alpha: 0.20),
            Colors.white,
          ],
        ),
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(radius),
        border: Border.all(color: brandContrast, width: 1.6),
        boxShadow: [
          const BoxShadow(
            color: Colors.white,
            offset: Offset(-6, -6),
            blurRadius: 14,
          ),
          BoxShadow(
            color: const Color(0xFF1F2D2A).withValues(alpha: 0.12),
            offset: const Offset(6, 6),
            blurRadius: 14,
          ),
        ],
      );
    }

    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFF8FAF5), Color(0xFFECEFE8)],
      ),
      shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: isCircle ? null : BorderRadius.circular(radius),
      border: Border.all(
        color: Colors.white.withValues(alpha: 0.75),
        width: 1.0,
      ),
      boxShadow: [
        const BoxShadow(
          color: Colors.white,
          offset: Offset(-6, -6),
          blurRadius: 14,
        ),
        BoxShadow(
          color: const Color(0xFF1F2D2A).withValues(alpha: 0.12),
          offset: const Offset(6, 6),
          blurRadius: 14,
        ),
      ],
    );
  }

  /// Tactile Raised Tile decoration for Quick-action grids, spec cells & inputs.
  static BoxDecoration tactileTileDecoration({
    double radius = 10,
    bool selected = false,
  }) {
    return BoxDecoration(
      color: selected ? null : Colors.white,
      gradient: selected
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                brandPrimary.withValues(alpha: 0.20),
                Colors.white,
              ],
            )
          : null,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: selected ? brandContrast : Colors.white,
        width: selected ? 1.6 : 1.2,
      ),
      boxShadow: [
        const BoxShadow(
          color: Colors.white,
          offset: Offset(-4, -4),
          blurRadius: 10,
        ),
        BoxShadow(
          color: const Color(0xFF1F2D2A).withValues(alpha: 0.085),
          offset: const Offset(4, 5),
          blurRadius: 12,
        ),
      ],
    );
  }

  /// Claymorphic Card / Badge decoration for Profile menu rows, icon containers & banners.
  static BoxDecoration claymorphicDecoration({
    double radius = 14,
    bool isCircle = false,
  }) {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFFFF), Color(0xFFEFF2EB)],
      ),
      shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: isCircle ? null : BorderRadius.circular(radius),
      border: Border.all(color: Colors.white, width: 2.2),
      boxShadow: [
        const BoxShadow(
          color: Colors.white,
          offset: Offset(-4, -4),
          blurRadius: 10,
        ),
        BoxShadow(
          color: const Color(0xFF1F2D2A).withValues(alpha: 0.10),
          offset: const Offset(0, 12),
          blurRadius: 24,
        ),
        BoxShadow(
          color: const Color(0xFF1F2D2A).withValues(alpha: 0.05),
          offset: const Offset(0, 4),
          blurRadius: 8,
        ),
      ],
    );
  }

  /// Skeuomorphic CTA decoration for all primary lime action buttons.
  static BoxDecoration skeuomorphicCtaDecoration({
    double radius = 10,
  }) {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [brandLime, Color(0xFFC6D43B)],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: Colors.white.withValues(alpha: 0.55),
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: brandPrimary.withValues(alpha: 0.34),
          offset: const Offset(0, 6),
          blurRadius: 14,
        ),
        BoxShadow(
          color: textPrimary.withValues(alpha: 0.08),
          offset: const Offset(0, 3),
          blurRadius: 8,
        ),
      ],
    );
  }

  /// Borderless flat icon badge used inside neumorphic / claymorphic cards
  /// to prevent double-neumorphism (nested shadows or outlines).
  static BoxDecoration flatIconBadgeDecoration({
    bool isCircle = true,
    double radius = 10,
    Color? color,
  }) {
    return BoxDecoration(
      color: color ?? formCard,
      shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: isCircle ? null : BorderRadius.circular(radius),
    );
  }

  /// Recessed form card / input / summary well decoration (`#EAF2EF` + `1px` `#D5E1DC`).
  static BoxDecoration formCardDecoration({
    double radius = 10,
    Color? fillColor,
    Color? borderColor,
    double borderWidth = 1.0,
  }) {
    return BoxDecoration(
      color: fillColor ?? formCard,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? formBorder,
        width: borderWidth,
      ),
    );
  }

  /// High-contrast near-opaque popup card decoration for critical overlays
  /// (incoming job offers, OTP verification) where buttons and text must stay crisp.
  static BoxDecoration popupCardDecoration({
    double radius = 14,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFCFFFFFF),
          Color(0xFAF8FAF5),
        ],
      ),
      border: Border.all(
        color: formBorder,
        width: 1.4,
      ),
      boxShadow: [
        BoxShadow(
          color: textPrimary.withValues(alpha: 0.18),
          blurRadius: 28,
          offset: const Offset(0, 12),
        ),
        BoxShadow(
          color: Colors.white.withValues(alpha: 0.85),
          blurRadius: 4,
          offset: const Offset(0, -1),
        ),
      ],
    );
  }

  /// Liquid Glass popup & anchored menu decoration (paired with BackdropFilter sigma 20).
  static BoxDecoration liquidGlassDecoration({
    double radius = 15,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.5, 1.0],
        colors: [
          Colors.white.withValues(alpha: 0.46),
          Colors.white.withValues(alpha: 0.24),
          const Color(0xFFF2F5F3).withValues(alpha: 0.36),
        ],
      ),
      border: Border.all(
        color: Colors.white.withValues(alpha: 0.78),
        width: 1.15,
      ),
      boxShadow: [
        BoxShadow(
          color: textPrimary.withValues(alpha: 0.10),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  /// Canonical card/frosted decoration synced to sharp OBPARK geometry (12px default).
  static BoxDecoration frostedDecoration({
    double radius = 12,
    bool selected = false,
    double startAlpha = 0.72,
    double endAlpha = 0.86,
    Color? borderColor,
    double? borderWidth,
  }) {
    if (selected) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            brandLime.withValues(alpha: 0.20),
            Colors.white,
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? brandContrast,
          width: borderWidth ?? 1.6,
        ),
        boxShadow: [
          const BoxShadow(
            color: Colors.white,
            offset: Offset(-6, -6),
            blurRadius: 14,
          ),
          BoxShadow(
            color: const Color(0xFF1F2D2A).withValues(alpha: 0.12),
            offset: const Offset(6, 6),
            blurRadius: 14,
          ),
        ],
      );
    }

    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFF8FAF5), Color(0xFFECEFE8)],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? Colors.white.withValues(alpha: 0.75),
        width: borderWidth ?? 1.0,
      ),
      boxShadow: [
        const BoxShadow(
          color: Colors.white,
          offset: Offset(-6, -6),
          blurRadius: 14,
        ),
        BoxShadow(
          color: const Color(0xFF1F2D2A).withValues(alpha: 0.12),
          offset: const Offset(6, 6),
          blurRadius: 14,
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
