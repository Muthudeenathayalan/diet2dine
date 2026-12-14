import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/celebration_panel.dart';
import 'package:diet2dine/core/widgets/dietitian_care_card.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';
import 'package:diet2dine/features/help_requests/presentation/screens/user_get_help_screen.dart';
import 'package:diet2dine/features/meals/controllers/meal_controller.dart';
import 'package:diet2dine/features/meals/models/meal_log_model.dart';
import 'package:diet2dine/features/meals/presentation/screens/meal_details_screen.dart';
import 'package:diet2dine/features/meals/presentation/screens/track_my_food_screen.dart';

/// Kitchen Stories Journey
/// Inspired by the 5th journey design:
/// "Food photos brought into motion. Your kitchen, with care. Your assigned plates, brought a little closer."
class KitchenStoriesScreen extends ConsumerStatefulWidget {
  const KitchenStoriesScreen({super.key});

  @override
  ConsumerState<KitchenStoriesScreen> createState() =>
      _KitchenStoriesScreenState();
}

class _KitchenStoriesScreenState extends ConsumerState<KitchenStoriesScreen> {
  late DateTime _currentDateTime;
  String _selectedSlotId = 'lunch';
  bool _isMovingPlateActive = false;
  CelebrationMilestone? _activeMilestone;
  bool _isActionInProgress = false;

  @override
  void initState() {
    super.initState();
    _currentDateTime = DateTime.now();
    _initSlotByTime();
  }

  void _initSlotByTime() {
    final hour = _currentDateTime.hour;
    if (hour < 11) {
      _selectedSlotId = 'breakfast';
    } else if (hour < 16) {
      _selectedSlotId = 'lunch';
    } else if (hour < 19) {
      _selectedSlotId = 'snack';
    } else {
      _selectedSlotId = 'dinner';
    }
  }

  String _getMealAssetImage(String slotId, String? currentImageUrl) {
    if (currentImageUrl != null && currentImageUrl.startsWith('assets/')) {
      return currentImageUrl;
    }
    final lower = slotId.toLowerCase();
    if (lower.contains('breakfast') || lower.contains('idli')) {
      return 'assets/images/idli.jpg';
    }
    if (lower.contains('lunch') || lower.contains('rice') || lower.contains('dal')) {
      return 'assets/images/rice_dal.jpg';
    }
    if (lower.contains('dinner') || lower.contains('thepla') || lower.contains('chapati')) {
      return 'assets/images/chapati.jpg';
    }
    return 'assets/images/rice_dal.jpg';
  }

