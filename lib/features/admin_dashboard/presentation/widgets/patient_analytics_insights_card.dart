import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/models/user_model.dart';
import '../../../diet_plans/models/diet_plan_model.dart';
import '../../../health_trackers/models/health_tracker_models.dart';
import '../../../meals/models/meal_log_model.dart';
import '../../models/dietitian_model.dart';

class ImprovementAction {
  final String area;
  final String observation;
  final String nextStep;
  final Color severityColor;
  final IconData icon;
  final String actionLabel;
  final VoidCallback? onAction;

  const ImprovementAction({
    required this.area,
    required this.observation,
    required this.nextStep,
    required this.severityColor,
    required this.icon,
    required this.actionLabel,
    this.onAction,
  });
}

/// Visual Graphical Patient Analytics, 7-Day Adherence Chart & Actionable Next Steps
/// Designed for rapid clinical readability in the Admin & Dietitian EHR.
class PatientAnalyticsInsightsCard extends StatelessWidget {
  final UserModel patient;
  final DietPlanModel? activePlan;
  final Map<String, MealLogModel> todayMealLogs;
  final List<DailyLogSummary> recentDailyLogs;
  final WaterLog? todayWater;
  final StepLog? todaySteps;
  final SleepLog? todaySleep;
  final List<WeightLog> weightLogs;
  final double targetWeightKg;
  final List<BglLog> bglLogs;
  final VoidCallback onOpenPatientLogs;
  final VoidCallback onOpenDietEditor;
  final VoidCallback onLogVitalsOrData;

  const PatientAnalyticsInsightsCard({
    super.key,
    required this.patient,
    required this.activePlan,
    required this.todayMealLogs,
    required this.recentDailyLogs,
    required this.todayWater,
    required this.todaySteps,
    required this.todaySleep,
    required this.weightLogs,
    required this.targetWeightKg,
    required this.bglLogs,
    required this.onOpenPatientLogs,
    required this.onOpenDietEditor,
    required this.onLogVitalsOrData,
  });

