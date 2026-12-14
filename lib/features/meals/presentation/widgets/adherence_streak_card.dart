import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';

/// Clinical Adherence & Streak Card.
/// Displays the patient's real-time dietary compliance score, active day streak,
/// tier badge (Bronze, Silver, Gold, Platinum), and week tracking dots.
class AdherenceStreakCard extends StatelessWidget {
  final int currentStreak;
  final int longestStreak;
  final double adherenceRate; // 0.0 to 1.0 (e.g. 0.94)
  final int todayCompletedMeals;
  final int totalAssignedMeals;
  final VoidCallback? onViewDetails;
  final bool showTierBadge;

  const AdherenceStreakCard({
    super.key,
    required this.currentStreak,
    required this.longestStreak,
    this.adherenceRate = 0.94,
    this.todayCompletedMeals = 3,
    this.totalAssignedMeals = 3,
    this.onViewDetails,
    this.showTierBadge = true,
  });

  String get _tierTitle {
    if (currentStreak >= 30) return 'Platinum Master';
    if (currentStreak >= 15) return 'Gold Rhythm';
    if (currentStreak >= 7) return 'Silver Consistency';
    return 'Bronze Discipline';
  }

  Color get _tierColor {
    if (currentStreak >= 30) return const Color(0xFF6366F1); // Indigo
    if (currentStreak >= 15) return Colors.amber[700]!;
    if (currentStreak >= 7) return const Color(0xFF64748B); // Silver / Slate
    return const Color(0xFFD97706); // Bronze Amber
  }

  IconData get _tierIcon {
    if (currentStreak >= 30) return Icons.military_tech_rounded;
    if (currentStreak >= 15) return Icons.workspace_premium_rounded;
    if (currentStreak >= 7) return Icons.shield_rounded;
    return Icons.verified_user_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final borderColor =
        isDark ? AppColors.borderDark : AppColors.borderLight;

    final now = DateTime.now();
    final adherencePercent = (adherenceRate * 100).toInt();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: isDark ? 0.2 : 0.08),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _tierColor.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(_tierIcon, size: 20, color: _tierColor),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Clinical Care Adherence',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: textColor,
                            ),
                          ),
                          if (showTierBadge)
                            Text(
                              '$_tierTitle Tier',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _tierColor,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Adherence Days Pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0D9488), Color(0xFF059669)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x330D9488),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_rounded,
                        size: 14, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      '$currentStreak DAYS',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Main Stats Dual Pill Box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.grey.withValues(alpha: 0.10)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor.withValues(alpha: 0.7)),
            ),
            child: Row(
              children: [
                // Adherence Rate
                Expanded(
                  child: Column(
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$adherencePercent%',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF10B981),
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '30-Day Adherence',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: secondaryTextColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                Container(width: 1, height: 32, color: borderColor),

                // Longest Streak
                Expanded(
                  child: Column(
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$longestStreak Days',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: textColor,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Best Record',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: secondaryTextColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                Container(width: 1, height: 32, color: borderColor),

                // Today Checkins
                Expanded(
                  child: Column(
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$todayCompletedMeals/$totalAssignedMeals',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: primaryColor,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Today Meals',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: secondaryTextColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 7-Day Circular Calendar Tracker
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (index) {
              final dayOffset = index - (now.weekday - 1);
              final date = now.add(Duration(days: dayOffset));
              final isToday = dayOffset == 0;
              final isPast = dayOffset < 0;
              final minMealsForDailyCompletion = totalAssignedMeals > 0
                  ? (totalAssignedMeals / 2).ceil()
                  : 2;
              final isTodayCounted = todayCompletedMeals >= minMealsForDailyCompletion;

              bool isCompleted;
              if (isToday) {
                isCompleted = isTodayCounted;
              } else if (isPast) {
                final daysAgo = -dayOffset;
                isCompleted = isTodayCounted
                    ? (daysAgo < currentStreak)
                    : (daysAgo <= currentStreak);
              } else {
                isCompleted = false;
              }

              return Column(
                children: [
                  Text(
                    DateFormat('E').format(date).substring(0, 1),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight:
                          isToday ? FontWeight.w900 : FontWeight.w600,
                      color: isToday ? primaryColor : secondaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? const Color(0xFF10B981)
                          : (isToday
                              ? primaryColor.withValues(alpha: 0.15)
                              : (isDark
                                  ? Colors.grey.withValues(alpha: 0.12)
                                  : const Color(0xFFE2E8F0))),
                      shape: BoxShape.circle,
                      border: isToday
                          ? Border.all(color: primaryColor, width: 2)
                          : null,
                    ),
                    child: Center(
                      child: isCompleted
                          ? const Icon(Icons.check_rounded,
                              size: 16, color: Colors.white)
                          : (isToday
                              ? Icon(Icons.circle,
                                  size: 8, color: primaryColor)
                              : null),
                    ),
                  ),
                ],
              );
            }),
          ),

          const SizedBox(height: 12),

          // Encouragement Note
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.spa_rounded, size: 14, color: primaryColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    currentStreak >= 7
                        ? 'Outstanding consistency! Your circadian metabolic rhythm is stabilized.'
                        : 'Checking in your scheduled meals builds strong metabolic habits.',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (onViewDetails != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onViewDetails,
              icon: const Icon(Icons.workspace_premium_rounded, size: 16),
              label: const Text(
                'View Breakdown & Badges',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _tierColor,
                side: BorderSide(color: _tierColor.withValues(alpha: 0.5)),
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
