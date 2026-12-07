import 'package:flutter/material.dart';

/// Diet2Dine Mineral Ivory & Emerald Pine Healthcare Palette Tokens
/// Clean, high-contrast botanical design unifying Mobile & Web Portal:
///   Mineral off-white (background): #F6F8F7
///   Card surface: #FFFFFF
///   Mint highlight (selected surface): #EAF5EF
///   Botanical Pine (primary): #1F5E43
///   Clinical Emerald (accent): #10B981
///   Main text: #141D18
///   Secondary text: #5F6D65
///   Border: #E3E8E5
class AppColors {
  // Brand Light Tokens (Canonical Palette)
  static const Color backgroundLight = Color(0xFFF6F8F7); // Mineral off-white
  static const Color surfaceLight = Color(0xFFFFFFFF); // Pure card surface
  static const Color textLight = Color(0xFF141D18); // Deep charcoal-green
  static const Color secondaryTextLight = Color(0xFF5F6D65); // Slate sage
  static const Color borderLight = Color(0xFFE3E8E5); // Crisp cool border
  static const Color selectedSurfaceLight = Color(0xFFEAF5EF); // Soft mint highlight
  static const Color primaryLight = Color(0xFF1F5E43); // Deep botanical pine
  static const Color onPrimaryLight = Color(0xFFFFFFFF); // Crisp white on pine
  static const Color decorativeTintLight = Color(0xFFB7DEC9); // Soft botanical tint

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
  static const Color accentWarm = Color(0xFF10B981);

  // Clinical & Status Semantic Accents
  static const Color success = Color(0xFF10B981); // Vibrant clinical emerald
  static const Color successLight = Color(0xFFECFDF5);
  static const Color streakAccent = Color(0xFFD97706); // Warm amber streak
  static const Color streakCard = Color(0xFFECFDF5); // Soft mint tint
  static const Color streakCardDark = Color(0xFFECFDF5);
  static const Color error = Color(0xFFB3261E); // Accessible crimson
  static const Color errorLight = Color(0xFFFDECEA);
  static const Color amber = Color(0xFFD97706); // Warm amber for tips/alerts
  static const Color amberLight = Color(0xFFFEF3C7);
  static const Color info = Color(0xFF0284C7);
  static const Color infoLight = Color(0xFFEFF6FF);

  // Clean Charcoal Shadows
  static const Color shadow = Color(0x0D141D18);
  static const Color shadowStrong = Color(0x1C141D18);

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0A141D18),
      blurRadius: 16,
      offset: Offset(0, 4),
      spreadRadius: 0,
    ),
  ];

  static const List<BoxShadow> plateShadow = [
    BoxShadow(
      color: Color(0x16141D18),
      blurRadius: 24,
      offset: Offset(0, 8),
      spreadRadius: 2,
    ),
  ];

  static const List<BoxShadow> buttonShadow = [
    BoxShadow(color: Color(0x221F5E43), blurRadius: 14, offset: Offset(0, 5)),
  ];
}
