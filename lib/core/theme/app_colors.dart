import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary & Brand Palette
  static const Color primary = Color(0xFF1A817F);
  static const Color primaryDeep = Color(0xFF1A817F);
  static const Color primaryRich = Color(0xFF1A817F);
  static const Color primaryDark = Color(0xFF1A817F);
  static const Color primaryMedium = Color(0xFF1A817F);
  static const Color primaryLight = Color(0xFF1A817F);
  static const Color primarySoftBg = Color(0xFFEAF5F4);
  static const Color accentMint = Color(0xFF2DD4BF);

  // Card & Background Colors
  static const Color background = Color(0xFFFFFFFF);
  static const Color scaffoldCanvas = Color(0xFFF7FAF9);
  static const Color cardBorder = Color(0xFFD6EAE6);
  static const Color cardBorderSelected = Color(0xFF1A817F);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardBgSelected = Color(0xFFF4FAF9);

  // Badge & Interactive Highlights
  static const Color iconBadgeBg = Color(0xFFEAF5F4);
  static const Color iconColor = Color(0xFF1A817F);
  static const Color checkmarkGreen = Color(0xFF1A817F);
  static const Color stepActive = Color(0xFF1A817F);
  static const Color stepInactive = Color(0xFFE5E7EB);
  static const Color stepTextInactive = Color(0xFF9CA3AF);

  // Banner & Watermark
  static const Color noticeBannerBg = Color(0xFFF2F8F5);
  static const Color noticeShieldBg = Color(0xFFE5F3ED);
  static const Color watermarkGreen = Color(0xFFEBF6F1);
  static const Color watermarkShield = Color(0xFFD2EDE2);

  // Typography Colors
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textBrandMuted = Color(0xFF52706E);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);

  // Reusable Gradients & Shadows
  static const LinearGradient primaryBannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryDeep],
  );

  static const LinearGradient richBannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryDeep, primaryRich],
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
