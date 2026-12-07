import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/diet2dine_states.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../diet_plans/controllers/diet_plan_controller.dart';
import '../../../health_trackers/controllers/health_tracker_controllers.dart';
import '../../../health_trackers/models/health_tracker_models.dart';
import '../../controllers/meal_controller.dart';
import '../../models/meal_log_model.dart';
import '../widgets/adherence_streak_card.dart';
import '../widgets/monthly_celebration_modal.dart';

class UserProgressScreen extends ConsumerStatefulWidget {
  const UserProgressScreen({super.key});

  @override
  ConsumerState<UserProgressScreen> createState() => _UserProgressScreenState();
}

class _UserProgressScreenState extends ConsumerState<UserProgressScreen> {
  String _selectedRange = '1M';
  String _selectedMetric = 'Meals';

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserModelProvider).value;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final primaryColor =
        isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    if (user == null) {
      return Scaffold(
        backgroundColor:
            isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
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
    final activePlan = ref
        .watch(
          userActivePlanProvider(
            ActivePlanParams(userId: user.uid, localDate: todayStr),
          ),
        )
        .value;
    final assignedMealCount = activePlan?.meals.length ?? 0;

    final weightLogs =
        ref.watch(weightLogsProvider).value ?? const <WeightLog>[];
    final waterHistory =
        ref.watch(waterHistoryProvider).value ?? const <WaterLog>[];
    final stepHistory =
        ref.watch(stepHistoryProvider).value ?? const <StepLog>[];
    final sleepHistory =
        ref.watch(sleepHistoryProvider).value ?? const <SleepLog>[];
    final bglLogs = ref.watch(bglLogsProvider).value ?? const <BglLog>[];
    final workoutLogs =
        ref.watch(workoutLogsProvider).value ?? const <WorkoutLogEntry>[];
    final mealHistory = ref.watch(patientMealHistoryProvider(user.uid)).value ??
        const <MealLogModel>[];

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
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
                              ? [
                                  const Color(0xFF1E1B4B),
                                  const Color(0xFF312E81),
                                ]
                              : [
                                  const Color(0xFFFEF3C7),
                                  const Color(0xFFFDE68A),
                                ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0xFFF59E0B),
                          width: 1.5,
                        ),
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
                              adherenceRate: 1.0,
                              streakDays: stats.currentStreak,
                              totalMealsLogged: todayLogs.length,
                              totalPrescribedMeals: assignedMealCount,
                            ),
                            icon: const Icon(Icons.celebration_rounded, size: 18),
                            label: const Text(
                              'View 30-Day Analysis & Certificate',
                            ),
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
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderColor),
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
                              value: ((stats?.currentStreak ?? 0) / 30.0)
                                  .clamp(0.0, 1.0),
                              minHeight: 8,
                              backgroundColor:
                                  primaryColor.withValues(alpha: 0.15),
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(primaryColor),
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
                    error: (_, _) => Diet2DineErrorState(
                      message: 'Could not load adherence statistics.',
                      onRetry: () =>
                          ref.invalidate(streakStatsProvider(user.uid)),
                    ),
                    data: (stats) {
                      final currentStreak = stats?.currentStreak ?? 0;
                      final longestStreak = stats?.longestStreak ?? 0;
                      final todayCompleted =
                          todayLogs.values.where((l) => l.completed).length;
                      final totalMealsTarget = assignedMealCount > 0
                          ? assignedMealCount
                          : todayCompleted;
                      final computedAdherence = totalMealsTarget > 0
                          ? (todayCompleted / totalMealsTarget).clamp(0.0, 1.0)
                          : (stats != null &&
                                  stats.recentActiveDates.isNotEmpty
                              ? (stats.recentActiveDates.length / 30.0)
                                  .clamp(0.0, 1.0)
                              : 0.0);

                      return AdherenceStreakCard(
                        currentStreak: currentStreak,
                        longestStreak: longestStreak,
                        adherenceRate: computedAdherence,
                        todayCompletedMeals: todayCompleted,
                        totalAssignedMeals: totalMealsTarget,
                        onViewDetails: () => MonthlyCelebrationModal.show(
                          context,
                          patientName: user.displayName,
                          adherenceRate: computedAdherence,
                          streakDays: currentStreak,
                          totalMealsLogged: todayCompleted,
                          totalPrescribedMeals: totalMealsTarget,
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // ALL UPLOADED LOG DETAILS — GRAPHICAL REPRESENTATION
                  _buildAllLogsGraphsSection(
                    context: context,
                    weightLogs: weightLogs,
                    waterHistory: waterHistory,
                    stepHistory: stepHistory,
                    sleepHistory: sleepHistory,
                    bglLogs: bglLogs,
                    workoutLogs: workoutLogs,
                    mealHistory: mealHistory,
                    primaryColor: primaryColor,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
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
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAllLogsGraphsSection({
    required BuildContext context,
    required List<WeightLog> weightLogs,
    required List<WaterLog> waterHistory,
    required List<StepLog> stepHistory,
    required List<SleepLog> sleepHistory,
    required List<BglLog> bglLogs,
    required List<WorkoutLogEntry> workoutLogs,
    required List<MealLogModel> mealHistory,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
  }) {
    final now = DateTime.now();
    final cutoff = switch (_selectedRange) {
      '1W' => now.subtract(const Duration(days: 7)),
      '1M' => now.subtract(const Duration(days: 30)),
      '3M' => now.subtract(const Duration(days: 90)),
      _ => DateTime(2000),
    };
    final cutoffYmd = DateFormat('yyyy-MM-dd').format(cutoff);

    // 1. Meal Check-Ins per date
    final Map<String, int> mealCompletedByDate = {};
    final Map<String, int> mealTotalByDate = {};
    for (final m in mealHistory) {
      if (m.localDate.compareTo(cutoffYmd) < 0) continue;
      mealTotalByDate[m.localDate] = (mealTotalByDate[m.localDate] ?? 0) + 1;
      if (m.completed) {
        mealCompletedByDate[m.localDate] =
            (mealCompletedByDate[m.localDate] ?? 0) + 1;
      }
    }
    final mealDates = mealTotalByDate.keys.toList()..sort();
    final mealBars = mealDates.take(10).map((d) {
      final comp = mealCompletedByDate[d] ?? 0;
      return _BarChartPoint(label: _shortMd(d), value: comp.toDouble());
    }).toList();

    // 2. Weight Trajectory
    final sortedWeight = List<WeightLog>.from(weightLogs)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final filteredWeight =
        sortedWeight.where((w) => w.timestamp.isAfter(cutoff)).toList();
    final weightPlot = filteredWeight.isNotEmpty ? filteredWeight : sortedWeight;

    // 3. Water Intake
    final waterPlot = waterHistory
        .where((w) => w.date.compareTo(cutoffYmd) >= 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final waterBars = waterPlot
        .take(10)
        .map((w) => _BarChartPoint(
            label: _shortMd(w.date), value: w.glasses.toDouble()))
        .toList();

    // 4. Daily Steps
    final stepsPlot = stepHistory
        .where((s) => s.date.compareTo(cutoffYmd) >= 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final stepBars = stepsPlot
        .take(10)
        .map((s) => _BarChartPoint(
            label: _shortMd(s.date), value: s.steps.toDouble()))
        .toList();

    // 5. Sleep Hours
    final sleepPlot = sleepHistory
        .where((s) => s.date.compareTo(cutoffYmd) >= 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final sleepBars = sleepPlot
        .take(10)
        .map((s) => _BarChartPoint(label: _shortMd(s.date), value: s.hours))
        .toList();

    // 6. BGL Trend
    final sortedBgl = List<BglLog>.from(bglLogs)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final filteredBgl =
        sortedBgl.where((b) => b.timestamp.isAfter(cutoff)).toList();
    final bglPlot = filteredBgl.isNotEmpty ? filteredBgl : sortedBgl;

    // 7. Workouts completed per date
    final Map<String, int> workoutsByDate = {};
    for (final w in workoutLogs) {
      if (w.date.compareTo(cutoffYmd) < 0 || !w.completed) continue;
      workoutsByDate[w.date] = (workoutsByDate[w.date] ?? 0) + 1;
    }
    final workoutDates = workoutsByDate.keys.toList()..sort();
    final workoutBars = workoutDates
        .take(10)
        .map((d) => _BarChartPoint(
            label: _shortMd(d), value: workoutsByDate[d]!.toDouble()))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Your Uploaded Logs (Graphs)',
                style: AppTypography.serifHeading(
                  fontSize: 20,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Visual analytics from every tracker entry you upload.',
          style: AppTypography.body(fontSize: 13.5, color: secondaryTextColor),
        ),
        const SizedBox(height: 12),

        // Shared Range Selector Pills (1W | 1M | 3M | ALL)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1.1),
          ),
          child: Row(
            children: ['1W', '1M', '3M', 'ALL'].map((range) {
              final isSel = _selectedRange == range;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _selectedRange = range),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSel ? primaryColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      range,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isSel ? Colors.white : secondaryTextColor,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        // Metric Switcher Pills inside single Interactive Analytics Card
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: const [
              ('Meals', Icons.restaurant_rounded, Color(0xFF10B981)),
              ('Weight', Icons.monitor_weight_rounded, Color(0xFFB45309)),
              ('Water', Icons.water_drop_rounded, Color(0xFF0284C7)),
              ('Steps', Icons.directions_walk_rounded, Color(0xFF047857)),
              ('Sleep', Icons.bedtime_rounded, Color(0xFF6D28D9)),
              ('BGL', Icons.bloodtype_rounded, Color(0xFFDC2626)),
              ('Workouts', Icons.fitness_center_rounded, Color(0xFF0E7490)),
            ].map((item) {
              final label = item.$1;
              final icon = item.$2;
              final accent = item.$3;
              final isActive = _selectedMetric == label;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() => _selectedMetric = label),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isActive ? accent : surfaceColor,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: isActive ? accent : borderColor,
                        width: 1.1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          size: 14,
                          color: isActive ? Colors.white : accent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isActive ? Colors.white : textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        // SINGLE DYNAMIC GRAPH CARD
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(
            key: ValueKey('$_selectedMetric-$_selectedRange'),
            child: switch (_selectedMetric) {
              'Weight' => _LogGraphCard(
                  icon: Icons.monitor_weight_rounded,
                  accentColor: const Color(0xFFB45309),
                  title: 'Weight Trend',
                  latestBadge: weightPlot.isEmpty
                      ? 'No logs'
                      : '${weightPlot.last.weightKg.toStringAsFixed(1)} kg',
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  onTapAction: () => context.push('/weight'),
                  actionLabel: '+ Log Weight',
                  emptyMessage:
                      'Add your first weight check-in to plot your weight curve.',
                  hasData: weightPlot.isNotEmpty,
                  chart: weightPlot.isEmpty
                      ? const SizedBox.shrink()
                      : (weightPlot.length == 1
                          ? _SingleReadingBanner(
                              value:
                                  '${weightPlot.first.weightKg.toStringAsFixed(1)} kg',
                              dateLabel: DateFormat('d MMM yyyy')
                                  .format(weightPlot.first.timestamp),
                              color: const Color(0xFFB45309),
                              textColor: textColor,
                              secondaryText: secondaryTextColor,
                            )
                          : _LineChartView(
                              values: weightPlot.map((w) => w.weightKg).toList(),
                              firstLabel: DateFormat('d MMM')
                                  .format(weightPlot.first.timestamp),
                              lastLabel: DateFormat('d MMM')
                                  .format(weightPlot.last.timestamp),
                              color: const Color(0xFFB45309),
                              surfaceColor: surfaceColor,
                              secondaryText: secondaryTextColor,
                            )),
                ),
              'Water' => _LogGraphCard(
                  icon: Icons.water_drop_rounded,
                  accentColor: const Color(0xFF0284C7),
                  title: 'Hydration (Water)',
                  latestBadge: waterPlot.isEmpty
                      ? 'No logs'
                      : '${(waterPlot.last.glasses * 0.25).toStringAsFixed(2)} L',
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  onTapAction: () => context.push('/water'),
                  actionLabel: '+ Log Water',
                  emptyMessage:
                      'Log daily water glasses to plot your hydration bars.',
                  hasData: waterBars.isNotEmpty,
                  chart: _BarChartView(
                    points: waterBars,
                    targetValue: waterPlot.isNotEmpty
                        ? waterPlot.last.targetGlasses.toDouble()
                        : 8,
                    color: const Color(0xFF0284C7),
                    secondaryText: secondaryTextColor,
                    valueFormatter: (v) => '${v.toInt()}g',
                  ),
                ),
              'Steps' => _LogGraphCard(
                  icon: Icons.directions_walk_rounded,
                  accentColor: const Color(0xFF047857),
                  title: 'Daily Steps',
                  latestBadge: stepsPlot.isEmpty
                      ? 'No logs'
                      : '${NumberFormat('#,###').format(stepsPlot.last.steps)} steps',
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  onTapAction: () => context.push('/steps'),
                  actionLabel: '+ Log Steps',
                  emptyMessage:
                      'Log your daily steps to visualize movement progress.',
                  hasData: stepBars.isNotEmpty,
                  chart: _BarChartView(
                    points: stepBars,
                    targetValue: stepsPlot.isNotEmpty
                        ? stepsPlot.last.goalSteps.toDouble()
                        : 6000,
                    color: const Color(0xFF047857),
                    secondaryText: secondaryTextColor,
                    valueFormatter: (v) => v >= 1000
                        ? '${(v / 1000).toStringAsFixed(1)}k'
                        : '${v.toInt()}',
                  ),
                ),
              'Sleep' => _LogGraphCard(
                  icon: Icons.bedtime_rounded,
                  accentColor: const Color(0xFF6D28D9),
                  title: 'Sleep Duration',
                  latestBadge: sleepPlot.isEmpty
                      ? 'No logs'
                      : '${sleepPlot.last.hours.toStringAsFixed(1)} hrs',
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  onTapAction: () => context.push('/sleep'),
                  actionLabel: '+ Log Sleep',
                  emptyMessage: 'Log your sleep hours to track nightly rest.',
                  hasData: sleepBars.isNotEmpty,
                  chart: _BarChartView(
                    points: sleepBars,
                    targetValue: 7.5,
                    color: const Color(0xFF6D28D9),
                    secondaryText: secondaryTextColor,
                    valueFormatter: (v) => '${v.toStringAsFixed(1)}h',
                  ),
                ),
              'BGL' => _LogGraphCard(
                  icon: Icons.bloodtype_rounded,
                  accentColor: const Color(0xFFDC2626),
                  title: 'Blood Glucose (BGL)',
                  latestBadge: bglPlot.isEmpty
                      ? 'No logs'
                      : '${bglPlot.last.levelMgDl.toStringAsFixed(0)} mg/dL',
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  onTapAction: () => context.push('/bgl'),
                  actionLabel: '+ Log BGL',
                  emptyMessage:
                      'Upload BGL readings to plot your glucose trend line.',
                  hasData: bglPlot.isNotEmpty,
                  chart: bglPlot.isEmpty
                      ? const SizedBox.shrink()
                      : (bglPlot.length == 1
                          ? _SingleReadingBanner(
                              value:
                                  '${bglPlot.first.levelMgDl.toStringAsFixed(0)} mg/dL (${bglPlot.first.context})',
                              dateLabel: DateFormat('d MMM, h:mm a')
                                  .format(bglPlot.first.timestamp),
                              color: const Color(0xFFDC2626),
                              textColor: textColor,
                              secondaryText: secondaryTextColor,
                            )
                          : _LineChartView(
                              values: bglPlot.map((b) => b.levelMgDl).toList(),
                              firstLabel: DateFormat('d MMM')
                                  .format(bglPlot.first.timestamp),
                              lastLabel: DateFormat('d MMM')
                                  .format(bglPlot.last.timestamp),
                              color: const Color(0xFFDC2626),
                              surfaceColor: surfaceColor,
                              secondaryText: secondaryTextColor,
                            )),
                ),
              'Workouts' => _LogGraphCard(
                  icon: Icons.fitness_center_rounded,
                  accentColor: const Color(0xFF0E7490),
                  title: 'Workouts',
                  latestBadge: workoutBars.isEmpty
                      ? 'No logs'
                      : '${workoutLogs.where((w) => w.completed).length} sessions',
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  onTapAction: () => context.push('/workouts'),
                  actionLabel: '+ Log Workout',
                  emptyMessage:
                      'Complete a workout session to track active exercise days.',
                  hasData: workoutBars.isNotEmpty,
                  chart: _BarChartView(
                    points: workoutBars,
                    targetValue: 1,
                    color: const Color(0xFF0E7490),
                    secondaryText: secondaryTextColor,
                    valueFormatter: (v) => '${v.toInt()}',
                  ),
                ),
              _ => _LogGraphCard(
                  icon: Icons.restaurant_rounded,
                  accentColor: const Color(0xFF10B981),
                  title: 'Meal Logs',
                  latestBadge: mealBars.isEmpty
                      ? 'No logs'
                      : '${mealCompletedByDate.values.fold<int>(0, (a, b) => a + b)} meals logged',
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  onTapAction: () => context.push('/app/plan'),
                  actionLabel: 'Open Meals',
                  emptyMessage:
                      'Log meals in Today or My Plan to see daily adherence bars.',
                  hasData: mealBars.isNotEmpty,
                  chart: _BarChartView(
                    points: mealBars,
                    targetValue: 3,
                    color: const Color(0xFF10B981),
                    secondaryText: secondaryTextColor,
                    valueFormatter: (v) => '${v.toInt()}',
                  ),
                ),
            },
          ),
        ),
      ],
    );
  }

  String _shortMd(String ymd) {
    try {
      final dt = DateFormat('yyyy-MM-dd').parse(ymd);
      return DateFormat('d/M').format(dt);
    } catch (_) {
      return ymd;
    }
  }
}

class _LogGraphCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String latestBadge;
  final Color surfaceColor;
  final Color borderColor;
  final Color textColor;
  final Color secondaryTextColor;
  final VoidCallback onTapAction;
  final String actionLabel;
  final String emptyMessage;
  final bool hasData;
  final Widget chart;

  const _LogGraphCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.latestBadge,
    required this.surfaceColor,
    required this.borderColor,
    required this.textColor,
    required this.secondaryTextColor,
    required this.onTapAction,
    required this.actionLabel,
    required this.emptyMessage,
    required this.hasData,
    required this.chart,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.15),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: accentColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                    Text(
                      latestBadge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: onTapAction,
                style: TextButton.styleFrom(
                  foregroundColor: accentColor,
                  backgroundColor: accentColor.withValues(alpha: 0.08),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!hasData)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: secondaryTextColor),
              ),
            )
          else
            chart,
        ],
      ),
    );
  }
}