  @override
  Widget build(BuildContext context) {
    final totalPrescribedMeals =
        (activePlan != null && activePlan!.meals.isNotEmpty)
            ? activePlan!.meals.length
            : 4;
    final completedToday =
        todayMealLogs.values.where((m) => m.completed).length;
    final mealPct = (completedToday / totalPrescribedMeals).clamp(0.0, 1.0);

    final waterGlasses = todayWater?.glasses ?? 0;
    final targetGlasses = todayWater?.targetGlasses ?? 8;
    final waterPct = (waterGlasses / (targetGlasses > 0 ? targetGlasses : 8))
        .clamp(0.0, 1.0);

    final steps = todaySteps?.steps ?? 0;
    final goalSteps = todaySteps?.goalSteps ?? 6000;
    final stepsPct =
        (steps / (goalSteps > 0 ? goalSteps : 6000)).clamp(0.0, 1.0);

    final sleepHrs = todaySleep?.hours ?? 0.0;
    final sleepPct = (sleepHrs / 7.5).clamp(0.0, 1.0);

    final overallScore =
        (((mealPct * 0.45) + (waterPct * 0.25) + (stepsPct * 0.20) + (sleepPct * 0.10)) *
                100)
            .round();

    final improvements = _deriveActionableNextSteps(
      mealPct: mealPct,
      completedToday: completedToday,
      totalPrescribedMeals: totalPrescribedMeals,
      waterPct: waterPct,
      waterGlasses: waterGlasses,
      targetGlasses: targetGlasses,
      stepsPct: stepsPct,
      steps: steps,
      goalSteps: goalSteps,
      sleepHrs: sleepHrs,
    );

    final days7 = _buildLast7DaysSeries(completedToday, totalPrescribedMeals);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AdminColors.border),
        boxShadow: AdminColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with editorial spot artwork
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/admin_clinical_care.jpg',
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AdminColors.peachSurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.insights_rounded,
                      color: AdminColors.primary,
                      size: 28,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Visual Health Progress & Care Insights',
                      style: AppTypography.serifHeading(fontSize: 21),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'As of ${DateFormat('d MMM yyyy').format(DateTime.now())} • Adherence gauges, 7-day compliance trend, and next steps for ${patient.displayName}.',
                      style: AppTypography.caption(
                        fontSize: 13.5,
                        color: AdminColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: overallScore >= 70
                      ? const Color(0xFFDCFCE7)
                      : AdminColors.peachSurface,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Text(
                      '$overallScore%',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: overallScore >= 70
                            ? const Color(0xFF15803D)
                            : AdminColors.primary,
                      ),
                    ),
                    const Text(
                      'Daily Tracking Score',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AdminColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // 4 Graphical Radial Progress Gauges
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 820
                  ? 4
                  : (constraints.maxWidth >= 480 ? 2 : 1);
              final itemW =
                  (constraints.maxWidth - (12.0 * (cols - 1))) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: itemW,
                    child: _GaugeMetricCard(
                      label: 'Meal Adherence',
                      valueText: '$completedToday/$totalPrescribedMeals meals',
                      percent: mealPct,
                      color: AdminColors.primary,
                      subtitle: mealPct >= 0.75 ? 'On schedule' : 'Needs logging',
                    ),
                  ),
                  SizedBox(
                    width: itemW,
                    child: _GaugeMetricCard(
                      label: 'Hydration Goal',
                      valueText: '$waterGlasses/$targetGlasses glasses',
                      percent: waterPct,
                      color: const Color(0xFF0284C7),
                      subtitle: '${(waterGlasses * 0.25).toStringAsFixed(1)} L consumed',
                    ),
                  ),
                  SizedBox(
                    width: itemW,
                    child: _GaugeMetricCard(
                      label: 'Daily Movement',
                      valueText: NumberFormat('#,###').format(steps),
                      percent: stepsPct,
                      color: const Color(0xFF0D9488),
                      subtitle: 'Goal: ${NumberFormat('#,###').format(goalSteps)} steps',
                    ),
                  ),
                  SizedBox(
                    width: itemW,
                    child: _GaugeMetricCard(
                      label: 'Sleep Recovery',
                      valueText: sleepHrs > 0
                          ? '${sleepHrs.toStringAsFixed(1)} hrs'
                          : 'Not logged',
                      percent: sleepPct,
                      color: const Color(0xFF7C3AED),
                      subtitle: 'Target: 7.5 hrs/night',
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 18),

          // Charts Row: 7-Day Adherence Bar Chart + Weight / Glucose Trajectory
          LayoutBuilder(
            builder: (context, constraints) {
              final isStacked = constraints.maxWidth < 780;
              final adherenceChart = _build7DayChartBox(days7);
              final weightChart = _buildWeightTrendBox();

              if (isStacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    adherenceChart,
                    const SizedBox(height: 14),
                    weightChart,
                  ],
                );
              }

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 6, child: adherenceChart),
                    const SizedBox(width: 14),
                    Expanded(flex: 5, child: weightChart),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 18),

          // Actionable "Where to Improve & Recommended Next Steps" Section
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AdminColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AdminColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: AdminColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(
                            Icons.tips_and_updates_rounded,
                            color: AdminColors.primary,
                            size: 17,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            'Where to Improve & Recommended Next Steps',
                            style: AppTypography.title(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: improvements.any((e) => e.onAction != null)
                            ? const Color(0xFFFEF2F2)
                            : const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: improvements.any((e) => e.onAction != null)
                              ? const Color(0xFFFECACA)
                              : const Color(0xFFA7F3D0),
                        ),
                      ),
                      child: Text(
                        '${improvements.length} ${improvements.length == 1 ? 'Clinical Priority' : 'Priorities'}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: improvements.any((e) => e.onAction != null)
                              ? const Color(0xFFB91C1C)
                              : const Color(0xFF047857),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, gridConstraints) {
                    final twoCol = gridConstraints.maxWidth >= 780 &&
                        improvements.length > 1;
                    final cardWidth = twoCol
                        ? (gridConstraints.maxWidth - 12) / 2
                        : gridConstraints.maxWidth;

                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: improvements.map((item) {
                        final itemCompact = cardWidth < 520;
                        final contentRow = Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: item.severityColor.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                item.icon,
                                size: 18,
                                color: item.severityColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.severityColor.withValues(
                                        alpha: 0.1,
                                      ),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      item.area.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.6,
                                        color: item.severityColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    item.observation,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AdminColors.textMain,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Next step: ${item.nextStep}',
                                    style: AppTypography.caption(
                                      fontSize: 12.5,
                                      color: AdminColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                        final actionButton = item.onAction == null
                            ? null
                            : FilledButton.tonalIcon(
                                onPressed: item.onAction,
                                icon: const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 15,
                                ),
                                label: Text(
                                  item.actionLabel,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: item.severityColor
                                      .withValues(alpha: 0.12),
                                  foregroundColor: item.severityColor,
                                  minimumSize: const Size(0, 38),
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                ),
                              );

                        return Container(
                          width: cardWidth,
                          decoration: BoxDecoration(
                            color: item.severityColor.withValues(alpha: 0.035),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: item.severityColor.withValues(alpha: 0.22),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Container(
                                    width: 4,
                                    color: item.severityColor,
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: itemCompact
                                          ? Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                contentRow,
                                                if (actionButton != null) ...[
                                                  const SizedBox(height: 12),
                                                  Align(
                                                    alignment:
                                                        Alignment.centerRight,
                                                    child: actionButton,
                                                  ),
                                                ],
                                              ],
                                            )
                                          : Row(
                                              children: [
                                                Expanded(child: contentRow),
                                                if (actionButton != null) ...[
                                                  const SizedBox(width: 14),
                                                  actionButton,
                                                ],
                                              ],
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<_DayBarPoint> _buildLast7DaysSeries(
    int todayCompleted,
    int todayTotal,
  ) {
    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    final byDate = <String, DailyLogSummary>{
      for (final log in recentDailyLogs) log.date: log,
    };

    final points = <_DayBarPoint>[];
    for (int offset = 6; offset >= 0; offset--) {
      final dt = now.subtract(Duration(days: offset));
      final dateStr = DateFormat('yyyy-MM-dd').format(dt);
      final dayLabel = DateFormat('E').format(dt);
      final dateLabel = DateFormat('d MMM').format(dt);
      if (dateStr == todayStr) {
        final pct =
            todayTotal > 0 ? (todayCompleted / todayTotal).clamp(0.0, 1.0) : 0.0;
        points.add(
          _DayBarPoint(dayLabel, dateLabel, pct, '$todayCompleted/$todayTotal'),
        );
      } else {
        final match = byDate[dateStr];
        if (match != null && match.totalMealCount > 0) {
          final pct =
              (match.completedMealCount / match.totalMealCount).clamp(0.0, 1.0);
          points.add(
            _DayBarPoint(
              dayLabel,
              dateLabel,
              pct,
              '${match.completedMealCount}/${match.totalMealCount}',
            ),
          );
        } else {
          points.add(_DayBarPoint(dayLabel, dateLabel, 0.0, '0'));
        }
      }
    }
    return points;
  }

  Widget _build7DayChartBox(List<_DayBarPoint> points) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '7-Day Meal Adherence Trend',
                  style: AppTypography.title(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Target: 80%',
                style: AppTypography.caption(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF15803D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 150,
            child: CustomPaint(
              painter: _AdherenceBarChartPainter(points: points),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: points
                .map(
                  (pt) => Column(
                    children: [
                      Text(
                        pt.dayLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AdminColors.textMain,
                        ),
                      ),
                      Text(
                        pt.dateLabel,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AdminColors.textSecondary,
                        ),
                      ),
                      Text(
                        pt.countLabel == '0'
                            ? '0%'
                            : '${(pt.ratio * 100).round()}% (${pt.countLabel})',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AdminColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightTrendBox() {
    return _WeightTrajectoryBox(
      weightLogs: weightLogs,
      targetWeightKg: targetWeightKg,
    );
  }

  List<ImprovementAction> _deriveActionableNextSteps({
    required double mealPct,
    required int completedToday,
    required int totalPrescribedMeals,
    required double waterPct,
    required int waterGlasses,
    required int targetGlasses,
    required double stepsPct,
    required int steps,
    required int goalSteps,
    required double sleepHrs,
  }) {
    final actions = <ImprovementAction>[];

    if (!patient.hasActivePlan) {
      actions.add(
        ImprovementAction(
          area: 'Diet Plan',
          observation: 'No published diet plan is active yet.',
          nextStep: 'Upload a clinical chart or build & publish meals for this patient.',
          severityColor: AdminColors.error,
          icon: Icons.restaurant_menu_rounded,
          actionLabel: 'Create Diet Plan',
          onAction: onOpenDietEditor,
        ),
      );
    } else if (mealPct < 0.75) {
      actions.add(
        ImprovementAction(
          area: 'Meal Logging',
          observation:
              'Only $completedToday of $totalPrescribedMeals meals logged today.',
          nextStep: 'Review meal slots and check if circadian timings match their routine.',
          severityColor: const Color(0xFFD97706),
          icon: Icons.event_note_rounded,
          actionLabel: 'Review Meal Logs',
          onAction: onOpenPatientLogs,
        ),
      );
    }

    if (waterPct < 0.6) {
      actions.add(
        ImprovementAction(
          area: 'Hydration',
          observation:
              'Currently $waterGlasses/$targetGlasses glasses logged today.',
          nextStep: 'Encourage pre-meal warm water intake or send a hydration reminder.',
          severityColor: const Color(0xFF0284C7),
          icon: Icons.water_drop_rounded,
          actionLabel: 'Log Water',
          onAction: onLogVitalsOrData,
        ),
      );
    }

    if (stepsPct < 0.5) {
      actions.add(
        ImprovementAction(
          area: 'Activity & Steps',
          observation:
              '${NumberFormat('#,###').format(steps)} of ${NumberFormat('#,###').format(goalSteps)} daily steps.',
          nextStep: 'Recommend a gentle 15-minute post-meal walk in their movement plan.',
          severityColor: const Color(0xFF0D9488),
          icon: Icons.directions_walk_rounded,
          actionLabel: 'Update Steps',
          onAction: onLogVitalsOrData,
        ),
      );
    }

    if (weightLogs.isEmpty && bglLogs.isEmpty) {
      actions.add(
        ImprovementAction(
          area: 'Biometric Check-In',
          observation: 'No recent weight or BGL entries logged.',
          nextStep: 'Record baseline weight and blood glucose to track progress over time.',
          severityColor: AdminColors.primary,
          icon: Icons.monitor_weight_outlined,
          actionLabel: 'Log Vitals / Data',
          onAction: onLogVitalsOrData,
        ),
      );
    } else if (sleepHrs > 0 && sleepHrs < 6.5) {
      actions.add(
        ImprovementAction(
          area: 'Sleep Recovery',
          observation: 'Sleep logged at ${sleepHrs.toStringAsFixed(1)} hrs (below 7h).',
          nextStep: 'Review evening meal timing so dinner finishes 2+ hours before bed.',
          severityColor: const Color(0xFF7C3AED),
          icon: Icons.bedtime_outlined,
          actionLabel: 'Check Schedule',
          onAction: onOpenDietEditor,
        ),
      );
    }

    if (actions.isEmpty) {
      actions.add(
        ImprovementAction(
          area: 'On Track',
          observation: 'Meal adherence, hydration, and activity are all progressing well.',
          nextStep: 'Continue regular check-ins and prepare the next phase diet update.',
          severityColor: const Color(0xFF15803D),
          icon: Icons.check_circle_outline_rounded,
          actionLabel: 'View Detailed Logs',
          onAction: onOpenPatientLogs,
        ),
      );
    }

    return actions;
  }
}

class _GaugeMetricCard extends StatelessWidget {
  final String label;
  final String valueText;
  final double percent;
  final Color color;
  final String subtitle;

  const _GaugeMetricCard({
    required this.label,
    required this.valueText,
    required this.percent,
    required this.color,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final pctInt = (percent * 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            height: 54,
            child: CustomPaint(
              painter: _RingGaugePainter(percent: percent, color: color),
              child: Center(
                child: Text(
                  '$pctInt%',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AdminColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  valueText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: AdminColors.textMain,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AdminColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingGaugePainter extends CustomPainter {
  final double percent;
  final Color color;

  _RingGaugePainter({required this.percent, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - 6) / 2;

    final trackPaint = Paint()
      ..color = AdminColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawCircle(center, radius, trackPaint);

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * percent.clamp(0.0, 1.0),
      false,
      fillPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingGaugePainter oldDelegate) =>
      oldDelegate.percent != percent || oldDelegate.color != color;
}

class _DayBarPoint {
  final String dayLabel;
  final String dateLabel;
  final double ratio;
  final String countLabel;

  _DayBarPoint(this.dayLabel, this.dateLabel, this.ratio, this.countLabel);
}

class _AdherenceBarChartPainter extends CustomPainter {
  final List<_DayBarPoint> points;

  _AdherenceBarChartPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    // Subtle horizontal guide lines + 80% target line
    final guidePaint = Paint()
      ..color = AdminColors.border.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      guidePaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      guidePaint,
    );

    final targetY = size.height * 0.2; // 80% line
    final targetPaint = Paint()
      ..color = const Color(0xFF15803D).withValues(alpha: 0.45)
      ..strokeWidth = 1.4;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(
        Offset(x, targetY),
        Offset(math.min(x + 5, size.width), targetY),
        targetPaint,
      );
    }

    final slotWidth = size.width / points.length;
    final barWidth = math.min(28.0, slotWidth * 0.52);

    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      final xCenter = (i * slotWidth) + (slotWidth / 2);
      final left = xCenter - (barWidth / 2);

      // Background track
      final trackRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, 6, barWidth, size.height - 6),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        trackRect,
        Paint()..color = AdminColors.peachSurface.withValues(alpha: 0.5),
      );

      final barHeight = math.max(
        pt.ratio > 0 ? 8.0 : 0.0,
        (size.height - 6) * pt.ratio,
      );
      if (barHeight > 0) {
        final color = pt.ratio >= 0.75
            ? const Color(0xFF15803D)
            : (pt.ratio >= 0.4
                ? const Color(0xFFD97706)
                : AdminColors.primary);
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, size.height - barHeight, barWidth, barHeight),
          const Radius.circular(6),
        );
        canvas.drawRRect(rect, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AdherenceBarChartPainter oldDelegate) => true;
}

class _WeightSparklinePainter extends CustomPainter {
  final List<double> weights;
  final double targetWeight;

  _WeightSparklinePainter({
    required this.weights,
    required this.targetWeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (weights.length < 2) return;

    double minV = math.min(targetWeight, weights.reduce(math.min)) - 1.5;
    double maxV = math.max(targetWeight, weights.reduce(math.max)) + 1.5;
    if ((maxV - minV).abs() < 1) {
      minV -= 2;
      maxV += 2;
    }

    double yFor(double v) {
      final norm = ((v - minV) / (maxV - minV)).clamp(0.0, 1.0);
      return size.height - 12 - (norm * (size.height - 24));
    }

    // Target line
    final tY = yFor(targetWeight);
    final tPaint = Paint()
      ..color = AdminColors.primary.withValues(alpha: 0.4)
      ..strokeWidth = 1.4;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(
        Offset(x, tY),
        Offset(math.min(x + 5, size.width), tY),
        tPaint,
      );
    }

    final path = Path();
    final points = <Offset>[];
    final stepX = (size.width - 24) / (weights.length - 1);
    for (int i = 0; i < weights.length; i++) {
      final pt = Offset(12 + (i * stepX), yFor(weights[i]));
      points.add(pt);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }

    final linePaint = Paint()
      ..color = AdminColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    final dotFill = Paint()..color = AdminColors.card;
    final dotStroke = Paint()
      ..color = AdminColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      canvas.drawCircle(pt, 4.5, dotFill);
      canvas.drawCircle(pt, 4.5, dotStroke);

      final tp = TextPainter(
        text: TextSpan(
          text: weights[i].toStringAsFixed(1),
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AdminColors.textMain,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      final labelY =
          (pt.dy - tp.height - 6) < 0 ? pt.dy + 7 : pt.dy - tp.height - 6;
      final labelX = (pt.dx - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(labelX, labelY));
    }
  }

  @override
  bool shouldRepaint(covariant _WeightSparklinePainter oldDelegate) => true;
}

class _WeightTrajectoryBox extends StatefulWidget {
  final List<WeightLog> weightLogs;
  final double targetWeightKg;

  const _WeightTrajectoryBox({
    required this.weightLogs,
    required this.targetWeightKg,
  });

  @override
  State<_WeightTrajectoryBox> createState() => _WeightTrajectoryBoxState();
}

class _WeightTrajectoryBoxState extends State<_WeightTrajectoryBox> {
  int _entryLimit = 7;

  @override
  Widget build(BuildContext context) {
    final sorted = List<WeightLog>.from(widget.weightLogs)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final recent = (_entryLimit > 0 && sorted.length > _entryLimit)
        ? sorted.sublist(sorted.length - _entryLimit)
        : sorted;
    final delta = recent.length >= 2
        ? ((recent.last.weightKg - recent.first.weightKg) * 10).round() / 10.0
        : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Weight Trajectory',
                  style: AppTypography.title(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ...const [7, 14, 30, 0].map((lim) {
                final sel = _entryLimit == lim;
                return Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: InkWell(
                    onTap: () => setState(() => _entryLimit = lim),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: sel ? AdminColors.primary : AdminColors.card,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: sel ? AdminColors.primary : AdminColors.border,
                        ),
                      ),
                      child: Text(
                        lim == 0 ? 'All' : '$lim',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: sel ? Colors.white : AdminColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(width: 4),
              Text(
                'Target: ${widget.targetWeightKg.toStringAsFixed(1)} kg',
                style: AppTypography.caption(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: AdminColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (recent.length >= 2) ...[
            SizedBox(
              height: 150,
              child: CustomPaint(
                painter: _WeightSparklinePainter(
                  weights: recent.map((w) => w.weightKg).toList(),
                  targetWeight: widget.targetWeightKg,
                ),
                child: const SizedBox.expand(),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: (recent.length <= 7
                      ? recent
                      : [
                          recent.first,
                          recent[recent.length ~/ 2],
                          recent.last,
                        ])
                  .map(
                    (w) => Column(
                      children: [
                        Text(
                          DateFormat('d MMM').format(w.timestamp),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AdminColors.textMain,
                          ),
                        ),
                        Text(
                          '${w.weightKg.toStringAsFixed(1)} kg',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AdminColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  'Start (${DateFormat('d MMM').format(recent.first.timestamp)}): ${recent.first.weightKg.toStringAsFixed(1)} kg',
                  style: AppTypography.caption(fontSize: 11.5),
                ),
                if (delta != null)
                  Text(
                    'Δ ${delta > 0 ? '+' : ''}${delta.toStringAsFixed(1)} kg',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: delta <= 0
                          ? const Color(0xFF15803D)
                          : const Color(0xFFD97706),
                    ),
                  ),
                Text(
                  'Latest (${DateFormat('d MMM').format(recent.last.timestamp)}): ${recent.last.weightKg.toStringAsFixed(1)} kg',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AdminColors.primary,
                  ),
                ),
              ],
            ),
          ] else
            SizedBox(
              height: 170,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.show_chart_rounded,
                      size: 36,
                      color: AdminColors.textSecondary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      recent.length == 1
                          ? 'Latest (${DateFormat('d MMM').format(recent.first.timestamp)}): ${recent.first.weightKg.toStringAsFixed(1)} kg'
                          : 'No weight logs recorded yet',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Log at least 2 entries to view trend curve.',
                      style: AppTypography.caption(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
