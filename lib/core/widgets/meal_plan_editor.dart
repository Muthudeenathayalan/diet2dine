import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class PlanSlotDraft {
  final String slotId; // 'breakfast', 'lunch', 'evening_snack', 'dinner'
  final String label; // 'Breakfast', 'Lunch', 'Snack', 'Dinner'
  String foodId;
  String name;
  String portion;
  String time;
  String dietitianNote;
  String? imageUrl;
  String? videoUrl;
  int? calories;
  double? proteinGrams;
  double? carbsGrams;
  double? fatsGrams;
  bool isCompletedAndProtected;

  PlanSlotDraft({
    required this.slotId,
    required this.label,
    required this.foodId,
    required this.name,
    required this.portion,
    required this.time,
    required this.dietitianNote,
    this.imageUrl,
    this.videoUrl,
    this.calories,
    this.proteinGrams,
    this.carbsGrams,
    this.fatsGrams,
    this.isCompletedAndProtected = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'slotId': slotId,
      'label': label,
      'foodId': foodId,
      'name': name,
      'portion': portion,
      'time': time,
      'dietitianNote': dietitianNote,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (videoUrl != null) 'videoUrl': videoUrl,
      if (calories != null) 'calories': calories,
      if (proteinGrams != null) 'proteinGrams': proteinGrams,
      if (carbsGrams != null) 'carbsGrams': carbsGrams,
      if (fatsGrams != null) 'fatsGrams': fatsGrams,
    };
  }
}

class StandardFoodItem {
  final String id;
  final String name;
  final String defaultPortion;
  final String defaultTime;
  final String note;
  final String imageUrl;
  final String? videoUrl;

  const StandardFoodItem({
    required this.id,
    required this.name,
    required this.defaultPortion,
    required this.defaultTime,
    required this.note,
    required this.imageUrl,
    this.videoUrl,
  });
}

final List<StandardFoodItem> standardFoodLibrary = [
  const StandardFoodItem(
    id: 'food_idli',
    name: 'Steamed Idli with Sambar & Chutney',
    defaultPortion:
        '3 fluffy idlis with 1 cup warm sambar & fresh coconut chutney',
    defaultTime: '08:30 AM',
    note:
        'Gentle, fermented rice & lentil cakes that are easy to digest and rich in natural gut-friendly cultures.',
    imageUrl: 'assets/images/idli.jpg',
  ),
  const StandardFoodItem(
    id: 'food_rice_dal',
    name: 'Steamed Basmati Rice with Golden Dal Tadka',
    defaultPortion: '1 medium bowl rice with 1 cup yellow dal tadka & greens',
    defaultTime: '01:00 PM',
    note:
        'Heart-healthy yellow lentils simmered with cumin and turmeric, paired with fluffy, easy-to-chew grains.',
    imageUrl: 'assets/images/rice_dal.jpg',
  ),
  const StandardFoodItem(
    id: 'food_chapati',
    name: 'Whole Wheat Soft Chapati with Sabzi & Raita',
    defaultPortion:
        '2 warm, soft chapatis with mixed vegetable curry & cucumber raita',
    defaultTime: '08:00 PM',
    note:
        'Wholesome fiber-rich wheat rotis lightly brushed with ghee, promoting steady evening blood sugar and calm rest.',
    imageUrl: 'assets/images/chapati.jpg',
  ),
];

class MealPlanEditor extends StatefulWidget {
  final String dateString; // YYYY-MM-DD
  final String patientName;
  final List<PlanSlotDraft> slots;
  final int reviewedIntakeRevision;
  final Future<void> Function(List<PlanSlotDraft> slots, bool isPublish) onSave;
  final bool isSaving;

  const MealPlanEditor({
    super.key,
    required this.dateString,
    required this.patientName,
    required this.slots,
    this.reviewedIntakeRevision = 1,
    required this.onSave,
    this.isSaving = false,
  });

  @override
  State<MealPlanEditor> createState() => _MealPlanEditorState();
}

class _MealPlanEditorState extends State<MealPlanEditor> {
  late List<PlanSlotDraft> _slots;
  int _activeSlotIndex = 0;
  int _fieldSyncVersion = 0;

  @override
  void initState() {
    super.initState();
    _slots = widget.slots;
  }

  @override
  void didUpdateWidget(covariant MealPlanEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final patientOrDateChanged = oldWidget.patientName != widget.patientName ||
        oldWidget.dateString != widget.dateString;
    if (patientOrDateChanged || !identical(oldWidget.slots, widget.slots)) {
      _slots = widget.slots;
      if (_activeSlotIndex >= _slots.length) {
        _activeSlotIndex = 0;
      }
      if (patientOrDateChanged || oldWidget.slots.length != widget.slots.length) {
        _fieldSyncVersion++;
      }
    }
  }

