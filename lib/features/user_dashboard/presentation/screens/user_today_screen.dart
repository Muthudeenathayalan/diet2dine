import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/diet2dine_states.dart';
import '../../../../core/widgets/motion_helpers.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../diet_plans/controllers/diet_plan_controller.dart';
import '../../../diet_plans/models/meal_model.dart';
import '../../../diet_plans/models/meal_schedule_slot.dart';
import '../../../diet_plans/controllers/patient_schedule_controller.dart';
import '../../../diet_plans/presentation/widgets/smart_grocery_list_modal.dart';
import '../../../meals/controllers/meal_controller.dart';
import '../../../meals/controllers/meal_swap_controller.dart';
import '../../../meals/models/meal_log_model.dart';
import '../../../meals/presentation/screens/track_my_food_screen.dart';
import '../../../meals/presentation/widgets/swap_my_plate_sheet.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';
import '../../../questionnaires/models/clinical_intake_profile.dart';
import '../../../health_trackers/controllers/health_tracker_controllers.dart';
import '../../../health_trackers/presentation/widgets/bedtime_reminder_card.dart';
import '../../../health_trackers/repositories/health_tracker_repository.dart';
import '../widgets/botanical_daily_summary_card.dart';
import '../widgets/self_food_diary_board.dart';
import '../widgets/sks_habit_card.dart';

class UserTodayScreen extends ConsumerStatefulWidget {
  final VoidCallback? onNavigateToPlan;
  final VoidCallback? onNavigateToProfile;

  const UserTodayScreen({
    super.key,
    this.onNavigateToPlan,
    this.onNavigateToProfile,
  });

  @override
  ConsumerState<UserTodayScreen> createState() => _UserTodayScreenState();
}

class _UserTodayScreenState extends ConsumerState<UserTodayScreen> {
  late DateTime _currentDateTime;

  @override
  void initState() {
    super.initState();
    _currentDateTime = DateTime.now();
  }

