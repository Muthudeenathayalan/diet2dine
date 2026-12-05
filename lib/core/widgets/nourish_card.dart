import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class NourishCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final double borderRadius;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  const NourishCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.margin,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1.2,
    this.borderRadius = 22.0, // 20-24px card radius
    this.onTap,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolvedBg = backgroundColor ?? theme.cardTheme.color ?? AppColors.card;
    final cardShape = theme.cardTheme.shape;
    final themedBorder = cardShape is RoundedRectangleBorder
        ? cardShape.side.color
        : theme.dividerColor;
    final resolvedBorder = borderColor ??
        (themedBorder == Colors.transparent ? AppColors.border : themedBorder);

    Widget content = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: resolvedBg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: resolvedBorder, width: borderWidth),
        boxShadow: AppColors.cardShadow,
      ),
      padding: padding,
      child: child,
    );

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          child: content,
        ),
      );
    }

    if (semanticsLabel != null) {
      return Semantics(label: semanticsLabel, container: true, child: content);
    }

    return content;
  }
}
