import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/food_image_avatar.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:diet2dine/features/diet_plans/controllers/patient_schedule_controller.dart';
import 'package:diet2dine/features/diet_plans/data/food_image_catalog.dart';
import 'package:diet2dine/features/diet_plans/models/diet_plan_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_models.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_template_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_timing_sync_policy.dart';
import 'package:diet2dine/features/diet_plans/repositories/meal_combo_template_repository.dart';
import 'package:diet2dine/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:diet2dine/features/questionnaires/models/clinical_intake_profile.dart';
import 'package:diet2dine/features/meals/controllers/food_tracking_carousel_controller.dart';
import 'package:diet2dine/features/meals/controllers/meal_controller.dart';
import 'package:diet2dine/features/meals/models/food_combination_model.dart';
import 'package:diet2dine/features/meals/models/meal_log_model.dart';
import 'package:diet2dine/features/meals/models/meal_tracking_date_policy.dart';
import 'package:diet2dine/features/diet_plans/models/clinical_recipe_model.dart';
import 'package:diet2dine/features/diet_plans/repositories/recipe_repository.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/clinical_recipe_details_sheet.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/clinical_recipe_search_sheet.dart';
import 'package:diet2dine/features/meals/presentation/widgets/add_combo_item_modal.dart';
import 'package:diet2dine/features/meals/presentation/widgets/meal_confirmation_modal.dart';

class TrackMyFoodScreen extends ConsumerStatefulWidget {
  final String? initialCategory;

  const TrackMyFoodScreen({super.key, this.initialCategory});

  @override
  ConsumerState<TrackMyFoodScreen> createState() => _TrackMyFoodScreenState();
}

class _TrackMyFoodScreenState extends ConsumerState<TrackMyFoodScreen> {
  late PageController _pageController;
  Timer? _autoSwipeTimer;
  int _currentPageIndex = 0;
  bool _isUserInteracting = false;
  late DateTime _currentDateTime;
  final Set<String> _expandedComboIds = {};

  void _toggleComboExpanded(String id) {
    setState(() {
      if (_expandedComboIds.contains(id)) {
        _expandedComboIds.remove(id);
      } else {
        _expandedComboIds.add(id);
      }
    });
  }

  String _slugifySlot(String raw) {
    final cleaned = raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? 'custom' : cleaned;
  }

  String _slotKeyForMeal(MealModel m) {
    final customName = m.customSlotName?.trim();
    if (customName != null && customName.isNotEmpty) {
      final slug = _slugifySlot(customName);
      switch (slug) {
        case 'early_morning':
          return 'early_morning';
        case 'breakfast':
          return 'breakfast';
        case 'lunch':
          return 'lunch';
        case 'pre_workout':
        case 'preworkout':
          return 'pre_workout';
        case 'dinner':
          return 'dinner';
        case 'bedtime':
        case 'bed_time':
          return 'bed_time';
        default:
          return 'custom_slot_$slug';
      }
    }
    return MealCategories.toTrackingKey(m.mealType);
  }

  int _minutesOfDay(String rawTime) {
    final tod = MealTimingSyncPolicy.parseOrFallback(
      rawTime,
      const TimeOfDay(hour: 12, minute: 0),
    );
    return tod.hour * 60 + tod.minute;
  }

  String _defaultLabelForSlotKey(String slotKey) {
    switch (slotKey) {
      case 'early_morning':
        return 'Early Morning';
      case 'breakfast':
        return 'Breakfast';
      case 'lunch':
        return 'Lunch';
      case 'pre_workout':
        return 'Pre-Workout';
      case 'dinner':
        return 'Dinner';
      case 'bed_time':
        return 'Bedtime';
      default:
        return 'Meal Slot';
    }
  }

  IconData _iconForSlotKey(String slotKey, String label) {
    final lower = '${slotKey.toLowerCase()} ${label.toLowerCase()}';
    if (lower.contains('early')) return Icons.wb_twilight_rounded;
    if (lower.contains('breakfast')) return Icons.wb_sunny_rounded;
    if (lower.contains('lunch')) return Icons.lunch_dining_rounded;
    if (lower.contains('workout')) return Icons.fitness_center_rounded;
    if (lower.contains('dinner')) return Icons.nights_stay_rounded;
    if (lower.contains('bed')) return Icons.bedtime_rounded;
    if (lower.contains('tea') ||
        lower.contains('detox') ||
        lower.contains('water') ||
        lower.contains('drink')) {
      return Icons.local_cafe_rounded;
    }
    return Icons.restaurant_menu_rounded;
  }

  List<FoodCombinationModel> _assignedCombosForCategory(
    DietPlanModel? plan,
    String activeCategory, {
    List<MealComboTemplateModel> customTemplates = const [],
  }) {
    if (plan == null || plan.isArchived || plan.meals.isEmpty) {
      return const [];
    }
    final normalizedActive = MealCategories.normalize(activeCategory);
    final isCustomSlotTab = activeCategory.startsWith('custom_slot_');
    final results = <FoodCombinationModel>[];
    final seenIds = <String>{};

    final matching = plan.meals
        .where((m) {
          final mealSlotKey = _slotKeyForMeal(m);
          if (mealSlotKey == activeCategory) return true;
          if (!isCustomSlotTab &&
              (m.customSlotName == null || m.customSlotName!.trim().isEmpty)) {
            return MealCategories.normalize(m.mealType) == normalizedActive;
          }
          return false;
        })
        .toList();
    final mappedTplId = plan.selectedComboIds[normalizedActive];
    if (mappedTplId != null && mappedTplId.isNotEmpty) {
      seenIds.add(mappedTplId);
    }
    for (var idx = 0; idx < matching.length; idx++) {
      final meal = matching[idx];
      seenIds.add(meal.name.toLowerCase());
      final items = meal.foodItems.isNotEmpty
          ? meal.foodItems.map((fi) {
              final qtyText = fi.quantity == fi.quantity.roundToDouble()
                  ? fi.quantity.toInt().toString()
                  : fi.quantity.toStringAsFixed(1);
              return ComboFoodItem(
                id: '${meal.mealId}_${fi.itemId}',
                foodId: fi.foodId,
                name: fi.name,
                quantity: qtyText,
                unit: FoodMeasurementUnits.shortLabel(fi.unit),
                calories: fi.calories,
                proteinGrams: fi.proteinGrams,
                carbsGrams: fi.carbsGrams,
                fatsGrams: fi.fatsGrams,
                imageUrl: FoodImageCatalog.resolve(
                  foodId: fi.foodId,
                  explicitImageUrl: fi.imageUrl,
                  foodName: fi.name,
                ),
              );
            }).toList()
          : [
              ComboFoodItem(
                id: '${meal.mealId}_summary',
                foodId: meal.mealId,
                name: meal.name,
                quantity: meal.portion.isNotEmpty ? meal.portion : '1',
                unit: '',
                calories: meal.effectiveCalories ?? 0,
                proteinGrams: meal.effectiveProtein ?? 0.0,
                carbsGrams: meal.effectiveCarbs ?? 0.0,
                fatsGrams: meal.effectiveFats ?? 0.0,
                imageUrl: FoodImageCatalog.resolve(
                  foodId: meal.mealId,
                  explicitImageUrl: meal.imageUrl,
                  foodName: meal.name,
                ),
              ),
            ];

      final cleanCustomLabel = meal.customSlotName?.trim();
      final resolvedTitle = (cleanCustomLabel != null &&
              cleanCustomLabel.isNotEmpty &&
              (meal.name.trim().isEmpty ||
                  meal.name.trim().toLowerCase().startsWith('custom ')))
          ? cleanCustomLabel
          : meal.name;
      results.add(
        FoodCombinationModel(
          id: 'assigned_${meal.mealId}',
          comboNumber: results.length + 1,
          category: _slotKeyForMeal(meal),
          title: resolvedTitle,
          portion: meal.portion,
          calories: meal.effectiveCalories ?? 0,
          proteinGrams: meal.effectiveProtein ?? 0.0,
          carbsGrams: meal.effectiveCarbs ?? 0.0,
          fatsGrams: meal.effectiveFats ?? 0.0,
          fibreGrams: 0.0,
          itemDetails: items,
          clinicalTip: meal.dietitianNote.isNotEmpty
              ? meal.dietitianNote
              : 'Assigned directly by your Diet2Dine care team (${meal.time}).',
          imageAsset: items.isNotEmpty && items.first.imageUrl != null
              ? items.first.imageUrl!
              : (FoodImageCatalog.resolve(
                      foodId: meal.mealId,
                      explicitImageUrl: meal.imageUrl,
                      foodName: resolvedTitle) ??
                  FoodImageCatalog.idli),
          tags: [
            (cleanCustomLabel != null && cleanCustomLabel.isNotEmpty)
                ? cleanCustomLabel.toUpperCase()
                : 'DIETITIAN ASSIGNED',
            meal.time,
          ],
        ),
      );
    }

    if (!isCustomSlotTab) {
      final assignedTemplateIds = <String>{
        ...plan.selectedComboIds.values,
      };
      for (final tpl in customTemplates) {
        if (!assignedTemplateIds.contains(tpl.templateId)) {
          continue;
        }
        if (MealCategories.normalize(tpl.category) != normalizedActive) continue;
        if (seenIds.contains(tpl.templateId) ||
            seenIds.contains(tpl.name.toLowerCase())) {
          continue;
        }
        final meal = tpl.toMealModelSnapshot();
        final items = tpl.foodItems.map((fi) {
          final qtyText = fi.quantity == fi.quantity.roundToDouble()
              ? fi.quantity.toInt().toString()
              : fi.quantity.toStringAsFixed(1);
          return ComboFoodItem(
            id: '${tpl.templateId}_${fi.itemId}',
            foodId: fi.foodId,
            name: fi.name,
            quantity: qtyText,
            unit: FoodMeasurementUnits.shortLabel(fi.unit),
            calories: fi.calories,
            proteinGrams: fi.proteinGrams,
            carbsGrams: fi.carbsGrams,
            fatsGrams: fi.fatsGrams,
            imageUrl: FoodImageCatalog.resolve(
              foodId: fi.foodId,
              explicitImageUrl: fi.imageUrl,
              foodName: fi.name,
            ),
          );
        }).toList();
        results.add(
          FoodCombinationModel(
            id: 'custom_${tpl.templateId}',
            comboNumber: results.length + 1,
            category: MealCategories.toTrackingKey(tpl.category),
            title: tpl.name,
            portion: tpl.summaryPortion,
            calories: tpl.totalCalories,
            proteinGrams: tpl.totalProtein,
            carbsGrams: tpl.totalCarbs,
            fatsGrams: tpl.totalFats,
            fibreGrams: 0.0,
            itemDetails: items,
            clinicalTip: tpl.description.isNotEmpty
                ? tpl.description
                : 'Custom meal created specifically for you by your Dietitian.',
            imageAsset: items.isNotEmpty && items.first.imageUrl != null
                ? items.first.imageUrl!
                : (FoodImageCatalog.resolve(
                        foodId: meal.mealId,
                        explicitImageUrl: meal.imageUrl,
                        foodName: tpl.name) ??
                    FoodImageCatalog.idli),
            tags: ['CUSTOM PRESCRIPTION', meal.time],
          ),
        );
      }
    }

    return results;
  }

