import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum NourishButtonType { primary, secondary, tonal, danger }

class NourishButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final NourishButtonType type;
  final IconData? icon;
  final bool isLoading;
  final double? width;
  final double height;
  final String? semanticsLabel;

  const NourishButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.type = NourishButtonType.primary,
    this.icon,
    this.isLoading = false,
    this.width,
    this.height = 56.0, // Primary buttons at least 56px high
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveLabel = semanticsLabel ?? text;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color bg;
    Color fg;
    BorderSide border = BorderSide.none;

    final primaryColor = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final onPrimaryColor = isDark
        ? AppColors.onPrimaryDark
        : AppColors.onPrimaryLight;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final selectedSurface = isDark
        ? AppColors.selectedSurfaceDark
        : AppColors.selectedSurfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    switch (type) {
      case NourishButtonType.primary:
        bg = primaryColor;
        fg = onPrimaryColor;
        break;
      case NourishButtonType.secondary:
        bg = surfaceColor;
        fg = primaryColor;
        border = BorderSide(color: primaryColor, width: 1.5);
        break;
      case NourishButtonType.tonal:
        bg = selectedSurface;
        fg = primaryColor;
        border = BorderSide(color: borderColor, width: 1.0);
        break;
      case NourishButtonType.danger:
        bg = AppColors.error;
        fg = Colors.white;
        break;
    }

    Widget childContent;
    if (isLoading) {
      childContent = SizedBox(
        height: 24,
        width: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(fg),
        ),
      );
    } else if (icon != null) {
      childContent = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 22, color: fg),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              text,
              style: AppTypography.button(fontSize: 18, color: fg),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    } else {
      childContent = Text(
        text,
        textAlign: TextAlign.center,
        style: AppTypography.button(fontSize: 18, color: fg),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    return Semantics(
      label: effectiveLabel,
      button: true,
      enabled: onPressed != null && !isLoading,
      child: SizedBox(
        width: width,
        height: height,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15), // 13-16px button radius
              side: border,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          ),
          onPressed: isLoading ? null : onPressed,
          child: childContent,
        ),
      ),
    );
  }
}
