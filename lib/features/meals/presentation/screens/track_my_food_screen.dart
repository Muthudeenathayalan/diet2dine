import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nourish/core/theme/app_colors.dart';
import 'package:nourish/core/theme/app_typography.dart';
import 'package:nourish/features/auth/controllers/auth_controller.dart';
import 'package:nourish/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:nourish/features/diet_plans/controllers/patient_schedule_controller.dart';
import 'package:nourish/features/meals/controllers/food_tracking_carousel_controller.dart';
import 'package:nourish/features/meals/models/food_combination_model.dart';
import 'package:nourish/features/meals/repositories/food_combinations_data.dart';
import 'package:nourish/features/diet_plans/data/clinical_recipes_data.dart';
import 'package:nourish/features/diet_plans/presentation/widgets/clinical_recipe_details_sheet.dart';
import 'package:nourish/features/diet_plans/presentation/widgets/clinical_recipe_search_sheet.dart';
import 'package:nourish/features/meals/presentation/widgets/add_combo_item_modal.dart';
import 'package:nourish/features/meals/presentation/widgets/meal_confirmation_modal.dart';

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

  @override
  void initState() {
    super.initState();
    _currentDateTime = DateTime.now();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialCategory != null) {
        ref
            .read(foodTrackingCarouselProvider.notifier)
            .setActiveCategory(widget.initialCategory!);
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
    final hour = _currentDateTime.hour;
    String category = 'breakfast';
    if (hour < 11) {
      category = 'breakfast';
    } else if (hour < 16) {
      category = 'lunch';
    } else if (hour < 18) {
      category = 'pre_workout';
    } else if (hour < 21) {
      category = 'dinner';
    } else {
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
        final currentActiveCategory =
            ref.read(foodTrackingCarouselProvider).activeCategory;
        final combos =
            FoodCombinationsData.getByCategory(currentActiveCategory);
        if (combos.isEmpty) return;

        final nextPage = (_currentPageIndex + 1) % combos.length;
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

    final todayStr = DateFormat('yyyy-MM-dd').format(_currentDateTime);
    final userUid = user?.uid ?? 'demo_user';
    final planParams = ActivePlanParams(userId: userUid, localDate: todayStr);
    final activePlanAsync = ref.watch(userActivePlanProvider(planParams));
    final plan = activePlanAsync.value;

    final trackingState = ref.watch(foodTrackingCarouselProvider);
    final patientSchedule = ref.watch(patientScheduleProvider);
    final activeCategory = trackingState.activeCategory;
    final combinations = FoodCombinationsData.getByCategory(activeCategory);

    final trackedCount =
        trackingState.trackedCategories.values.where((v) => v).length;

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
                      const SizedBox(width: 6),
                      // 46 Clinical Recipes Button
                      InkWell(
                        onTap: () {
                          ClinicalRecipeSearchSheet.show(
                            context,
                            initialMealSlot: activeCategory,
                            onRecipeSelected: (recipe) {
                              ClinicalRecipeDetailsSheet.show(
                                context,
                                recipe: recipe,
                              );
                            },
                          );
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: primaryColor.withValues(alpha: 0.35),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.menu_book_rounded,
                                  size: 14, color: primaryColor),
                              const SizedBox(width: 4),
                              Text(
                                '46 Recipes',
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

              // 1. MEAL CATEGORY SELECTOR TABS (From Handwritten Notes: Breakfast, Lunch, Dinner, Pre-work, Bedtime, Others)
              _buildCategoryTabs(
                activeCategory: activeCategory,
                trackedMap: trackingState.trackedCategories,
                patientSchedule: patientSchedule,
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
              ],
            ],
          ),
        ),
      ),
    ),
  ),
);
  }

  // -------------------------------------------------------------
  // 1. MEAL CATEGORY SELECTOR TABS
  // -------------------------------------------------------------
  Widget _buildCategoryTabs({
    required String activeCategory,
    required Map<String, bool> trackedMap,
    required PatientScheduleState patientSchedule,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required bool isDark,
  }) {
    // Categories strictly reflecting the handwritten notes:
    // Breakfast -> Lunch -> Dinner -> Pre-work -> Bedtime -> Others
    final categories = [
      {'id': 'breakfast', 'label': 'Breakfast', 'icon': Icons.wb_sunny_rounded},
      {'id': 'lunch', 'label': 'Lunch', 'icon': Icons.lunch_dining_rounded},
      {'id': 'dinner', 'label': 'Dinner', 'icon': Icons.nights_stay_rounded},
      {
        'id': 'pre_workout',
        'label': 'Pre-Workout',
        'icon': Icons.fitness_center_rounded
      },
      {'id': 'bed_time', 'label': 'Bedtime', 'icon': Icons.bedtime_rounded},
      {'id': 'others', 'label': 'Others', 'icon': Icons.local_cafe_rounded},
    ];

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
          final isSelected = activeCategory == catId;
          final isTracked = trackedMap[catId] == true;
          final slot = patientSchedule.getSlot(catId);
          final slotTime = slot?.targetTime;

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
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    final slot = scheduleState.getSlot(activeCategory);
    final targetTime = slot?.targetTime ?? 'Scheduled';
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
                      '${slot?.label ?? activeCategory.toUpperCase()} SCHEDULE',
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
                  'Target: $targetTime • Syncs with dietitian',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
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
              if (picked != null) {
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
        height: 580,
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
                final isSelectedAndTracked =
                    (trackingState.selectedComboIds[activeCategory] ==
                            combo.id) &&
                    (trackingState.trackedCategories[activeCategory] == true);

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
                      child: Icon(Icons.restaurant_rounded,
                          size: 70, color: primaryColor),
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
                            'COMBO ${combo.comboNumber}',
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
                final itemKcal = item.calories > 0
                    ? item.calories
                    : (combo.calories / allItems.length).round();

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
                final itemKcal = item.calories > 0
                    ? item.calories
                    : (combo.calories / allItems.length).round();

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
                    size: 19,
                    color: isItemChecked
                        ? const Color(0xFF10B981)
                        : Colors.grey[500],
                  ),
                  InkWell(
                    onTap: () {
                      final results = ClinicalRecipesData.search(item.name);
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
                  Container(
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
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                        color:
                            isItemChecked ? primaryColor : secondaryTextColor,
                      ),
                    ),
                  ),
                ],
              ),
              // Center: Food item title
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  item.name,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight:
                        isItemChecked ? FontWeight.bold : FontWeight.w500,
                    color: isItemChecked ? textColor : secondaryTextColor,
                    decoration:
                        isItemChecked ? null : TextDecoration.lineThrough,
                    height: 1.15,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
              Text(
                'All Combinations in this Slot',
                style: AppTypography.serifHeading(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              Text(
                'Tap arrow to customize items',
                style: AppTypography.caption(
                  fontSize: 12,
                  color: secondaryTextColor,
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
                  (trackingState.trackedCategories[activeCategory] == true);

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
                                final itemKcal = item.calories > 0
                                    ? item.calories
                                    : (combo.calories / allItems.length)
                                        .round();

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
                                  Text(
                                    '${nutrients.selectedCount} of ${nutrients.totalCount} items chosen',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                  Text(
                                    '${nutrients.totalCalories} kcal • ${nutrients.totalProtein.toStringAsFixed(1)}g Protein',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: primaryColor,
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
  }) {
    _pauseAutoSwipeTemporarily();
    HapticFeedback.lightImpact();

    MealConfirmationModal.show(
      context,
      combo: combo,
      category: combo.category,
      onConfirm: () => _toggleTick(
        combo: combo,
        userId: userId,
        planId: planId,
        planVersion: planVersion,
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
  }) async {
    HapticFeedback.mediumImpact();

    final isNowTracked = await ref
        .read(foodTrackingCarouselProvider.notifier)
        .tickCombination(
          combination: combo,
          userId: userId,
          planId: planId,
          planVersion: planVersion,
        );

    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isNowTracked ? const Color(0xFF10B981) : Colors.grey[800],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          children: [
            Icon(
              isNowTracked
                  ? Icons.check_circle_rounded
                  : Icons.remove_circle_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isNowTracked
                    ? 'Tracked! ${combo.title} recorded for ${combo.category.toUpperCase().replaceAll('_', ' ')}.'
                    : '${combo.category.toUpperCase().replaceAll('_', ' ')} untracked.',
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
