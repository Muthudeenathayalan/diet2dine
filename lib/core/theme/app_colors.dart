import 'package:flutter/material.dart';

/// Focus Plate Approved Color Palette Tokens
/// Light:
///   background: #F7F3FF
///   surface: #FFFDFF
///   text: #382E4B
///   secondary text: #70617F
///   border: #E3D8EF
///   selected surface: #EADDF7
///   primary: #6E4792
///   on-primary: #FFFAFF
///   decorative tint: #CAB0E2
///
/// Dark:
///   background: #252031
///   surface: #342C41
///   text: #F7EDFF
///   secondary text: #CCB8DC
///   border: #5C4C6E
///   selected surface: #4C3963
///   primary: #E3C2FF
///   on-primary: #3D205A
class AppColors {
  // Light Tokens (Default)
  static const Color backgroundLight = Color(0xFFF7F3FF); // Pale lavender
  static const Color surfaceLight = Color(0xFFFFFDFF); // Soft white
  static const Color textLight = Color(0xFF382E4B); // Deep slate purple
  static const Color secondaryTextLight = Color(
    0xFF70617F,
  ); // Muted lavender grey
  static const Color borderLight = Color(0xFFE3D8EF); // Soft lavender border
  static const Color selectedSurfaceLight = Color(
    0xFFEADDF7,
  ); // Subtle lavender highlight
  static const Color primaryLight = Color(0xFF6E4792); // Regal warm purple
  static const Color onPrimaryLight = Color(0xFFFFFAFF); // Pure light off-white
  static const Color decorativeTintLight = Color(
    0xFFCAB0E2,
  ); // Lilac decorative accent

  // Dark Tokens
  static const Color backgroundDark = Color(0xFF252031); // Deep night violet
  static const Color surfaceDark = Color(0xFF342C41); // Elevated night surface
  static const Color textDark = Color(0xFFF7EDFF); // Soft luminous lavender
  static const Color secondaryTextDark = Color(0xFFCCB8DC); // Lavender grey
  static const Color borderDark = Color(
    0xFF5C4C6E,
  ); // Subtle dark purple border
  static const Color selectedSurfaceDark = Color(
    0xFF4C3963,
  ); // Rich purple highlight
  static const Color primaryDark = Color(0xFFE3C2FF); // Soft glowing lilac
  static const Color onPrimaryDark = Color(0xFF3D205A); // Deep contrast purple
  static const Color decorativeTintDark = Color(0xFF6E4792);

  // Common Aliases mapped to current Light Palette for backwards compatibility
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
  static const Color accentWarm = amber;

  // Semantic Accents (strictly NO green backgrounds or green action buttons)
  static const Color success = Color(0xFF6E4792); // Brand purple checkmarks
  static const Color successLight = Color(0xFFEADDF7);
  static const Color streakAccent = Color(0xFF8F58B8); // Warm amethyst
  static const Color streakCard = Color(0xFFF1E6FA); // Soft amethyst tint
  static const Color streakCardDark = Color(0xFF3B2E4E);
  static const Color error = Color(0xFFB3394E); // Accessible crimson
  static const Color errorLight = Color(0xFFFDE8EC);
  static const Color amber = Color(0xFFD9822B); // Warm amber for tips
  static const Color amberLight = Color(0xFFFDF3E7);

  // Shadows
  static const Color shadow = Color(0x12382E4B);
  static const Color shadowStrong = Color(0x28382E4B);

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0F382E4B),
      blurRadius: 18,
      offset: Offset(0, 6),
      spreadRadius: 0,
    ),
  ];

  static const List<BoxShadow> plateShadow = [
    BoxShadow(
      color: Color(0x1E382E4B),
      blurRadius: 28,
      offset: Offset(0, 10),
      spreadRadius: 2,
    ),
  ];

  static const List<BoxShadow> buttonShadow = [
    BoxShadow(color: Color(0x246E4792), blurRadius: 16, offset: Offset(0, 6)),
  ];
}