  void _applyLibraryFood(int slotIndex, StandardFoodItem food) {
    if (_slots[slotIndex].isCompletedAndProtected) return;
    setState(() {
      _slots[slotIndex].foodId = food.id;
      _slots[slotIndex].name = food.name;
      _slots[slotIndex].portion = food.defaultPortion;
      _slots[slotIndex].dietitianNote = food.note;
      _slots[slotIndex].imageUrl = food.imageUrl;
      _fieldSyncVersion++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final surfaceColor = cs.surface;
    final borderColor = cs.outline;
    final primaryColor = cs.primary;
    final textColor = cs.onSurface;
    final secondaryTextColor = cs.onSurface.withValues(alpha: 0.7);
    final selectedSurface = primaryColor == AppColors.primaryLight
        ? AppColors.selectedSurfaceLight
        : cs.secondary.withValues(alpha: 0.35);

    if (_slots.isEmpty) {
      return const SizedBox.shrink();
    }
    if (_activeSlotIndex < 0 || _activeSlotIndex >= _slots.length) {
      _activeSlotIndex = 0;
    }
    final activeSlot = _slots[_activeSlotIndex];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: selectedSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor, width: 1.2),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  color: primaryColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Planning for ${widget.patientName}',
                        style: AppTypography.title(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      Text(
                        'Date: ${widget.dateString} • Reviewed Intake v${widget.reviewedIntakeRevision}',
                        style: AppTypography.caption(
                          fontSize: 13,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Slot & Combo Selector Tabs (Scrollable for Multiple Combos & Custom Meals)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _slots.asMap().entries.map((entry) {
                final index = entry.key;
                final slot = entry.value;
                final isSelected = index == _activeSlotIndex;

                return Padding(
                  padding: EdgeInsets.only(
                    right: index == _slots.length - 1 ? 0 : 8,
                  ),
                  child: InkWell(
                    onTap: () => setState(() => _activeSlotIndex = index),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 108),
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 14,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? primaryColor : surfaceColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? primaryColor : borderColor,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            slot.label,
                            style: AppTypography.title(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? (isDark
                                        ? AppColors.onPrimaryDark
                                        : AppColors.onPrimaryLight)
                                  : textColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            slot.time,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white.withValues(alpha: 0.9)
                                  : secondaryTextColor,
                            ),
                          ),
                          if (slot.isCompletedAndProtected)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.lock_rounded,
                                size: 12,
                                color: isSelected
                                    ? (isDark
                                          ? AppColors.onPrimaryDark
                                          : AppColors.onPrimaryLight)
                                    : primaryColor,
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

          const SizedBox(height: 20),

          // Protected meal warning banner
          if (activeSlot.isCompletedAndProtected) ...[
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.amber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.amber, width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_rounded,
                    color: AppColors.amber,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This meal has already been eaten and checked in by ${widget.patientName} today. It is protected to maintain health record integrity.',
                      style: AppTypography.body(
                        fontSize: 13,
                        color: textColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Slot Form Fields
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Quick Picker from Food Library
                if (!activeSlot.isCompletedAndProtected) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Pick from Food Library',
                        style: AppTypography.title(
                          fontSize: 15,
                          color: textColor,
                        ),
                      ),
                      Text(
                        'Tap to autofill',
                        style: AppTypography.caption(
                          fontSize: 12,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: standardFoodLibrary.map((food) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: InkWell(
                            onTap: () =>
                                _applyLibraryFood(_activeSlotIndex, food),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.selectedSurfaceDark
                                    : AppColors.selectedSurfaceLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: borderColor,
                                  width: 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.asset(
                                      food.imageUrl,
                                      width: 28,
                                      height: 28,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    food.name.split(' ').first,
                                    style: AppTypography.body(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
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
                  const SizedBox(height: 18),
                  Divider(color: borderColor, height: 1),
                  const SizedBox(height: 18),
                ],

                // Food Name
                Text(
                  'Food Name',
                  style: AppTypography.title(fontSize: 15, color: textColor),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: ValueKey('name_${activeSlot.slotId}_$_fieldSyncVersion'),
                  initialValue: activeSlot.name,
                  enabled: !activeSlot.isCompletedAndProtected,
                  onChanged: (val) => activeSlot.name = val.trim(),
                  decoration: const InputDecoration(
                    hintText: 'e.g. Steamed Idli with Sambar',
                  ),
                ),
                const SizedBox(height: 16),

                // Portion
                Text(
                  'Written Portion',
                  style: AppTypography.title(fontSize: 15, color: textColor),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: ValueKey('portion_${activeSlot.slotId}_$_fieldSyncVersion'),
                  initialValue: activeSlot.portion,
                  enabled: !activeSlot.isCompletedAndProtected,
                  onChanged: (val) => activeSlot.portion = val.trim(),
                  decoration: const InputDecoration(
                    hintText: 'e.g. 3 soft idlis with 1 cup sambar & chutney',
                  ),
                ),
                const SizedBox(height: 16),

                // Scheduled Time
                Text(
                  'Assigned Time',
                  style: AppTypography.title(fontSize: 15, color: textColor),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: ValueKey('time_${activeSlot.slotId}_$_fieldSyncVersion'),
                  initialValue: activeSlot.time,
                  enabled: !activeSlot.isCompletedAndProtected,
                  onChanged: (val) => activeSlot.time = val.trim(),
                  decoration: const InputDecoration(hintText: 'e.g. 08:30 AM'),
                ),
                const SizedBox(height: 16),

                // Dietitian Food Note
                Text(
                  'Dietitian Care Note',
                  style: AppTypography.title(fontSize: 15, color: textColor),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: ValueKey('note_${activeSlot.slotId}_$_fieldSyncVersion'),
                  initialValue: activeSlot.dietitianNote,
                  enabled: !activeSlot.isCompletedAndProtected,
                  maxLines: 3,
                  onChanged: (val) => activeSlot.dietitianNote = val.trim(),
                  decoration: const InputDecoration(
                    hintText:
                        'e.g. Gentle on digestion, rich in fiber and warm digestive spices.',
                  ),
                ),
                const SizedBox(height: 16),

                // Food Image URL
                Text(
                  'Food Photograph URL (Optional)',
                  style: AppTypography.title(fontSize: 15, color: textColor),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: ValueKey('img_${activeSlot.slotId}_$_fieldSyncVersion'),
                  initialValue: activeSlot.imageUrl ?? '',
                  enabled: !activeSlot.isCompletedAndProtected,
                  onChanged: (val) =>
                      activeSlot.imageUrl = val.trim().isEmpty ? null : val.trim(),
                  decoration: const InputDecoration(
                    hintText: 'assets/images/idli.jpg or https://...',
                  ),
                ),
                const SizedBox(height: 16),

                // Optional Nutrition Targets
                Text(
                  'Nutrition Breakdown (Optional)',
                  style: AppTypography.title(fontSize: 15, color: textColor),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('cal_${activeSlot.slotId}_$_fieldSyncVersion'),
                        initialValue: activeSlot.calories?.toString() ?? '',
                        enabled: !activeSlot.isCompletedAndProtected,
                        keyboardType: TextInputType.number,
                        onChanged: (val) =>
                            activeSlot.calories = int.tryParse(val.trim()),
                        decoration: const InputDecoration(labelText: 'kcal'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('pro_${activeSlot.slotId}_$_fieldSyncVersion'),
                        initialValue: activeSlot.proteinGrams?.toString() ?? '',
                        enabled: !activeSlot.isCompletedAndProtected,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (val) =>
                            activeSlot.proteinGrams = double.tryParse(val.trim()),
                        decoration: const InputDecoration(labelText: 'Protein (g)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('carb_${activeSlot.slotId}_$_fieldSyncVersion'),
                        initialValue: activeSlot.carbsGrams?.toString() ?? '',
                        enabled: !activeSlot.isCompletedAndProtected,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (val) =>
                            activeSlot.carbsGrams = double.tryParse(val.trim()),
                        decoration: const InputDecoration(labelText: 'Carbs (g)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('fat_${activeSlot.slotId}_$_fieldSyncVersion'),
                        initialValue: activeSlot.fatsGrams?.toString() ?? '',
                        enabled: !activeSlot.isCompletedAndProtected,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (val) =>
                            activeSlot.fatsGrams = double.tryParse(val.trim()),
                        decoration: const InputDecoration(labelText: 'Fat (g)'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Actions: Save Draft & Publish
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: OutlinedButton(
                    onPressed: widget.isSaving
                        ? null
                        : () => widget.onSave(_slots, false),
                    child: const Text('Save Draft'),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: widget.isSaving
                        ? null
                        : () => widget.onSave(_slots, true),
                    child: widget.isSaving
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Publish Plan',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
