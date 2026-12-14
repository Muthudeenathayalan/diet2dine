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
import '../../../diet_plans/models/meal_combo_models.dart';
import '../../../diet_plans/models/meal_model.dart';
import '../../../diet_plans/models/meal_schedule_slot.dart';
import '../../../diet_plans/controllers/patient_schedule_controller.dart';
import '../../../diet_plans/presentation/widgets/smart_grocery_list_modal.dart';
import '../../../meals/controllers/meal_controller.dart';
import '../../../meals/controllers/meal_swap_controller.dart';
import '../../../meals/models/meal_log_model.dart';
import '../../../meals/presentation/screens/track_my_food_screen.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';
import '../../../questionnaires/models/clinical_intake_profile.dart';
import '../../../health_trackers/controllers/health_tracker_controllers.dart';
import '../../controllers/sks_checkin_controller.dart';
import '../widgets/botanical_daily_summary_card.dart';
import '../widgets/self_food_diary_board.dart';
import '../widgets/sks_habit_card.dart';
import '../widgets/user_notifications_sheet.dart';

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
                      (type.contains('snack') ||
                          type.contains('tea') ||
                          type.contains('pre'))) ||
                  (activeSlotId == 'others' &&
                      (type.contains('other') ||
                          type.contains('custom') ||
                          type.contains('snack'))) ||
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
                completedMap[MealCategories.toTrackingKey(
                  effectiveActiveMeal.mealType,
                )]?.completed ??
                completedMap[activeSlotId]?.completed ??
                false;

            // Care approval lifecycle states
            final bool isDietitianApproved =
                user.hasActivePlan ||
                (clinicalIntake.isCompleted &&
                    (clinicalIntake.status == 'approved' ||
                        user.dietitianApproved == true));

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

                final vitalsGridCard = GentleReveal(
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
                );

                final homeFollowUpStack = _buildHomeHabitAndGrocerySection(
                  context: context,
                  userId: user.uid,
                  sksPrescription: user.sksPrescription,
                  hasAssignedPlan: hasUploadedDietPlan,
                  assignedMeals: meals,
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                );

                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 24 : (isTablet ? 20 : 16),
                    vertical: 20,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: isWide ? 1320 : (isTablet ? 840 : 560),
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
                                // LEFT PRIMARY COLUMN (Flex 7): Track My Food when Plan Published; Self Food Log until Plan Published
                                Expanded(
                                  flex: 7,
                                  child: GentleReveal(
                                    child: hasUploadedDietPlan
                                        ? _buildTrackFoodHeroRectangle(
                                            context: context,
                                            activeMeal: effectiveActiveMeal,
                                            hasUploadedDietPlan:
                                                hasUploadedDietPlan,
                                            isSwapped: isPlateSwapped,
                                            activeSlot: activeSlot,
                                            activeSlotId: activeSlotId,
                                            completedCount: completedCount,
                                            totalCount: totalMealsCount,
                                            isCompleted: isMealDone,
                                            upcomingStartDate: (plan
                                                        .effectiveStartDate
                                                        .isNotEmpty &&
                                                    plan.effectiveStartDate
                                                            .compareTo(
                                                                todayStr) >
                                                        0)
                                                ? plan.effectiveStartDate
                                                : null,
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
                                ),

                                const SizedBox(width: 24),

                                // RIGHT VITALS & CARE COLUMN (Flex 5): Banner + 2x2 Vitals Grid + SKS Habits (+ Grocery if assigned)
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _buildClinicalIntakeBanner(
                                        context: context,
                                        profile: clinicalIntake,
                                        primaryColor: primaryColor,
                                        textColor: textColor,
                                        secondaryTextColor: secondaryTextColor,
                                        isDark: isDark,
                                        isDietitianApproved:
                                            isDietitianApproved,
                                      ),
                                      vitalsGridCard,
                                      const SizedBox(height: 16),
                                      homeFollowUpStack,
                                      const SizedBox(height: 16),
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

                            // FOOD TRACKING SECTION: Track My Food ONLY when Plan Published; Self Food Log until Published (whether intake approved or not)
                            GentleReveal(
                              child: hasUploadedDietPlan
                                  ? _buildTrackFoodHeroRectangle(
                                      context: context,
                                      activeMeal: effectiveActiveMeal,
                                      hasUploadedDietPlan: hasUploadedDietPlan,
                                      isSwapped: isPlateSwapped,
                                      activeSlot: activeSlot,
                                      activeSlotId: activeSlotId,
                                      completedCount: completedCount,
                                      totalCount: totalMealsCount,
                                      isCompleted: isMealDone,
                                      upcomingStartDate: (plan
                                                  .effectiveStartDate
                                                  .isNotEmpty &&
                                              plan.effectiveStartDate
                                                      .compareTo(todayStr) >
                                                  0)
                                          ? plan.effectiveStartDate
                                          : null,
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
                            vitalsGridCard,

                            const SizedBox(height: 18),
                            homeFollowUpStack,
                          ],

                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  ),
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

  /// Self Food Log shown ONLY before Admin approves clinical intake / publishes diet plan.
  /// Removed completely once Clinical Intake is approved.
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
    const amberColor = Color(0xFFD97706);
    final noticeBanner = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPendingReview
              ? amberColor.withValues(alpha: 0.45)
              : borderColor,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: (isPendingReview ? amberColor : primaryColor)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isPendingReview
                  ? Icons.hourglass_top_rounded
                  : Icons.edit_note_rounded,
              color: isPendingReview ? amberColor : primaryColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Self Food Log',
                  style: AppTypography.serifHeading(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Your meals will be assigned soon. Until then, log your daily foods below.',
                  style: AppTypography.caption(
                    fontSize: 12.5,
                    color: secondaryTextColor,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return SelfFoodDiaryBoard(
      userId: userId,
      selectedDateStr: todayStr,
      planId: planId,
      planVersion: planVersion,
      intake: intake,
      topBanner: noticeBanner,
    );
  }

  Widget _buildHomeHabitAndGrocerySection({
    required BuildContext context,
    required String userId,
    required Map<String, dynamic>? sksPrescription,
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
    final sksCheckIn =
        ref.watch(sksDailyCheckInStreamProvider(userId)).value ??
        const SksDailyCheckIn();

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
            initialStartChecked: sksCheckIn.startChecked,
            initialKeepChecked: sksCheckIn.keepChecked,
            initialStopChecked: sksCheckIn.stopChecked,
            onCheckChanged: ({
              required bool startChecked,
              required bool keepChecked,
              required bool stopChecked,
            }) {
              saveSksDailyCheckIn(
                userId: userId,
                startChecked: startChecked,
                keepChecked: keepChecked,
                stopChecked: stopChecked,
              );
            },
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

        // Notifications Bell + Profile / Settings Button
        NotificationsBellButton(
          backgroundColor: isDark
              ? AppColors.selectedSurfaceDark
              : AppColors.selectedSurfaceLight,
          borderColor: borderColor,
          iconColor: primaryColor,
        ),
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

  /// 3. BIG RECTANGLE: Clean Track My Food hero card in current app UI
  Widget _buildTrackFoodHeroRectangle({
    required BuildContext context,
    required MealModel activeMeal,
    required bool hasUploadedDietPlan,
    required bool isSwapped,
    MealScheduleSlot? activeSlot,
    required String activeSlotId,
    required int completedCount,
    required int totalCount,
    required bool isCompleted,
    String? upcomingStartDate,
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

    final targetTimeDisplay = (activeMeal.time.isNotEmpty
            ? activeMeal.time
            : activeSlot?.targetTime) ??
        'Scheduled';
    final headerSlotName = (activeMeal.customSlotName?.trim().isNotEmpty == true)
        ? activeMeal.customSlotName!.trim().toUpperCase()
        : (activeSlot?.label.toUpperCase() ??
            activeMeal.mealType.toUpperCase());
    final dishSubtitle = hasUploadedDietPlan
        ? activeMeal.name
        : 'Personalized meal plan syncing soon';

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => _openTrackMyFood(activeSlotId),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Bar: Pill on left + Slot & Admin-synced time on right
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.restaurant_menu_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'TRACK MY FOOD',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '$headerSlotName • $targetTimeDisplay',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: primaryColor,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                if (upcomingStartDate != null &&
                    upcomingStartDate.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0EA5E9).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF0EA5E9).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.event_available_rounded,
                            size: 12, color: Color(0xFF0369A1)),
                        const SizedBox(width: 4),
                        Text(
                          'Upcoming • Starts $upcomingStartDate',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0369A1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Main Content Row: Food Photo + Serif Track My Food Title + Circular Arrow
                Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            width: 86,
                            height: 86,
                            child: Image.asset(
                              foodImage,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                color: isDark
                                    ? AppColors.selectedSurfaceDark
                                    : AppColors.peachSurface,
                                child: Icon(
                                  Icons.restaurant,
                                  color: primaryColor,
                                  size: 34,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Track My Food',
                            style: AppTypography.serifHeading(
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            dishSubtitle,
                            style: AppTypography.title(
                              fontSize: 15,
                              color: primaryColor,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isSwapped
                                ? 'Plate swapped • Tap to open & track your meal.'
                                : 'Tap to open Track My Food & log your plate.',
                            style: AppTypography.caption(
                              fontSize: 12.5,
                              color: secondaryTextColor,
                              height: 1.3,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: primaryColor,
                        size: 20,
                      ),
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
                            ? '${activeMeal.name} checked in!'
                            : '$completedCount of $totalCount meals completed today',
                        style: AppTypography.caption(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: isCompleted ? AppColors.success : textColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Track My Food',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: primaryColor,
                        ),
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
