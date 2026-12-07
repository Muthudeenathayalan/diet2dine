import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/motion_helpers.dart';

/// Clean 2x2 Pastel Quick Vitals Grid (Steps, Water, Current Weight, Sleep Rest)
/// displayed on the Today dashboard with 1-tap navigation to each tracker.
class BotanicalDailySummaryCard extends StatelessWidget {
  final int consumedCalories;
  final int targetCalories;
  final int completedMeals;
  final int totalMeals;
  final List<String> recentActiveDates;
  final int currentWaterGlasses;
  final int targetWaterGlasses;
  final int stepsCount;
  final String weightLabel;
  final String sleepLabel;
  final VoidCallback onQuickLogFood;
  final VoidCallback onTapWater;
  final VoidCallback onTapSteps;
  final VoidCallback onTapWeight;
  final VoidCallback onTapSleep;

  const BotanicalDailySummaryCard({
    super.key,
    this.consumedCalories = 0,
    this.targetCalories = 0,
    this.completedMeals = 0,
    this.totalMeals = 0,
    this.recentActiveDates = const [],
    required this.currentWaterGlasses,
    required this.targetWaterGlasses,
    required this.stepsCount,
    required this.weightLabel,
    required this.sleepLabel,
    required this.onQuickLogFood,
    required this.onTapWater,
    required this.onTapSteps,
    required this.onTapWeight,
    required this.onTapSleep,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _QuickVitalTile(
                icon: Icons.directions_walk_rounded,
                iconColor: const Color(0xFF047857),
                tintBg: isDark
                    ? const Color(0xFF14271D)
                    : const Color(0xFFEDF7F2),
                value: NumberFormat('#,###').format(stepsCount),
                label: 'Steps',
                onTap: onTapSteps,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickVitalTile(
                icon: Icons.water_drop_rounded,
                iconColor: const Color(0xFF0284C7),
                tintBg: isDark
                    ? const Color(0xFF132433)
                    : const Color(0xFFEEF6FC),
                value: '${(currentWaterGlasses * 0.25).toStringAsFixed(2)} L',
                label: 'Water ($currentWaterGlasses/$targetWaterGlasses)',
                onTap: onTapWater,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickVitalTile(
                icon: Icons.monitor_weight_rounded,
                iconColor: const Color(0xFFB45309),
                tintBg: isDark
                    ? const Color(0xFF282014)
                    : const Color(0xFFFCF6EC),
                value: weightLabel,
                label: 'Current Weight',
                onTap: onTapWeight,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickVitalTile(
                icon: Icons.bedtime_rounded,
                iconColor: const Color(0xFF6D28D9),
                tintBg: isDark
                    ? const Color(0xFF211B2E)
                    : const Color(0xFFF5F2FC),
                value: sleepLabel,
                label: 'Sleep Rest',
                onTap: onTapSleep,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickVitalTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color tintBg;
  final String value;
  final String label;
  final VoidCallback onTap;

  const _QuickVitalTile({
    required this.icon,
    required this.iconColor,
    required this.tintBg,
    required this.value,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryText =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return TactileScaleTap(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: tintBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: iconColor.withValues(alpha: 0.16),
            width: 1.1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, size: 17, color: iconColor),
                      ),
                      Icon(
                        Icons.edit_outlined,
                        size: 14,
                        color: secondaryText.withValues(alpha: 0.7),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
