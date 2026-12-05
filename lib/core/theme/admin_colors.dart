import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Diet2Dine Admin & Dietitian Portal — "Lavender Serenity" Healthcare SaaS Palette
/// Scoped exclusively to the Admin & Dietitian Web Portal (`/care/*`, `/admin/*`)
/// while preserving the Warm Cream mobile app identity (`AppColors`).
///   Background: #F5F1F8
///   Cards / Surface: #FFFFFF
///   Primary: #88739F
///   Primary Hover: #75618D
///   Secondary: #DCCDE8
///   Accent: #E9DCCF
///   Text: #44394E
///   Secondary Text: #756B7D
///   Borders: #E8E1EC
class AdminColors {
  static const Color background = Color(0xFFF5F1F8);
  static const Color card = Color(0xFFFFFFFF);
  static const Color surface = card;
  static const Color primary = Color(0xFF88739F);
  static const Color primaryHover = Color(0xFF75618D);
  static const Color primaryDeep = primaryHover; // AA contrast text/icons on light lavender
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFFDCCDE8);
  static const Color secondarySoft = Color(0xFFEEE6F4);
  static const Color accent = Color(0xFFE9DCCF);
  static const Color accentSoft = Color(0xFFF6EFE8);
  static const Color text = Color(0xFF44394E);
  static const Color secondaryText = Color(0xFF756B7D);
  static const Color border = Color(0xFFE8E1EC);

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

  static const Color shadow = Color(0x1044394E);
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0D443B4B),
      blurRadius: 16,
      offset: Offset(0, 4),
      spreadRadius: 0,
    ),
  ];
}
