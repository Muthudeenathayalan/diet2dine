import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/food_image_avatar.dart';
import '../../../diet_plans/data/food_image_catalog.dart';
import '../../controllers/food_tracking_carousel_controller.dart';
import '../../models/food_combination_model.dart';
import 'add_combo_item_modal.dart';

/// Confirmation modal shown when the patient taps "I have had my breakfast / lunch / dinner".
/// Displays what was in the combo, live nutrient totals, and offers a prominent button
/// to log other types of food (tea, fruit, sweets, snacks, etc.) eaten during that meal.
class MealConfirmationModal extends ConsumerStatefulWidget {
  final FoodCombinationModel combo;
  final String category;
  final bool isViewOnly;
  final String? viewOnlyReason;
  final Future<void> Function()? onConfirm;
  final Future<void> Function({
    required String status,
    String? actualQuantity,
    String? skipReason,
    String? patientNote,
  })? onSubmitActivity;

  const MealConfirmationModal({
    super.key,
    required this.combo,
    required this.category,
    this.isViewOnly = false,
    this.viewOnlyReason,
    this.onConfirm,
    this.onSubmitActivity,
  });

  static Future<void> show(
    BuildContext context, {
    required FoodCombinationModel combo,
    required String category,
    bool isViewOnly = false,
    String? viewOnlyReason,
    Future<void> Function()? onConfirm,
    Future<void> Function({
      required String status,
      String? actualQuantity,
      String? skipReason,
      String? patientNote,
    })? onSubmitActivity,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MealConfirmationModal(
        combo: combo,
        category: category,
        isViewOnly: isViewOnly,
        viewOnlyReason: viewOnlyReason,
        onConfirm: onConfirm,
        onSubmitActivity: onSubmitActivity,
      ),
    );
  }

  @override
  ConsumerState<MealConfirmationModal> createState() =>
      _MealConfirmationModalState();
}

class _MealConfirmationModalState extends ConsumerState<MealConfirmationModal> {
  bool _isSubmitting = false;
  String _selectedStatus = 'completed';
  final _actualQuantityCtrl = TextEditingController();
  final _skipReasonCtrl = TextEditingController();
  final _patientNoteCtrl = TextEditingController();

  @override
  void dispose() {
    _actualQuantityCtrl.dispose();
    _skipReasonCtrl.dispose();
    _patientNoteCtrl.dispose();
    super.dispose();
  }

  String get _mealTitle {
    final cat = widget.category.toLowerCase().replaceAll('_', ' ').trim();
    switch (cat) {
      case 'breakfast':
        return 'Breakfast';
      case 'lunch':
        return 'Lunch';
      case 'dinner':
        return 'Dinner';
      case 'pre workout':
      case 'pre_workout':
        return 'Pre-Workout Meal';
      case 'bed time':
      case 'bedtime':
      case 'bed_time':
        return 'Bedtime Snack';
      default:
        return 'Meal';
    }
  }

  IconData get _mealIcon {
    final cat = widget.category.toLowerCase().replaceAll('_', ' ').trim();
    switch (cat) {
      case 'breakfast':
        return Icons.wb_sunny_rounded;
      case 'lunch':
        return Icons.lunch_dining_rounded;
      case 'dinner':
        return Icons.dinner_dining_rounded;
      case 'pre workout':
      case 'pre_workout':
        return Icons.fitness_center_rounded;
      case 'bed time':
      case 'bedtime':
      case 'bed_time':
        return Icons.bedtime_rounded;
      default:
        return Icons.restaurant_rounded;
    }
  }

