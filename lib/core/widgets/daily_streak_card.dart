import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class DailyStreakCard extends StatelessWidget {
  final int currentStreak;
  final int longestStreak;
  final List<String> recentActiveDates;
  final int todayCompletedMeals;
  final int totalAssignedMeals;
  final DateTime localDate;
  final bool motionEnabled;

  const DailyStreakCard({
    super.key,
    required this.currentStreak,
    required this.longestStreak,
    required this.recentActiveDates,
    required this.todayCompletedMeals,
    required this.totalAssignedMeals,
    required this.localDate,
    this.motionEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final primaryColor = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    return Semantics(
      container: true,
      label:
          'Daily streak: $currentStreak days. Today: $todayCompletedMeals of $totalAssignedMeals meals checked in.',
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row: Flame/Sparkle icon, Streak title, and Best badge
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.selectedSurfaceDark
                        : AppColors.selectedSurfaceLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.local_fire_department_rounded,
                    color: primaryColor,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily Care Streak',
                        style: AppTypography.title(
                          fontSize: 18,
                          color: textColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        currentStreak == 0
                            ? 'Check in your first meal to start your streak'
                            : (currentStreak == 1
                                  ? '1 Day • Off to a beautiful start'
                                  : '$currentStreak Days • Consistent everyday care'),
                        style: AppTypography.caption(
                          fontSize: 14,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                if (longestStreak > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.selectedSurfaceDark
                          : AppColors.selectedSurfaceLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Best: ${longestStreak}d',
                      style: AppTypography.caption(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 18),

            // 7-day strip (ending today)
            _buildSevenDayStrip(
              context,
              isDark,
              primaryColor,
              textColor,
              secondaryTextColor,
            ),

            const SizedBox(height: 16),
            Divider(color: borderColor, height: 1),
            const SizedBox(height: 14),

            // Today's check-in summary (reflows at large text sizes instead of clipping)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      todayCompletedMeals == totalAssignedMeals &&
                              totalAssignedMeals > 0
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_checked_rounded,
                      size: 18,
                      color: primaryColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "Today's check-in summary",
                      style: AppTypography.body(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
                Text(
                  '$todayCompletedMeals of $totalAssignedMeals meals',
                  style: AppTypography.caption(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSevenDayStrip(
    BuildContext context,
    bool isDark,
    Color primaryColor,
    Color textColor,
    Color secondaryTextColor,
  ) {
    final activeSet = recentActiveDates.toSet();
    final List<DateTime> last7Days = [];
    for (int i = 6; i >= 0; i--) {
      last7Days.add(localDate.subtract(Duration(days: i)));
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: last7Days.map((date) {
        final dateStr = DateFormat('yyyy-MM-dd').format(date);
        final dayLetter = DateFormat('E').format(date).substring(0, 1);
        final isToday =
            DateFormat('yyyy-MM-dd').format(date) ==
            DateFormat('yyyy-MM-dd').format(localDate);
        final hasCheckIn = activeSet.contains(dateStr);

        final circleBg = hasCheckIn
            ? primaryColor
            : (isDark
                  ? AppColors.selectedSurfaceDark
                  : AppColors.selectedSurfaceLight);
        final checkColor = hasCheckIn
            ? (isDark ? AppColors.onPrimaryDark : AppColors.onPrimaryLight)
            : secondaryTextColor.withValues(alpha: 0.4);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              dayLetter,
              style: AppTypography.caption(
                fontSize: 12,
                fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                color: isToday ? primaryColor : secondaryTextColor,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: circleBg,
                border: isToday
                    ? Border.all(color: primaryColor, width: 2.0)
                    : null,
              ),
              child: Center(
                child: hasCheckIn
                    ? Icon(Icons.check_rounded, size: 18, color: checkColor)
                    : Text(
                        date.day.toString(),
                        style: AppTypography.caption(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: checkColor,
                        ),
                      ),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }
}