  void _openTrackMyFood([String? category]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TrackMyFoodScreen(initialCategory: category),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserModelProvider);
    final user = userAsync.value;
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
      return const Scaffold(body: Center(child: Diet2DineLoadingState()));
    }

    final selectedDate = ref.watch(selectedTrackingDateProvider);
    final todayStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    final planParams = ActivePlanParams(userId: user.uid, localDate: todayStr);
    final activePlanAsync = ref.watch(userActivePlanProvider(planParams));

    final mealLogsParams = MealLogParams(userId: user.uid, localDate: todayStr);
    final todayLogsAsync = ref.watch(todayMealLogsProvider(mealLogsParams));
    final completedMap = todayLogsAsync.value ?? <String, MealLogModel>{};

    final patientSchedule = ref.watch(patientScheduleProvider);
    final clinicalIntake = ref.watch(clinicalIntakeProvider);

    final waterLogAsync = ref.watch(todayWaterProvider);
    final currentGlasses = waterLogAsync.value?.glasses ?? 0;
    final targetGlasses = waterLogAsync.value?.targetGlasses ?? 8;
    final weightLogs = ref.watch(weightLogsProvider).value ?? const [];
    final latestWeightStr = weightLogs.isNotEmpty
        ? '${weightLogs.first.weightKg.toStringAsFixed(1)} kg'
        : 'Log weight';
    final stepsVal = ref.watch(todayStepsProvider).value?.steps ?? 0;
    final sleepLog = ref.watch(todaySleepProvider).value;
    final sleepMetricStr =
        sleepLog != null ? '${sleepLog.hours.toStringAsFixed(1)} hrs' : 'Log sleep';

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      body: SafeArea(
        child: Builder(
          builder: (context) {
            final plan = activePlanAsync.value;
            final meals = plan?.meals ?? [];
            final totalMealsCount = meals.isNotEmpty ? meals.length : 3;
            final completedCount = completedMap.values
                .where((l) => l.completed)
                .length;

            // Determine active meal dynamically using personalized circadian schedule
            final activeSlot = patientSchedule.activeSlot;
            final activeSlotId =
                (activeSlot?.slotId ?? patientSchedule.activeSlotId).toLowerCase();
            MealModel activeMeal =
                meals.isNotEmpty ? meals.first : _defaultMeal();
            for (final m in meals) {
              final type = m.mealType.toLowerCase();
              if (type.contains(activeSlotId) ||
                  (activeSlotId == 'pre_workout' &&
                      (type.contains('snack') || type.contains('tea'))) ||
                  (activeSlotId == 'bed_time' &&
                      (type.contains('bed') || type.contains('night')))) {
                activeMeal = m;
                break;
              }
            }

            ref.watch(mealSwapProvider);
            final swapController = ref.watch(mealSwapProvider.notifier);
            final isPlateSwapped = swapController.isSlotSwapped(activeSlotId);
            final effectiveActiveMeal =
                swapController.resolveMeal(activeSlotId, activeMeal);

            final isMealDone = completedMap[effectiveActiveMeal.mealId]?.completed ??
                completedMap[effectiveActiveMeal.mealType.toLowerCase()]?.completed ??
                false;

            // Care approval lifecycle states
            final bool isDietitianApproved =
                user.dietitianApproved == true ||
                user.hasActivePlan ||
                clinicalIntake.status == 'approved' ||
                user.status == 'approved' ||
                user.status == 'active';

            final bool isPendingDietitianReview =
                !isDietitianApproved &&
                (clinicalIntake.hasPendingApproval ||
                 clinicalIntake.status == 'pending_approval' ||
                 user.status == 'pending_approval' ||
                 user.hasPendingApproval);

            final bool hasUploadedDietPlan =
                plan != null &&
                meals.isNotEmpty;

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 960;
                final isTablet = constraints.maxWidth >= 600 && !isWide;
                final isDesktopNav = MediaQuery.sizeOf(context).width >= 1024;

                final homeFollowUpStack = _buildHomeHabitAndGrocerySection(
                  context: context,
                  sksPrescription: user.sksPrescription,
                  targetBedtime: clinicalIntake.bedTime.isNotEmpty
                      ? clinicalIntake.bedTime
                      : '10:30 PM',
                  hasAssignedPlan: hasUploadedDietPlan,
                  assignedMeals: meals,
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                );

                return Stack(
                  children: [
                    SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide ? 24 : (isTablet ? 20 : 16),
                        vertical: 20,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: isWide ? 1240 : (isTablet ? 840 : 560),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // 1. Top Bar & Logo Badge: "Welcome to Diet 2 Dine"
                              _buildWelcomeHeader(
                                context: context,
                                displayName: user.displayName,
                                primaryColor: primaryColor,
                                textColor: textColor,
                                secondaryTextColor: secondaryTextColor,
                                borderColor: borderColor,
                                isDark: isDark,
                              ),

                              const SizedBox(height: 16),

                              // Book a Call ("Consult a Nutritionist / Book Now") at TOP of Dashboard
                              _buildConsultNutritionistBanner(
                                context: context,
                                primaryColor: primaryColor,
                                textColor: textColor,
                                secondaryTextColor: secondaryTextColor,
                                isDark: isDark,
                              ),

                              const SizedBox(height: 18),

                              if (isWide) ...[
                                // WIDESCREEN 2-COLUMN BALANCED CLINICAL DASHBOARD
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // LEFT PRIMARY COLUMN (Flex 7): Notice + Self Food Log / Admin Track My Food -> 2x2 Vitals Grid
                                    Expanded(
                                      flex: 7,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          GentleReveal(
                                            child: hasUploadedDietPlan
                                                ? _buildTrackFoodHeroRectangle(
                                                    context: context,
                                                    activeMeal: effectiveActiveMeal,
                                                    originalMeal: activeMeal,
                                                    isSwapped: isPlateSwapped,
                                                    activeSlot: activeSlot,
                                                    activeSlotId: activeSlotId,
                                                    completedCount: completedCount,
                                                    totalCount: totalMealsCount,
                                                    isCompleted: isMealDone,
                                                    primaryColor: primaryColor,
                                                    surfaceColor: surfaceColor,
                                                    borderColor: borderColor,
                                                    textColor: textColor,
                                                    secondaryTextColor:
                                                        secondaryTextColor,
                                                    isDark: isDark,
                                                  )
                                                : _buildDashboardSelfFoodSection(
                                                    context: context,
                                                    userId: user.uid,
                                                    selectedDate: selectedDate,
                                                    todayStr: todayStr,
                                                    planId: plan?.planId,
                                                    planVersion: plan?.version,
                                                    intake: clinicalIntake,
                                                    isPendingReview:
                                                        isPendingDietitianReview,
                                                    primaryColor: primaryColor,
                                                    surfaceColor: surfaceColor,
                                                    borderColor: borderColor,
                                                    textColor: textColor,
                                                    secondaryTextColor:
                                                        secondaryTextColor,
                                                    isDark: isDark,
                                                  ),
                                          ),

                                          const SizedBox(height: 18),

                                          // 2x2 Quick Pastel Vitals Grid (Steps, Water, Current Weight, Sleep Rest) UNDER Track Meals
                                          GentleReveal(
                                            delayMs: 50,
                                            child: BotanicalDailySummaryCard(
                                              currentWaterGlasses: currentGlasses,
                                              targetWaterGlasses: targetGlasses,
                                              stepsCount: stepsVal,
                                              weightLabel: latestWeightStr,
                                              sleepLabel: sleepMetricStr,
                                              onQuickLogFood: () =>
                                                  _openTrackMyFood(),
                                              onTapWater: () =>
                                                  context.push('/water'),
                                              onTapSteps: () =>
                                                  context.push('/steps'),
                                              onTapWeight: () =>
                                                  context.push('/weight'),
                                              onTapSleep: () =>
                                                  context.push('/sleep'),
                                            ),
                                          ),

                                          const SizedBox(height: 18),
                                          homeFollowUpStack,
                                        ],
                                      ),
                                    ),

                                    const SizedBox(width: 24),

                                    // RIGHT CLINICAL CARE & SUMMARY COLUMN (Flex 5)
                                    Expanded(
                                      flex: 5,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          _buildClinicalIntakeBanner(
                                            context: context,
                                            profile: clinicalIntake,
                                            primaryColor: primaryColor,
                                            textColor: textColor,
                                            secondaryTextColor: secondaryTextColor,
                                            isDark: isDark,
                                            isDietitianApproved: isDietitianApproved,
                                          ),
                                          const SizedBox(height: 14),
                                          _buildCareHubShortcutCard(
                                            context: context,
                                            primaryColor: primaryColor,
                                            surfaceColor: surfaceColor,
                                            borderColor: borderColor,
                                            textColor: textColor,
                                            secondaryTextColor: secondaryTextColor,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ] else ...[
                                // MOBILE & TABLET SINGLE-COLUMN FLOW (< 960px)
                                _buildClinicalIntakeBanner(
                                  context: context,
                                  profile: clinicalIntake,
                                  primaryColor: primaryColor,
                                  textColor: textColor,
                                  secondaryTextColor: secondaryTextColor,
                                  isDark: isDark,
                                  isDietitianApproved: isDietitianApproved,
                                ),

                                const SizedBox(height: 18),

                                // FOOD TRACKING SECTION: Admin-assigned Track My Food OR Assigned-Soon Notice + Self Food Log
                                GentleReveal(
                                  child: hasUploadedDietPlan
                                      ? _buildTrackFoodHeroRectangle(
                                          context: context,
                                          activeMeal: effectiveActiveMeal,
                                          originalMeal: activeMeal,
                                          isSwapped: isPlateSwapped,
                                          activeSlot: activeSlot,
                                          activeSlotId: activeSlotId,
                                          completedCount: completedCount,
                                          totalCount: totalMealsCount,
                                          isCompleted: isMealDone,
                                          primaryColor: primaryColor,
                                          surfaceColor: surfaceColor,
                                          borderColor: borderColor,
                                          textColor: textColor,
                                          secondaryTextColor: secondaryTextColor,
                                          isDark: isDark,
                                        )
                                      : _buildDashboardSelfFoodSection(
                                          context: context,
                                          userId: user.uid,
                                          selectedDate: selectedDate,
                                          todayStr: todayStr,
                                          planId: plan?.planId,
                                          planVersion: plan?.version,
                                          intake: clinicalIntake,
                                          isPendingReview: isPendingDietitianReview,
                                          primaryColor: primaryColor,
                                          surfaceColor: surfaceColor,
                                          borderColor: borderColor,
                                          textColor: textColor,
                                          secondaryTextColor: secondaryTextColor,
                                          isDark: isDark,
                                        ),
                                ),

                                const SizedBox(height: 18),

                                // 2x2 Quick Pastel Vitals Grid (Steps, Water, Current Weight, Sleep Rest) UNDER Track Meals
                                GentleReveal(
                                  delayMs: 50,
                                  child: BotanicalDailySummaryCard(
                                    currentWaterGlasses: currentGlasses,
                                    targetWaterGlasses: targetGlasses,
                                    stepsCount: stepsVal,
                                    weightLabel: latestWeightStr,
                                    sleepLabel: sleepMetricStr,
                                    onQuickLogFood: () => _openTrackMyFood(),
                                    onTapWater: () => context.push('/water'),
                                    onTapSteps: () => context.push('/steps'),
                                    onTapWeight: () => context.push('/weight'),
                                    onTapSleep: () => context.push('/sleep'),
                                  ),
                                ),

                                const SizedBox(height: 18),
                                homeFollowUpStack,
                              ],

                              const SizedBox(height: 148),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Single-button Quick Hydration dock at bottom-right of Home page
                    Positioned(
                      right: isDesktopNav ? 24 : 16,
                      bottom: isDesktopNav ? 24 : 92,
                      child: _buildQuickHydrationFloatingButton(
                        context: context,
                        userId: user.uid,
                        todayStr: todayStr,
                        currentGlasses: currentGlasses,
                        targetGlasses: targetGlasses,
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildClinicalIntakeBanner({
    required BuildContext context,
    required ClinicalIntakeProfile profile,
    required Color primaryColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
    bool isDietitianApproved = false,
  }) {
    final bool isApproved = isDietitianApproved || profile.status == 'approved';
    if (isApproved) return const SizedBox.shrink();
    final bool isPending =
        profile.hasPendingApproval || profile.status == 'pending_approval';

    final Color bannerColor = isPending
        ? const Color(0xFFD97706)
        : (isApproved ? const Color(0xFF10B981) : primaryColor);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bannerColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: bannerColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: bannerColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPending
                  ? Icons.hourglass_top_rounded
                  : (isApproved
                      ? Icons.verified_user_rounded
                      : (profile.isCompleted
                          ? Icons.health_and_safety_rounded
                          : Icons.assignment_late_rounded)),
              color: bannerColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPending
                      ? 'Clinical Intake Submitted • Awaiting Nutritionist Approval'
                      : (isApproved
                          ? 'Clinical Intake Approved by Nutritionist'
                          : (profile.isCompleted
                              ? 'Clinical Profile Active (BMI: ${profile.bmi})'
                              : 'Mandatory Clinical Intake Required')),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: bannerColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isPending
                      ? 'Nutritionist is still working for your diet goal.'
                      : (isApproved
                          ? 'Approved by your Nutritionist. Soon the diet will be displayed.'
                          : (profile.isCompleted
                              ? '${profile.gender} • ${profile.age} yrs • Goal: ${profile.primaryGoal}'
                              : 'Required to calculate your BMR and calibrate circadian meal times.')),
                  style: TextStyle(
                    fontSize: 11,
                    color: secondaryTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isApproved)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFF10B981).withValues(alpha: 0.4),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded,
                      size: 14, color: Color(0xFF10B981)),
                  SizedBox(width: 4),
                  Text(
                    'Approved',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF047857),
                    ),
                  ),
                ],
              ),
            )
          else if (isPending)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                ),
              ),
              child: const Text(
                'Pending Approval',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFB45309),
                ),
              ),
            )
          else
            ElevatedButton(
              onPressed: () => context.push('/mandatory-intake'),
              style: ElevatedButton.styleFrom(
                backgroundColor: bannerColor,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Start',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  /// Self Food Log card rendered directly on Today Dashboard for random / unassigned
  /// users until the user contacts Admin/Nutritionist and receives an assigned plan.
  Widget _buildDashboardSelfFoodSection({
    required BuildContext context,
    required String userId,
    required DateTime selectedDate,
    required String todayStr,
    String? planId,
    int? planVersion,
    required ClinicalIntakeProfile intake,
    required bool isPendingReview,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    final now = DateTime.now();
    final todayNormalized = DateTime(now.year, now.month, now.day);
    final selectedNormalized =
        DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    final isSelectedToday = selectedNormalized == todayNormalized;
    final dateDisplay = isSelectedToday
        ? 'Today, ${DateFormat('d MMM').format(selectedDate)}'
        : DateFormat('EEE, d MMM').format(selectedDate);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Prominent calm notice directly ABOVE Self Food Log
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.selectedSurfaceDark
                : const Color(0xFFEAF5EF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: primaryColor.withValues(alpha: 0.25),
              width: 1.1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isPendingReview
                      ? Icons.hourglass_top_rounded
                      : Icons.schedule_rounded,
                  size: 16,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Your meals will be assigned soon. Until then, you can track your own food log.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: 1.2),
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
                      color: primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.restaurant_menu_rounded,
                      color: primaryColor,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Self Food Log',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.serifHeading(
                            fontSize: 20,
                            color: textColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Auto-calculated targets from your Height & Weight',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption(
                            fontSize: 12,
                            color: secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Daily Calendar Switcher inside Self Food Log
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.selectedSurfaceDark
                      : const Color(0xFFF3F7F4),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: borderColor.withValues(alpha: 0.8),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      tooltip: 'Previous day',
                      icon: Icon(
                        Icons.chevron_left_rounded,
                        size: 20,
                        color: textColor,
                      ),
                      onPressed: () {
                        ref
                            .read(selectedTrackingDateProvider.notifier)
                            .setDate(
                              selectedNormalized.subtract(
                                const Duration(days: 1),
                              ),
                            );
                      },
                    ),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedNormalized.isAfter(todayNormalized)
                                ? todayNormalized
                                : selectedNormalized,
                            firstDate: DateTime(2024, 1, 1),
                            lastDate: todayNormalized,
                            helpText: 'Monitor Daily Self Food Log',
                          );
                          if (picked != null && context.mounted) {
                            ref
                                .read(selectedTrackingDateProvider.notifier)
                                .setDate(picked);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_month_rounded,
                                size: 16,
                                color: primaryColor,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  dateDisplay,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: textColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (!isSelectedToday) ...[
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => ref
                            .read(selectedTrackingDateProvider.notifier)
                            .setDate(todayNormalized),
                        child: Container(
                          margin: const EdgeInsets.only(right: 4),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Today',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: primaryColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      tooltip: 'Next day',
                      icon: Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: isSelectedToday
                            ? secondaryTextColor.withValues(alpha: 0.35)
                            : textColor,
                      ),
                      onPressed: isSelectedToday
                          ? null
                          : () {
                              final next = selectedNormalized.add(
                                const Duration(days: 1),
                              );
                              ref
                                  .read(selectedTrackingDateProvider.notifier)
                                  .setDate(
                                    next.isAfter(todayNormalized)
                                        ? todayNormalized
                                        : next,
                                  );
                            },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SelfFoodDiaryBoard(
                userId: userId,
                selectedDateStr: todayStr,
                planId: planId,
                planVersion: planVersion,
                intake: intake,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHomeHabitAndGrocerySection({
    required BuildContext context,
    required Map<String, dynamic>? sksPrescription,
    required String targetBedtime,
    required bool hasAssignedPlan,
    required List<MealModel> assignedMeals,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
  }) {
    final sksStart = (sksPrescription?['start'] as String?)?.trim();
    final sksKeep = (sksPrescription?['keep'] as String?)?.trim();
    final sksStop = (sksPrescription?['stop'] as String?)?.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GentleReveal(
          delayMs: 80,
          child: SksHabitCard(
            startHabit: (sksStart != null && sksStart.isNotEmpty)
                ? sksStart
                : 'Warm water in morning (300 ml)',
            keepHabit: (sksKeep != null && sksKeep.isNotEmpty)
                ? sksKeep
                : 'Keep walking for 40 min daily',
            stopHabit: (sksStop != null && sksStop.isNotEmpty)
                ? sksStop
                : 'Taking coffee or tea on empty stomach',
          ),
        ),
        const SizedBox(height: 16),
        GentleReveal(
          delayMs: 110,
          child: BedtimeReminderCard(
            targetBedtime: targetBedtime,
            onLogBedtimeMeal: () => _openTrackMyFood('Dinner'),
          ),
        ),
        if (hasAssignedPlan) ...[
          const SizedBox(height: 16),
          GentleReveal(
            delayMs: 140,
            child: InkWell(
              onTap: () => SmartGroceryListModal.show(
                context,
                assignedMeals: assignedMeals,
              ),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF10B981).withValues(alpha: 0.45),
                    width: 1.4,
                  ),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.shopping_cart_rounded,
                        color: Color(0xFF10B981),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Weekly Grocery & Supplies',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Items to buy based on your assigned diet plan',
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Open List',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuickHydrationFloatingButton({
    required BuildContext context,
    required String userId,
    required String todayStr,
    required int currentGlasses,
    required int targetGlasses,
  }) {
    return TactileScaleTap(
      onTap: () {
        final next = currentGlasses + 1;
        ref.read(healthTrackerRepositoryProvider).setWater(
              userId,
              todayStr,
              next,
              targetGlasses: targetGlasses,
            );
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Hydration logged: $next of $targetGlasses glasses today',
              ),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () {
                  ref.read(healthTrackerRepositoryProvider).setWater(
                        userId,
                        todayStr,
                        currentGlasses,
                        targetGlasses: targetGlasses,
                      );
                },
              ),
            ),
          );
      },
      child: Tooltip(
        message: 'Quick Hydration (+1 Glass)',
        child: Material(
          color: const Color(0xFF0284C7),
          elevation: 6,
          shadowColor: const Color(0xFF0284C7).withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0EA5E9), Color(0xFF0369A1)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.28),
                width: 1.2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.local_drink_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '+1 Glass ($currentGlasses/$targetGlasses)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCareHubShortcutCard({
    required BuildContext context,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Icon(Icons.health_and_safety_rounded, color: primaryColor, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Health Trackers & Care',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                Text(
                  'BGL, Workouts, Meds, SKS Habits, Bedtime & Groceries',
                  style: TextStyle(
                    fontSize: 12,
                    color: secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.go('/app/care'),
            child: const Text('Open'),
          ),
        ],
      ),
    );
  }

  MealModel _defaultMeal() {
    return const MealModel(
      mealId: 'lunch',
      name: 'Rice, dal & vegetables',
      mealType: 'lunch',
      time: '12:45 PM',
      portion: '1 small cup rice | 1 bowl dal | Cooked vegetables',
      description: 'Gentle yellow lentils cooked with cumin, spinach, and soft brown rice.',
      imageUrl: 'assets/images/rice_dal.jpg',
    );
  }

  /// 1. Welcome Header with Circular Logo Badge
  Widget _buildWelcomeHeader({
    required BuildContext context,
    required String? displayName,
    required Color primaryColor,
    required Color textColor,
    required Color secondaryTextColor,
    required Color borderColor,
    required bool isDark,
  }) {
    final firstName = displayName?.trim().split(' ').first ?? 'Friend';
    final dateStr = DateFormat('EEEE, d MMMM').format(_currentDateTime);

    return Row(
      children: [
        // Circular Navy & Gold Logo Badge
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFDFBA63), width: 2.0),
            boxShadow: const [
              BoxShadow(
                color: Color(0x25060A12),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/images/diet2dine_logo.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: AppColors.selectedSurfaceLight,
                child: const Center(
                  child: Text(
                    '2',
                    style: TextStyle(
                      color: AppColors.primaryLight,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'serif',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),

        // Welcome Text
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome to Diet 2 Dine',
                style: AppTypography.serifHeading(
                  fontSize: 20,
                  color: textColor,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
              ),
              const SizedBox(height: 2),
              Text(
                'Hi $firstName • $dateStr',
                style: AppTypography.caption(
                  fontSize: 12,
                  color: secondaryTextColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),

        // Profile / Settings Button
        IconButton(
          onPressed: () {
            if (widget.onNavigateToProfile != null) {
              widget.onNavigateToProfile!();
            } else {
              context.push('/app/settings');
            }
          },
          tooltip: 'Settings & Profile',
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark
                  ? AppColors.selectedSurfaceDark
                  : AppColors.selectedSurfaceLight,
              border: Border.all(color: borderColor, width: 1.2),
            ),
            child: Icon(Icons.person_outline_rounded, size: 22, color: primaryColor),
          ),
        ),
      ],
    );
  }

  /// 2. "Consult a Nutritionist" Banner from PDF:
  /// "(Inside upload my details then give book now)"
  Widget _buildConsultNutritionistBanner({
    required BuildContext context,
    required Color primaryColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  AppColors.selectedSurfaceDark,
                  AppColors.surfaceDark,
                ]
              : [
                  const Color(0xFFEAF5EF),
                  const Color(0xFFFFFFFF),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.25),
          width: 1.1,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: primaryColor,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.support_agent_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Consult a Nutritionist',
                  style: AppTypography.title(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Upload my details then book now for 1-on-1 care',
                  style: AppTypography.caption(
                    fontSize: 13,
                    color: secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => context.push('/consult-nutritionist'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 2,
            ),
            child: const Text(
              'Book Now',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  /// 3. BIG RECTANGLE: "Track Food" placed prominently above all features
  Widget _buildTrackFoodHeroRectangle({
    required BuildContext context,
    required MealModel activeMeal,
    required MealModel originalMeal,
    required bool isSwapped,
    MealScheduleSlot? activeSlot,
    required String activeSlotId,
    required int completedCount,
    required int totalCount,
    required bool isCompleted,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    String foodImage = 'assets/images/rice_dal.jpg';
    if (activeMeal.imageUrl != null &&
        activeMeal.imageUrl!.isNotEmpty &&
        !activeMeal.imageUrl!.startsWith('http')) {
      foodImage = activeMeal.imageUrl!;
    } else {
      final slotType = activeMeal.mealType.toLowerCase();
      if (slotType.contains('breakfast')) {
        foodImage = 'assets/images/idli.jpg';
      } else if (slotType.contains('dinner')) {
        foodImage = 'assets/images/chapati.jpg';
      }
    }

    final targetTimeDisplay = activeSlot?.targetTime ??
        (activeMeal.time.isNotEmpty ? activeMeal.time : 'Scheduled');

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: primaryColor.withValues(alpha: 0.5), width: 2.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18A63E27),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: () => _openTrackMyFood(activeSlotId),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Tag & Live Slot Indicator
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: primaryColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.swipe_rounded,
                                  size: 13, color: Colors.white),
                              SizedBox(width: 5),
                              Text(
                                '5 COMBOS • AUTO-SWIPE',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (activeSlot != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: activeSlot.isCurrentlyActive(_currentDateTime)
                                  ? const Color(0xFF10B981)
                                      .withValues(alpha: 0.15)
                                  : primaryColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: activeSlot.isCurrentlyActive(_currentDateTime)
                                    ? const Color(0xFF10B981)
                                    : primaryColor.withValues(alpha: 0.3),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              activeSlot.getStatusBadge(_currentDateTime),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: activeSlot.isCurrentlyActive(_currentDateTime)
                                    ? const Color(0xFF10B981)
                                    : primaryColor,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        if (isSwapped)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDFBA63)
                                  .withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFDFBA63),
                                width: 1,
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.swap_horiz_rounded,
                                    size: 12, color: Color(0xFFB45309)),
                                SizedBox(width: 4),
                                Text(
                                  'SWAPPED PLATE • APPROVED',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFB45309),
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    InkWell(
                      onTap: () async {
                        final slot = activeSlot;
                        final initial = slot != null
                            ? slot.toTimeOfDay()
                            : const TimeOfDay(hour: 12, minute: 0);
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: initial,
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: ColorScheme.light(
                                  primary: primaryColor,
                                  onPrimary: Colors.white,
                                  surface: isDark
                                      ? AppColors.surfaceDark
                                      : Colors.white,
                                  onSurface: textColor,
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) {
                          await ref
                              .read(patientScheduleProvider.notifier)
                              .updateSlotTime(activeSlotId, picked);
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: primaryColor.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.schedule_rounded,
                                size: 13, color: primaryColor),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '${activeMeal.mealType.toUpperCase()} • $targetTimeDisplay',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(Icons.edit_rounded,
                                size: 11, color: primaryColor),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Main Content Row: Food Photo + Big Title & Subtitle
                Row(
                  children: [
                    // Food Image Thumbnail
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox(
                        width: 90,
                        height: 90,
                        child: Image.asset(
                          foodImage,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: isDark
                                ? AppColors.selectedSurfaceDark
                                : AppColors.peachSurface,
                            child: Icon(Icons.restaurant, color: primaryColor, size: 36),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),

                    // Title & Description
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Track My Food',
                            style: AppTypography.serifHeading(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            activeMeal.name,
                            style: AppTypography.title(
                              fontSize: 16,
                              color: primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Swipe 5 food combinations (Hotstar style) & tick below to track.',
                            style: AppTypography.caption(
                              fontSize: 13,
                              color: secondaryTextColor,
                            ),
                          ),
                          if (activeSlot?.isCurrentlyActive(_currentDateTime) == true && !isCompleted) ...[
                            const SizedBox(height: 6),
                            const Row(
                              children: [
                                Icon(
                                  Icons.notifications_active_rounded,
                                  size: 13,
                                  color: Color(0xFF10B981),
                                ),
                                SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Meal Window Active • Savor your food mindfully',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF10B981),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Open Arrow
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.selectedSurfaceDark
                            : AppColors.peachSurface,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.arrow_forward_rounded, color: primaryColor, size: 22),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                Divider(color: borderColor, height: 1),
                const SizedBox(height: 12),

                // Bottom Status Strip
                Row(
                  children: [
                    Icon(
                      isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.schedule_rounded,
                      size: 16,
                      color: isCompleted ? AppColors.success : primaryColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        isCompleted
                            ? "${activeMeal.name} checked in!"
                            : "$completedCount of $totalCount meals completed today",
                        style: AppTypography.caption(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isCompleted ? AppColors.success : textColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Swap My Plate Action Button
                    InkWell(
                      onTap: () => SwapMyPlateSheet.show(
                        context,
                        slotId: activeSlotId,
                        originalMeal: originalMeal,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.selectedSurfaceDark
                              : const Color(0xFFF3EDFA),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSwapped
                                ? const Color(0xFFDFBA63)
                                : primaryColor.withValues(alpha: 0.35),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.swap_horiz_rounded,
                              size: 14,
                              color: isSwapped
                                  ? const Color(0xFFB45309)
                                  : primaryColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isSwapped ? 'Swapped' : 'Swap Plate',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isSwapped
                                    ? const Color(0xFFB45309)
                                    : primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Swipe & Track',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            size: 16, color: primaryColor),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
