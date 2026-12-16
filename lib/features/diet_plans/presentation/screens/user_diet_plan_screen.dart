import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/diet2dine_states.dart';
import '../../../../core/widgets/food_image_avatar.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../meals/controllers/meal_controller.dart';
import '../../../meals/presentation/screens/meal_details_screen.dart';
import '../../controllers/diet_plan_controller.dart';
import '../../data/clinical_recipes_data.dart';
import '../../data/food_image_catalog.dart';
import '../../models/meal_combo_models.dart';
import '../../models/meal_model.dart';
import '../../repositories/recipe_repository.dart';
import '../../../help_requests/presentation/screens/user_get_help_screen.dart';
import '../../../meals/controllers/meal_swap_controller.dart';
import '../../../meals/presentation/widgets/swap_my_plate_sheet.dart';
import '../widgets/printable_diet_sheet_modal.dart';
import '../widgets/smart_grocery_list_modal.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';

class UserDietPlanScreen extends ConsumerStatefulWidget {
  const UserDietPlanScreen({super.key});

  @override
  ConsumerState<UserDietPlanScreen> createState() => _UserDietPlanScreenState();
}

class _UserDietPlanScreenState extends ConsumerState<UserDietPlanScreen> {
  late DateTime _today;

  @override
  void initState() {
    super.initState();
    _today = DateTime.now();
  }

  List<DateTime> _getCurrentWeekDays() {
    final weekday = _today.weekday; // 1 = Monday, 7 = Sunday
    final monday = _today.subtract(Duration(days: weekday - 1));
    return List.generate(7, (i) => monday.add(Duration(days: i)));
  }

