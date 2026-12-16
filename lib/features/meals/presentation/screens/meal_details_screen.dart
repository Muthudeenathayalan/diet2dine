import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/food_image_avatar.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../diet_plans/controllers/diet_plan_controller.dart';
import '../../../diet_plans/data/clinical_recipes_data.dart';
import '../../../diet_plans/data/food_image_catalog.dart';
import '../../../diet_plans/models/meal_combo_models.dart';
import '../../../diet_plans/models/meal_model.dart';
import '../../../diet_plans/models/recipe_library_model.dart';
import '../../../diet_plans/presentation/widgets/serving_measurements_chart_sheet.dart';
import '../../../diet_plans/repositories/recipe_repository.dart';
import '../../../help_requests/presentation/screens/user_get_help_screen.dart';
import '../../controllers/meal_controller.dart';
import '../../controllers/meal_swap_controller.dart';
import '../../models/meal_log_model.dart';
import '../../models/meal_tracking_date_policy.dart';
import '../widgets/swap_my_plate_sheet.dart';

class MealDetailsScreen extends ConsumerStatefulWidget {
  final MealModel meal;
  final String planId;
  final int planVersion;
  final bool initialCompleted;

  const MealDetailsScreen({
    super.key,
    required this.meal,
    this.planId = 'demo_plan',
    this.planVersion = 1,
    this.initialCompleted = false,
  });

  @override
  ConsumerState<MealDetailsScreen> createState() => _MealDetailsScreenState();
}

