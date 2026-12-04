import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/diet2dine_states.dart';
import '../../../../core/widgets/dietitian_care_card.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../diet_plans/controllers/diet_plan_controller.dart';
import '../../../diet_plans/models/meal_model.dart';
import '../../../diet_plans/models/meal_schedule_slot.dart';
import '../../../diet_plans/controllers/patient_schedule_controller.dart';
import '../../../help_requests/presentation/screens/user_get_help_screen.dart';
import '../../../meals/controllers/meal_controller.dart';
import '../../../meals/controllers/meal_swap_controller.dart';
import '../../../meals/models/meal_log_model.dart';
import '../../../meals/presentation/screens/track_my_food_screen.dart';
import '../../../meals/presentation/widgets/swap_my_plate_sheet.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';
import '../../../questionnaires/models/clinical_intake_profile.dart';
import '../../../diet_plans/presentation/widgets/clinical_recipe_search_sheet.dart';
import '../../../diet_plans/presentation/widgets/clinical_recipe_details_sheet.dart';
import '../../../diet_plans/presentation/widgets/no_fire_booklets_sheet.dart';
import '../../../diet_plans/presentation/widgets/smart_grocery_list_modal.dart';
import '../../../health_trackers/presentation/widgets/bedtime_reminder_card.dart';
import '../../../health_trackers/controllers/health_tracker_controllers.dart';
import '../../../health_trackers/repositories/health_tracker_repository.dart';
import '../../../meals/presentation/widgets/monthly_celebration_modal.dart';
import '../../../auth/models/user_model.dart';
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

  void _openGetHelp() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const FractionallySizedBox(
        heightFactor: 0.88,
        child: ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          child: UserGetHelpScreen(),
        ),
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

    final todayStr = DateFormat('yyyy-MM-dd').format(_currentDateTime);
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
    final stepsMetricStr = '${NumberFormat('#,###').format(stepsVal)} steps';
    final sleepLog = ref.watch(todaySleepProvider).value;
    final sleepMetricStr =
        sleepLog != null ? '${sleepLog.hours.toStringAsFixed(1)} hrs' : 'Log sleep';
    final bglLogs = ref.watch(bglLogsProvider).value ?? const [];
    final bglMetricStr = bglLogs.isNotEmpty
        ? '${bglLogs.first.levelMgDl.toStringAsFixed(0)} mg/dL'
        : 'Log BGL';
    final meds = ref.watch(medicationsProvider).value ?? const [];
    final medsMetricStr = meds.isNotEmpty ? '${meds.length} scheduled' : 'None active';
    final bookings = ref.watch(userConsultationsProvider).value ?? const [];
    final bookCallMetric = bookings.isNotEmpty
        ? (bookings.first.status == 'Confirmed'
            ? '${bookings.first.preferredDate} • ${bookings.first.preferredTimeSlot}'
            : 'Call ${bookings.first.status}')
        : 'Schedule slot';
    final followUpDate =
        (user.followUpPlan?['nextDate'] as String?)?.trim() ?? '';
    final followUpMetric =
        followUpDate.isNotEmpty ? 'Next: $followUpDate' : 'Admin SKS';
    final sksStart = (user.sksPrescription?['start'] as String?)?.trim();
    final sksKeep = (user.sksPrescription?['keep'] as String?)?.trim();
    final sksStop = (user.sksPrescription?['stop'] as String?)?.trim();

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      body: SafeArea(
        child: activePlanAsync.when(
          loading: () => const Diet2DineLoadingState(
            message: 'Loading your personalized care dashboard...',
          ),
          error: (err, _) => Center(
            child: Text(
              'Could not load dashboard: $err',
              style: TextStyle(color: textColor),
            ),
          ),
          data: (plan) {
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
                isDietitianApproved &&
                plan != null &&
                meals.isNotEmpty;

            final bool isApprovedAwaitingDiet =
                !isPendingDietitianReview &&
                isDietitianApproved &&
                !hasUploadedDietPlan;

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 960;
                final isTablet = constraints.maxWidth >= 600 && !isWide;

                return SingleChildScrollView(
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

                          const SizedBox(height: 20),

                          if (isWide) ...[
                            // WIDESCREEN 2-COLUMN BALANCED CLINICAL DASHBOARD (Absorbs Side White Space)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // LEFT PRIMARY COLUMN (Flex 7): Food Tracking, 12 Care Features Grid, Recipes Hub, Quick Tools
                                Expanded(
                                  flex: 7,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      // 3. BIG RECTANGLE: Dietitian Status Card or Focus Plate Food Tracking
                                      if (isPendingDietitianReview) ...[
                                        _buildDietitianWorkingHeroCard(
                                          context: context,
                                          primaryColor: primaryColor,
                                          surfaceColor: surfaceColor,
                                          borderColor: borderColor,
                                          textColor: textColor,
                                          secondaryTextColor: secondaryTextColor,
                                          isDark: isDark,
                                        ),
                                      ] else if (isApprovedAwaitingDiet) ...[
                                        _buildApprovedSoonDietHeroCard(
                                          context: context,
                                          primaryColor: primaryColor,
                                          surfaceColor: surfaceColor,
                                          borderColor: borderColor,
                                          textColor: textColor,
                                          secondaryTextColor: secondaryTextColor,
                                          isDark: isDark,
                                        ),
                                      ] else ...[
                                        _buildTrackFoodHeroRectangle(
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
                                        ),
                                      ],

                                      const SizedBox(height: 24),

                                      // 4. Section Heading for Grid of Features
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Health Trackers & Care',
                                            style: AppTypography.serifHeading(
                                              fontSize: 22,
                                              color: textColor,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            '12 Clinical Features',
                                            style: AppTypography.caption(
                                              fontSize: 13,
                                              color: primaryColor,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),

                                      // 5. Square Buttons Grid (12 features in 4 columns on widescreen)
                                      _buildSquareFeaturesGrid(
                                        context: context,
                                        constraints: constraints,
                                        isWide: true,
                                        surfaceColor: surfaceColor,
                                        borderColor: borderColor,
                                        textColor: textColor,
                                        secondaryTextColor: secondaryTextColor,
                                        isDark: isDark,
                                        currentGlasses: currentGlasses,
                                        targetGlasses: targetGlasses,
                                        weightMetric: latestWeightStr,
                                        stepsMetric: stepsMetricStr,
                                        sleepMetric: sleepMetricStr,
                                        bglMetric: bglMetricStr,
                                        medsMetric: medsMetricStr,
                                        bookCallMetric: bookCallMetric,
                                        followUpMetric: followUpMetric,
                                      ),

                                      const SizedBox(height: 24),

                                      // 5.5 Clinical Recipes & No-Fire Booklets Hub
                                      _buildClinicalRecipesHubBanner(
                                        context: context,
                                        primaryColor: primaryColor,
                                        surfaceColor: surfaceColor,
                                        borderColor: borderColor,
                                        textColor: textColor,
                                        secondaryTextColor: secondaryTextColor,
                                        isDark: isDark,
                                      ),

                                      const SizedBox(height: 24),

                                      // Quick Tools: Smart Weekly Grocery List, Fridge Diet Sheet, 30-Day Milestone Analysis
                                      _buildClinicalToolsBanner(
                                        context: context,
                                        userDisplayName: user.displayName,
                                        primaryColor: primaryColor,
                                        surfaceColor: surfaceColor,
                                        borderColor: borderColor,
                                        textColor: textColor,
                                        secondaryTextColor: secondaryTextColor,
                                        isDark: isDark,
                                      ),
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
                                      // Mandatory Clinical Health Intake Status Banner
                                      _buildClinicalIntakeBanner(
                                        context: context,
                                        profile: clinicalIntake,
                                        primaryColor: primaryColor,
                                        textColor: textColor,
                                        secondaryTextColor: secondaryTextColor,
                                        isDark: isDark,
                                        isDietitianApproved: isDietitianApproved,
                                      ),

                                      const SizedBox(height: 16),

                                      // SKS Habit Prescription (Start • Keep • Stop)
                                      SksHabitCard(
                                        startHabit: (sksStart != null &&
                                                sksStart.isNotEmpty)
                                            ? sksStart
                                            : 'Warm water in morning (300 ml)',
                                        keepHabit: (sksKeep != null &&
                                                sksKeep.isNotEmpty)
                                            ? sksKeep
                                            : 'Keep walking for 40 min daily',
                                        stopHabit: (sksStop != null &&
                                                sksStop.isNotEmpty)
                                            ? sksStop
                                            : 'Taking coffee or tea on empty stomach',
                                      ),

                                      const SizedBox(height: 16),

                                      // Quick Hydration (1-Tap Water Logging)
                                      _buildQuickHydrationCard(
                                        context: context,
                                        user: user,
                                        todayStr: todayStr,
                                        currentGlasses: currentGlasses,
                                        targetGlasses: targetGlasses,
                                        primaryColor: primaryColor,
                                        surfaceColor: surfaceColor,
                                        borderColor: borderColor,
                                        textColor: textColor,
                                        secondaryTextColor: secondaryTextColor,
                                        isDark: isDark,
                                      ),

                                      const SizedBox(height: 16),

                                      // Bedtime Reminder Card (Circadian Bedtime & Wind-down Protocol)
                                      BedtimeReminderCard(
                                        targetBedtime: '09:30 PM',
                                        onLogBedtimeMeal: () =>
                                            _openTrackMyFood('Dinner'),
                                      ),

                                      const SizedBox(height: 16),

                                      // 7. Clinical Dietitian Care Card
                                      DietitianCareCard(
                                        dietitianName: 'Dr. Ananya Sharma',
                                        dietitianTitle:
                                            'Your Assigned Clinical Dietitian',
                                        dietitianNote: plan?.notes,
                                        onAskDietitian: _openGetHelp,
                                      ),

                                      const SizedBox(height: 16),

                                      // 2. "Consult a Nutritionist" Banner from PDF (Moved to LAST)
                                      _buildConsultNutritionistBanner(
                                        context: context,
                                        primaryColor: primaryColor,
                                        textColor: textColor,
                                        secondaryTextColor: secondaryTextColor,
                                        isDark: isDark,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ] else ...[
                            // MOBILE & TABLET SINGLE-COLUMN FLOW (< 960px)
                            // Mandatory Clinical Health Intake Status Banner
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

                            // 3. BIG RECTANGLE: Dietitian Status Card or Focus Plate Food Tracking
                            if (isPendingDietitianReview) ...[
                              _buildDietitianWorkingHeroCard(
                                context: context,
                                primaryColor: primaryColor,
                                surfaceColor: surfaceColor,
                                borderColor: borderColor,
                                textColor: textColor,
                                secondaryTextColor: secondaryTextColor,
                                isDark: isDark,
                              ),
                            ] else if (isApprovedAwaitingDiet) ...[
                              _buildApprovedSoonDietHeroCard(
                                context: context,
                                primaryColor: primaryColor,
                                surfaceColor: surfaceColor,
                                borderColor: borderColor,
                                textColor: textColor,
                                secondaryTextColor: secondaryTextColor,
                                isDark: isDark,
                              ),
                            ] else ...[
                              _buildTrackFoodHeroRectangle(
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
                              ),
                            ],

                            const SizedBox(height: 18),

                            // Quick Hydration (1-Tap Water Logging)
                            _buildQuickHydrationCard(
                              context: context,
                              user: user,
                              todayStr: todayStr,
                              currentGlasses: currentGlasses,
                              targetGlasses: targetGlasses,
                              primaryColor: primaryColor,
                              surfaceColor: surfaceColor,
                              borderColor: borderColor,
                              textColor: textColor,
                              secondaryTextColor: secondaryTextColor,
                              isDark: isDark,
                            ),

                            const SizedBox(height: 26),

                            // 4. Section Heading for Grid of Features
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Health Trackers & Care',
                                  style: AppTypography.serifHeading(
                                    fontSize: 22,
                                    color: textColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '12 Clinical Features',
                                  style: AppTypography.caption(
                                    fontSize: 13,
                                    color: primaryColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // 5. Square Buttons Grid (12 features from PDF side-by-side)
                            _buildSquareFeaturesGrid(
                              context: context,
                              constraints: constraints,
                              isWide: false,
                              surfaceColor: surfaceColor,
                              borderColor: borderColor,
                              textColor: textColor,
                              secondaryTextColor: secondaryTextColor,
                              isDark: isDark,
                              currentGlasses: currentGlasses,
                              targetGlasses: targetGlasses,
                              weightMetric: latestWeightStr,
                              stepsMetric: stepsMetricStr,
                              sleepMetric: sleepMetricStr,
                              bglMetric: bglMetricStr,
                              medsMetric: medsMetricStr,
                              bookCallMetric: bookCallMetric,
                              followUpMetric: followUpMetric,
                            ),

                            const SizedBox(height: 22),

                            // 5.5 Clinical Recipes & No-Fire Booklets Hub
                            _buildClinicalRecipesHubBanner(
                              context: context,
                              primaryColor: primaryColor,
                              surfaceColor: surfaceColor,
                              borderColor: borderColor,
                              textColor: textColor,
                              secondaryTextColor: secondaryTextColor,
                              isDark: isDark,
                            ),

                            const SizedBox(height: 18),

                            // SKS Habit Prescription (Start • Keep • Stop)
                            SksHabitCard(
                              startHabit:
                                  (sksStart != null && sksStart.isNotEmpty)
                                      ? sksStart
                                      : 'Warm water in morning (300 ml)',
                              keepHabit: (sksKeep != null && sksKeep.isNotEmpty)
                                  ? sksKeep
                                  : 'Keep walking for 40 min daily',
                              stopHabit: (sksStop != null && sksStop.isNotEmpty)
                                  ? sksStop
                                  : 'Taking coffee or tea on empty stomach',
                            ),

                            const SizedBox(height: 22),

                            // Bedtime Reminder Card (Circadian Bedtime & Wind-down Protocol)
                            BedtimeReminderCard(
                              targetBedtime: '09:30 PM',
                              onLogBedtimeMeal: () => _openTrackMyFood('Dinner'),
                            ),

                            const SizedBox(height: 18),

                            // Quick Tools: Smart Weekly Grocery List & 30-Day Milestone Analysis
                            _buildClinicalToolsBanner(
                              context: context,
                              userDisplayName: user.displayName,
                              primaryColor: primaryColor,
                              surfaceColor: surfaceColor,
                              borderColor: borderColor,
                              textColor: textColor,
                              secondaryTextColor: secondaryTextColor,
                              isDark: isDark,
                            ),

                            const SizedBox(height: 18),

                            // 7. Clinical Dietitian Care Card
                            DietitianCareCard(
                              dietitianName: 'Dr. Ananya Sharma',
                              dietitianTitle: 'Your Assigned Clinical Dietitian',
                              dietitianNote: plan?.notes,
                              onAskDietitian: _openGetHelp,
                            ),

                            const SizedBox(height: 18),

                            // 2. "Consult a Nutritionist / Consult Doctor" (Moved to LAST)
                            _buildConsultNutritionistBanner(
                              context: context,
                              primaryColor: primaryColor,
                              textColor: textColor,
                              secondaryTextColor: secondaryTextColor,
                              isDark: isDark,
                            ),
                          ],

                          const SizedBox(height: 36),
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
    final bool isPending = !isApproved && (profile.hasPendingApproval || profile.status == 'pending_approval');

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
                      ? 'Clinical Intake Submitted • Awaiting Dietitian Approval'
                      : (isApproved
                          ? 'Clinical Intake Approved by Dietitian'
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
                      ? 'Dietitian is still working for your diet goal.'
                      : (isApproved
                          ? 'Approved by Dr. Ananya Sharma. Soon the diet will be displayed.'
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
          ElevatedButton(
            onPressed: () => context.push(
              profile.isCompleted
                  ? '/mandatory-intake?mode=edit'
                  : '/mandatory-intake',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: bannerColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            child: Text(
              profile.hasPendingApproval
                  ? 'Review'
                  : (profile.isCompleted ? 'Edit' : 'Start'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  /// State 1: When dietitian hasn't approved the request
  /// "Dietitian is still working for your diet goal once approved then your meal items will be displayed"
  Widget _buildDietitianWorkingHeroCard({
    required BuildContext context,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: const Color(0xFFD97706).withValues(alpha: 0.6),
          width: 2.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18D97706),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.hourglass_top_rounded, size: 14, color: Colors.white),
                      SizedBox(width: 6),
                      Text(
                        'AWAITING DIETITIAN APPROVAL',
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFD97706).withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_clock_rounded, size: 13, color: Color(0xFFD97706)),
                      SizedBox(width: 4),
                      Text(
                        'Meals Locked',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFD97706).withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.pending_actions_rounded,
                      size: 40,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dietitian is still working for your diet goal',
                        style: AppTypography.serifHeading(
                          fontSize: 20,
                          color: textColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Once approved then your meal items will be displayed.',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.2)
                    : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFD97706).withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 20, color: Color(0xFFD97706)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Dr. Ananya Sharma is reviewing your medical profile and caloric targets. Once approved, your daily meal plans and Focus Plate will appear immediately.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: secondaryTextColor,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => context.push('/mandatory-intake?mode=edit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFD97706),
                    side: const BorderSide(color: Color(0xFFD97706)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                  label: const Text('Review Intake Submission', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                ElevatedButton.icon(
                  onPressed: _openGetHelp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD97706),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  label: const Text('Message Dietitian', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// State 2: After dietitian approved the request
  /// "Dietitian approved your request soon the diet will be displayed"
  Widget _buildApprovedSoonDietHeroCard({
    required BuildContext context,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: const Color(0xFF10B981).withValues(alpha: 0.6),
          width: 2.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1810B981),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_rounded, size: 14, color: Colors.white),
                      SizedBox(width: 6),
                      Text(
                        'INTAKE APPROVED BY DIETITIAN',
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.upload_file_rounded, size: 13, color: Color(0xFF10B981)),
                      SizedBox(width: 4),
                      Text(
                        'Diet Files Being Prepared',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.verified_user_rounded,
                      size: 40,
                      color: Color(0xFF10B981),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dietitian approved your request!',
                        style: AppTypography.serifHeading(
                          fontSize: 20,
                          color: textColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Soon the diet will be displayed.',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.2)
                    : const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFF10B981).withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded, size: 20, color: Color(0xFF10B981)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Dr. Ananya Sharma has approved your clinical requirements. Your clinical diet plan document is currently being uploaded. Your meal items and Focus Plate will appear here automatically.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: secondaryTextColor,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => context.push('/mandatory-intake?mode=edit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF10B981),
                    side: const BorderSide(color: Color(0xFF10B981)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.assignment_turned_in_rounded, size: 18),
                  label: const Text('View Approved Profile', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                ElevatedButton.icon(
                  onPressed: _openGetHelp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  label: const Text('Contact Dietitian', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  AppColors.selectedSurfaceDark,
                  AppColors.surfaceDark,
                ]
              : [
                  const Color(0xFFFBECE4),
                  const Color(0xFFFFF7F0),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C3C2E27),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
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
                            Text(
                              '${activeMeal.mealType.toUpperCase()} • $targetTimeDisplay',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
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
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.notifications_active_rounded,
                                  size: 13,
                                  color: Color(0xFF10B981),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Meal Window Active • Savor your food mindfully',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF10B981),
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            isCompleted ? Icons.check_circle_rounded : Icons.schedule_rounded,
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
                    ),
                    const SizedBox(width: 8),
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
                    const SizedBox(width: 8),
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
                        Icon(Icons.chevron_right_rounded, size: 16, color: primaryColor),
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

  /// One-Tap Quick Hydration Logging Card
  Widget _buildQuickHydrationCard({
    required BuildContext context,
    required UserModel user,
    required String todayStr,
    required int currentGlasses,
    required int targetGlasses,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    final double fraction = (currentGlasses / targetGlasses).clamp(0.0, 1.0);
    final String liters = (currentGlasses * 0.25).toStringAsFixed(2);
    final String targetLiters = (targetGlasses * 0.25).toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF0284C7).withValues(alpha: 0.28),
          width: 1.2,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.water_drop_rounded,
                  color: Color(0xFF0284C7),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Quick Hydration',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0284C7)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$currentGlasses / $targetGlasses Glasses',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0284C7),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$liters L logged of $targetLiters L goal (250ml / glass)',
                      style: TextStyle(
                        fontSize: 12,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 20,
                color: secondaryTextColor,
                onPressed: currentGlasses > 0
                    ? () {
                        ref
                            .read(healthTrackerRepositoryProvider)
                            .setWater(
                              user.uid,
                              todayStr,
                              currentGlasses - 1,
                              targetGlasses: targetGlasses,
                            );
                      }
                    : null,
                icon: const Icon(Icons.remove_circle_outline_rounded),
                tooltip: 'Remove 1 glass',
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                onPressed: () {
                  ref
                      .read(healthTrackerRepositoryProvider)
                      .setWater(
                        user.uid,
                        todayStr,
                        currentGlasses + 1,
                        targetGlasses: targetGlasses,
                      );
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.water_drop, color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          Text('Logged 1 glass of water! (${currentGlasses + 1}/$targetGlasses)'),
                        ],
                      ),
                      duration: const Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: const Color(0xFF0284C7),
                    ),
                  );
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text(
                  '+1 Glass',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              backgroundColor: const Color(0xFF0284C7).withValues(alpha: 0.12),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0284C7)),
            ),
          ),
        ],
      ),
    );
  }

  /// 4. Side-by-side Square Buttons Grid for 12 features from PDF
  Widget _buildSquareFeaturesGrid({
    required BuildContext context,
    required BoxConstraints constraints,
    bool isWide = false,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
    int currentGlasses = 0,
    int targetGlasses = 8,
    String weightMetric = 'Log weight',
    String stepsMetric = '0 steps',
    String sleepMetric = 'Log sleep',
    String bglMetric = 'Log BGL',
    String medsMetric = 'None active',
    String bookCallMetric = 'Schedule slot',
    String followUpMetric = 'Admin SKS',
  }) {
    // In wide desktop mode, left column has ~680px -> 4 columns gives balanced 3 rows of 4 cards!
    // In tablet mode -> 4 columns.
    // In mobile mode -> 3 columns.
    final int crossAxisCount = isWide
        ? 4
        : (constraints.maxWidth >= 600 ? 4 : 3);

    final items = [
      _FeatureItem(
        title: 'Weight',
        metric: weightMetric,
        icon: Icons.monitor_weight_outlined,
        color: const Color(0xFF2E7D73), // teal
        route: '/weight',
      ),
      _FeatureItem(
        title: 'Diet plan',
        metric: 'Schedule',
        icon: Icons.assignment_outlined,
        color: const Color(0xFFA63E27), // terracotta
        route: '/app/plan',
      ),
      _FeatureItem(
        title: 'Water',
        metric: '$currentGlasses/$targetGlasses glasses',
        icon: Icons.water_drop_outlined,
        color: const Color(0xFF1E88E5), // water blue
        route: '/water',
      ),
      _FeatureItem(
        title: 'Step tracker',
        metric: stepsMetric,
        icon: Icons.directions_walk_rounded,
        color: const Color(0xFFD81B60), // lively pink
        route: '/steps',
      ),
      _FeatureItem(
        title: 'Workouts',
        metric: 'Chair safe',
        icon: Icons.fitness_center_rounded,
        color: const Color(0xFFE65100), // warm orange
        route: '/workouts',
      ),
      _FeatureItem(
        title: 'Sleep',
        metric: sleepMetric,
        icon: Icons.bedtime_outlined,
        color: const Color(0xFF5E35B1), // deep purple
        route: '/sleep',
      ),
      _FeatureItem(
        title: 'BGL',
        metric: bglMetric,
        icon: Icons.bloodtype_outlined,
        color: const Color(0xFFC62828), // crimson
        route: '/bgl',
      ),
      _FeatureItem(
        title: 'Medications & Supplements',
        metric: medsMetric,
        icon: Icons.medication_outlined,
        color: const Color(0xFF00897B), // emerald
        route: '/medications',
      ),
      _FeatureItem(
        title: 'Reports',
        metric: 'Diagnostics',
        icon: Icons.description_outlined,
        color: const Color(0xFF3949AB), // indigo
        route: '/reports',
      ),
      _FeatureItem(
        title: 'Recipes',
        metric: 'Curated',
        icon: Icons.soup_kitchen_outlined,
        color: const Color(0xFFF57C00), // amber
        route: '/recipes',
      ),
      _FeatureItem(
        title: 'Book a Call',
        metric: bookCallMetric,
        icon: Icons.phone_in_talk_rounded,
        color: AppColors.primary,
        route: '/consult-nutritionist',
      ),
      _FeatureItem(
        title: 'Follow-Up & SKS',
        metric: followUpMetric,
        icon: Icons.fact_check_outlined,
        color: const Color(0xFFB45309),
        route: '/follow-up-sks',
      ),
      _FeatureItem(
        title: 'Terms & conditions',
        metric: 'Clinical',
        icon: Icons.verified_user_outlined,
        color: const Color(0xFF546E7A), // slate
        route: '/terms',
      ),
      _FeatureItem(
        title: 'Bill',
        metric: 'Invoices',
        icon: Icons.receipt_long_outlined,
        color: const Color(0xFF43A047), // green
        route: '/bill',
      ),
    ];

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: constraints.maxWidth < 550
            ? 0.80
            : (isWide ? 0.95 : 0.92),
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _SquareFeatureCard(
          item: item,
          surfaceColor: surfaceColor,
          borderColor: borderColor,
          textColor: textColor,
          secondaryTextColor: secondaryTextColor,
          isDark: isDark,
        );
      },
    );
  }

  Widget _buildClinicalRecipesHubBanner({
    required BuildContext context,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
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
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.menu_book_rounded, color: primaryColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Diet2Dine Clinical Kitchen & Recipes',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '46 RECIPES',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF10B981),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Dr. Kayalvilizhi clinical formulas • Measured grams & cooking steps',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: secondaryTextColor,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    ClinicalRecipeSearchSheet.show(
                      context,
                      onRecipeSelected: (recipe) {
                        ClinicalRecipeDetailsSheet.show(context, recipe: recipe);
                      },
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.search_rounded, size: 16),
                  label: const Text(
                    'Explore 46 Recipes',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    NoFireBookletsSheet.show(context);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textColor,
                    side: BorderSide(color: borderColor),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 16, color: Color(0xFFEF4444)),
                  label: const Text(
                    'No-Fire Booklets (3)',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildClinicalToolsBanner({
    required BuildContext context,
    required String? userDisplayName,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    final patientName = userDisplayName ?? 'Valued Patient';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(22),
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
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.auto_awesome_rounded, color: primaryColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Clinical Care & Shopping Suite',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    Text(
                      'Prescription groceries, printable sheet & 1-month analysis',
                      style: TextStyle(
                        fontSize: 11,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Large Prominent Weekly Grocery Shopping Card (Accessible Size & High-Contrast)
          InkWell(
            onTap: () => SmartGroceryListModal.show(context),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFF10B981).withValues(alpha: 0.5),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF10B981).withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.shopping_cart_rounded,
                      color: Color(0xFF10B981),
                      size: 26,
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
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ingredients for your doctor-prescribed meal combinations',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Open List',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // 30-Day Milestone Doctor Analysis
          InkWell(
            onTap: () => MonthlyCelebrationModal.show(
              context,
              patientName: patientName,
            ),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.workspace_premium_rounded, color: Color(0xFFD97706), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '30-Day Milestone Analysis & Doctor Letter',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Color(0xFFD97706)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureItem {
  final String title;
  final String metric;
  final IconData icon;
  final Color color;
  final String route;

  const _FeatureItem({
    required this.title,
    required this.metric,
    required this.icon,
    required this.color,
    required this.route,
  });
}

class _SquareFeatureCard extends StatefulWidget {
  final _FeatureItem item;
  final Color surfaceColor;
  final Color borderColor;
  final Color textColor;
  final Color secondaryTextColor;
  final bool isDark;

  const _SquareFeatureCard({
    required this.item,
    required this.surfaceColor,
    required this.borderColor,
    required this.textColor,
    required this.secondaryTextColor,
    required this.isDark,
  });

  @override
  State<_SquareFeatureCard> createState() => _SquareFeatureCardState();
}

class _SquareFeatureCardState extends State<_SquareFeatureCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: widget.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isHovered
              ? widget.item.color
              : widget.borderColor,
          width: _isHovered ? 1.8 : 1.2,
        ),
        boxShadow: _isHovered
            ? [
                BoxShadow(
                  color: widget.item.color.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ]
            : AppColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onHover: (hover) => setState(() => _isHovered = hover),
          onTap: () => context.push(widget.item.route),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Icon Circle with Pastel Tint
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: widget.item.color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.item.icon,
                    size: 24,
                    color: widget.item.color,
                  ),
                ),
                const SizedBox(height: 8),

                // Feature Title
                Text(
                  widget.item.title,
                  style: AppTypography.title(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: widget.textColor,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: 2),

                // Micro Metric
                Text(
                  widget.item.metric,
                  style: AppTypography.caption(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: widget.item.color,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