  String _normalizeToTrackingCategory(String raw) {
    final s = raw.trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    if (s.startsWith('custom_slot_')) return s;
    if (s.contains('early_morning')) return 'early_morning';
    if (s.contains('breakfast') || s.contains('morning_booster')) {
      return 'breakfast';
    }
    if (s.contains('lunch')) return 'lunch';
    if (s.contains('dinner')) return 'dinner';
    if (s.contains('pre_workout') || s.contains('preworkout') || s.contains('workout')) {
      return 'pre_workout';
    }
    if (s.contains('bed_time') || s.contains('bedtime') || s.contains('night')) {
      return 'bed_time';
    }
    if (s.contains('others') ||
        s.contains('custom') ||
        s.contains('midday') ||
        s.contains('refresh') ||
        s.contains('snack') ||
        s.contains('tea') ||
        s.contains('coffee')) {
      return 'others';
    }
    return s.isNotEmpty ? s : 'breakfast';
  }

  int _activeCombosCount = 5;

  @override
  void initState() {
    super.initState();
    _currentDateTime = DateTime.now();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialCategory != null) {
        ref
            .read(foodTrackingCarouselProvider.notifier)
            .setActiveCategory(_normalizeToTrackingCategory(widget.initialCategory!));
      } else {
        _setInitialCategoryByTime();
      }
      _startAutoSwipe();
    });

    _pageController = PageController(
      viewportFraction: 0.92,
      initialPage: 0,
    );
  }

  void _setInitialCategoryByTime() {
    final totalMinutes = _currentDateTime.hour * 60 + _currentDateTime.minute;
    String category = 'lunch';
    if (totalMinutes >= 300 && totalMinutes < 660) {
      // 05:00 AM - 10:59 AM
      category = 'breakfast';
    } else if (totalMinutes >= 660 && totalMinutes < 930) {
      // 11:00 AM - 03:29 PM
      category = 'lunch';
    } else if (totalMinutes >= 930 && totalMinutes < 1035) {
      // 03:30 PM - 05:14 PM
      category = 'others';
    } else if (totalMinutes >= 1035 && totalMinutes < 1140) {
      // 05:15 PM - 06:59 PM
      category = 'pre_workout';
    } else if (totalMinutes >= 1140 && totalMinutes < 1290) {
      // 07:00 PM - 09:29 PM
      category = 'dinner';
    } else {
      // 09:30 PM - 04:59 AM
      category = 'bed_time';
    }
    ref
        .read(foodTrackingCarouselProvider.notifier)
        .setActiveCategory(category);
  }

  void _startAutoSwipe() {
    _autoSwipeTimer?.cancel();
    _autoSwipeTimer = Timer.periodic(const Duration(milliseconds: 4000), (_) {
      if (!_isUserInteracting && mounted && _pageController.hasClients) {
        final activeCombosCount = _activeCombosCount;
        if (activeCombosCount <= 1) return;

        final nextPage = (_currentPageIndex + 1) % activeCombosCount;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  void _pauseAutoSwipeTemporarily() {
    _isUserInteracting = true;
    _autoSwipeTimer?.cancel();
    Future.delayed(const Duration(seconds: 6), () {
      if (mounted) {
        _isUserInteracting = false;
        _startAutoSwipe();
      }
    });
  }

  @override
  void dispose() {
    _autoSwipeTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _onCategoryChanged(String newCategory) {
    if (_currentPageIndex != 0 && _pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
    setState(() {
      _currentPageIndex = 0;
    });
    ref
        .read(foodTrackingCarouselProvider.notifier)
        .setActiveCategory(newCategory);
  }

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

    final selectedLogDate = ref.watch(selectedTrackingDateProvider);
    final dateCheck = MealTrackingDatePolicy.validate(selectedLogDate);
    final isViewOnly = !dateCheck.canLog;
    final logDateStr = dateCheck.targetDateStr;
    final userUid = user?.uid ?? 'demo_user';
    final planParams = ActivePlanParams(userId: userUid, localDate: logDateStr);
    final activePlanAsync = ref.watch(userActivePlanProvider(planParams));
    final plan = activePlanAsync.value;
    final dateMealLogs = user != null
        ? (ref
                .watch(
                  todayMealLogsProvider(
                    MealLogParams(userId: user.uid, localDate: logDateStr),
                  ),
                )
                .value ??
            const <String, MealLogModel>{})
        : const <String, MealLogModel>{};

    final trackingState = ref.watch(foodTrackingCarouselProvider);
    final effectiveTrackedMap = <String, bool>{
      if (dateCheck.isToday) ...trackingState.trackedCategories,
      for (final log in dateMealLogs.values)
        if (log.completed || log.isPartial || log.isSkipped)
          _normalizeToTrackingCategory(log.mealId): true,
    };
    final patientSchedule = ref.watch(patientScheduleProvider);
    final clinicalIntake = ref.watch(clinicalIntakeProvider);
    final customCombos = user != null
        ? (ref.watch(patientCustomCombosProvider(user.uid)).value ??
            const <MealComboTemplateModel>[])
        : const <MealComboTemplateModel>[];
    final hasPublishedPlan =
        plan != null && !plan.isArchived && plan.meals.isNotEmpty;
    final visibleTabs = _resolveCategoryTabs(
      activePlan: plan,
      customSlotName: clinicalIntake.customScheduleSlotName,
    );
    final rawActiveCategory =
        _normalizeToTrackingCategory(trackingState.activeCategory);
    final activeCategory = visibleTabs.isEmpty
        ? rawActiveCategory
        : (visibleTabs.any((t) => t['id'] == rawActiveCategory)
            ? rawActiveCategory
            : visibleTabs.first['id'] as String);
    final combinations = _assignedCombosForCategory(
      plan,
      activeCategory,
      customTemplates: customCombos,
    );
    _activeCombosCount = combinations.length;

    final trackedCount =
        effectiveTrackedMap.values.where((v) => v).length;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(68),
        child: Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            border: Border(
              bottom: BorderSide(
                color: borderColor.withValues(alpha: 0.8),
                width: 1.0,
              ),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.arrow_back_rounded, color: primaryColor),
                        tooltip: 'Back',
                        onPressed: () {
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          } else {
                            context.go('/app/today');
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Track My Food',
                                    style: AppTypography.serifHeading(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: primaryColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: primaryColor.withValues(alpha: 0.4),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.swipe_rounded,
                                          size: 11, color: primaryColor),
                                      const SizedBox(width: 3),
                                      Text(
                                        'SWIPE',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: primaryColor,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '${DateFormat('EEE, MMM d').format(_currentDateTime)} • Swipe & track',
                              style: AppTypography.caption(
                                fontSize: 11,
                                color: secondaryTextColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Tracked Counter Pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: trackedCount > 0
                              ? const Color(0xFF10B981).withValues(alpha: 0.15)
                              : surfaceColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: trackedCount > 0
                                ? const Color(0xFF10B981)
                                : borderColor,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              trackedCount > 0
                                  ? Icons.check_circle_rounded
                                  : Icons.restaurant_menu_rounded,
                              size: 14,
                              color: trackedCount > 0
                                  ? const Color(0xFF10B981)
                                  : primaryColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$trackedCount Tracked',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: trackedCount > 0
                                    ? const Color(0xFF10B981)
                                    : textColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),

              // Consistent Past / Today / Future Date Navigation Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: dateCheck.isFuture
                              ? const Color(0xFFF59E0B)
                              : borderColor,
                          width: 1.2,
                        ),
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Previous day',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => ref
                                    .read(selectedTrackingDateProvider.notifier)
                                    .previousDay(),
                                icon: Icon(
                                  Icons.chevron_left_rounded,
                                  color: primaryColor,
                                ),
                              ),
                              ActionChip(
                                avatar: Icon(
                                  Icons.calendar_today_rounded,
                                  size: 14,
                                  color: primaryColor,
                                ),
                                label: Text(
                                  dateCheck.isToday
                                      ? 'Today, ${DateFormat('d MMM').format(selectedLogDate)}'
                                      : DateFormat('EEE, d MMM yyyy')
                                          .format(selectedLogDate),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: textColor,
                                  ),
                                ),
                                onPressed: () async {
                                  final clinicNow =
                                      MealTrackingDatePolicy.clinicToday();
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: selectedLogDate,
                                    firstDate: clinicNow.subtract(
                                      const Duration(days: 90),
                                    ),
                                    lastDate: clinicNow.add(
                                      const Duration(days: 30),
                                    ),
                                  );
                                  if (picked != null && mounted) {
                                    ref
                                        .read(selectedTrackingDateProvider
                                            .notifier)
                                        .setDate(picked);
                                  }
                                },
                              ),
                              IconButton(
                                tooltip: 'Next day',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => ref
                                    .read(selectedTrackingDateProvider.notifier)
                                    .nextDay(),
                                icon: Icon(
                                  Icons.chevron_right_rounded,
                                  color: primaryColor,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!dateCheck.isToday)
                                TextButton(
                                  onPressed: () => ref
                                      .read(selectedTrackingDateProvider
                                          .notifier)
                                      .goToday(),
                                  child: const Text(
                                    'Today',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: dateCheck.isToday
                                      ? const Color(0xFF10B981)
                                          .withValues(alpha: 0.14)
                                      : (dateCheck.isFuture
                                          ? const Color(0xFFF59E0B)
                                              .withValues(alpha: 0.16)
                                          : (dateCheck.canLog
                                              ? primaryColor
                                                  .withValues(alpha: 0.14)
                                              : Colors.grey
                                                  .withValues(alpha: 0.16))),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  dateCheck.badgeLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: dateCheck.isToday
                                        ? const Color(0xFF047857)
                                        : (dateCheck.isFuture
                                            ? const Color(0xFFB45309)
                                            : (dateCheck.canLog
                                                ? primaryColor
                                                : secondaryTextColor)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (isViewOnly) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFF59E0B)
                                .withValues(alpha: 0.6),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.lock_clock_rounded,
                              size: 16,
                              color: Color(0xFFB45309),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                dateCheck.reasonMessage ??
                                    'View-only date. Meal logging is disabled.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // 1. MEAL CATEGORY SELECTOR TABS (Circadian slots + 5 Food Combinations)
              _buildCategoryTabs(
                categories: visibleTabs,
                activeCategory: activeCategory,
                trackedMap: effectiveTrackedMap,
                patientSchedule: patientSchedule,
                activePlan: plan,
                intake: clinicalIntake,
                primaryColor: primaryColor,
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textColor: textColor,
                isDark: isDark,
              ),

              const SizedBox(height: 10),

              // 1.5 CIRCADIAN LIFESTYLE RHYTHM TIMING BAR (Doctor & Patient Real-Time Synchronization)
              _buildCircadianScheduleBar(
                activeCategory: activeCategory,
                scheduleState: patientSchedule,
                activePlan: plan,
                dateMealLogs: dateMealLogs,
                primaryColor: primaryColor,
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textColor: textColor,
                secondaryTextColor: secondaryTextColor,
                isDark: isDark,
              ),

              const SizedBox(height: 12),

              // 2. PORTION MEASUREMENT UNITS BANNER (From Right Page of Notes)
              _buildPortionUnitsBanner(
                activeCategory: activeCategory,
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                textColor: textColor,
                secondaryTextColor: secondaryTextColor,
                primaryColor: primaryColor,
                isDark: isDark,
              ),

              const SizedBox(height: 12),

              // 3. OTT AUTO-SWIPE CAROUSEL (Hotstar / Amazon Prime style)
              if (combinations.isNotEmpty) ...[
                _buildAutoSwipeCarousel(
                  combinations: combinations,
                  activeCategory: activeCategory,
                  trackingState: trackingState,
                  effectiveTrackedMap: effectiveTrackedMap,
                  dateLogs: dateMealLogs,
                  isViewOnly: isViewOnly,
                  viewOnlyReason: dateCheck.reasonMessage,
                  userId: userUid,
                  planId: plan?.planId ?? 'diet2dine_plan_standard',
                  planVersion: plan?.version ?? 1,
                  primaryColor: primaryColor,
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  isDark: isDark,
                ),

                const SizedBox(height: 14),

                // 4. PAGE INDICATOR DOTS & MANUAL CONTROLS
                _buildCarouselPageIndicators(
                  totalCombos: combinations.length,
                  currentIndex: _currentPageIndex,
                  primaryColor: primaryColor,
                  secondaryTextColor: secondaryTextColor,
                ),

                const SizedBox(height: 24),

                // 5. QUICK ALL COMBINATIONS LIST
                _buildQuickAllCombinationsList(
                  combinations: combinations,
                  activeCategory: activeCategory,
                  trackingState: trackingState,
                  effectiveTrackedMap: effectiveTrackedMap,
                  isViewOnly: isViewOnly,
                  viewOnlyReason: dateCheck.reasonMessage,
                  userId: userUid,
                  planId: plan?.planId ?? 'diet2dine_plan_standard',
                  planVersion: plan?.version ?? 1,
                  primaryColor: primaryColor,
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  isDark: isDark,
                ),
              ] else ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(20),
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
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.restaurant_menu_rounded,
                                color: primaryColor,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No meals assigned for this slot yet',
                                style: AppTypography.serifHeading(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          hasPublishedPlan
                              ? 'Your prescribed meals for this time slot will appear here once updated by your Nutritionist.'
                              : 'Your prescribed meals will appear here once your Nutritionist publishes your food plan. Use Self Food Log for any extra foods you eat.',
                          style: AppTypography.caption(
                            fontSize: 13,
                            color: secondaryTextColor,
                            height: 1.4,
                          ),
                        ),
                        if (!hasPublishedPlan) ...[
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () => context.push('/self-food-log'),
                            icon: const Icon(Icons.edit_note_rounded, size: 18),
                            label: const Text('Open Self Food Log'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  ),
);
  }

  List<Map<String, dynamic>> _resolveCategoryTabs({
    DietPlanModel? activePlan,
    String? customSlotName,
  }) {
    if (activePlan == null || activePlan.isArchived || activePlan.meals.isEmpty) {
      return const [];
    }

    final slotByKey = <String, Map<String, dynamic>>{};
    for (final m in activePlan.meals) {
      final slotKey = _slotKeyForMeal(m);
      final cleanLabel = m.customSlotName?.trim();
      final label = (cleanLabel != null && cleanLabel.isNotEmpty)
          ? cleanLabel
          : _defaultLabelForSlotKey(slotKey);
      final rawTime = m.time.trim().isNotEmpty
          ? m.time.trim()
          : MealCategories.defaultTime(m.mealType);
      final mins = _minutesOfDay(rawTime);

      final existing = slotByKey[slotKey];
      if (existing == null || mins < (existing['minutes'] as int)) {
        slotByKey[slotKey] = {
          'id': slotKey,
          'label': label,
          'icon': _iconForSlotKey(slotKey, label),
          'time': rawTime,
          'minutes': mins,
        };
      }
    }

    final tabs = slotByKey.values.toList()
      ..sort((a, b) => (a['minutes'] as int).compareTo(b['minutes'] as int));
    return tabs;
  }

  // -------------------------------------------------------------
  // 1. MEAL CATEGORY SELECTOR TABS
  // -------------------------------------------------------------
  Widget _buildCategoryTabs({
    required List<Map<String, dynamic>> categories,
    required String activeCategory,
    required Map<String, bool> trackedMap,
    required PatientScheduleState patientSchedule,
    DietPlanModel? activePlan,
    ClinicalIntakeProfile? intake,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required bool isDark,
  }) {
    if (categories.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      height: 52,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (_, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final catId = cat['id'] as String;
          final label = cat['label'] as String;
          final icon = cat['icon'] as IconData;
          final explicitTime = (cat['time'] as String?)?.trim();
          final isSelected = activeCategory == catId;
          final isTracked = trackedMap[catId] == true;
          final resolved = (explicitTime != null && explicitTime.isNotEmpty)
              ? explicitTime
              : MealTimingSyncPolicy.resolveDisplayScheduledTime(
                  category: catId,
                  activePlan: activePlan,
                  intake: intake,
                  scheduleState: patientSchedule,
                );
          final slotTime = resolved == 'Scheduled' ? null : resolved;

          return Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(26),
              onTap: () => _onCategoryChanged(catId),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? primaryColor
                      : (isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceLight),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: isSelected
                        ? primaryColor
                        : (isTracked
                            ? const Color(0xFF10B981)
                            : borderColor),
                    width: isSelected || isTracked ? 1.8 : 1.0,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: primaryColor.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isTracked ? Icons.check_circle_rounded : icon,
                      size: 17,
                      color: isSelected
                          ? Colors.white
                          : (isTracked
                              ? const Color(0xFF10B981)
                              : primaryColor),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : (isTracked
                                ? const Color(0xFF10B981)
                                : textColor),
                      ),
                    ),
                    if (slotTime != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.22)
                              : primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          slotTime,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : primaryColor,
                          ),
                        ),
                      ),
                    ],
                    if (isTracked) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.25)
                              : const Color(0xFF10B981).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'TICKED',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF10B981),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // -------------------------------------------------------------
  // 1.5 CIRCADIAN LIFESTYLE RHYTHM TIMING BAR
  // -------------------------------------------------------------
  Widget _buildCircadianScheduleBar({
    required String activeCategory,
    required PatientScheduleState scheduleState,
    DietPlanModel? activePlan,
    Map<String, MealLogModel> dateMealLogs = const {},
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    final slot = scheduleState.getSlot(activeCategory);
    final intake = ref.watch(clinicalIntakeProvider);
    final activePlanMeal = activePlan?.meals
        .where((m) => _slotKeyForMeal(m) == activeCategory)
        .firstOrNull;
    final customLabel = activePlanMeal?.customSlotName?.trim();
    final slotHeading = (customLabel != null && customLabel.isNotEmpty)
        ? customLabel.toUpperCase()
        : (slot?.label ?? _defaultLabelForSlotKey(activeCategory)).toUpperCase();
    final targetTime = (activePlanMeal?.time.trim().isNotEmpty == true)
        ? activePlanMeal!.time.trim()
        : MealTimingSyncPolicy.resolveDisplayScheduledTime(
            category: activeCategory,
            activePlan: activePlan,
            intake: intake,
            scheduleState: scheduleState,
          );
    final intakePref = MealTimingSyncPolicy.patientPreferredTime(
      activeCategory,
      intake: intake,
    );
    final matchingLog = dateMealLogs.entries
        .where(
          (e) =>
              _normalizeToTrackingCategory(e.key) == activeCategory &&
              (e.value.completed || e.value.isPartial),
        )
        .map((e) => e.value)
        .firstOrNull;
    final actualLoggedText = matchingLog?.completedAt != null
        ? DateFormat('h:mm a').format(matchingLog!.completedAt!)
        : null;
    final statusBadge = slot?.getStatusBadge(_currentDateTime) ?? 'UPCOMING';
    final isActiveNow = slot?.isCurrentlyActive(_currentDateTime) ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActiveNow
              ? const Color(0xFF10B981).withValues(alpha: 0.5)
              : borderColor,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: isActiveNow
                  ? const Color(0xFF10B981).withValues(alpha: 0.15)
                  : primaryColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.access_time_filled_rounded,
              size: 16,
              color: isActiveNow ? const Color(0xFF10B981) : primaryColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 2,
                  children: [
                    Text(
                      '$slotHeading SCHEDULE',
                      style: AppTypography.caption(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: secondaryTextColor,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isActiveNow
                            ? const Color(0xFF10B981).withValues(alpha: 0.15)
                            : primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        statusBadge,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: isActiveNow
                              ? const Color(0xFF10B981)
                              : primaryColor,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  activePlan != null
                      ? 'Prescribed: $targetTime${intakePref != null && intakePref != targetTime ? ' • Your intake: $intakePref' : ''}'
                      : 'Target: $targetTime • Syncs with dietitian',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                if (actualLoggedText != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Logged at: $actualLoggedText',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF047857),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Tap to change time button
          InkWell(
            onTap: () async {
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
                        surface: isDark ? AppColors.surfaceDark : Colors.white,
                        onSurface: textColor,
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null && mounted) {
                await ref
                    .read(patientScheduleProvider.notifier)
                    .updateSlotTime(activeCategory, picked);
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                  Icon(Icons.edit_calendar_rounded,
                      size: 14, color: primaryColor),
                  const SizedBox(width: 4),
                  Text(
                    'Change Time',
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
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // 2. PORTION MEASUREMENT UNITS BANNER (Right Page of Notes)
  // -------------------------------------------------------------
  Widget _buildPortionUnitsBanner({
    required String activeCategory,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required Color primaryColor,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor.withValues(alpha: 0.6)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            Icon(Icons.straighten_rounded, size: 14, color: primaryColor),
            const SizedBox(width: 6),
            Text(
              'MEASURING UNITS:',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: primaryColor,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(width: 10),
            _buildUnitTag(
              label: '1. Tiffin Items:',
              value: 'Small / Medium / Large • Pieces / Grams',
              textColor: textColor,
            ),
            const SizedBox(width: 10),
            _buildUnitTag(
              label: '2. Rice & Dal:',
              value: 'Katori • Cup • Bowl • Small Bowl • Grams',
              textColor: textColor,
            ),
            const SizedBox(width: 10),
            _buildUnitTag(
              label: '3. Chutney:',
              value: 'Grams (50g)',
              textColor: textColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnitTag({
    required String label,
    required String value,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label ',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFF10B981),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // 3. OTT AUTO-SWIPE CAROUSEL (Hotstar / Amazon Prime style)
  // -------------------------------------------------------------
  Widget _buildAutoSwipeCarousel({
    required List<FoodCombinationModel> combinations,
    required String activeCategory,
    required FoodTrackingState trackingState,
    required Map<String, bool> effectiveTrackedMap,
    required Map<String, MealLogModel> dateLogs,
    required bool isViewOnly,
    String? viewOnlyReason,
    required String userId,
    required String planId,
    required int planVersion,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Listener(
      onPointerDown: (_) => _pauseAutoSwipeTemporarily(),
      onPointerUp: (_) => _startAutoSwipe(),
      child: SizedBox(
        height: 640,
        child: Stack(
          alignment: Alignment.center,
          children: [
            PageView.builder(
              controller: _pageController,
              physics: const BouncingScrollPhysics(),
              itemCount: combinations.length,
              onPageChanged: (idx) {
                setState(() {
                  _currentPageIndex = idx;
                });
              },
              itemBuilder: (context, index) {
                final combo = combinations[index];
                final hasCompletedLog = dateLogs.values.any(
                  (l) =>
                      _normalizeToTrackingCategory(l.mealId) == combo.category &&
                      l.completed,
                );
                final selectedId = trackingState.selectedComboIds[activeCategory];
                final isSelectedAndTracked =
                    (selectedId == combo.id &&
                        (effectiveTrackedMap[activeCategory] == true ||
                            hasCompletedLog)) ||
                    (hasCompletedLog && selectedId == null && index == 0);

                return AnimatedBuilder(
                  animation: _pageController,
                  builder: (context, child) {
                    double value = 1.0;
                    if (_pageController.position.haveDimensions) {
                      value = (_pageController.page! - index);
                      value = (1 - (value.abs() * 0.07)).clamp(0.93, 1.0);
                    }
                    return Center(
                      child: Transform.scale(
                        scale: value,
                        child: child,
                      ),
                    );
                  },
                  child: _buildCombinationHeroCard(
                    combo: combo,
                    isTicked: isSelectedAndTracked,
                    trackingState: trackingState,
                    onTick: () => _onMealTickTapped(
                      combo: combo,
                      userId: userId,
                      planId: planId,
                      planVersion: planVersion,
                      isViewOnly: isViewOnly,
                      viewOnlyReason: viewOnlyReason,
                    ),
                    onToggleItem: (itemId) {
                      _pauseAutoSwipeTemporarily();
                      ref
                          .read(foodTrackingCarouselProvider.notifier)
                          .toggleItemChecked(combo.id, itemId);
                    },
                    onSelectAll: () {
                      _pauseAutoSwipeTemporarily();
                      ref
                          .read(foodTrackingCarouselProvider.notifier)
                          .selectAllItems(combo.id);
                    },
                    onDeselectAll: () {
                      _pauseAutoSwipeTemporarily();
                      final customItems =
                          trackingState.customAddedItems[combo.id] ?? [];
                      final allItems = [...combo.itemDetails, ...customItems];
                      ref
                          .read(foodTrackingCarouselProvider.notifier)
                          .deselectAllItems(combo.id, allItems);
                    },
                    onAddItem: () => _showAddItemSheet(
                      combo: combo,
                      primaryColor: primaryColor,
                      surfaceColor: surfaceColor,
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                      borderColor: borderColor,
                    ),
                    primaryColor: primaryColor,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
                    isDark: isDark,
                  ),
                );
              },
            ),

            // Left Chevron (vertically centered on enlarged food poster)
            Positioned(
              left: 8,
              top: 120,
              child: _buildNavChevron(
                icon: Icons.chevron_left_rounded,
                onTap: () {
                  _pauseAutoSwipeTemporarily();
                  if (_currentPageIndex > 0) {
                    _pageController.previousPage(
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                    );
                  } else {
                    _pageController.animateToPage(
                      combinations.length - 1,
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                    );
                  }
                },
              ),
            ),

            // Right Chevron (vertically centered on enlarged food poster)
            Positioned(
              right: 8,
              top: 120,
              child: _buildNavChevron(
                icon: Icons.chevron_right_rounded,
                onTap: () {
                  _pauseAutoSwipeTemporarily();
                  if (_currentPageIndex < combinations.length - 1) {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                    );
                  } else {
                    _pageController.animateToPage(
                      0,
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavChevron({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.65),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
              width: 1.2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: Icon(icon, color: Colors.white, size: 26),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // COMBINATION HERO CARD WITH ITEM CHECKLISTS & (ADD) BUTTON
  // -------------------------------------------------------------
  Widget _buildCombinationHeroCard({
    required FoodCombinationModel combo,
    required bool isTicked,
    required FoodTrackingState trackingState,
    required VoidCallback onTick,
    required ValueChanged<String> onToggleItem,
    required VoidCallback onAddItem,
    required VoidCallback onSelectAll,
    required VoidCallback onDeselectAll,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    // Combine preset items with any user-added items
    final customItems = trackingState.customAddedItems[combo.id] ?? [];
    final allItems = [...combo.itemDetails, ...customItems];
    final unselectedIds = trackingState.unselectedItemIds[combo.id] ?? {};
    final nutrients = combo.calculateNutrients(
      unselectedItemIds: unselectedIds,
      customItems: customItems,
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isTicked
              ? const Color(0xFF10B981)
              : borderColor.withValues(alpha: 0.8),
          width: isTicked ? 2.5 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isTicked
                ? const Color(0xFF10B981).withValues(alpha: 0.25)
                : Colors.black.withValues(alpha: isDark ? 0.4 : 0.08),
            blurRadius: isTicked ? 20 : 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // TOP SECTION: Food Poster with Gradient Scrim (Enlarged)
            SizedBox(
              height: 275,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    combo.imageAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: isDark ? Colors.grey[850] : Colors.grey[300],
                      child: Icon(
                        Icons.restaurant_rounded,
                        size: 70,
                        color: primaryColor,
                      ),
                    ),
                  ),

                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.5),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.88),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),

                  // Pill: Combo Number
                  Positioned(
                    top: 14,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 13,
                            color: Colors.amber[400],
                          ),
                          const SizedBox(width: 5),
                          Text(
                            combo.id.startsWith('assigned_')
                                ? 'PRESCRIBED PLAN'
                                : 'COMBO ${combo.comboNumber}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Top Right: Tracked Badge
                  if (isTicked)
                    Positioned(
                      top: 14,
                      right: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x6610B981),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_rounded,
                                size: 14, color: Colors.white),
                            SizedBox(width: 4),
                            Text(
                              'LOGGED',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Title on banner
                  Positioned(
                    bottom: 12,
                    left: 16,
                    right: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          combo.title,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: Colors.black87,
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              )
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          combo.portion,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.92),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // MIDDLE SECTION: Itemized Checklists in Square Boxes & Macros
            Expanded(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Header for Items with (Select All/Deselect All) and (+ Add) button
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Items in Combo',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${nutrients.selectedCount}/${nutrients.totalCount}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Select All / Deselect All Toggle Button
                        InkWell(
                          onTap: nutrients.isAllSelected
                              ? onDeselectAll
                              : onSelectAll,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: nutrients.isAllSelected
                                  ? Colors.grey.withValues(alpha: 0.12)
                                  : primaryColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: nutrients.isAllSelected
                                    ? borderColor.withValues(alpha: 0.6)
                                    : primaryColor.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              nutrients.isAllSelected
                                  ? 'Deselect All'
                                  : 'Select All',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: nutrients.isAllSelected
                                    ? secondaryTextColor
                                    : primaryColor,
                              ),
                            ),
                          ),
                        ),
                        // "(Add)" Button
                        InkWell(
                          onTap: onAddItem,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: primaryColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: primaryColor.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_rounded,
                                    size: 13, color: primaryColor),
                                const SizedBox(width: 3),
                                Text(
                                  'Add Item',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    // SQUARE BOXES SECTION (No empty spaces)
                    _buildSquareItemsSection(
                      allItems: allItems,
                      combo: combo,
                      trackingState: trackingState,
                      onToggleItem: onToggleItem,
                      primaryColor: primaryColor,
                      surfaceColor: surfaceColor,
                      borderColor: borderColor,
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                      isDark: isDark,
                    ),

                    // LIVE DYNAMIC MACRO SUMMARY BAR
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: nutrients.isNoneSelected
                            ? Colors.red.withValues(alpha: 0.08)
                            : (nutrients.isAllSelected
                                ? const Color(0xFF10B981).withValues(alpha: 0.10)
                                : primaryColor.withValues(alpha: 0.10)),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: nutrients.isNoneSelected
                              ? Colors.red.withValues(alpha: 0.25)
                              : (nutrients.isAllSelected
                                  ? const Color(0xFF10B981).withValues(alpha: 0.35)
                                  : primaryColor.withValues(alpha: 0.3)),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            nutrients.isNoneSelected
                                ? Icons.warning_amber_rounded
                                : (nutrients.isAllSelected
                                    ? Icons.task_alt_rounded
                                    : Icons.tune_rounded),
                            size: 15,
                            color: nutrients.isNoneSelected
                                ? Colors.red[400]
                                : (nutrients.isAllSelected
                                    ? const Color(0xFF10B981)
                                    : primaryColor),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              nutrients.isNoneSelected
                                  ? 'All items skipped (0 kcal)'
                                  : (nutrients.isAllSelected
                                      ? 'All ${nutrients.totalCount} items selected'
                                      : '${nutrients.selectedCount} of ${nutrients.totalCount} items selected'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: nutrients.isNoneSelected
                                    ? Colors.red[400]
                                    : textColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.local_fire_department_rounded,
                                  size: 13, color: Colors.amber[700]),
                              const SizedBox(width: 2),
                              Text(
                                '${nutrients.totalCalories} kcal',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(Icons.fitness_center_rounded,
                                  size: 12, color: primaryColor),
                              const SizedBox(width: 2),
                              Text(
                                '${nutrients.totalProtein.toStringAsFixed(1)}g',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: primaryColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // -------------------------------------------------------------
                    // THE DYNAMIC TICK BUTTON
                    // -------------------------------------------------------------
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onTick,
                        borderRadius: BorderRadius.circular(16),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: isTicked
                                ? const Color(0xFF10B981)
                                : (isDark
                                    ? primaryColor.withValues(alpha: 0.18)
                                    : AppColors.peachSurface),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isTicked
                                  ? const Color(0xFF10B981)
                                  : primaryColor,
                              width: 2.0,
                            ),
                            boxShadow: isTicked
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF10B981)
                                          .withValues(alpha: 0.4),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    )
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isTicked
                                    ? Icons.check_circle_rounded
                                    : Icons.check_box_outline_blank_rounded,
                                size: 20,
                                color: isTicked ? Colors.white : primaryColor,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _getMealCompletionButtonLabel(
                                    category: combo.category,
                                    isTicked: isTicked,
                                    nutrients: nutrients,
                                  ),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: isTicked ? Colors.white : primaryColor,
                                    letterSpacing: 0.3,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // SQUARE ITEMS SECTION (Fills width in balanced square card boxes)
  // -------------------------------------------------------------
  Widget _buildSquareItemsSection({
    required List<ComboFoodItem> allItems,
    required FoodCombinationModel combo,
    required FoodTrackingState trackingState,
    required ValueChanged<String> onToggleItem,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 550;

        // If 3 items or wide display: render side-by-side square card boxes
        if (allItems.length <= 3 || isWide) {
          return SizedBox(
            height: 96,
            child: Row(
              children: allItems.map((item) {
                final isChecked =
                    trackingState.isItemChecked(combo.id, item.id);
                final anyExplicitCal =
                    combo.itemDetails.any((i) => i.calories > 0);
                final itemKcal = (item.calories > 0 || anyExplicitCal)
                    ? item.calories
                    : (combo.itemDetails.isNotEmpty
                        ? (combo.calories / combo.itemDetails.length).round()
                        : 0);

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: _buildSquareItemBox(
                      item: item,
                      isItemChecked: isChecked,
                      itemKcal: itemKcal,
                      onTap: () => onToggleItem(item.id),
                      primaryColor: primaryColor,
                      surfaceColor: surfaceColor,
                      borderColor: borderColor,
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                      isDark: isDark,
                    ),
                  ),
                );
              }).toList(),
            ),
          );
        } else {
          // If 4+ items on narrow screen: render 2-column square grid with dynamic row height
          final rowCount = ((allItems.length + 1) / 2).floor();
          final gridHeight = (rowCount * 48.0) + (rowCount > 1 ? (rowCount - 1) * 6.0 : 0.0);
          return SizedBox(
            height: gridHeight,
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: allItems.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisExtent: 48,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
              ),
              itemBuilder: (context, i) {
                final item = allItems[i];
                final isChecked =
                    trackingState.isItemChecked(combo.id, item.id);
                final anyExplicitCal =
                    combo.itemDetails.any((i) => i.calories > 0);
                final itemKcal = (item.calories > 0 || anyExplicitCal)
                    ? item.calories
                    : (combo.itemDetails.isNotEmpty
                        ? (combo.calories / combo.itemDetails.length).round()
                        : 0);

                return _buildCompactSquareItemBox(
                  item: item,
                  isItemChecked: isChecked,
                  itemKcal: itemKcal,
                  onTap: () => onToggleItem(item.id),
                  primaryColor: primaryColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                  isDark: isDark,
                );
              },
            ),
          );
        }
      },
    );
  }

  // Individual Square Item Card Box
  Widget _buildSquareItemBox({
    required ComboFoodItem item,
    required bool isItemChecked,
    required int itemKcal,
    required VoidCallback onTap,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            color: isItemChecked
                ? (isDark
                    ? AppColors.selectedSurfaceDark
                    : AppColors.peachSurface.withValues(alpha: 0.65))
                : (isDark
                    ? Colors.grey[900]!.withValues(alpha: 0.5)
                    : Colors.grey.withValues(alpha: 0.06)),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isItemChecked
                  ? (isDark
                      ? primaryColor.withValues(alpha: 0.7)
                      : primaryColor.withValues(alpha: 0.5))
                  : borderColor.withValues(alpha: 0.6),
              width: isItemChecked ? 1.8 : 1.0,
            ),
            boxShadow: isItemChecked
                ? [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top Row: Checkbox on left, Recipe icon in middle, Calorie pill on right
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(
                    isItemChecked
                        ? Icons.check_box_rounded
                        : Icons.check_box_outline_blank_rounded,
                    size: 18,
                    color: isItemChecked
                        ? const Color(0xFF10B981)
                        : Colors.grey[500],
                  ),
                  InkWell(
                    onTap: () {
                      final customRecipes =
                          ref.read(cloudCustomRecipesProvider).value ??
                              const <ClinicalRecipeModel>[];
                      final q = item.name.trim().toLowerCase();
                      final results = customRecipes
                          .where(
                            (r) =>
                                r.name.toLowerCase().contains(q) ||
                                q.contains(r.name.toLowerCase()),
                          )
                          .toList();
                      if (results.isNotEmpty) {
                        ClinicalRecipeDetailsSheet.show(
                          context,
                          recipe: results.first,
                        );
                      } else {
                        ClinicalRecipeSearchSheet.show(
                          context,
                          onRecipeSelected: (r) {
                            ClinicalRecipeDetailsSheet.show(context, recipe: r);
                          },
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        Icons.menu_book_rounded,
                        size: 13,
                        color: secondaryTextColor.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: isItemChecked
                            ? primaryColor.withValues(alpha: 0.14)
                            : Colors.grey.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$itemKcal kcal',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color:
                              isItemChecked ? primaryColor : secondaryTextColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // Center: Food item image + title
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    FoodImageAvatar(
                      imageUrl: FoodImageCatalog.resolve(
                        foodId: item.foodId ?? item.id,
                        explicitImageUrl: item.imageUrl,
                        foodName: item.name,
                      ),
                      foodName: item.name,
                      size: 28,
                      borderRadius: 7,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.name,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight:
                              isItemChecked ? FontWeight.bold : FontWeight.w500,
                          color: isItemChecked ? textColor : secondaryTextColor,
                          decoration: isItemChecked
                              ? null
                              : TextDecoration.lineThrough,
                          height: 1.15,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              // Bottom Row: Portion + Food Type
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      item.displayText.contains('(')
                          ? item.displayText
                              .substring(item.displayText.indexOf('('))
                          : '${item.quantity} ${item.unit}',
                      style: TextStyle(
                        fontSize: 9.5,
                        color: isItemChecked
                            ? secondaryTextColor
                            : Colors.grey[500],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      item.foodType.toUpperCase(),
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        color: primaryColor,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Compact Square Item Box (for 4+ items)
  Widget _buildCompactSquareItemBox({
    required ComboFoodItem item,
    required bool isItemChecked,
    required int itemKcal,
    required VoidCallback onTap,
    required Color primaryColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: isItemChecked
                ? (isDark
                    ? AppColors.selectedSurfaceDark
                    : AppColors.peachSurface.withValues(alpha: 0.6))
                : Colors.grey.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isItemChecked
                  ? primaryColor.withValues(alpha: 0.5)
                  : borderColor.withValues(alpha: 0.5),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isItemChecked
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                size: 16,
                color: isItemChecked ? const Color(0xFF10B981) : Colors.grey,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.name,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight:
                            isItemChecked ? FontWeight.bold : FontWeight.w500,
                        color: isItemChecked ? textColor : secondaryTextColor,
                        decoration:
                            isItemChecked ? null : TextDecoration.lineThrough,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '$itemKcal kcal • ${item.quantity} ${item.unit}',
                      style: TextStyle(
                        fontSize: 8.5,
                        color: secondaryTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // 4. CAROUSEL PAGE INDICATORS
  // -------------------------------------------------------------
  Widget _buildCarouselPageIndicators({
    required int totalCombos,
    required int currentIndex,
    required Color primaryColor,
    required Color secondaryTextColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalCombos, (index) {
        final isActive = index == currentIndex;
        return GestureDetector(
          onTap: () {
            _pauseAutoSwipeTemporarily();
            _pageController.animateToPage(
              index,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOutCubic,
            );
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            height: 8,
            width: isActive ? 26 : 8,
            decoration: BoxDecoration(
              color: isActive
                  ? primaryColor
                  : secondaryTextColor.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
      }),
    );
  }

  // -------------------------------------------------------------
  // 5. QUICK ALL COMBINATIONS LIST
  // -------------------------------------------------------------
  Widget _buildQuickAllCombinationsList({
    required List<FoodCombinationModel> combinations,
    required String activeCategory,
    required FoodTrackingState trackingState,
    required Map<String, bool> effectiveTrackedMap,
    required bool isViewOnly,
    String? viewOnlyReason,
    required String userId,
    required String planId,
    required int planVersion,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'All Combinations in this Slot',
                  style: AppTypography.serifHeading(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Tap arrow to customize items',
                  textAlign: TextAlign.right,
                  style: AppTypography.caption(
                    fontSize: 12,
                    color: secondaryTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: combinations.length,
            separatorBuilder: (_, index) => const SizedBox(height: 10),
            itemBuilder: (context, idx) {
              final combo = combinations[idx];
              final isTicked =
                  (trackingState.selectedComboIds[activeCategory] ==
                          combo.id) &&
                  (effectiveTrackedMap[activeCategory] == true);

              final isExpanded = _expandedComboIds.contains(combo.id);

              final customItems =
                  trackingState.customAddedItems[combo.id] ?? [];
              final allItems = [...combo.itemDetails, ...customItems];
              final unselectedIds =
                  trackingState.unselectedItemIds[combo.id] ?? {};
              final nutrients = combo.calculateNutrients(
                unselectedItemIds: unselectedIds,
                customItems: customItems,
              );

              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isTicked
                        ? const Color(0xFF10B981)
                        : (isExpanded
                            ? primaryColor.withValues(alpha: 0.5)
                            : borderColor.withValues(alpha: 0.6)),
                    width: isTicked ? 2.0 : 1.0,
                  ),
                  boxShadow: isExpanded
                      ? [
                          BoxShadow(
                            color: primaryColor.withValues(alpha: 0.08),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ]
                      : null,
                ),
                child: Column(
                  children: [
                    // TOP ROW (Card Header)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              _pauseAutoSwipeTemporarily();
                              _pageController.animateToPage(
                                idx,
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeInOutCubic,
                              );
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SizedBox(
                                width: 60,
                                height: 60,
                                child: Image.asset(
                                  combo.imageAsset,
                                  fit: BoxFit.cover,
                                  errorBuilder:
                                      (context, error, stackTrace) =>
                                          Container(
                                    color: Colors.grey[300],
                                    child: Icon(Icons.restaurant,
                                        color: primaryColor, size: 24),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _toggleComboExpanded(combo.id),
                              behavior: HitTestBehavior.opaque,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: primaryColor
                                              .withValues(alpha: 0.15),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          'COMBO ${combo.comboNumber}',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            color: primaryColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          combo.title,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: textColor,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    combo.portion,
                                    style: AppTypography.caption(
                                      fontSize: 12,
                                      color: secondaryTextColor,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Text(
                                        '${nutrients.totalCalories} kcal • ${nutrients.totalProtein.toStringAsFixed(1)}g Pro',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: primaryColor,
                                        ),
                                      ),
                                      if (nutrients.selectedCount <
                                          nutrients.totalCount) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: Colors.amber
                                                .withValues(alpha: 0.2),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            '${nutrients.selectedCount}/${nutrients.totalCount} items',
                                            style: const TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.amber,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          // Expand / Collapse Chevron Button
                          IconButton(
                            icon: Icon(
                              isExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: secondaryTextColor,
                              size: 24,
                            ),
                            tooltip: isExpanded
                                ? 'Collapse items'
                                : 'Customize items',
                            onPressed: () => _toggleComboExpanded(combo.id),
                          ),
                          const SizedBox(width: 2),
                          // Tick / Untick Button
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(24),
                              onTap: () => _onMealTickTapped(
                                combo: combo,
                                userId: userId,
                                planId: planId,
                                planVersion: planVersion,
                                isViewOnly: isViewOnly,
                                viewOnlyReason: viewOnlyReason,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isTicked
                                      ? const Color(0xFF10B981)
                                      : (isDark
                                          ? AppColors.selectedSurfaceDark
                                          : AppColors.peachSurface),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isTicked
                                        ? const Color(0xFF10B981)
                                        : borderColor,
                                    width: 1.5,
                                  ),
                                ),
                                child: Icon(
                                  isTicked
                                      ? Icons.check_rounded
                                      : Icons.check_box_outline_blank_rounded,
                                  size: 20,
                                  color: isTicked ? Colors.white : primaryColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // EXPANDABLE ACCORDION DRAWER FOR ITEM TICKING
                    if (isExpanded) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Divider(
                          color: borderColor.withValues(alpha: 0.5),
                          height: 1,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Tick what you ate in this combo:',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                ),
                                InkWell(
                                  onTap: () {
                                    if (nutrients.isAllSelected) {
                                      ref
                                          .read(foodTrackingCarouselProvider
                                              .notifier)
                                          .deselectAllItems(combo.id, allItems);
                                    } else {
                                      ref
                                          .read(foodTrackingCarouselProvider
                                              .notifier)
                                          .selectAllItems(combo.id);
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(6),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    child: Text(
                                      nutrients.isAllSelected
                                          ? 'Deselect All'
                                          : 'Select All',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: allItems.map((item) {
                                final isItemChecked = trackingState
                                    .isItemChecked(combo.id, item.id);
                                final anyExplicitCal = combo.itemDetails
                                    .any((i) => i.calories > 0);
                                final itemKcal =
                                    (item.calories > 0 || anyExplicitCal)
                                    ? item.calories
                                    : (combo.itemDetails.isNotEmpty
                                          ? (combo.calories /
                                                combo.itemDetails.length)
                                              .round()
                                          : 0);

                                return InkWell(
                                  onTap: () {
                                    ref
                                        .read(foodTrackingCarouselProvider
                                            .notifier)
                                        .toggleItemChecked(combo.id, item.id);
                                  },
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: isItemChecked
                                          ? primaryColor
                                              .withValues(alpha: 0.12)
                                          : Colors.grey
                                              .withValues(alpha: 0.08),
                                      borderRadius:
                                          BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isItemChecked
                                            ? primaryColor
                                                .withValues(alpha: 0.4)
                                            : borderColor
                                                .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isItemChecked
                                              ? Icons.check_box_rounded
                                              : Icons
                                                  .check_box_outline_blank_rounded,
                                          size: 16,
                                          color: isItemChecked
                                              ? const Color(0xFF10B981)
                                              : Colors.grey,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          item.name,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: isItemChecked
                                                ? FontWeight.w600
                                                : FontWeight.normal,
                                            color: isItemChecked
                                                ? textColor
                                                : secondaryTextColor,
                                            decoration: isItemChecked
                                                ? null
                                                : TextDecoration.lineThrough,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '$itemKcal kcal',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: isItemChecked
                                                ? primaryColor
                                                : secondaryTextColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 8),
                            // Quick Log Bar
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      '${nutrients.selectedCount} of ${nutrients.totalCount} items chosen',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: textColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      '${nutrients.totalCalories} kcal • ${nutrients.totalProtein.toStringAsFixed(1)}g Protein',
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // "(ADD)" EXTRA ITEM BOTTOM SHEET
  // -------------------------------------------------------------
  void _showAddItemSheet({
    required FoodCombinationModel combo,
    required Color primaryColor,
    required Color surfaceColor,
    required Color textColor,
    required Color secondaryTextColor,
    required Color borderColor,
  }) {
    AddComboItemModal.show(context, combo: combo);
  }

  // -------------------------------------------------------------
  // MEAL COMPLETION LABEL & CONFIRMATION
  // -------------------------------------------------------------
  String _getMealCompletionButtonLabel({
    required String category,
    required bool isTicked,
    required ComboNutrientTotal nutrients,
  }) {
    final cat = category.toLowerCase().replaceAll('_', ' ').trim();
    String meal;
    switch (cat) {
      case 'breakfast':
        meal = 'Breakfast';
        break;
      case 'lunch':
        meal = 'Lunch';
        break;
      case 'dinner':
        meal = 'Dinner';
        break;
      case 'pre workout':
      case 'pre_workout':
        meal = 'Pre-Workout';
        break;
      case 'bed time':
      case 'bedtime':
      case 'bed_time':
        meal = 'Bedtime Meal';
        break;
      case 'others':
        meal = 'Custom Meal';
        break;
      default:
        meal = 'Meal';
    }

    if (isTicked) {
      return '✓ I have had my $meal (${nutrients.totalCalories} kcal)';
    }

    if (nutrients.isNoneSelected) {
      return 'Skipped $meal (0 kcal)';
    }

    return 'I have had my $meal (${nutrients.totalCalories} kcal)';
  }

  void _onMealTickTapped({
    required FoodCombinationModel combo,
    required String userId,
    required String planId,
    required int planVersion,
    bool isViewOnly = false,
    String? viewOnlyReason,
  }) {
    _pauseAutoSwipeTemporarily();
    HapticFeedback.lightImpact();

    MealConfirmationModal.show(
      context,
      combo: combo,
      category: combo.category,
      isViewOnly: isViewOnly,
      viewOnlyReason: viewOnlyReason,
      onSubmitActivity: ({
        required String status,
        String? actualQuantity,
        String? skipReason,
        String? patientNote,
      }) =>
          _toggleTick(
        combo: combo,
        userId: userId,
        planId: planId,
        planVersion: planVersion,
        status: status,
        actualQuantity: actualQuantity,
        skipReason: skipReason,
        patientNote: patientNote,
      ),
    );
  }

  // -------------------------------------------------------------
  // TICK TOGGLE ACTION HANDLER
  // -------------------------------------------------------------
  Future<void> _toggleTick({
    required FoodCombinationModel combo,
    required String userId,
    required String planId,
    required int planVersion,
    String status = 'completed',
    String? actualQuantity,
    String? skipReason,
    String? patientNote,
  }) async {
    HapticFeedback.mediumImpact();
    final selectedLogDate = ref.read(selectedTrackingDateProvider);
    final dateCheck = MealTrackingDatePolicy.validate(selectedLogDate);
    if (!dateCheck.canLog) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            dateCheck.reasonMessage ?? 'Meal logging is disabled for this date.',
          ),
          backgroundColor: const Color(0xFFD97706),
        ),
      );
      return;
    }
    final targetDateStr = dateCheck.targetDateStr;
    final activePlan = ref
        .read(
          userActivePlanProvider(
            ActivePlanParams(userId: userId, localDate: targetDateStr),
          ),
        )
        .value;

    final bool isNowTracked;
    try {
      isNowTracked = await ref
          .read(foodTrackingCarouselProvider.notifier)
          .tickCombination(
            combination: combo,
            userId: userId,
            planId: planId,
            planVersion: planVersion,
            totalAssignedMeals: activePlan?.meals.length,
            status: status,
            actualQuantity: actualQuantity,
            skipReason: skipReason,
            patientNote: patientNote,
            localDate: targetDateStr,
          );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFDC2626),
          content: Text('Could not save meal update: $e'),
        ),
      );
      return;
    }

    if (!mounted) return;

    final catLabel = combo.category.toUpperCase().replaceAll('_', ' ');
    final statusMsg = status == 'skipped'
        ? '$catLabel marked SKIPPED for $targetDateStr.'
        : status == 'partial'
            ? '$catLabel marked PARTIAL for $targetDateStr.'
            : (isNowTracked
                ? 'Tracked! ${combo.title} completed for $catLabel ($targetDateStr).'
                : '$catLabel untracked.');

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: status == 'skipped'
            ? const Color(0xFFDC2626)
            : status == 'partial'
                ? const Color(0xFFD97706)
                : (isNowTracked ? const Color(0xFF10B981) : Colors.grey[800]),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          children: [
            Icon(
              status == 'skipped'
                  ? Icons.cancel_outlined
                  : status == 'partial'
                      ? Icons.timelapse_rounded
                      : (isNowTracked
                          ? Icons.check_circle_rounded
                          : Icons.remove_circle_outline_rounded),
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                statusMsg,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
