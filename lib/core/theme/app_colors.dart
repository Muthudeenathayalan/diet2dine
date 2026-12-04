import 'package:flutter/material.dart';

/// Diet2Dine Warm Cream & Terracotta Healthcare SaaS Palette Tokens
/// Light-only design system for senior readability and clinical clarity:
///   Warm cream (background): #FFF8F1
///   Card surface: #FFFDFA
///   Peach (selected surface): #FAE8DC
///   Terracotta (primary): #A63E27
///   Main text: #3C2E27
///   Secondary text: #6E5B50
///   Border: #E8D9CD
class AppColors {
  // Brand Light Tokens (Canonical Palette)
  static const Color backgroundLight = Color(0xFFFFF8F1); // Warm cream
  static const Color surfaceLight = Color(0xFFFFFDFA); // Card surface
  static const Color textLight = Color(0xFF3C2E27); // Main text
  static const Color secondaryTextLight = Color(0xFF6E5B50); // Secondary text
  static const Color borderLight = Color(0xFFE8D9CD); // Warm border
  static const Color selectedSurfaceLight = Color(0xFFFAE8DC); // Peach highlight
  static const Color primaryLight = Color(0xFFA63E27); // Terracotta
  static const Color onPrimaryLight = Color(0xFFFFFDFA); // Cream white on terracotta
  static const Color decorativeTintLight = Color(0xFFE6B5A3); // Soft terracotta tint

  // Backwards-compatible aliases (dark theme removed — mapped strictly to light palette)
  static const Color backgroundDark = backgroundLight;
  static const Color surfaceDark = surfaceLight;
  static const Color textDark = textLight;
  static const Color secondaryTextDark = secondaryTextLight;
  static const Color borderDark = borderLight;
  static const Color selectedSurfaceDark = selectedSurfaceLight;
  static const Color primaryDark = primaryLight;
  static const Color onPrimaryDark = onPrimaryLight;
  static const Color decorativeTintDark = decorativeTintLight;

  // Common Semantic Aliases
  static const Color background = backgroundLight;
  static const Color surface = surfaceLight;
  static const Color card = surfaceLight;
  static const Color textMain = textLight;
  static const Color textSecondary = secondaryTextLight;
  static const Color border = borderLight;
  static const Color selectedSurface = selectedSurfaceLight;
  static const Color primary = primaryLight;
  static const Color onPrimary = onPrimaryLight;
  static const Color decorativeTint = decorativeTintLight;
  static const Color peachSurface = selectedSurfaceLight;
  static const Color accentGold = amber;
  static const Color accentWarm = Color(0xFFC96845);

  // Clinical & Status Semantic Accents
  static const Color success = Color(0xFF2D6A4F); // Clinical sage green
  static const Color successLight = Color(0xFFE6F4EA);
  static const Color streakAccent = Color(0xFFA63E27); // Terracotta streak
  static const Color streakCard = Color(0xFFFAE8DC); // Peach tint
  static const Color streakCardDark = Color(0xFFFAE8DC);
  static const Color error = Color(0xFFB3261E); // Accessible crimson
  static const Color errorLight = Color(0xFFFDECEA);
  static const Color amber = Color(0xFFD97706); // Warm amber for tips/alerts
  static const Color amberLight = Color(0xFFFEF3C7);
  static const Color info = Color(0xFF1D4ED8);
  static const Color infoLight = Color(0xFFEFF6FF);

  // Warm Brown Shadows
  static const Color shadow = Color(0x123C2E27);
  static const Color shadowStrong = Color(0x243C2E27);

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0E3C2E27),
      blurRadius: 16,
      offset: Offset(0, 4),
      spreadRadius: 0,
    ),
  ];

  static const List<BoxShadow> plateShadow = [
    BoxShadow(
      color: Color(0x1C3C2E27),
      blurRadius: 24,
      offset: Offset(0, 8),
      spreadRadius: 2,
    ),
  ];

  static const List<BoxShadow> buttonShadow = [
    BoxShadow(color: Color(0x24A63E27), blurRadius: 14, offset: Offset(0, 5)),
  ];
}