class _MealDetailsScreenState extends ConsumerState<MealDetailsScreen> {
  late bool _isCompleted;
  String _selectedStatus = 'completed'; // 'completed', 'partial', 'skipped'
  bool _hasSyncedInitialLog = false;
  double _quantity = 1.0;
  final TextEditingController _actualQtyCtrl = TextEditingController();
  final TextEditingController _skipReasonCtrl = TextEditingController();
  final TextEditingController _patientNoteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _isCompleted = widget.initialCompleted;
  }

  @override
  void dispose() {
    _actualQtyCtrl.dispose();
    _skipReasonCtrl.dispose();
    _patientNoteCtrl.dispose();
    super.dispose();
  }

  void _openRequestChange(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.88,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: UserGetHelpScreen(
            initialMealId: widget.meal.mealId,
            initialMealName: widget.meal.name,
            initialPlanId: widget.planId,
          ),
        ),
      ),
    );
  }

  List<String> _extractIngredients() {
    if (widget.meal.foodItems.isNotEmpty) {
      return widget.meal.foodItems.map((fi) {
        final qty = fi.quantity == fi.quantity.roundToDouble()
            ? fi.quantity.toInt().toString()
            : fi.quantity.toStringAsFixed(1);
        final unit = FoodMeasurementUnits.shortLabel(fi.unit);
        return '${fi.name} — $qty $unit (${fi.calories} kcal • P ${fi.proteinGrams.toStringAsFixed(1)}g • C ${fi.carbsGrams.toStringAsFixed(1)}g • F ${fi.fatsGrams.toStringAsFixed(1)}g)';
      }).toList();
    }

    final recipe = FoodRecipeLibrary.items.cast<FoodRecipeItem?>().firstWhere(
      (r) =>
          r?.name.toLowerCase().contains(widget.meal.name.toLowerCase()) ==
              true ||
          widget.meal.name.toLowerCase().contains(r?.name.toLowerCase() ?? ''),
      orElse: () => null,
    );

    if (recipe != null && recipe.ingredients.isNotEmpty) {
      return recipe.ingredients;
    }

    if (widget.meal.description.contains(',')) {
      return widget.meal.description
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [
      widget.meal.description,
      'Prepared fresh as instructed by your dietitian',
      'No added preservatives or refined sugars',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserModelProvider).value;
    final selectedDate = ref.watch(selectedTrackingDateProvider);
    final dateValidation = MealTrackingDatePolicy.validate(selectedDate);
    final todayFormatted = dateValidation.targetDateStr;
    final isDateRestricted = !dateValidation.canLog;
    final mealActionState = ref.watch(mealActionControllerProvider);
    final isPending = mealActionState.pendingMealIds.contains(
      widget.meal.mealId,
    );

    const primaryColor = AppColors.primaryLight;
    const surfaceColor = AppColors.surfaceLight;
    const borderColor = AppColors.borderLight;
    const textColor = AppColors.textLight;
    const secondaryTextColor = AppColors.secondaryTextLight;

    ref.watch(mealSwapProvider);
    final swapController = ref.watch(mealSwapProvider.notifier);
    final isSwapped = swapController.isSlotSwapped(widget.meal.mealType);
    final displayedMeal =
        swapController.resolveMeal(widget.meal.mealType, widget.meal);

    MealLogModel? existingLog;
    if (user != null) {
      final mealLogs = ref
          .watch(
            todayMealLogsProvider(
              MealLogParams(userId: user.uid, localDate: todayFormatted),
            ),
          )
          .value;
      if (mealLogs != null) {
        existingLog = mealLogs[widget.meal.mealId] ??
            mealLogs[widget.meal.mealType.toLowerCase()] ??
            mealLogs[MealCategories.toTrackingKey(widget.meal.mealType)];
        _isCompleted = existingLog?.isCompleted ?? false;
        if (!_hasSyncedInitialLog && existingLog != null) {
          _hasSyncedInitialLog = true;
          _selectedStatus = existingLog.status;
        }
      }
    }
    final activePlanMealsCount = (user != null
            ? ref
                .watch(
                  userActivePlanProvider(
                    ActivePlanParams(
                      userId: user.uid,
                      localDate: todayFormatted,
                    ),
                  ),
                )
                .value
                ?.meals
                .length
            : null) ??
        3;

    final ingredients = _extractIngredients();
    final recipes = ref.watch(
          clinicalRecipesProvider.select(
            (a) => a.value ?? ClinicalRecipesData.recipes,
          ),
        );
    final mealLower = displayedMeal.name.trim().toLowerCase();
    final matchedRecipe = recipes.where((r) {
          final rLower = r.name.trim().toLowerCase();
          return rLower == mealLower ||
              mealLower.contains(rLower) ||
              rLower.contains(mealLower);
        }).firstOrNull;
    final recipeImg = matchedRecipe?.imageUrl?.trim() ?? '';
    final effectiveImageUrl =
        (recipeImg.startsWith('http') || recipeImg.startsWith('data:image/'))
            ? recipeImg
            : (displayedMeal.imageUrl?.trim().isNotEmpty == true
                ? displayedMeal.imageUrl!.trim()
                : (recipeImg.isNotEmpty ? recipeImg : null));

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          displayedMeal.name,
          style: AppTypography.serifHeading(fontSize: 20, color: textColor),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.swap_horiz_rounded,
              color: isSwapped ? const Color(0xFFDFBA63) : primaryColor,
            ),
            tooltip: 'Swap Plate',
            onPressed: () => SwapMyPlateSheet.show(
              context,
              slotId: widget.meal.mealType,
              originalMeal: widget.meal,
            ),
          ),
          IconButton(
            icon: Icon(Icons.help_outline_rounded, color: primaryColor),
            tooltip: 'Need a change?',
            onPressed: () => _openRequestChange(context),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Full Food Image
                  Container(
                    height: 280,
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: effectiveImageUrl != null &&
                              effectiveImageUrl.isNotEmpty
                          ? (effectiveImageUrl.startsWith('http')
                              ? Image.network(
                                  effectiveImageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Center(
                                    child: Icon(
                                      Icons.restaurant_rounded,
                                      size: 64,
                                      color: primaryColor,
                                    ),
                                  ),
                                )
                              : (effectiveImageUrl.startsWith('data:image/') &&
                                      effectiveImageUrl.contains('base64,')
                                  ? Image.memory(
                                      base64Decode(
                                        effectiveImageUrl.split('base64,').last,
                                      ),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Center(
                                        child: Icon(
                                          Icons.restaurant_rounded,
                                          size: 64,
                                          color: primaryColor,
                                        ),
                                      ),
                                    )
                                  : Image.asset(
                                      effectiveImageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Center(
                                        child: Icon(
                                          Icons.restaurant_rounded,
                                          size: 64,
                                          color: primaryColor,
                                        ),
                                      ),
                                    )))
                          : Center(
                              child: Icon(
                                Icons.restaurant_rounded,
                                size: 64,
                                color: primaryColor,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Meal details container
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.selectedSurfaceLight,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      displayedMeal.mealType.toUpperCase(),
                                      style: AppTypography.caption(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ),
                                  if (isSwapped)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDFBA63)
                                            .withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: const Color(0xFFDFBA63),
                                          width: 1,
                                        ),
                                      ),
                                      child: const Text(
                                        'SWAPPED PLATE • APPROVED',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFFB45309),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              displayedMeal.time,
                              style: AppTypography.caption(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          displayedMeal.name,
                          style: AppTypography.serifHeading(
                            fontSize: 24,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Portion: ${displayedMeal.portion}',
                          style: AppTypography.title(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Dynamic Quantity Selector & Live Calculated Nutrients
                        Builder(
                          builder: (context) {
                            final recipe = FoodRecipeLibrary.items
                                .cast<FoodRecipeItem?>()
                                .firstWhere(
                                  (r) =>
                                      r?.name.toLowerCase().contains(
                                            displayedMeal.name.toLowerCase(),
                                          ) ==
                                          true ||
                                      displayedMeal.name.toLowerCase().contains(
                                            r?.name.toLowerCase() ?? '',
                                          ),
                                  orElse: () => null,
                                );

                            final hasAssignedMacros =
                                displayedMeal.foodItems.isNotEmpty ||
                                (displayedMeal.calories != null &&
                                    displayedMeal.calories! > 0);

                            int baseCalories = 280;
                            if (hasAssignedMacros) {
                              baseCalories = displayedMeal.effectiveCalories ?? 0;
                            } else if (recipe != null) {
                              baseCalories = recipe.calories;
                            } else {
                              final slot = displayedMeal.mealType.toLowerCase();
                              if (slot.contains('breakfast')) {
                                baseCalories = 280;
                              } else if (slot.contains('lunch')) {
                                baseCalories = 420;
                              } else if (slot.contains('dinner')) {
                                baseCalories = 360;
                              } else {
                                baseCalories = 160;
                              }
                            }

                            final double baseProtein = hasAssignedMacros
                                ? (displayedMeal.effectiveProtein ?? 0.0)
                                : (baseCalories * 0.18 / 4).clamp(8.0, 32.0);
                            final double baseCarbs = hasAssignedMacros
                                ? (displayedMeal.effectiveCarbs ?? 0.0)
                                : (baseCalories * 0.55 / 4).clamp(20.0, 75.0);
                            final double baseFat = hasAssignedMacros
                                ? (displayedMeal.effectiveFats ?? 0.0)
                                : (baseCalories * 0.22 / 9).clamp(4.0, 18.0);
                            final double baseFiber =
                                (baseCalories * 0.04).clamp(3.0, 12.0);

                            final int totalCal = (baseCalories * _quantity).round();
                            final double totalProtein = baseProtein * _quantity;
                            final double totalCarbs = baseCarbs * _quantity;
                            final double totalFat = baseFat * _quantity;
                            final double totalFiber = baseFiber * _quantity;

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.selectedSurfaceLight
                                    .withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: primaryColor.withValues(alpha: 0.25),
                                  width: 1.2,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.scale_rounded,
                                              size: 16,
                                              color: primaryColor,
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                'Select Quantity',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                  color: textColor,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            InkWell(
                                              borderRadius: BorderRadius.circular(8),
                                              onTap: () => ServingMeasurementsChartSheet.show(context),
                                              child: Padding(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 3,
                                                ),
                                                child: Text(
                                                  'Measure Chart',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: primaryColor,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Quantity Stepper
                                      Container(
                                        decoration: BoxDecoration(
                                          color: surfaceColor,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: borderColor,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                Icons.remove_rounded,
                                                size: 16,
                                              ),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(
                                                minWidth: 32,
                                                minHeight: 32,
                                              ),
                                              onPressed: _quantity > 0.5
                                                  ? () => setState(
                                                        () => _quantity -= 0.5,
                                                      )
                                                  : null,
                                            ),
                                            Text(
                                              '${_quantity.toStringAsFixed(1)}x',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: primaryColor,
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.add_rounded,
                                                size: 16,
                                              ),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(
                                                minWidth: 32,
                                                minHeight: 32,
                                              ),
                                              onPressed: _quantity < 4.0
                                                  ? () => setState(
                                                        () => _quantity += 0.5,
                                                      )
                                                  : null,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  // Quick Quantity Chips
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [0.5, 1.0, 1.5, 2.0].map((q) {
                                      final isSelected = _quantity == q;
                                      return ChoiceChip(
                                        label: Text(
                                          q == 0.5
                                              ? '0.5x Half'
                                              : (q == 1.0
                                                  ? '1.0x Regular'
                                                  : (q == 1.5
                                                      ? '1.5x Large'
                                                      : '2.0x Double')),
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? Colors.white
                                                : textColor,
                                          ),
                                        ),
                                        selected: isSelected,
                                        selectedColor: primaryColor,
                                        backgroundColor: surfaceColor,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        onSelected: (_) =>
                                            setState(() => _quantity = q),
                                      );
                                    }).toList(),
                                  ),
                                  const SizedBox(height: 12),

                                  // Live Calculated Nutritional Values
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: surfaceColor,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: borderColor),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceAround,
                                      children: [
                                        _buildNutrientStat(
                                          label: 'Calories',
                                          value: '$totalCal',
                                          unit: 'kcal',
                                          color: primaryColor,
                                        ),
                                        _buildNutrientStat(
                                          label: 'Protein',
                                          value: totalProtein.toStringAsFixed(1),
                                          unit: 'g',
                                          color: const Color(0xFF0284C7),
                                        ),
                                        _buildNutrientStat(
                                          label: 'Carbs',
                                          value: totalCarbs.toStringAsFixed(1),
                                          unit: 'g',
                                          color: const Color(0xFFD97706),
                                        ),
                                        _buildNutrientStat(
                                          label: 'Fat',
                                          value: totalFat.toStringAsFixed(1),
                                          unit: 'g',
                                          color: const Color(0xFFEF4444),
                                        ),
                                        _buildNutrientStat(
                                          label: 'Fiber',
                                          value: totalFiber.toStringAsFixed(1),
                                          unit: 'g',
                                          color: const Color(0xFF10B981),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Builder(
                                    builder: (_) {
                                      if (matchedRecipe == null ||
                                          !matchedRecipe.showMicronutrients ||
                                          matchedRecipe
                                              .visibleMicronutrientBadges
                                              .isEmpty) {
                                        return const SizedBox.shrink();
                                      }
                                      final scaledBadges = <({String label, String value})>[];
                                      matchedRecipe.micronutrients.forEach((k, v) {
                                        if (v <= 0) return;
                                        final scaled =
                                            ((v * _quantity) * 10).round() / 10.0;
                                        final parts = k.split(' (');
                                        final label = parts.first;
                                        final unit = parts.length > 1
                                            ? parts[1].replaceAll(')', '')
                                            : '';
                                        scaledBadges.add((
                                          label: label,
                                          value: unit.isEmpty
                                              ? '$scaled'
                                              : '$scaled $unit',
                                        ));
                                      });
                                      if (scaledBadges.isEmpty) {
                                        return const SizedBox.shrink();
                                      }
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 10),
                                        child: Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: surfaceColor,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: borderColor),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Micronutrients (${matchedRecipe.name})',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: primaryColor,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 6,
                                                children: scaledBadges
                                                    .map(
                                                      (b) => Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 8,
                                                          vertical: 3,
                                                        ),
                                                        decoration: BoxDecoration(
                                                          color: primaryColor
                                                              .withValues(
                                                            alpha: 0.08,
                                                          ),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(8),
                                                        ),
                                                        child: Text(
                                                          '${b.label}: ${b.value}',
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: textColor,
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                    .toList(),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        Divider(color: borderColor, height: 1),
                        const SizedBox(height: 16),

                        // Dietitian Clinical Note
                        Text(
                          'Dietitian Note',
                          style: AppTypography.title(
                            fontSize: 16,
                            color: textColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          displayedMeal.instructions.isNotEmpty
                              ? displayedMeal.instructions
                              : (displayedMeal.description.isNotEmpty
                                    ? displayedMeal.description
                                    : 'Prepared fresh as part of your personalized care plan.'),
                          style: AppTypography.body(
                            fontSize: 15,
                            color: secondaryTextColor,
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Ingredients
                        Text(
                          'Ingredients & Composition',
                          style: AppTypography.title(
                            fontSize: 16,
                            color: textColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (displayedMeal.foodItems.isNotEmpty)
                          ...displayedMeal.foodItems.map((fi) {
                            final qty = fi.quantity == fi.quantity.roundToDouble()
                                ? fi.quantity.toInt().toString()
                                : fi.quantity.toStringAsFixed(1);
                            final unit = FoodMeasurementUnits.shortLabel(fi.unit);
                            final img = FoodImageCatalog.resolve(
                              foodId: fi.foodId,
                              explicitImageUrl: fi.imageUrl,
                              foodName: fi.name,
                            );
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.backgroundLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: borderColor),
                              ),
                              child: Row(
                                children: [
                                  FoodImageAvatar(
                                    imageUrl: img,
                                    foodName: fi.name,
                                    size: 40,
                                    borderRadius: 10,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${fi.name} — $qty $unit',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: textColor,
                                          ),
                                        ),
                                        Text(
                                          '${fi.calories} kcal • P ${fi.proteinGrams.toStringAsFixed(1)}g • C ${fi.carbsGrams.toStringAsFixed(1)}g • F ${fi.fatsGrams.toStringAsFixed(1)}g',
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
                            );
                          })
                        else
                          ...ingredients.map((ing) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  margin: const EdgeInsets.only(
                                    top: 8,
                                    right: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primaryColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    ing,
                                    style: AppTypography.body(
                                      fontSize: 15,
                                      color: textColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Food Photo Upload & Dietitian Feedback Card
                  if (user != null)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderColor, width: 1.2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Daily Meal Activity & Note',
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.title(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                ),
                              ),
                              if (existingLog?.reviewed == true) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDCFCE7),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'Reviewed by Dietitian',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF15803D),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (existingLog?.dietitianFeedback != null &&
                              existingLog!.dietitianFeedback!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.peachSurface,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.medical_information_outlined,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Dietitian Feedback: ${existingLog.dietitianFeedback!}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          const Text(
                            'Daily Meal Status (prescribed meal stays unchanged):',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('Completed'),
                                selected: _selectedStatus == 'completed',
                                onSelected: (_) => setState(
                                    () => _selectedStatus = 'completed'),
                              ),
                              ChoiceChip(
                                label: const Text('Partially Completed'),
                                selected: _selectedStatus == 'partial',
                                onSelected: (_) =>
                                    setState(() => _selectedStatus = 'partial'),
                              ),
                              ChoiceChip(
                                label: const Text('Skipped'),
                                selected: _selectedStatus == 'skipped',
                                onSelected: (_) =>
                                    setState(() => _selectedStatus = 'skipped'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (_selectedStatus != 'skipped') ...[
                            TextField(
                              controller: _actualQtyCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Actual Quantity Consumed (optional)',
                                hintText: 'e.g., 1 bowl / 150 g / half plate',
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ] else ...[
                            TextField(
                              controller: _skipReasonCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Reason for Skipping',
                                hintText: 'e.g., Fasting, Not hungry, Travelling',
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          TextField(
                            controller: _patientNoteCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Daily Meal Feedback (optional)',
                              hintText: 'e.g., Felt full & energetic, mild bloating',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 20),

                  // Dominant check-in/undo button
                  SizedBox(
                    height: 58,
                    child: ElevatedButton(
                      onPressed: isPending || user == null || isDateRestricted
                          ? null
                          : () async {
                              final newComp = _selectedStatus == 'completed'
                                  ? !_isCompleted
                                  : false;
                              final effectiveStatus =
                                  (_selectedStatus == 'completed' && !newComp)
                                      ? 'completed'
                                      : _selectedStatus;
                              setState(() => _isCompleted = newComp);
                              await ref
                                  .read(mealControllerProvider.notifier)
                                  .toggleMeal(
                                    userId: user.uid,
                                    planId: widget.planId,
                                    planVersion: widget.planVersion,
                                    mealId: widget.meal.mealId,
                                    mealName: displayedMeal.name,
                                    localDate: todayFormatted,
                                    completed: newComp,
                                    totalAssignedMeals: activePlanMealsCount,
                                    status: effectiveStatus,
                                    actualQuantity:
                                        _actualQtyCtrl.text.trim().isNotEmpty
                                            ? _actualQtyCtrl.text.trim()
                                            : null,
                                    skipReason:
                                        _skipReasonCtrl.text.trim().isNotEmpty
                                            ? _skipReasonCtrl.text.trim()
                                            : null,
                                    patientNote:
                                        _patientNoteCtrl.text.trim().isNotEmpty
                                            ? _patientNoteCtrl.text.trim()
                                            : null,
                                  );
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isCompleted
                            ? AppColors.selectedSurfaceLight
                            : primaryColor,
                        foregroundColor: _isCompleted
                            ? primaryColor
                            : AppColors.onPrimaryLight,
                        elevation: 0,
                        side: _isCompleted
                            ? BorderSide(color: primaryColor, width: 1.8)
                            : BorderSide.none,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: isPending
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              isDateRestricted
                                  ? 'View Only (${dateValidation.isFuture ? 'Future Date' : 'Outside 30-Day Window'})'
                                  : (_selectedStatus == 'partial'
                                      ? 'Save Partial Meal Log'
                                      : (_selectedStatus == 'skipped'
                                          ? 'Save Skipped Meal Log'
                                          : (_isCompleted
                                              ? "I've had my ${widget.meal.mealType} • Undo"
                                              : "I've had my ${widget.meal.mealType}"))),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Clinically Approved Meal Swap Button
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () => SwapMyPlateSheet.show(
                        context,
                        slotId: widget.meal.mealType,
                        originalMeal: widget.meal,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isSwapped
                            ? const Color(0xFFB45309)
                            : primaryColor,
                        side: BorderSide(
                          color: isSwapped
                              ? const Color(0xFFDFBA63)
                              : primaryColor.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: Icon(
                        Icons.swap_horiz_rounded,
                        size: 20,
                        color: isSwapped ? const Color(0xFFB45309) : primaryColor,
                      ),
                      label: Text(
                        isSwapped
                            ? 'Change Swapped Plate'
                            : 'Swap My Plate (Clinically Approved)',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // "Need a change?" button
                  Center(
                    child: TextButton.icon(
                      onPressed: () => _openRequestChange(context),
                      icon: Icon(
                        Icons.swap_horiz_rounded,
                        size: 20,
                        color: primaryColor,
                      ),
                      label: Text(
                        'Need a change? Chat with Nutritionist',
                        style: AppTypography.button(
                          fontSize: 15,
                          color: primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNutrientStat({
    required String label,
    required String value,
    required String unit,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 3),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              TextSpan(
                text: ' $unit',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: color.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
