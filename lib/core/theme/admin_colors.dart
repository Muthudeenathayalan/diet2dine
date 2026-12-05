import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Diet2Dine Admin & Dietitian Portal — "Sage & Botanical Olive" Healthcare SaaS Palette
/// Scoped exclusively to the Admin & Dietitian Web Portal (`/care/*`, `/admin/*`)
/// while preserving the Warm Cream mobile app identity (`AppColors`).
///   Background: #F3F6F2
///   Cards / Surface: #FFFFFF
///   Primary: #3B6E52
///   Primary Hover: #2C543E
///   Secondary: #DCE8DC
///   Accent / Highlight: #E9E0D2
///   Text: #243129
///   Secondary Text: #5D6D62
///   Borders: #DCE3DA
class AdminColors {
  static const Color background = Color(0xFFF3F6F2);
  static const Color card = Color(0xFFFFFFFF);
  static const Color surface = card;
  static const Color primary = Color(0xFF3B6E52);
  static const Color primaryHover = Color(0xFF2C543E);
  static const Color primaryDeep = primaryHover; // AA contrast text/icons on soft sage
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFFDCE8DC);
  static const Color secondarySoft = Color(0xFFEAF2EA);
  static const Color accent = Color(0xFFE9E0D2);
  static const Color accentSoft = Color(0xFFF5F0E7);
  static const Color text = Color(0xFF243129);
  static const Color secondaryText = Color(0xFF5D6D62);
  static const Color border = Color(0xFFDCE3DA);

  // Backwards-compatible semantic names inside Admin Portal files
  static const Color backgroundLight = background;
  static const Color backgroundDark = background;
  static const Color surfaceLight = card;
  static const Color surfaceDark = card;
  static const Color textLight = text;
  static const Color textDark = text;
  static const Color textMain = text;
  static const Color secondaryTextLight = secondaryText;
  static const Color secondaryTextDark = secondaryText;
  static const Color textSecondary = secondaryText;
  static const Color borderLight = border;
  static const Color borderDark = border;
  static const Color selectedSurface = secondarySoft;
  static const Color selectedSurfaceLight = secondarySoft;
  static const Color selectedSurfaceDark = secondarySoft;
  static const Color peachSurface = accent;
  static const Color primaryLight = primary;
  static const Color primaryDark = primary;
  static const Color onPrimaryLight = onPrimary;
  static const Color accentWarm = primaryHover;

  // Clinical & Status Semantic Accents
  static const Color success = AppColors.success;
  static const Color successLight = Color(0xFFDCEBDD);
  static const Color successFill = successLight;
  static const Color error = AppColors.error;
  static const Color errorLight = Color(0xFFF2D9DD);
  static const Color criticalFill = errorLight;
  static const Color amber = AppColors.amber;
  static const Color amberLight = Color(0xFFF8E8C9);
  static const Color warningFill = amberLight;
  static const Color info = AppColors.info;
  static const Color infoLight = AppColors.infoLight;

  static const Color shadow = Color(0x10243129);
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0D243129),
      blurRadius: 16,
      offset: Offset(0, 4),
      spreadRadius: 0,
    ),
  ];
}