  Future<void> _toggleMealCompletion({
    required String userId,
    required String planId,
    required int planVersion,
    required MealModel meal,
    required String localDateStr,
    required bool currentCompleted,
  }) async {
    if (_isActionInProgress) return;

    setState(() => _isActionInProgress = true);

    try {
      final newCompleted = !currentCompleted;
      final mealController = ref.read(mealControllerProvider.notifier);

      final result = await mealController.toggleMeal(
        userId: userId,
        planId: planId,
        planVersion: planVersion,
        mealId: meal.mealId,
        mealName: meal.name,
        localDate: localDateStr,
        completed: newCompleted,
        totalAssignedMeals: 3,
      );

      if (mounted) {
        if (result != null && result.completed) {
          CelebrationMilestone milestone;
          if (result.todayCompletedCount == 1) {
            milestone = CelebrationMilestone.firstMeal;
          } else if (result.todayCompletedCount >= result.totalAssignedMeals) {
            milestone = CelebrationMilestone.allMeals;
          } else {
            milestone = CelebrationMilestone.secondMeal;
          }
          setState(() {
            _activeMilestone = milestone;
          });
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isActionInProgress = false);
      }
    }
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

  void _openGetHelp({String? mealName}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.88,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: UserGetHelpScreen(initialMealName: mealName),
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

    final todayStr = DateFormat('yyyy-MM-dd').format(_currentDateTime);
    final userUid = user?.uid ?? 'demo_user';
    final planParams = ActivePlanParams(userId: userUid, localDate: todayStr);
    final activePlanAsync = ref.watch(userActivePlanProvider(planParams));

    final mealLogsParams = MealLogParams(userId: userUid, localDate: todayStr);
    final todayLogsAsync = ref.watch(todayMealLogsProvider(mealLogsParams));
    final completedMap = todayLogsAsync.value ?? <String, MealLogModel>{};

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: primaryColor),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go('/app/today');
            }
          },
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.selectedSurfaceDark
                    : AppColors.peachSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.auto_stories_rounded, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(
                    'KITCHEN STORIES',
                    style: AppTypography.caption(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.swipe_rounded, color: primaryColor),
            tooltip: 'Track 5 Food Combinations',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const TrackMyFoodScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.help_outline_rounded, color: primaryColor),
            tooltip: 'Ask Clinical Dietitian',
            onPressed: () => _openGetHelp(),
          ),
        ],
      ),
      body: SafeArea(
        child: activePlanAsync.when(
          loading: () => Center(
            child: CircularProgressIndicator(color: primaryColor),
          ),
          error: (err, _) => Center(
            child: Text('Error loading stories: $err', style: TextStyle(color: textColor)),
          ),
          data: (plan) {
            final meals = plan?.meals ?? [];
            if (meals.isEmpty) {
              return Center(
                child: Text('No meals assigned for today yet.', style: TextStyle(color: textColor)),
              );
            }

            // Find currently selected meal or fallback to first
            MealModel selectedMeal = meals.first;
            for (final m in meals) {
              if (m.mealId == _selectedSlotId ||
                  m.mealType.toLowerCase() == _selectedSlotId.toLowerCase()) {
                selectedMeal = m;
                break;
              }
            }

            final slotKey = selectedMeal.mealType.isNotEmpty
                ? selectedMeal.mealType.toLowerCase()
                : selectedMeal.mealId;
            final isSelectedCompleted =
                completedMap[selectedMeal.mealId]?.completed ??
                completedMap[slotKey]?.completed ??
                false;

            final totalMealsCount = meals.length;
            final completedCount = completedMap.values
                .where((l) => l.completed)
                .length;

            final userName = user?.displayName.split(' ').first ?? 'Lakshmi';

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 850;

                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Kitchen Stories Title & Tagline Banner
                          _buildKitchenStoriesHeader(
                            userName: userName,
                            primaryColor: primaryColor,
                            textColor: textColor,
                            secondaryTextColor: secondaryTextColor,
                            isDark: isDark,
                          ),

                          const SizedBox(height: 18),

                          // Celebration Milestone Panel if active
                          if (_activeMilestone != null) ...[
                            CelebrationPanel(
                              milestone: _activeMilestone!,
                              motionEnabled: true,
                              onUndo: () => _toggleMealCompletion(
                                userId: userUid,
                                planId: plan!.planId,
                                planVersion: plan.version,
                                meal: selectedMeal,
                                localDateStr: todayStr,
                                currentCompleted: true,
                              ),
                              onDismiss: () =>
                                  setState(() => _activeMilestone = null),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // 2. Kitchen Stories Layout: Wide (Side-by-side) or Mobile (Stacked)
                          if (isWide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Left Column: Featured Plate & Dominant Check-In
                                Expanded(
                                  flex: 6,
                                  child: _buildFeaturedPlateHero(
                                    context: context,
                                    meal: selectedMeal,
                                    planId: plan?.planId ?? '',
                                    version: plan?.version ?? 1,
                                    isCompleted: isSelectedCompleted,
                                    userUid: userUid,
                                    todayStr: todayStr,
                                    surfaceColor: surfaceColor,
                                    borderColor: borderColor,
                                    primaryColor: primaryColor,
                                    textColor: textColor,
                                    secondaryTextColor: secondaryTextColor,
                                    isDark: isDark,
                                  ),
                                ),
                                const SizedBox(width: 24),

                                // Right Column: Today's Food Stories Tray & Step Counter
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    children: [
                                      _buildFoodStoriesTray(
                                        meals: meals,
                                        completedMap: completedMap,
                                        surfaceColor: surfaceColor,
                                        borderColor: borderColor,
                                        primaryColor: primaryColor,
                                        textColor: textColor,
                                        secondaryTextColor: secondaryTextColor,
                                        isDark: isDark,
                                      ),
                                      const SizedBox(height: 16),
                                      _buildStepSummaryCard(
                                        completedCount: completedCount,
                                        totalCount: totalMealsCount,
                                        surfaceColor: surfaceColor,
                                        borderColor: borderColor,
                                        primaryColor: primaryColor,
                                        textColor: textColor,
                                        secondaryTextColor: secondaryTextColor,
                                        isDark: isDark,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          else
                            Column(
                              children: [
                                // Featured Plate Hero
                                _buildFeaturedPlateHero(
                                  context: context,
                                  meal: selectedMeal,
                                  planId: plan?.planId ?? '',
                                  version: plan?.version ?? 1,
                                  isCompleted: isSelectedCompleted,
                                  userUid: userUid,
                                  todayStr: todayStr,
                                  surfaceColor: surfaceColor,
                                  borderColor: borderColor,
                                  primaryColor: primaryColor,
                                  textColor: textColor,
                                  secondaryTextColor: secondaryTextColor,
                                  isDark: isDark,
                                ),
                                const SizedBox(height: 24),

                                // Today's Food Stories Tray
                                _buildFoodStoriesTray(
                                  meals: meals,
                                  completedMap: completedMap,
                                  surfaceColor: surfaceColor,
                                  borderColor: borderColor,
                                  primaryColor: primaryColor,
                                  textColor: textColor,
                                  secondaryTextColor: secondaryTextColor,
                                  isDark: isDark,
                                ),
                                const SizedBox(height: 16),

                                // Step Summary Card
                                _buildStepSummaryCard(
                                  completedCount: completedCount,
                                  totalCount: totalMealsCount,
                                  surfaceColor: surfaceColor,
                                  borderColor: borderColor,
                                  primaryColor: primaryColor,
                                  textColor: textColor,
                                  secondaryTextColor: secondaryTextColor,
                                  isDark: isDark,
                                ),
                              ],
                            ),

                          const SizedBox(height: 24),

                          // 3. Clinical Dietitian Care Card
                          DietitianCareCard(
                            dietitianName: 'Dr. Ananya Sharma',
                            dietitianTitle: 'Your Assigned Clinical Dietitian',
                            dietitianNote: plan?.notes,
                            onAskDietitian: () =>
                                _openGetHelp(mealName: selectedMeal.name),
                          ),

                          const SizedBox(height: 32),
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

  /// Kitchen Stories Header: "A fresh chapter for Lakshmi. Your kitchen, with care."
  Widget _buildKitchenStoriesHeader({
    required String userName,
    required Color primaryColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'A FRESH CHAPTER FOR ${userName.toUpperCase()}',
          style: AppTypography.caption(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: primaryColor,
            letterSpacing: 2.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Your kitchen, with care.',
          style: AppTypography.serifHeading(
            fontSize: 30,
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Your assigned plates, brought a little closer.',
          style: AppTypography.caption(
            fontSize: 15,
            color: secondaryTextColor,
          ),
        ),
      ],
    );
  }

  /// Featured Plate Hero Card: Big Image with "Watch your plate", Portions, and Dominant Button
  Widget _buildFeaturedPlateHero({
    required BuildContext context,
    required MealModel meal,
    required String planId,
    required int version,
    required bool isCompleted,
    required String userUid,
    required String todayStr,
    required Color surfaceColor,
    required Color borderColor,
    required Color primaryColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    final assetImage = _getMealAssetImage(meal.mealType, meal.imageUrl);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Large Food Photograph with "Watch your plate" badge
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: AspectRatio(
                  aspectRatio: 16 / 11,
                  child: Image.asset(
                    assetImage,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: isDark
                          ? AppColors.selectedSurfaceDark
                          : AppColors.peachSurface,
                      child: Icon(Icons.restaurant_rounded, size: 64, color: primaryColor),
                    ),
                  ),
                ),
              ),

              // "Watch your plate" moving plate button
              Positioned(
                bottom: 14,
                left: 14,
                child: ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _isMovingPlateActive = !_isMovingPlateActive;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          _isMovingPlateActive
                              ? 'Moving plate presentation active for ${meal.name}.'
                              : 'Plate view paused.',
                        ),
                        duration: const Duration(seconds: 2),
                        backgroundColor: primaryColor,
                      ),
                    );
                  },
                  icon: Icon(
                    _isMovingPlateActive ? Icons.pause_circle_rounded : Icons.play_circle_fill_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  label: Text(
                    _isMovingPlateActive ? 'Pause Motion' : 'Watch your plate',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black.withValues(alpha: 0.75),
                    elevation: 4,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),

              // Completed Checkmark Pill
              if (isCompleted)
                Positioned(
                  top: 14,
                  right: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(color: Colors.black26, blurRadius: 4),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_rounded, color: Colors.white, size: 16),
                        SizedBox(width: 4),
                        Text(
                          'Checked In',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 18),

          // Meal Slot & Timing
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${meal.mealType.toUpperCase()} • ${meal.time}',
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _openMealDetails(meal, planId, version, isCompleted),
                child: Row(
                  children: [
                    Text(
                      'Portions & notes',
                      style: AppTypography.caption(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 16, color: primaryColor),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Food Name
          Text(
            meal.name,
            style: AppTypography.serifHeading(
              fontSize: 24,
              color: textColor,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          // Portion breakdown
          Text(
            meal.portion,
            style: AppTypography.body(
              fontSize: 15,
              color: secondaryTextColor,
            ),
          ),

          const SizedBox(height: 18),

          // Dominant Check-In Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isActionInProgress
                  ? null
                  : () => _toggleMealCompletion(
                        userId: userUid,
                        planId: planId,
                        planVersion: version,
                        meal: meal,
                        localDateStr: todayStr,
                        currentCompleted: isCompleted,
                      ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isCompleted
                    ? (isDark
                        ? AppColors.selectedSurfaceDark
                        : AppColors.peachSurface)
                    : primaryColor,
                foregroundColor: isCompleted ? primaryColor : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: isCompleted
                      ? BorderSide(color: primaryColor, width: 1.5)
                      : BorderSide.none,
                ),
                elevation: isCompleted ? 0 : 3,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isCompleted ? Icons.check_circle_rounded : Icons.check_rounded,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      isCompleted
                          ? "I've had my ${meal.mealType} (Tap to undo)"
                          : "I've had my ${meal.mealType}",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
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

  /// Right-hand "Today's Food Stories" Tray
  Widget _buildFoodStoriesTray({
    required List<MealModel> meals,
    required Map<String, MealLogModel> completedMap,
    required Color surfaceColor,
    required Color borderColor,
    required Color primaryColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's food stories",
                style: AppTypography.serifHeading(
                  fontSize: 20,
                  color: textColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Icon(Icons.menu_book_rounded, size: 20, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 14),

          // Story list items
          ...meals.map((m) {
            final isSelected = m.mealId == _selectedSlotId ||
                m.mealType.toLowerCase() == _selectedSlotId.toLowerCase();
            final slotKey = m.mealType.isNotEmpty
                ? m.mealType.toLowerCase()
                : m.mealId;
            final isMealDone = completedMap[m.mealId]?.completed ??
                completedMap[slotKey]?.completed ??
                false;
            final asset = _getMealAssetImage(m.mealType, m.imageUrl);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  setState(() {
                    _selectedSlotId = m.mealType.isNotEmpty
                        ? m.mealType.toLowerCase()
                        : m.mealId;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (isDark
                            ? AppColors.selectedSurfaceDark
                            : AppColors.peachSurface.withValues(alpha: 0.6))
                        : (isDark
                            ? AppColors.surfaceDark
                            : AppColors.card),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? primaryColor : borderColor,
                      width: isSelected ? 1.8 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Story Thumbnail
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 58,
                          height: 58,
                          child: Image.asset(
                            asset,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              color: primaryColor.withValues(alpha: 0.1),
                              child: Icon(Icons.restaurant, color: primaryColor, size: 24),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Food Story Meta
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.name,
                              style: AppTypography.title(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${m.mealType.toUpperCase()} • ${m.time}',
                              style: AppTypography.caption(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: primaryColor,
                              ),
                            ),
                            Text(
                              isMealDone ? 'Completed' : 'View your plate',
                              style: AppTypography.caption(
                                fontSize: 11,
                                color: isMealDone ? AppColors.success : secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Completion Indicator
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isMealDone
                              ? AppColors.success
                              : (isSelected ? primaryColor : Colors.transparent),
                          border: isMealDone || isSelected
                              ? null
                              : Border.all(color: borderColor, width: 1.5),
                        ),
                        child: Icon(
                          isMealDone ? Icons.check_rounded : Icons.chevron_right_rounded,
                          size: 14,
                          color: isMealDone || isSelected ? Colors.white : secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  /// "Your next small step" Progress Card
  Widget _buildStepSummaryCard({
    required int completedCount,
    required int totalCount,
    required Color surfaceColor,
    required Color borderColor,
    required Color primaryColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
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
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark
                  ? AppColors.selectedSurfaceDark
                  : AppColors.peachSurface,
            ),
            child: Text(
              '$completedCount/$totalCount',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your next small step.',
                  style: AppTypography.title(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                Text(
                  '$completedCount of $totalCount meals checked in today.',
                  style: AppTypography.caption(
                    fontSize: 13,
                    color: secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.push('/progress'),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'View progress',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.arrow_forward_rounded, size: 14, color: primaryColor),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
