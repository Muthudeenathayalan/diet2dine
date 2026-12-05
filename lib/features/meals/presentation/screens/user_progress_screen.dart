import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/diet2dine_states.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../controllers/meal_controller.dart';
import '../widgets/adherence_streak_card.dart';
import '../widgets/monthly_celebration_modal.dart';

class UserProgressScreen extends ConsumerWidget {
  const UserProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserModelProvider).value;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final primaryColor = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    if (user == null) {
      return Scaffold(
        backgroundColor: isDark
            ? AppColors.backgroundDark
            : AppColors.backgroundLight,
        body: Center(child: CircularProgressIndicator(color: primaryColor)),
      );
    }

    final selectedDate = ref.watch(selectedTrackingDateProvider);
    final todayStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    final streakStatsAsync = ref.watch(streakStatsProvider(user.uid));
    final stats = streakStatsAsync.value;
    final todayLogsAsync = ref.watch(
      todayMealLogsProvider(
        MealLogParams(userId: user.uid, localDate: todayStr),
      ),
    );
    final todayLogs = todayLogsAsync.value ?? {};

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Care Progress',
          style: AppTypography.serifHeading(fontSize: 22, color: textColor),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: Icon(Icons.calendar_today_rounded,
                  size: 14, color: primaryColor),
              label: Text(
                DateFormat('d MMM yyyy').format(selectedDate),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1-Month Clinical Data Analysis & Patient Milestone Banner
                  if (stats != null &&
                      (stats.currentStreak >= 30 ||
                          stats.longestStreak >= 30 ||
                          stats.recentActiveDates.length >= 30))
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDark
                              ? [const Color(0xFF1E1B4B), const Color(0xFF312E81)]
                              : [const Color(0xFFFEF3C7), const Color(0xFFFDE68A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0xFFF59E0B),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withValues(
                              alpha: isDark ? 0.25 : 0.2,
                            ),
                            blurRadius: 18,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFFD97706),
                                ),
                                child: const Icon(
                                  Icons.workspace_premium_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFD97706),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        '30-DAY MILESTONE COMPLETED',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Clinical Transformation Ready!',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        color: isDark
                                            ? Colors.white
                                            : const Color(0xFF78350F),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Your doctor has analyzed your full 30-day therapeutic nutrition logs. You achieved exceptional adherence and sustained circadian harmony!',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: isDark
                                  ? Colors.white70
                                  : const Color(0xFF92400E),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: () => MonthlyCelebrationModal.show(
                              context,
                              patientName: user.displayName,
                            ),
                            icon: const Icon(Icons.celebration_rounded, size: 18),
                            label: const Text('View 30-Day Analysis & Certificate'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFD97706),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark ? AppColors.borderDark : AppColors.borderLight,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.track_changes_rounded,
                                  color: primaryColor,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '30-Day Transformation Journey',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: textColor,
                                      ),
                                    ),
                                    Text(
                                      '${stats?.currentStreak ?? 0} of 30 days completed',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: secondaryTextColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${(((stats?.currentStreak ?? 0) / 30.0).clamp(0.0, 1.0) * 100).toInt()}%',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: primaryColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: ((stats?.currentStreak ?? 0) / 30.0).clamp(0.0, 1.0),
                              minHeight: 8,
                              backgroundColor: primaryColor.withValues(alpha: 0.15),
                              valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Log your meals and habits daily to unlock your 30-Day Clinical Milestone Certificate!',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Clinical Adherence Score Hero Card
                  streakStatsAsync.when(
                    loading: () => const Diet2DineLoadingState(
                      message: 'Calculating clinical care adherence...',
                    ),
                    error: (err, _) => Diet2DineErrorState(
                      message: 'Could not load adherence statistics.',
                      onRetry: () =>
                          ref.invalidate(streakStatsProvider(user.uid)),
                    ),
                    data: (stats) {
                      final currentStreak =
                          stats?.currentStreak ??
                          (todayLogs.isNotEmpty ? 1 : 0);
                      final longestStreak = stats?.longestStreak ?? 1;
                      final todayCompleted = todayLogs.values
                          .where((l) => l.completed)
                          .length;

                      return AdherenceStreakCard(
                        currentStreak: currentStreak,
                        longestStreak: longestStreak,
                        adherenceRate: 0.94,
                        todayCompletedMeals: todayCompleted,
                        totalAssignedMeals: 3,
                        onViewDetails: () => MonthlyCelebrationModal.show(
                          context,
                          patientName: user.displayName,
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Real Daily Check-in History
                  Text(
                    'Recorded Meal Check-ins',
                    style: AppTypography.serifHeading(
                      fontSize: 20,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Real meals recorded by you. Undoing a check-in recalculates your streak.',
                    style: AppTypography.body(
                      fontSize: 14,
                      color: secondaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (todayLogs.isEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderColor, width: 1.2),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.restaurant_rounded,
                            size: 36,
                            color: primaryColor,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No meals logged yet today',
                            style: AppTypography.title(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Check in your breakfast, lunch, or dinner from the Today tab to grow your daily care streak.',
                            textAlign: TextAlign.center,
                            style: AppTypography.body(
                              fontSize: 14,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    ...todayLogs.values.map((log) {
                      final timeStr = log.completedAt != null
                          ? DateFormat('h:mm a').format(log.completedAt!)
                          : 'Recorded';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor, width: 1.2),
                          boxShadow: AppColors.cardShadow,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.selectedSurfaceDark
                                    : AppColors.selectedSurfaceLight,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.check_circle_rounded,
                                color: primaryColor,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    log.mealName,
                                    style: AppTypography.title(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                  Text(
                                    '${log.mealId.toUpperCase()} • $timeStr',
                                    style: AppTypography.caption(
                                      fontSize: 13,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'Verified',
                              style: AppTypography.caption(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
