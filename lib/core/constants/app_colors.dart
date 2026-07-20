import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF5B5FEF);
  static const Color primaryDark = Color(0xFF3730A3);
  static const Color primaryLight = Color(0xFFE8E9FF);
  static const Color primarySoft = Color(0xFFF4F4FF);

  static const Color secondary = Color(0xFF7C3AED);
  static const Color secondaryLight = Color(0xFFEDE9FE);

  static const Color accent = Color(0xFF06B6D4);
  static const Color accentLight = Color(0xFFCFFAFE);

  // Brand gradients
  static const List<Color> brandGradient = [
    Color(0xFF3730A3),
    Color(0xFF5B5FEF),
    Color(0xFF7C3AED),
  ];

  static const List<Color> studentGradient = [
    Color(0xFF2563EB),
    Color(0xFF5B5FEF),
    Color(0xFF7C3AED),
  ];

  static const List<Color> darkGradient = [
    Color(0xFF0B1020),
    Color(0xFF111936),
    Color(0xFF1F2357),
  ];

  // Roles
  static const Color student = Color(0xFF4F6CF7);
  static const Color teacher = Color(0xFF0F9F7A);

  // Subjects
  static const Color physics = Color(0xFF7C3AED);
  static const Color chemistry = Color(0xFFF97316);
  static const Color biology = Color(0xFF16A34A);

  static const Color physicsSoft = Color(0xFFF1EAFE);
  static const Color chemistrySoft = Color(0xFFFFF0E6);
  static const Color biologySoft = Color(0xFFEAF8EE);

  // Light theme surfaces
  static const Color background = Color(0xFFF6F7FC);
  static const Color backgroundAlt = Color(0xFFF0F3FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFF7F8FC);
  static const Color surfaceMuted = Color(0xFFEEF1F7);

  // Dark theme surfaces
  static const Color darkBackground = Color(0xFF080C18);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkSurfaceSoft = Color(0xFF182033);
  static const Color darkSurfaceMuted = Color(0xFF202A3F);

  // Text
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF5F6B7A);
  static const Color textLight = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFFB1BAC7);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  // Status
  static const Color success = Color(0xFF22C55E);
  static const Color successSoft = Color(0xFFEAFBF0);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFFF7E3);

  static const Color error = Color(0xFFEF4444);
  static const Color errorSoft = Color(0xFFFFEDED);

  static const Color info = Color(0xFF0EA5E9);
  static const Color infoSoft = Color(0xFFE8F7FE);

  // UI
  static const Color border = Color(0xFFE3E8F0);
  static const Color borderStrong = Color(0xFFD3DAE5);
  static const Color divider = Color(0xFFE6EAF0);

  static const Color darkBorder = Color(0xFF28334A);
  static const Color darkDivider = Color(0xFF243047);

  static const Color shadow = Color(0x140F172A);
  static const Color shadowStrong = Color(0x260F172A);

  // Glass and overlays
  static const Color glassLight = Color(0xCCFFFFFF);
  static const Color glassDark = Color(0xB3141B2D);
  static const Color overlayDark = Color(0x99000000);

  // Decorative science accents
  static const Color scienceBlue = Color(0xFF60A5FA);
  static const Color sciencePurple = Color(0xFFA78BFA);
  static const Color scienceCyan = Color(0xFF22D3EE);
  static const Color scienceGreen = Color(0xFF4ADE80);
  static const Color scienceOrange = Color(0xFFFB923C);
}