  void _openRequestChange(BuildContext context, {MealModel? meal}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.88,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: UserGetHelpScreen(
            initialMealId: meal?.mealId,
            initialMealName: meal?.name,
          ),
        ),
      ),
    );
  }

  void _openMealDetails(
    MealModel meal,
    String planId,
    int version,
    bool isCompleted,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MealDetailsScreen(
          meal: meal,
          planId: planId,
          planVersion: version,
          initialCompleted: isCompleted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
    final selectedDateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    final todayStr = DateFormat('yyyy-MM-dd').format(_today);
    final isSelectedToday = selectedDateStr == todayStr;

    final planParams = ActivePlanParams(
      userId: user.uid,
      localDate: selectedDateStr,
    );
    final activePlanAsync = ref.watch(userActivePlanProvider(planParams));
    final assignedMeals = activePlanAsync.value?.meals ?? const [];
    final hasAssignedPlan = assignedMeals.isNotEmpty;

    final mealLogsAsync = ref.watch(
      todayMealLogsProvider(
        MealLogParams(userId: user.uid, localDate: selectedDateStr),
      ),
    );
    final completedMap = mealLogsAsync.value ?? {};

    final weekDays = _getCurrentWeekDays();

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'My Plan',
          style: AppTypography.serifHeading(fontSize: 22, color: textColor),
        ),
        actions: [
          if (hasAssignedPlan)
            IconButton(
              icon: Icon(Icons.shopping_bag_outlined, color: primaryColor),
              tooltip: 'Weekly Grocery List',
              onPressed: () => SmartGroceryListModal.show(
                context,
                assignedMeals: assignedMeals,
              ),
            ),
          IconButton(
            icon: Icon(Icons.print_outlined, color: primaryColor),
            tooltip: 'Print Refrigerator Diet Sheet',
            onPressed: () {
              final totalCal = assignedMeals.fold<int>(
                0,
                (sum, m) => sum + (m.effectiveCalories ?? 0),
              );
              final totalPro = assignedMeals.fold<double>(
                0.0,
                (sum, m) => sum + (m.effectiveProtein ?? 0.0),
              );
              PrintableDietSheetModal.show(
                context,
                patientName: user.displayName,
                dailyCalories: totalCal > 0 ? '$totalCal kcal' : 'Not set',
                dailyProtein:
                    totalPro > 0 ? '${totalPro.toStringAsFixed(1)} g' : 'Not set',
                dietitianName: user.assignedAdminName ?? 'Diet2Dine Care Team',
                meals: assignedMeals,
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.help_outline_rounded, color: primaryColor),
            tooltip: 'Request meal change',
            onPressed: () => _openRequestChange(context),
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
                  // Week Date Selector Bar
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: weekDays.map((d) {
                        final isSelected =
                            DateFormat('yyyy-MM-dd').format(d) ==
                            selectedDateStr;
                        final isDayToday =
                            DateFormat('yyyy-MM-dd').format(d) == todayStr;
                        final dayName = DateFormat(
                          'E',
                        ).format(d).substring(0, 1);

                        return Expanded(
                          child: InkWell(
                            onTap: () => ref
                                .read(selectedTrackingDateProvider.notifier)
                                .setDate(d),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? primaryColor
                                    : (isDayToday
                                          ? (isDark
                                                ? AppColors.selectedSurfaceDark
                                                : AppColors.selectedSurfaceLight)
                                          : Colors.transparent),
                                borderRadius: BorderRadius.circular(14),
                                border: isDayToday && !isSelected
                                    ? Border.all(color: primaryColor, width: 1.5)
                                    : null,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    dayName,
                                    style: AppTypography.caption(
                                      fontSize: 12,
                                      fontWeight: isSelected || isDayToday
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? (isDark
                                                ? AppColors.onPrimaryDark
                                                : AppColors.onPrimaryLight)
                                          : (isDayToday
                                                ? primaryColor
                                                : secondaryTextColor),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    d.day.toString(),
                                    style: AppTypography.body(
                                      fontSize: 16,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w600,
                                      color: isSelected
                                          ? (isDark
                                                ? AppColors.onPrimaryDark
                                                : AppColors.onPrimaryLight)
                                          : textColor,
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
                  if (hasAssignedPlan) ...[
                    const SizedBox(height: 16),

                    // Weekly Prescription Groceries derived directly from assigned meals
                    InkWell(
                      onTap: () => SmartGroceryListModal.show(
                        context,
                        assignedMeals: assignedMeals,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFF10B981).withValues(alpha: 0.45),
                            width: 1.5,
                          ),
                          boxShadow: AppColors.cardShadow,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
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
                                    'Weekly Prescription Groceries & Supplies',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Items to buy based on your assigned diet plan',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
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
                  ],

                  const SizedBox(height: 20),

                  // Selected Date Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          DateFormat('EEEE, d MMMM').format(selectedDate),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.title(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isSelectedToday)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.selectedSurfaceDark
                                : AppColors.selectedSurfaceLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Today',
                            style: AppTypography.caption(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Published Plan Content or Clear Empty State (never flash spinner over loaded data)
                  if (!activePlanAsync.hasValue && activePlanAsync.isLoading)
                    const Diet2DineLoadingState(
                      message: 'Loading published meals...',
                    )
                  else if (activePlanAsync.hasError && !activePlanAsync.hasValue)
                    Diet2DineErrorState(
                      message: 'Could not load plan: ${activePlanAsync.error}',
                      onRetry: () =>
                          ref.invalidate(userActivePlanProvider(planParams)),
                    )
                  else
                    Builder(
                      builder: (context) {
                      final plan = activePlanAsync.value;
                      final hasPublishedPlan =
                          plan != null && plan.meals.isNotEmpty;
                      final intake = ref.watch(clinicalIntakeProvider);
                      final bool isPending = !hasPublishedPlan &&
                          (intake.hasPendingApproval ||
                              intake.status == 'pending_approval' ||
                              user.status == 'pending_approval');
                      final bool isApprovedAwaiting = !hasPublishedPlan &&
                          !isPending &&
                          (intake.status == 'approved' ||
                              user.status == 'approved' ||
                              user.status == 'active') &&
                          (!user.hasActivePlan || plan == null || plan.meals.isEmpty);

                      if (isPending) {
                        return Diet2DineEmptyState(
                          icon: Icons.hourglass_top_rounded,
                          title:
                              'Nutritionist is still working for your diet goal',
                          message:
                              'Once approved then your meal items will be displayed. Meanwhile, use Self Food Log on the Home screen.',
                          actionLabel: 'Message Nutritionist',
                          onAction: () => _openRequestChange(context),
                        );
                      }

                      if (isApprovedAwaiting) {
                        return Diet2DineEmptyState(
                          icon: Icons.verified_user_rounded,
                          title: 'Nutritionist Plan Coming Soon',
                          message:
                              'Your Nutritionist-assigned meals will appear here once finalized. You can track your daily food on Home meanwhile.',
                          actionLabel: 'Chat with Nutritionist',
                          onAction: () => _openRequestChange(context),
                        );
                      }

                      if (plan == null || plan.meals.isEmpty) {
                        return Diet2DineEmptyState(
                          icon: Icons.calendar_today_rounded,
                          title: 'No Nutritionist Plan Assigned Yet',
                          message:
                              'Only your Nutritionist-assigned meal plan appears here. Contact your Nutritionist or track daily foods on Home.',
                          actionLabel: 'Contact Nutritionist',
                          onAction: () => _openRequestChange(context),
                        );
                      }

                      // Track combo counts per slot so multiple Breakfast/Lunch/Dinner combos label clearly
                      final slotTotals = <String, int>{};
                      for (final m in plan.meals) {
                        final k = m.mealType.toLowerCase();
                        slotTotals[k] = (slotTotals[k] ?? 0) + 1;
                      }
                      final slotSeen = <String, int>{};

                      final planDailyCalories = plan.meals.fold<int>(
                        0,
                        (sum, m) => sum + (m.effectiveCalories ?? 0),
                      );
                      final planDailyProtein = plan.meals.fold<double>(
                        0,
                        (sum, m) => sum + (m.effectiveProtein ?? 0),
                      );
                      final planDailyCarbs = plan.meals.fold<double>(
                        0,
                        (sum, m) => sum + (m.effectiveCarbs ?? 0),
                      );
                      final planDailyFats = plan.meals.fold<double>(
                        0,
                        (sum, m) => sum + (m.effectiveFats ?? 0),
                      );

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: primaryColor.withValues(alpha: 0.35),
                                width: 1.3,
                              ),
                              boxShadow: AppColors.cardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.verified_rounded,
                                      size: 18,
                                      color: primaryColor,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        plan.title,
                                        style: AppTypography.title(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: textColor,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: primaryColor.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        '${plan.durationDays}-Day Plan • v${plan.version}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: primaryColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Active Period: ${plan.effectiveStartDate}${plan.effectiveEndDate != null ? ' to ${plan.effectiveEndDate}' : ''}',
                                  style: AppTypography.caption(
                                    fontSize: 12,
                                    color: secondaryTextColor,
                                  ),
                                ),
                                if (planDailyCalories > 0) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Daily Prescribed Target: $planDailyCalories kcal • P ${planDailyProtein.toStringAsFixed(1)}g • C ${planDailyCarbs.toStringAsFixed(1)}g • F ${planDailyFats.toStringAsFixed(1)}g',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: primaryColor,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          ...plan.meals.map((meal) {
                          final slotKey = meal.mealType.isNotEmpty
                              ? meal.mealType.toLowerCase()
                              : meal.mealId;
                          final idxInSlot = (slotSeen[slotKey] ?? 0) + 1;
                          slotSeen[slotKey] = idxInSlot;
                          final comboTotal = slotTotals[slotKey] ?? 1;
                          final comboTag =
                              comboTotal > 1 ? 'Combo $idxInSlot' : null;
                          final isCompleted =
                              completedMap[meal.mealId]?.completed ??
                              completedMap[slotKey]?.completed ??
                              completedMap[MealCategories.toTrackingKey(slotKey)]
                                  ?.completed ??
                              false;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _buildMealPlanCard(
                              context,
                              meal,
                              plan.planId,
                              plan.version,
                              isCompleted,
                              isDark,
                              surfaceColor,
                              borderColor,
                              primaryColor,
                              textColor,
                              secondaryTextColor,
                              comboTag: comboTag,
                            ),
                          );
                        }),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMealPlanCard(
    BuildContext context,
    MealModel meal,
    String planId,
    int version,
    bool isCompleted,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    Color primaryColor,
    Color textColor,
    Color secondaryTextColor, {
    String? comboTag,
  }) {
    ref.watch(mealSwapProvider);
    final swapController = ref.watch(mealSwapProvider.notifier);
    final isSwapped = swapController.isSlotSwapped(meal.mealType);
    final displayedMeal = swapController.resolveMeal(meal.mealType, meal);

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isSwapped
              ? const Color(0xFFDFBA63)
              : (isCompleted
                  ? primaryColor.withValues(alpha: 0.5)
                  : borderColor),
          width: isSwapped ? 1.6 : 1.2,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _openMealDetails(displayedMeal, planId, version, isCompleted),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Food Image Thumbnail (prefers live Food Library uploaded image if present)
                Builder(
                  builder: (_) {
                    final recipes = ref.watch(
                      clinicalRecipesProvider.select(
                        (a) => a.value ?? ClinicalRecipesData.recipes,
                      ),
                    );
                    final mealLower = displayedMeal.name.trim().toLowerCase();
                    final matched = recipes.where((r) {
                      final rLower = r.name.trim().toLowerCase();
                      return rLower == mealLower ||
                          mealLower.contains(rLower) ||
                          rLower.contains(mealLower);
                    }).firstOrNull;
                    final libImg = matched?.imageUrl?.trim() ?? '';
                    final effectiveImg = (libImg.startsWith('http') ||
                            libImg.startsWith('data:image/'))
                        ? libImg
                        : (displayedMeal.imageUrl?.trim().isNotEmpty == true
                            ? displayedMeal.imageUrl!.trim()
                            : (libImg.isNotEmpty ? libImg : null));
                    return Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSwapped
                              ? const Color(0xFFDFBA63)
                              : borderColor,
                          width: 2.0,
                        ),
                      ),
                      child: FoodImageAvatar(
                        imageUrl: effectiveImg,
                        foodName: displayedMeal.name,
                        size: 76,
                        borderRadius: 38,
                      ),
                    );
                  },
                ),
                const SizedBox(width: 16),

                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.selectedSurfaceDark
                                      : AppColors.selectedSurfaceLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  () {
                                    final baseBadge = (displayedMeal
                                                    .customSlotName
                                                    ?.trim()
                                                    .isNotEmpty ==
                                                true)
                                        ? displayedMeal.customSlotName!
                                            .trim()
                                            .toUpperCase()
                                        : MealCategories.label(
                                                displayedMeal.mealType)
                                            .toUpperCase();
                                    return comboTag != null
                                        ? '$baseBadge • ${comboTag.toUpperCase()}'
                                        : baseBadge;
                                  }(),
                                  style: AppTypography.caption(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                              if (isSwapped) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDFBA63)
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(0xFFDFBA63),
                                      width: 1,
                                    ),
                                  ),
                                  child: const Text(
                                    'SWAPPED',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: () => SwapMyPlateSheet.show(
                                  context,
                                  slotId: meal.mealType,
                                  originalMeal: meal,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primaryColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.swap_horiz_rounded,
                                        size: 13,
                                        color: primaryColor,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        'Swap',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                displayedMeal.time,
                                style: AppTypography.caption(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: secondaryTextColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        displayedMeal.name,
                        style: AppTypography.title(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        displayedMeal.portion,
                        style: AppTypography.body(
                          fontSize: 14,
                          color: textColor,
                        ),
                      ),
                      if (displayedMeal.foodItems.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: displayedMeal.foodItems.map((fi) {
                            final qtyText = fi.quantity == fi.quantity.roundToDouble()
                                ? fi.quantity.toInt().toString()
                                : fi.quantity.toStringAsFixed(1);
                            final img = FoodImageCatalog.resolve(
                              foodId: fi.foodId,
                              explicitImageUrl: fi.imageUrl,
                              foodName: fi.name,
                            );
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FoodImageAvatar(
                                    imageUrl: img,
                                    foodName: fi.name,
                                    size: 24,
                                    borderRadius: 6,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${fi.name} ($qtyText ${FoodMeasurementUnits.shortLabel(fi.unit)})',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: textColor,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      if ((displayedMeal.effectiveCalories ?? 0) > 0) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              '${displayedMeal.effectiveCalories ?? 0} kcal',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: primaryColor,
                              ),
                            ),
                            Text(
                              'P ${(displayedMeal.effectiveProtein ?? 0).toStringAsFixed(1)}g • C ${(displayedMeal.effectiveCarbs ?? 0).toStringAsFixed(1)}g • F ${(displayedMeal.effectiveFats ?? 0).toStringAsFixed(1)}g',
                              style: AppTypography.caption(
                                fontSize: 12,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (displayedMeal.instructions.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          displayedMeal.instructions,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption(
                            fontSize: 13,
                            color: secondaryTextColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Status Icon
                if (isCompleted)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: primaryColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: isDark
                          ? AppColors.onPrimaryDark
                          : AppColors.onPrimaryLight,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}