  Color get _mealAccentColor {
    final cat = widget.category.toLowerCase().replaceAll('_', ' ').trim();
    switch (cat) {
      case 'breakfast':
        return Colors.amber[700]!;
      case 'lunch':
        return const Color(0xFFF97316); // Vibrant Orange
      case 'dinner':
        return const Color(0xFF6366F1); // Indigo
      case 'pre workout':
      case 'pre_workout':
        return const Color(0xFF0EA5E9); // Sky blue
      case 'bed time':
      case 'bedtime':
      case 'bed_time':
        return const Color(0xFF8B5CF6); // Purple
      default:
        return const Color(0xFF10B981); // Emerald
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final borderColor =
        isDark ? AppColors.borderDark : AppColors.borderLight;

    final trackingState = ref.watch(foodTrackingCarouselProvider);
    final notifier = ref.read(foodTrackingCarouselProvider.notifier);

    // Current nutrient total including custom items
    final nutrients = notifier.getNutrientsForCombo(widget.combo);
    final customItems =
        trackingState.customAddedItems[widget.combo.id] ?? [];
    final allItems = [...widget.combo.itemDetails, ...customItems];
    final isAlreadyTracked =
        trackingState.trackedCategories[widget.combo.category] == true;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        margin: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          top: 24,
        ),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: borderColor.withValues(alpha: 0.9),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.18),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag Pill
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                // Header
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      // Meal Badge Icon
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _mealAccentColor.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _mealIcon,
                          color: _mealAccentColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Title & Subtitle
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Confirm Your $_mealTitle',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Review items eaten & log any extras below',
                              style: TextStyle(
                                fontSize: 12,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Close Button
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 19,
                            color: secondaryTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Divider(height: 1, color: borderColor.withValues(alpha: 0.6)),

                // Scrollable Body
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Target Combo Name Card
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: primaryColor.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.restaurant_menu_rounded,
                                size: 18,
                                color: primaryColor,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'COMBO ${widget.combo.comboNumber}',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: primaryColor,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    Text(
                                      widget.combo.title,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: textColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Section 1: What was eaten in this combination
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Items Eaten in this Combo',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                            Text(
                              '${nutrients.selectedCount} of ${nutrients.totalCount} eaten',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // List of items
                        ...allItems.map((item) {
                          final isChecked = trackingState.isItemChecked(
                            widget.combo.id,
                            item.id,
                          );

                          return Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              color: isChecked
                                  ? surfaceColor
                                  : (isDark
                                      ? Colors.grey.withValues(alpha: 0.08)
                                      : const Color(0xFFF9FAFB)),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isChecked
                                    ? primaryColor.withValues(alpha: 0.4)
                                    : borderColor.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Row(
                              children: [
                                InkWell(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    notifier.toggleItemChecked(
                                      widget.combo.id,
                                      item.id,
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: isChecked
                                          ? const Color(0xFF10B981)
                                          : Colors.transparent,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isChecked
                                            ? const Color(0xFF10B981)
                                            : borderColor,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Icon(
                                      isChecked
                                          ? Icons.check_rounded
                                          : Icons.circle,
                                      size: 14,
                                      color: isChecked
                                          ? Colors.white
                                          : Colors.transparent,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                FoodImageAvatar(
                                  imageUrl: FoodImageCatalog.resolve(
                                    foodId: item.foodId ?? item.id,
                                    explicitImageUrl: item.imageUrl,
                                    foodName: item.name,
                                  ),
                                  foodName: item.name,
                                  size: 36,
                                  borderRadius: 8,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: isChecked
                                              ? textColor
                                              : secondaryTextColor,
                                          decoration: isChecked
                                              ? null
                                              : TextDecoration.lineThrough,
                                        ),
                                      ),
                                      Text(
                                        '${item.quantity} ${item.unit}${item.size != null ? ' (${item.size})' : ''}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: secondaryTextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${item.calories} kcal',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: isChecked
                                          ? Colors.amber[800]
                                          : secondaryTextColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),

                        const SizedBox(height: 14),

                        // -------------------------------------------------------------
                        // SECTION 2: ADD OTHER FOODS EATEN (Hero Button / Prompt)
                        // -------------------------------------------------------------
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _mealAccentColor.withValues(alpha: 0.10),
                                primaryColor.withValues(alpha: 0.08),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: _mealAccentColor.withValues(alpha: 0.35),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.fastfood_rounded,
                                    size: 18,
                                    color: _mealAccentColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Did you eat anything else during $_mealTitle?',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: textColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Ate extra snacks, sweets, fruits, tea, coffee, or sides? Add them here to ensure your dietitian receives accurate tracking.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: secondaryTextColor,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Button to open Add Combo Item Modal
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: surfaceColor,
                                    foregroundColor: primaryColor,
                                    elevation: 0,
                                    side: BorderSide(
                                      color:
                                          primaryColor.withValues(alpha: 0.45),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                  ),
                                  onPressed: () {
                                    AddComboItemModal.show(
                                      context,
                                      combo: widget.combo,
                                    );
                                  },
                                  icon: const Icon(Icons.add_circle_rounded,
                                      size: 17),
                                  label: Text(
                                    "+ Today's Food",
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Nutrition Summary Card
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.grey.withValues(alpha: 0.12)
                                : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: borderColor.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildNutrientStat(
                                label: 'Calories',
                                value: '${nutrients.totalCalories} kcal',
                                icon: Icons.local_fire_department_rounded,
                                iconColor: Colors.amber[700]!,
                                textColor: textColor,
                              ),
                              Container(
                                width: 1,
                                height: 30,
                                color: borderColor,
                              ),
                              _buildNutrientStat(
                                label: 'Protein',
                                value:
                                    '${nutrients.totalProtein.toStringAsFixed(1)}g',
                                icon: Icons.fitness_center_rounded,
                                iconColor: primaryColor,
                                textColor: textColor,
                              ),
                              Container(
                                width: 1,
                                height: 30,
                                color: borderColor,
                              ),
                              _buildNutrientStat(
                                label: 'Items Logged',
                                value: '${nutrients.selectedCount}',
                                icon: Icons.task_alt_rounded,
                                iconColor: const Color(0xFF10B981),
                                textColor: textColor,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Daily Intake Status & Optional Details (No photo upload)
                        if (widget.isViewOnly) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFFF59E0B)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.lock_clock_rounded,
                                    color: Color(0xFFB45309), size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    widget.viewOnlyReason ??
                                        'View-only date. Meal submission is disabled.',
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
                        ] else ...[
                        Text(
                          'Daily Meal Status',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ChoiceChip(
                              label: const Text('Completed'),
                              selected: _selectedStatus == 'completed',
                              selectedColor:
                                  const Color(0xFF10B981).withValues(alpha: 0.2),
                              onSelected: (_) =>
                                  setState(() => _selectedStatus = 'completed'),
                            ),
                            ChoiceChip(
                              label: const Text('Partially Completed'),
                              selected: _selectedStatus == 'partial',
                              selectedColor:
                                  const Color(0xFFF59E0B).withValues(alpha: 0.2),
                              onSelected: (_) =>
                                  setState(() => _selectedStatus = 'partial'),
                            ),
                            ChoiceChip(
                              label: const Text('Skipped'),
                              selected: _selectedStatus == 'skipped',
                              selectedColor:
                                  const Color(0xFFEF4444).withValues(alpha: 0.2),
                              onSelected: (_) =>
                                  setState(() => _selectedStatus = 'skipped'),
                            ),
                          ],
                        ),
                        if (_selectedStatus == 'partial') ...[
                          const SizedBox(height: 10),
                          TextField(
                            controller: _actualQuantityCtrl,
                            decoration: InputDecoration(
                              labelText: 'Actual Quantity Consumed',
                              hintText: 'e.g., Ate 1 of 2 idlis & half cup sambar',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              isDense: true,
                            ),
                          ),
                        ],
                        if (_selectedStatus == 'skipped') ...[
                          const SizedBox(height: 10),
                          TextField(
                            controller: _skipReasonCtrl,
                            decoration: InputDecoration(
                              labelText: 'Reason for Skipping',
                              hintText: 'e.g., Travelling, not hungry, acidity',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              isDense: true,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        TextField(
                          controller: _patientNoteCtrl,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'Daily Meal Feedback (optional)',
                            hintText: 'How did you feel after this meal?',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            isDense: true,
                          ),
                        ),
                        ],
                      ],
                    ),
                  ),
                ),

                Divider(height: 1, color: borderColor.withValues(alpha: 0.6)),

                // Bottom Action Button
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  child: Row(
                    children: [
                      // Cancel Button
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: secondaryTextColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Confirm Button
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 2,
                          ),
                          onPressed: (_isSubmitting || widget.isViewOnly)
                              ? null
                              : () async {
                                  setState(() => _isSubmitting = true);
                                  HapticFeedback.heavyImpact();
                                  final submitFn = widget.onSubmitActivity;
                                  final legacyFn = widget.onConfirm;
                                  final status = _selectedStatus;
                                  final qty = _actualQuantityCtrl.text.trim();
                                  final reason = _skipReasonCtrl.text.trim();
                                  final note = _patientNoteCtrl.text.trim();
                                  try {
                                    if (submitFn != null) {
                                      await submitFn(
                                        status: status,
                                        actualQuantity:
                                            qty.isNotEmpty ? qty : null,
                                        skipReason:
                                            reason.isNotEmpty ? reason : null,
                                        patientNote:
                                            note.isNotEmpty ? note : null,
                                      );
                                    } else if (legacyFn != null) {
                                      await legacyFn();
                                    }
                                    if (context.mounted) {
                                      Navigator.of(context).pop();
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Could not save meal: $e'),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() => _isSubmitting = false);
                                    }
                                  }
                                },
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      isAlreadyTracked
                                          ? Icons.update_rounded
                                          : Icons.check_circle_rounded,
                                      size: 19,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        _selectedStatus == 'skipped'
                                            ? 'Log $_mealTitle Skipped'
                                            : _selectedStatus == 'partial'
                                                ? 'Save Partial $_mealTitle'
                                                : (isAlreadyTracked
                                                    ? 'Update $_mealTitle Tracking'
                                                    : 'I have had my $_mealTitle'),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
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
    );
  }

  Widget _buildNutrientStat({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color textColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
