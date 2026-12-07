import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../diet_plans/models/meal_model.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';
import '../../controllers/meal_swap_controller.dart';
import '../../models/clinical_meal_swap_model.dart';
import '../../repositories/clinical_meal_swaps_data.dart';

class SwapMyPlateSheet extends ConsumerStatefulWidget {
  final String slotId;
  final MealModel originalMeal;

  const SwapMyPlateSheet({
    super.key,
    required this.slotId,
    required this.originalMeal,
  });

  static Future<void> show(
    BuildContext context, {
    required String slotId,
    required MealModel originalMeal,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.90,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: SwapMyPlateSheet(
            slotId: slotId,
            originalMeal: originalMeal,
          ),
        ),
      ),
    );
  }

  @override
  ConsumerState<SwapMyPlateSheet> createState() => _SwapMyPlateSheetState();
}

class _SwapMyPlateSheetState extends ConsumerState<SwapMyPlateSheet> {
  final Set<String> _expandedSwapIds = {};
  final Map<String, double> _quantities = {};

  double _getQuantity(String swapId) => _quantities[swapId] ?? 1.0;

  void _setQuantity(String swapId, double qty) {
    setState(() {
      _quantities[swapId] = qty.clamp(0.25, 5.0);
    });
  }

  void _toggleExpanded(String id) {
    setState(() {
      if (_expandedSwapIds.contains(id)) {
        _expandedSwapIds.remove(id);
      } else {
        _expandedSwapIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    final clinicalIntake = ref.watch(clinicalIntakeProvider);
    ref.watch(mealSwapProvider);
    final swapController = ref.watch(mealSwapProvider.notifier);

    final activeSwap = swapController.getActiveSwap(widget.slotId);
    final isCurrentlySwapped = activeSwap != null;

    final availableSwaps = ClinicalMealSwapsData.getSwapsForCategory(
      widget.slotId,
      profile: clinicalIntake,
    );

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),

            // Header Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDFBA63).withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFDFBA63), width: 1.5),
                    ),
                    child: const Icon(
                      Icons.swap_horiz_rounded,
                      color: Color(0xFFDFBA63),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Swap My Plate',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.serifHeading(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                widget.slotId.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Clinically vetted alternatives calibrated for your goals',
                          style: AppTypography.caption(
                            fontSize: 12,
                            color: secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: textColor),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // Main Scrollable Body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                children: [
                  // Currently Assigned Meal Card
                  _buildCurrentMealCard(
                    context: context,
                    originalMeal: widget.originalMeal,
                    activeSwap: activeSwap,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
                    primaryColor: primaryColor,
                    isDark: isDark,
                  ),

                  const SizedBox(height: 14),

                  // Clinical Profile Calibration Pill
                  _buildClinicalCalibrationBanner(
                    profile: clinicalIntake,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
                    primaryColor: primaryColor,
                    isDark: isDark,
                  ),

                  const SizedBox(height: 18),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Approved Alternatives (${availableSwaps.length})',
                        style: AppTypography.title(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      const Row(
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: Color(0xFF10B981),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Dt. Ananya Verified',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // List of Approved Swaps
                  ...availableSwaps.map((swap) {
                    final isSelected = activeSwap?.id == swap.id;
                    final isExpanded = _expandedSwapIds.contains(swap.id);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _buildSwapOptionCard(
                        context: context,
                        swap: swap,
                        isSelected: isSelected,
                        isExpanded: isExpanded,
                        onSelect: () async {
                          final qty = _getQuantity(swap.id);
                          final scaledSwap = swap.copyWith(
                            portion: '${swap.portion} (${qty.toStringAsFixed(1)}x)',
                            calories: (swap.calories * qty).round(),
                            proteinGrams: swap.proteinGrams * qty,
                            fiberGrams: swap.fiberGrams * qty,
                          );
                          await swapController.swapMeal(widget.slotId, scaledSwap);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Swapped to: ${swap.dishName} (${qty.toStringAsFixed(1)}x)! Calories & proteins updated.',
                                ),
                                backgroundColor: const Color(0xFF10B981),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                            Navigator.of(context).pop();
                          }
                        },
                        onToggleExpand: () => _toggleExpanded(swap.id),
                        surfaceColor: surfaceColor,
                        borderColor: borderColor,
                        primaryColor: primaryColor,
                        textColor: textColor,
                        secondaryTextColor: secondaryTextColor,
                        isDark: isDark,
                      ),
                    );
                  }),

                  // Revert Button if currently swapped
                  if (isCurrentlySwapped) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await swapController.revertMeal(widget.slotId);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Reverted back to your original dietitian meal plan.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          Navigator.of(context).pop();
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                        side: const BorderSide(color: Colors.redAccent, width: 1.2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: const Text(
                        'Revert to Original Assigned Meal',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentMealCard({
    required BuildContext context,
    required MealModel originalMeal,
    required ClinicalMealSwapModel? activeSwap,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required Color primaryColor,
    required bool isDark,
  }) {
    final isSwapped = activeSwap != null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSwapped ? const Color(0xFFDFBA63) : borderColor,
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C382E4B),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isSwapped ? 'CURRENTLY ACTIVE (SWAPPED)' : 'ORIGINAL ASSIGNED DISH',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: isSwapped ? const Color(0xFFDFBA63) : secondaryTextColor,
                ),
              ),
              if (isSwapped)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDFBA63).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Swapped',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFB45309),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: Image.asset(
                    isSwapped
                        ? activeSwap.imageAsset
                        : (originalMeal.imageUrl != null &&
                                originalMeal.imageUrl!.isNotEmpty &&
                                !originalMeal.imageUrl!.startsWith('http')
                            ? originalMeal.imageUrl!
                            : 'assets/images/rice_dal.jpg'),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: primaryColor.withValues(alpha: 0.1),
                      child: Icon(Icons.restaurant, color: primaryColor),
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
                      isSwapped ? activeSwap.dishName : originalMeal.name,
                      style: AppTypography.title(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isSwapped ? activeSwap.portion : originalMeal.portion,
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
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildClinicalCalibrationBanner({
    required dynamic profile,
    required Color textColor,
    required Color secondaryTextColor,
    required Color primaryColor,
    required bool isDark,
  }) {
    final goal = profile?.primaryGoal ?? 'Thyroid Care & Caloric Deficit';
    final conditions = (profile?.medicalConditions as List<dynamic>?)?.join(', ') ?? 'Hypothyroidism';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.selectedSurfaceDark
            : const Color(0xFFF3EDFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primaryColor.withValues(alpha: 0.25), width: 1.0),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined, size: 18, color: primaryColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Calibrated for your profile: $conditions • $goal',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwapOptionCard({
    required BuildContext context,
    required ClinicalMealSwapModel swap,
    required bool isSelected,
    required bool isExpanded,
    required VoidCallback onSelect,
    required VoidCallback onToggleExpand,
    required Color surfaceColor,
    required Color borderColor,
    required Color primaryColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isSelected ? const Color(0xFF10B981) : borderColor,
          width: isSelected ? 2.0 : 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0E382E4B),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Top
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dish Image with prep badge
                Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 80,
                        height: 80,
                        child: Image.asset(
                          swap.imageAsset,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: primaryColor.withValues(alpha: 0.1),
                            child: Icon(Icons.restaurant, color: primaryColor),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${swap.prepTimeMinutes}m prep',
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),

                // Title & Portion
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              swap.dishName,
                              style: AppTypography.title(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                          ),
                          if (isSelected)
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Color(0xFF10B981),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        swap.portion,
                        style: AppTypography.caption(
                          fontSize: 12,
                          color: secondaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Interactive Quantity Stepper
                      Builder(
                        builder: (context) {
                          final qty = _getQuantity(swap.id);
                          final scaledCalories = (swap.calories * qty).round();
                          final scaledProtein = swap.proteinGrams * qty;
                          final scaledFiber = swap.fiberGrams * qty;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Quantity: ',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: isDark ? AppColors.surfaceDark : Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: borderColor),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        InkWell(
                                          onTap: () {
                                            if (qty > 0.5) _setQuantity(swap.id, qty - 0.5);
                                          },
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            child: Icon(Icons.remove, size: 14),
                                          ),
                                        ),
                                        Text(
                                          '${qty.toStringAsFixed(1)}x',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: primaryColor,
                                          ),
                                        ),
                                        InkWell(
                                          onTap: () {
                                            if (qty < 3.0) _setQuantity(swap.id, qty + 0.5);
                                          },
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            child: Icon(Icons.add, size: 14),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '($scaledCalories kcal)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),

                              // Nutritional Pills (dynamically calculated)
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  _buildNutrientChip('$scaledCalories kcal', primaryColor),
                                  _buildNutrientChip('${scaledProtein.toStringAsFixed(1)}g Protein', const Color(0xFF0284C7)),
                                  _buildNutrientChip('${scaledFiber.toStringAsFixed(1)}g Fiber', const Color(0xFF10B981)),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Clinical Tags
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: swap.clinicalTags.map((tag) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.selectedSurfaceDark
                        : AppColors.selectedSurfaceLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 12),

          // Expandable Rationale Accordion
          InkWell(
            onTap: onToggleExpand,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.15)
                    : const Color(0xFFF9F6FC),
                border: Border(
                  top: BorderSide(color: borderColor, width: 1.0),
                  bottom: BorderSide(color: borderColor, width: 1.0),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.medical_services_outlined,
                    size: 14,
                    color: primaryColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Why Dt. Ananya approved this swap',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: secondaryTextColor,
                  ),
                ],
              ),
            ),
          ),

          if (isExpanded)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    swap.clinicalRationale,
                    style: TextStyle(
                      fontSize: 12,
                      color: secondaryTextColor,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ingredients: ${swap.ingredients.join(', ')}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),

          // Action Button
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: isSelected ? null : onSelect,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isSelected
                      ? const Color(0xFF10B981)
                      : primaryColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFF10B981),
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(
                  isSelected ? Icons.check_circle_rounded : Icons.swap_horiz_rounded,
                  size: 18,
                ),
                label: Text(
                  isSelected ? 'Active On Your Plate' : 'Swap to This Plate',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutrientChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

