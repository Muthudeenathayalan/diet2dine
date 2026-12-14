import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// 4 circular macro rings (Calories, Protein, Carbs, Fats) for Self Food Log
/// with smooth arc animations and personalized Height/Weight goal context.
class DailyMacroRingsStrip extends StatelessWidget {
  final int consumedCalories;
  final int targetCalories;
  final double consumedProtein;
  final double targetProtein;
  final double consumedCarbs;
  final double targetCarbs;
  final double consumedFats;
  final double targetFats;
  final String? goalContextLabel;
  final bool hasTargets;
  final VoidCallback? onEditTarget;
  final VoidCallback? onCompleteIntake;

  const DailyMacroRingsStrip({
    super.key,
    required this.consumedCalories,
    required this.targetCalories,
    required this.consumedProtein,
    required this.targetProtein,
    required this.consumedCarbs,
    required this.targetCarbs,
    required this.consumedFats,
    required this.targetFats,
    this.goalContextLabel,
    this.hasTargets = true,
    this.onEditTarget,
    this.onCompleteIntake,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryText =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _MacroRingTile(
                  label: 'Calories',
                  valueText: '$consumedCalories',
                  targetText: hasTargets && targetCalories > 0
                      ? '$targetCalories kcal'
                      : '-- kcal',
                  progress: hasTargets && targetCalories > 0
                      ? (consumedCalories / targetCalories).clamp(0.0, 1.0)
                      : 0.0,
                  color: const Color(0xFF10B981),
                  textColor: textColor,
                  secondaryText: secondaryText,
                ),
              ),
              Expanded(
                child: _MacroRingTile(
                  label: 'Protein',
                  valueText: consumedProtein.toStringAsFixed(1),
                  targetText: hasTargets && targetProtein > 0
                      ? '${targetProtein.toStringAsFixed(1)} g'
                      : '-- g',
                  progress: hasTargets && targetProtein > 0
                      ? (consumedProtein / targetProtein).clamp(0.0, 1.0)
                      : 0.0,
                  color: const Color(0xFF10B981),
                  textColor: textColor,
                  secondaryText: secondaryText,
                ),
              ),
              Expanded(
                child: _MacroRingTile(
                  label: 'Carbs',
                  valueText: consumedCarbs.toStringAsFixed(1),
                  targetText: hasTargets && targetCarbs > 0
                      ? '${targetCarbs.toStringAsFixed(1)} g'
                      : '-- g',
                  progress: hasTargets && targetCarbs > 0
                      ? (consumedCarbs / targetCarbs).clamp(0.0, 1.0)
                      : 0.0,
                  color: const Color(0xFF10B981),
                  textColor: textColor,
                  secondaryText: secondaryText,
                ),
              ),
              Expanded(
                child: _MacroRingTile(
                  label: 'Fats',
                  valueText: consumedFats.toStringAsFixed(1),
                  targetText: hasTargets && targetFats > 0
                      ? '${targetFats.toStringAsFixed(1)} g'
                      : '-- g',
                  progress: hasTargets && targetFats > 0
                      ? (consumedFats / targetFats).clamp(0.0, 1.0)
                      : 0.0,
                  color: const Color(0xFF10B981),
                  textColor: textColor,
                  secondaryText: secondaryText,
                ),
              ),
            ],
          ),
          if (!hasTargets) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: onCompleteIntake ?? onEditTarget,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      size: 14,
                      color: Color(0xFFB45309),
                    ),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Complete Clinical Health Form to calculate daily targets',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else if (onEditTarget != null) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: onEditTarget,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.tune_rounded,
                      size: 13,
                      color: Color(0xFF047857),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        goalContextLabel != null && goalContextLabel!.isNotEmpty
                            ? '$goalContextLabel → $targetCalories kcal (Adjust)'
                            : 'Daily Goal: $targetCalories kcal (Tap to adjust)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MacroRingTile extends StatelessWidget {
  final String label;
  final String valueText;
  final String targetText;
  final double progress;
  final Color color;
  final Color textColor;
  final Color secondaryText;

  const _MacroRingTile({
    required this.label,
    required this.valueText,
    required this.targetText,
    required this.progress,
    required this.color,
    required this.textColor,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 68,
          height: 68,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            builder: (context, animatedProgress, child) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 66,
                    height: 66,
                    child: CircularProgressIndicator(
                      value: animatedProgress,
                      strokeWidth: 4.5,
                      backgroundColor: color.withValues(alpha: 0.14),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  child!,
                ],
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      valueText,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      targetText,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textColor.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }
}
