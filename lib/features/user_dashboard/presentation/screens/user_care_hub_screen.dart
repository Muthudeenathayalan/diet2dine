import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/motion_helpers.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../diet_plans/controllers/diet_plan_controller.dart';
import '../../../health_trackers/controllers/health_tracker_controllers.dart';
import '../widgets/health_trackers_care_section.dart';

/// Dedicated Tab 4 screen housing Health Trackers & Care in a unified 2x2 grid
/// with custom vector emblems.
class UserCareHubScreen extends ConsumerWidget {
  const UserCareHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserModelProvider).value;
    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryLight),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    final bglLogs = ref.watch(bglLogsProvider).value ?? const [];
    final bglMetricStr = bglLogs.isNotEmpty
        ? '${bglLogs.first.levelMgDl.toStringAsFixed(0)} mg/dL'
        : 'Log BGL';

    final meds = ref.watch(medicationsProvider).value ?? const [];
    final medsMetricStr =
        meds.isNotEmpty ? '${meds.length} scheduled' : 'None active';

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final activePlan = ref
        .watch(
          userActivePlanProvider(
            ActivePlanParams(userId: user.uid, localDate: todayStr),
          ),
        )
        .value;
    final bool hasPublishedFoodPlan =
        (activePlan != null && activePlan.meals.isNotEmpty) ||
            user.hasActivePlan;
    final sksStart = (user.sksPrescription?['start'] as String?)?.trim();
    final sksMetric = (sksStart != null && sksStart.isNotEmpty)
        ? 'Start•Keep•Stop'
        : 'Habit Plan';

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Health Trackers & Care',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.serifHeading(
                                fontSize: 25,
                                color: textColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Clinical trackers, recipes, billing & privacy tools',
                              style: AppTypography.caption(
                                fontSize: 13,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => context.push('/app/settings'),
                        tooltip: 'Settings & Profile',
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: borderColor),
                          ),
                          child: Icon(
                            Icons.person_rounded,
                            size: 20,
                            color: primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 2x2 Grid Health Trackers & Care filling the viewport cleanly
                  GentleReveal(
                    child: HealthTrackersCareSection(
                      bglMetric: bglMetricStr,
                      medsMetric: medsMetricStr,
                      followUpMetric: sksMetric,
                      showHeader: false,
                      showSelfFoodLog: !hasPublishedFoodPlan,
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
