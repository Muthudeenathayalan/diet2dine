import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../models/clinical_recipe_model.dart';
import '../../models/meal_combo_models.dart';
import '../../models/meal_model.dart';

/// Dedicated Admin/Dietitian Custom Meal Combo Builder with live automatic
/// nutrition calculation, verified unit conversion checks, meal preview, and
/// draft/publish actions.
class CustomMealComboBuilder extends StatefulWidget {
  final String patientId;
  final String patientName;
  final List<ClinicalRecipeModel> recipes;
  final MealModel? initialMeal;
  final String? initialScheduledDate;
  final bool isSaving;
  final Future<void> Function(MealModel combo, String scheduledDate) onSaveDraft;
  final Future<void> Function(MealModel combo, String scheduledDate) onPublish;
  final VoidCallback? onOpenFoodLibrary;

  const CustomMealComboBuilder({
    super.key,
    required this.patientId,
    required this.patientName,
    required this.recipes,
    this.initialMeal,
    this.initialScheduledDate,
    this.isSaving = false,
    required this.onSaveDraft,
    required this.onPublish,
    this.onOpenFoodLibrary,
  });

  @override
  State<CustomMealComboBuilder> createState() => _CustomMealComboBuilderState();
}

class _CustomMealComboBuilderState extends State<CustomMealComboBuilder> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final Map<String, TextEditingController> _qtyControllers = {};

  late String _selectedCategory;
  late String _scheduledDate;
  late List<MealComboFoodItem> _items;
  bool _nameEditedManually = false;
  bool _timeEditedManually = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _initFromWidget();
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  void _initFromWidget() {
    final m = widget.initialMeal;
    _selectedCategory = m != null
        ? MealCategories.normalize(m.mealType)
        : MealCategories.breakfast;
    _scheduledDate = widget.initialScheduledDate ??
        DateFormat('yyyy-MM-dd').format(DateTime.now());
    _nameController.text =
        m != null && m.name.trim().isNotEmpty
            ? m.name
            : '${MealCategories.label(_selectedCategory)} Custom Combo';
    _timeController.text = m != null && m.time.trim().isNotEmpty
        ? m.time
        : MealCategories.defaultTime(_selectedCategory);
    _noteController.text = m?.dietitianNote ?? '';
    _items = List<MealComboFoodItem>.from(m?.foodItems ?? const []);
    _nameEditedManually = m != null && m.name.trim().isNotEmpty;
    _timeEditedManually = m != null && m.time.trim().isNotEmpty;

    for (final c in _qtyControllers.values) {
      c.dispose();
    }
    _qtyControllers.clear();
    for (final item in _items) {
      _qtyControllers[item.itemId] = TextEditingController(
        text: _formatNumber(item.quantity),
      );
    }
  }

  @override
  void didUpdateWidget(covariant CustomMealComboBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMeal?.mealId != widget.initialMeal?.mealId ||
        oldWidget.initialMeal?.version != widget.initialMeal?.version ||
        oldWidget.patientId != widget.patientId) {
      _initFromWidget();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _timeController.dispose();
    _noteController.dispose();
    for (final c in _qtyControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _formatNumber(double val) {
    if (val == val.roundToDouble()) return val.toInt().toString();
    return val.toStringAsFixed(1);
  }

  void _selectCategory(String category) {
    final normalized = MealCategories.normalize(category);
    setState(() {
      _selectedCategory = normalized;
      if (!_nameEditedManually) {
        _nameController.text =
            '${MealCategories.label(normalized)} Custom Combo';
      }
      if (!_timeEditedManually) {
        _timeController.text = MealCategories.defaultTime(normalized);
      }
    });
  }

  List<ClinicalRecipeModel> _filteredFoods() {
    final q = _searchController.text.trim().toLowerCase();
    final list = q.isEmpty
        ? widget.recipes
        : widget.recipes.where((r) {
            return r.name.toLowerCase().contains(q) ||
                r.category.toLowerCase().contains(q) ||
                r.dietType.toLowerCase().contains(q) ||
                r.ingredients.any((i) => i.toLowerCase().contains(q));
          }).toList();
    return list.take(12).toList();
  }

  void _addFoodItem(ClinicalRecipeModel recipe) {
    final refQty = recipe.effectiveReferenceQuantity;
    final refUnit = recipe.effectiveReferenceUnit;
    final itemId =
        '${recipe.id}_${DateTime.now().microsecondsSinceEpoch}_${_items.length}';

    final calc = FoodNutritionCalculator.calculate(
      selectedQuantity: refQty,
      selectedUnit: refUnit,
      referenceQuantity: refQty,
      referenceUnit: refUnit,
      caloriesPerRef: recipe.calories.toDouble(),
      proteinPerRef: recipe.protein,
      carbsPerRef: recipe.carbs,
      fatsPerRef: recipe.fat,
      hasVerifiedNutrition: recipe.hasVerifiedNutrition,
      unitConversions: recipe.unitConversions,
    );

    final newItem = MealComboFoodItem(
      itemId: itemId,
      foodId: recipe.id,
      name: recipe.name,
      quantity: refQty,
      unit: refUnit,
      calories: calc.calories,
      proteinGrams: calc.proteinGrams,
      carbsGrams: calc.carbsGrams,
      fatsGrams: calc.fatsGrams,
      hasVerifiedNutrition: calc.isVerified,
      referenceQuantity: refQty,
      referenceUnit: refUnit,
      caloriesPerRef: recipe.calories.toDouble(),
      proteinPerRef: recipe.protein,
      carbsPerRef: recipe.carbs,
      fatsPerRef: recipe.fat,
      unitConversions: Map<String, double>.from(recipe.unitConversions),
    );

    _qtyControllers[itemId] = TextEditingController(text: _formatNumber(refQty));
    setState(() {
      _items.add(newItem);
      _statusMessage = null;
    });
  }

  void _updateItemQuantity(int index, String rawQty) {
    final parsed = double.tryParse(rawQty.trim());
    if (parsed == null || parsed <= 0) {
      final item = _items[index];
      setState(() {
        _items[index] = item.copyWith(
          quantity: 0,
          calories: 0,
          proteinGrams: 0,
          carbsGrams: 0,
          fatsGrams: 0,
          hasVerifiedNutrition: false,
        );
      });
      return;
    }

    final item = _items[index];
    setState(() {
      _items[index] = item.recalculate(parsed, item.unit);
      _statusMessage = null;
    });
  }

  Future<void> _updateItemUnit(int index, String newUnit) async {
    final item = _items[index];
    final normalizedUnit = FoodMeasurementUnits.normalize(newUnit);
    final check = FoodNutritionCalculator.calculate(
      selectedQuantity: item.quantity > 0 ? item.quantity : 1,
      selectedUnit: normalizedUnit,
      referenceQuantity: item.referenceQuantity,
      referenceUnit: item.referenceUnit,
      caloriesPerRef: item.caloriesPerRef,
      proteinPerRef: item.proteinPerRef,
      carbsPerRef: item.carbsPerRef,
      fatsPerRef: item.fatsPerRef,
      hasVerifiedNutrition: item.caloriesPerRef >= 0 &&
          (item.caloriesPerRef > 0 ||
              item.proteinPerRef > 0 ||
              item.carbsPerRef > 0 ||
              item.fatsPerRef > 0),
      unitConversions: item.unitConversions,
    );

    if (check.needsReferenceConversion) {
      // Never invent a unit conversion — explicitly update state as unverified
      // and ask the dietitian for a verified reference weight/quantity.
      setState(() {
        _items[index] = item.recalculate(item.quantity, normalizedUnit);
        _statusMessage = check.missingReason;
      });
      await _promptForUnitConversion(index, normalizedUnit);
      return;
    }

    setState(() {
      _items[index] = item.recalculate(item.quantity, normalizedUnit);
      _statusMessage = null;
    });
  }

  Future<void> _promptForUnitConversion(int index, String targetUnit) async {
    final item = _items[index];
    final convCtrl = TextEditingController();
    final refShort = FoodMeasurementUnits.shortLabel(item.referenceUnit);
    final targetShort = FoodMeasurementUnits.shortLabel(targetUnit);

    final entered = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verified Unit Conversion Required'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'No verified conversion exists between "$targetShort" and "$refShort" for "${item.name}".',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            const Text(
              'Diet2Dine never invents unit weights. Enter the verified equivalent or switch back to a compatible unit.',
              style: TextStyle(fontSize: 12, color: AdminColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: convCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: InputDecoration(
                labelText: '1 $targetShort equals how many $refShort?',
                hintText: 'e.g. 45',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keep Unverified'),
          ),
          ElevatedButton(
            onPressed: () {
              final v = double.tryParse(convCtrl.text.trim());
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Apply Verified Conversion'),
          ),
        ],
      ),
    );

    convCtrl.dispose();
    if (entered != null && mounted && index < _items.length) {
      final current = _items[index];
      final updatedMap = Map<String, double>.from(current.unitConversions);
      updatedMap[targetUnit] = entered;
      setState(() {
        _items[index] = current
            .copyWith(unitConversions: updatedMap)
            .recalculate(current.quantity, targetUnit);
        _statusMessage = null;
      });
    }
  }

  void _removeItem(int index) {
    final removed = _items[index];
    _qtyControllers.remove(removed.itemId)?.dispose();
    setState(() {
      _items.removeAt(index);
      _statusMessage = null;
    });
  }

  MealModel _buildMealModel({required String status}) {
    final totals = MealComboNutritionTotals.fromItems(_items);
    final summaryPortion = _items
        .map((i) =>
            '${i.name} (${_formatNumber(i.quantity)} ${FoodMeasurementUnits.shortLabel(i.unit)})')
        .join(' + ');

    final existing = widget.initialMeal;
    final slotKey = existing?.mealId.isNotEmpty == true &&
            MealCategories.normalize(existing!.mealType) == _selectedCategory
        ? existing.mealId
        : _selectedCategory;

    return MealModel(
      mealId: slotKey,
      mealType: _selectedCategory,
      name: _nameController.text.trim().isNotEmpty
          ? _nameController.text.trim()
          : '${MealCategories.label(_selectedCategory)} Custom Combo',
      time: _timeController.text.trim().isNotEmpty
          ? _timeController.text.trim()
          : MealCategories.defaultTime(_selectedCategory),
      portion: summaryPortion.isNotEmpty ? summaryPortion : 'Custom combo',
      description: _items
          .map((i) =>
              '${i.name}: ${_formatNumber(i.quantity)} ${FoodMeasurementUnits.shortLabel(i.unit)}')
          .join(', '),
      instructions: _noteController.text.trim(),
      calories: totals.totalCalories,
      proteinGrams: totals.totalProtein,
      carbsGrams: totals.totalCarbs,
      fatsGrams: totals.totalFats,
      foodItems: List<MealComboFoodItem>.from(_items),
      status: status,
      version: existing?.version ?? 1,
      hasVerifiedNutrition: totals.allItemsVerified,
    );
  }

  Future<void> _showPreviewModal() async {
    if (_items.isEmpty) {
      setState(() {
        _statusMessage = 'Add at least one food item before previewing.';
      });
      return;
    }

    final totals = MealComboNutritionTotals.fromItems(_items);
    final previewMeal = _buildMealModel(status: 'published');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.visibility_rounded, color: AdminColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Admin Meal Combo Preview',
                style: AppTypography.serifHeading(fontSize: 20),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _previewHeaderRow('Patient', widget.patientName),
                _previewHeaderRow(
                  'Meal Category',
                  MealCategories.label(_selectedCategory),
                ),
                _previewHeaderRow(
                  'Combo Title',
                  previewMeal.name,
                ),
                _previewHeaderRow(
                  'Schedule',
                  '$_scheduledDate at ${previewMeal.time}',
                ),
                if (previewMeal.dietitianNote.isNotEmpty)
                  _previewHeaderRow('Clinical Note', previewMeal.dietitianNote),
                const Divider(height: 20),
                const Text(
                  'Selected Food Items & Individual Macros',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                ..._items.map((item) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AdminColors.backgroundLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: item.hasVerifiedNutrition
                            ? AdminColors.borderLight
                            : AdminColors.amber,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.name} — ${_formatNumber(item.quantity)} ${FoodMeasurementUnits.shortLabel(item.unit)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.hasVerifiedNutrition
                                    ? '${item.calories} kcal • P ${item.proteinGrams.toStringAsFixed(1)}g • C ${item.carbsGrams.toStringAsFixed(1)}g • F ${item.fatsGrams.toStringAsFixed(1)}g'
                                    : 'Missing verified nutrition or unit conversion',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: item.hasVerifiedNutrition
                                      ? AdminColors.textSecondary
                                      : AdminColors.amber,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AdminColors.secondarySoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdminColors.primaryLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Combo Nutrition',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AdminColors.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          _macroStat('Calories', '${totals.totalCalories} kcal'),
                          _macroStat('Protein',
                              '${totals.totalProtein.toStringAsFixed(1)} g'),
                          _macroStat(
                              'Carbs', '${totals.totalCarbs.toStringAsFixed(1)} g'),
                          _macroStat(
                              'Fats', '${totals.totalFats.toStringAsFixed(1)} g'),
                        ],
                      ),
                      if (!totals.allItemsVerified) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Warning: One or more items lack verified nutrition or unit conversion. Resolve before publishing as verified.',
                          style: TextStyle(
                            color: AdminColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Edit Combo'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: (!totals.allItemsVerified || widget.isSaving)
                ? null
                : () async {
                    Navigator.pop(ctx);
                    await widget.onPublish(previewMeal, _scheduledDate);
                  },
            icon: const Icon(Icons.publish_rounded, size: 18),
            label: const Text('Confirm & Assign Meal'),
          ),
        ],
      ),
    );
  }

  Widget _previewHeaderRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontSize: 12.5,
                color: AdminColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AdminColors.textLight,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _macroStat(String label, String val) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: AdminColors.textSecondary,
            ),
          ),
          Text(
            val,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AdminColors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totals = MealComboNutritionTotals.fromItems(_items);
    final searchResults = _filteredFoods();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdminColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AdminColors.borderLight, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              const Icon(Icons.restaurant_menu_rounded,
                  color: AdminColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Custom Meal Combo Builder',
                      style: AppTypography.serifHeading(
                        fontSize: 20,
                        color: AdminColors.textLight,
                      ),
                    ),
                    Text(
                      'Building meal combo for ${widget.patientName} • Auto-calculates verified macros & syncs directly to mobile app',
                      style: AppTypography.caption(
                        fontSize: 12,
                        color: AdminColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.onOpenFoodLibrary != null)
                OutlinedButton.icon(
                  onPressed: widget.onOpenFoodLibrary,
                  icon: const Icon(Icons.library_add_rounded, size: 16),
                  label: const Text('Manage Food Library'),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Category chips
          const Text(
            '1. Select Meal Category',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: MealCategories.all.map((cat) {
              final selected = _selectedCategory == cat;
              return ChoiceChip(
                label: Text(MealCategories.label(cat)),
                selected: selected,
                selectedColor: AdminColors.secondarySoft,
                labelStyle: TextStyle(
                  color: selected
                      ? AdminColors.primary
                      : AdminColors.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                onSelected: (_) => _selectCategory(cat),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Name, Date, Time, Note
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 260,
                child: TextField(
                  controller: _nameController,
                  onChanged: (_) => _nameEditedManually = true,
                  decoration: InputDecoration(
                    labelText: 'Combo Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: 170,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    final current =
                        DateTime.tryParse(_scheduledDate) ?? DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: current,
                      firstDate:
                          DateTime.now().subtract(const Duration(days: 7)),
                      lastDate: DateTime.now().add(const Duration(days: 90)),
                    );
                    if (picked != null) {
                      setState(() {
                        _scheduledDate =
                            DateFormat('yyyy-MM-dd').format(picked);
                      });
                    }
                  },
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(_scheduledDate),
                ),
              ),
              SizedBox(
                width: 150,
                child: TextField(
                  controller: _timeController,
                  onChanged: (_) => _timeEditedManually = true,
                  decoration: InputDecoration(
                    labelText: 'Scheduled Time',
                    hintText: '08:30 AM',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  controller: _noteController,
                  decoration: InputDecoration(
                    labelText: 'Clinical / Prep Note (optional)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 2. Search & Add Food Items
          const Text(
            '2. Search & Add Food Items from Food Library',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText:
                  'Search food (e.g. Idli, Brown Rice, Almond Milk, Oat)...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () => _searchController.clear(),
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            decoration: BoxDecoration(
              color: AdminColors.backgroundLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AdminColors.borderLight),
            ),
            child: searchResults.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: Text(
                        'No matching foods in library. Add custom food items in Food Library.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AdminColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: searchResults.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: AdminColors.borderLight),
                    itemBuilder: (_, idx) {
                      final recipe = searchResults[idx];
                      final refShort = FoodMeasurementUnits.shortLabel(
                          recipe.effectiveReferenceUnit);
                      final refQty =
                          _formatNumber(recipe.effectiveReferenceQuantity);
                      return ListTile(
                        dense: true,
                        title: Text(
                          recipe.name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${recipe.dietType} • Ref: $refQty $refShort • ${recipe.calories} kcal (P ${recipe.protein}g / C ${recipe.carbs}g / F ${recipe.fat}g)${recipe.hasVerifiedNutrition ? '' : ' • UNVERIFIED'}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: recipe.hasVerifiedNutrition
                                ? AdminColors.textSecondary
                                : AdminColors.amber,
                          ),
                        ),
                        trailing: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            minimumSize: const Size(0, 32),
                          ),
                          onPressed: () => _addFoodItem(recipe),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Add'),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 18),

          // 3. Selected Combo Items & Live Quantities
          Text(
            '3. Combo Items & Quantities (${_items.length})',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (_items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AdminColors.backgroundLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminColors.borderLight),
              ),
              child: const Text(
                'No food items added yet. Click "Add" next to any food above to start building your custom meal combo.',
                style: TextStyle(color: AdminColors.textSecondary),
              ),
            )
          else
            Column(
              children: List.generate(_items.length, (idx) {
                final item = _items[idx];
                final qtyCtrl = _qtyControllers.putIfAbsent(
                  item.itemId,
                  () => TextEditingController(
                      text: _formatNumber(item.quantity)),
                );
                final verifiedUnits = FoodNutritionCalculator.availableUnitsFor(
                  referenceUnit: item.referenceUnit,
                  unitConversions: item.unitConversions,
                );

                return Container(
                  key: ValueKey('combo_item_${item.itemId}'),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AdminColors.backgroundLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: item.hasVerifiedNutrition
                          ? AdminColors.borderLight
                          : AdminColors.amber,
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Reference: ${_formatNumber(item.referenceQuantity)} ${FoodMeasurementUnits.shortLabel(item.referenceUnit)} = ${item.caloriesPerRef.round()} kcal (P ${item.proteinPerRef}g, C ${item.carbsPerRef}g, F ${item.fatsPerRef}g)',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AdminColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove item from combo',
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: AdminColors.error),
                            onPressed: () => _removeItem(idx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 115,
                            child: TextField(
                              controller: qtyCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: InputDecoration(
                                labelText: 'Quantity',
                                isDense: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onChanged: (v) => _updateItemQuantity(idx, v),
                            ),
                          ),
                          SizedBox(
                            width: 215,
                            child: DropdownButtonFormField<String>(
                              initialValue: item.unit,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Measurement Unit',
                                isDense: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              items: FoodMeasurementUnits.all.map((u) {
                                final isVerifiedUnit =
                                    verifiedUnits.contains(u);
                                final label = FoodMeasurementUnits.displayLabel(u);
                                return DropdownMenuItem(
                                  value: u,
                                  child: Text(
                                    isVerifiedUnit
                                        ? label
                                        : '$label (add weight)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: isVerifiedUnit
                                          ? AdminColors.textLight
                                          : AdminColors.amber,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v != null) _updateItemUnit(idx, v);
                              },
                            ),
                          ),
                          if (item.hasVerifiedNutrition)
                            Wrap(
                              spacing: 6,
                              children: [
                                _itemMacroChip('${item.calories} kcal',
                                    const Color(0xFFEA580C)),
                                _itemMacroChip(
                                    'P ${item.proteinGrams.toStringAsFixed(1)}g',
                                    const Color(0xFF2563EB)),
                                _itemMacroChip(
                                    'C ${item.carbsGrams.toStringAsFixed(1)}g',
                                    const Color(0xFFD97706)),
                                _itemMacroChip(
                                    'F ${item.fatsGrams.toStringAsFixed(1)}g',
                                    const Color(0xFF7C3AED)),
                              ],
                            )
                          else
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _promptForUnitConversion(idx, item.unit),
                              icon: const Icon(Icons.warning_amber_rounded,
                                  color: AdminColors.amber, size: 16),
                              label: const Text(
                                'Needs conversion / quantity',
                                style: TextStyle(color: AdminColors.amber),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ),
          const SizedBox(height: 16),

          // 4. Total Combo Nutrition Summary Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: totals.allItemsVerified
                  ? AdminColors.secondarySoft
                  : const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: totals.allItemsVerified
                    ? AdminColors.primaryLight
                    : AdminColors.amber,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      totals.allItemsVerified
                          ? Icons.verified_rounded
                          : Icons.warning_amber_rounded,
                      color: totals.allItemsVerified
                          ? AdminColors.primary
                          : AdminColors.amber,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        totals.allItemsVerified
                            ? 'Live Calculated Combo Nutrition (Verified)'
                            : 'Incomplete / Unverified Combo Nutrition — Resolve Highlighted Items',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: totals.allItemsVerified
                              ? AdminColors.primary
                              : AdminColors.amber,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _macroStat('Total Calories', '${totals.totalCalories} kcal'),
                    _macroStat('Total Protein',
                        '${totals.totalProtein.toStringAsFixed(1)} g'),
                    _macroStat(
                        'Total Carbs', '${totals.totalCarbs.toStringAsFixed(1)} g'),
                    _macroStat(
                        'Total Fats', '${totals.totalFats.toStringAsFixed(1)} g'),
                  ],
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _statusMessage!,
                    style: const TextStyle(
                      color: AdminColors.error,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 5. Actions: Save Draft | Preview Combo | Assign & Publish
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: (_items.isEmpty || widget.isSaving)
                    ? null
                    : () async {
                        final draft = _buildMealModel(status: 'draft');
                        await widget.onSaveDraft(draft, _scheduledDate);
                      },
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('Save as Draft'),
              ),
              OutlinedButton.icon(
                onPressed: _items.isEmpty ? null : _showPreviewModal,
                icon: const Icon(Icons.visibility_rounded, size: 18),
                label: const Text('Preview Meal'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: (_items.isEmpty ||
                        !totals.allItemsVerified ||
                        widget.isSaving)
                    ? null
                    : _showPreviewModal,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(widget.isSaving
                    ? 'Publishing...'
                    : 'Review & Publish to Patient'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _itemMacroChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