class _SingleReadingBanner extends StatelessWidget {
  final String value;
  final String dateLabel;
  final Color color;
  final Color textColor;
  final Color secondaryText;

  const _SingleReadingBanner({
    required this.value,
    required this.dateLabel,
    required this.color,
    required this.textColor,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
          ),
          Text(
            dateLabel,
            style: TextStyle(fontSize: 11.5, color: secondaryText),
          ),
        ],
      ),
    );
  }
}

class _BarChartPoint {
  final String label;
  final double value;
  const _BarChartPoint({required this.label, required this.value});
}

class _BarChartView extends StatelessWidget {
  final List<_BarChartPoint> points;
  final double targetValue;
  final Color color;
  final Color secondaryText;
  final String Function(double) valueFormatter;

  const _BarChartView({
    required this.points,
    required this.targetValue,
    required this.color,
    required this.secondaryText,
    required this.valueFormatter,
  });

  @override
  Widget build(BuildContext context) {
    final maxData = points.isEmpty
        ? 1.0
        : points.map((p) => p.value).reduce(math.max);
    final maxY = math.max(targetValue, maxData).clamp(1.0, double.infinity);

    return Column(
      children: [
        SizedBox(
          height: 110,
          child: CustomPaint(
            painter: _BarChartPainter(
              points: points,
              maxY: maxY,
              targetY: targetValue,
              barColor: color,
            ),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: points.map((pt) {
            return Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    valueFormatter(pt.value),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  Text(
                    pt.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 9.5, color: secondaryText),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _BarChartPainter extends CustomPainter {
  final List<_BarChartPoint> points;
  final double maxY;
  final double targetY;
  final Color barColor;

  _BarChartPainter({
    required this.points,
    required this.maxY,
    required this.targetY,
    required this.barColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final basePaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.2)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      basePaint,
    );

    final goalY =
        size.height - ((targetY / maxY).clamp(0.0, 1.0) * (size.height - 10));
    final goalPaint = Paint()
      ..color = barColor.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    for (double x = 0; x < size.width; x += 8) {
      canvas.drawLine(
        Offset(x, goalY),
        Offset(math.min(x + 4, size.width), goalY),
        goalPaint,
      );
    }

    final slotW = size.width / points.length;
    final barW = math.min(24.0, slotW * 0.5);

    for (int i = 0; i < points.length; i++) {
      final ratio = (points[i].value / maxY).clamp(0.0, 1.0);
      final h = math.max(points[i].value > 0 ? 6.0 : 0.0, (size.height - 8) * ratio);
      final left = (i * slotW) + (slotW - barW) / 2;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, 8, barW, size.height - 8),
          const Radius.circular(6),
        ),
        Paint()..color = barColor.withValues(alpha: 0.08),
      );

      if (h > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, size.height - h, barW, h),
            const Radius.circular(6),
          ),
          Paint()..color = barColor,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) => true;
}

class _LineChartView extends StatelessWidget {
  final List<double> values;
  final String firstLabel;
  final String lastLabel;
  final Color color;
  final Color surfaceColor;
  final Color secondaryText;

  const _LineChartView({
    required this.values,
    required this.firstLabel,
    required this.lastLabel,
    required this.color,
    required this.surfaceColor,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 110,
          child: CustomPaint(
            painter: _TrendLinePainter(
              values: values,
              lineColor: color,
              dotFill: surfaceColor,
            ),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              firstLabel,
              style: TextStyle(fontSize: 10.5, color: secondaryText),
            ),
            Text(
              'Min ${values.reduce(math.min).toStringAsFixed(1)} • Max ${values.reduce(math.max).toStringAsFixed(1)}',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: secondaryText,
              ),
            ),
            Text(
              lastLabel,
              style: TextStyle(fontSize: 10.5, color: secondaryText),
            ),
          ],
        ),
      ],
    );
  }
}

class _TrendLinePainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final Color dotFill;

  _TrendLinePainter({
    required this.values,
    required this.lineColor,
    required this.dotFill,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minV = values.reduce(math.min) - 1.0;
    final maxV = values.reduce(math.max) + 1.0;
    final span = math.max(1.0, maxV - minV);

    final gridPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.2)
      ..strokeWidth = 1;
    for (int i = 0; i <= 2; i++) {
      final y = (size.height / 2) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final stepX = (size.width - 20) / (values.length - 1);
    final path = Path();
    final pts = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final norm = ((values[i] - minV) / span).clamp(0.0, 1.0);
      final pt = Offset(10 + i * stepX, size.height - 10 - norm * (size.height - 20));
      pts.add(pt);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final dotStroke = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final dotBg = Paint()..color = dotFill;
    for (final pt in pts) {
      canvas.drawCircle(pt, 4, dotBg);
      canvas.drawCircle(pt, 4, dotStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendLinePainter oldDelegate) => true;
}
