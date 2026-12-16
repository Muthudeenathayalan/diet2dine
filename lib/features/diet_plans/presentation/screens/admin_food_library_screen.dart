import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/food_image_avatar.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../data/food_image_catalog.dart';
import '../../data/indian_food_composition_data.dart';
import '../../data/micronutrients_reference_data.dart';
import '../../models/clinical_recipe_model.dart';
import '../../models/meal_combo_models.dart';
import '../../repositories/recipe_repository.dart';
import '../widgets/clinical_recipe_details_sheet.dart';

class AdminFoodLibraryScreen extends ConsumerStatefulWidget {
  const AdminFoodLibraryScreen({super.key});

  @override
  ConsumerState<AdminFoodLibraryScreen> createState() =>
      _AdminFoodLibraryScreenState();
}

class _AdminFoodLibraryScreenState
    extends ConsumerState<AdminFoodLibraryScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedCategory = 'All';
  String _selectedDiet = 'All';

  final List<String> _categories = [
    'All',
    'Food Combinations',
    'Juices & Infusions',
    'Infused-Detox water- Smoothies',
    'Chutneys',
    'Idli Dosa Batters',
    'South Indian',
    'Snacks & Sides',
    'Custom Clinical Formulations',
  ];

  static const List<
      ({
        String name,
        String category,
        String dietType,
        double refQty,
        String refUnit,
        String portion,
        int calories,
        double protein,
        double carbs,
        double fat,
        double fiber,
        Map<String, double> conversions,
        String ingredients,
      })> _libraryQuickPresets = [
    (
      name: 'ABC Beet-Carrot Juice',
      category: 'Juices & Infusions',
      dietType: 'Veg',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      portion: '1 glass (250 ml)',
      calories: 92,
      protein: 1.8,
      carbs: 21.0,
      fat: 0.3,
      fiber: 2.8,
      conversions: {'glass': 250, 'cups': 240, 'bowl': 250, 'katori': 150},
      ingredients: 'Apple (80g), Beetroot (70g), Carrot (80g), Ginger (5g)',
    ),
    (
      name: 'Ash Gourd / White Pumpkin Juice',
      category: 'Juices & Infusions',
      dietType: 'Veg',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      portion: '1 glass (250 ml)',
      calories: 32,
      protein: 0.9,
      carbs: 6.8,
      fat: 0.2,
      fiber: 1.6,
      conversions: {'glass': 250, 'cups': 240, 'bowl': 250, 'katori': 150},
      ingredients: 'Fresh Ash Gourd (220g), Mint Leaves, Lemon Drops, Black Pepper',
    ),
    (
      name: 'Amla Mint Immunity Juice',
      category: 'Juices & Infusions',
      dietType: 'Veg',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      portion: '1 glass (250 ml)',
      calories: 44,
      protein: 0.8,
      carbs: 9.8,
      fat: 0.2,
      fiber: 2.2,
      conversions: {'glass': 250, 'cups': 240, 'katori': 150, 'tablespoons': 15},
      ingredients: 'Indian Gooseberry (60g), Fresh Mint, Ginger, Rock Salt, Water',
    ),
    (
      name: 'Spinach Cucumber Green Juice',
      category: 'Juices & Infusions',
      dietType: 'Veg',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      portion: '1 glass (250 ml)',
      calories: 48,
      protein: 2.4,
      carbs: 8.6,
      fat: 0.4,
      fiber: 2.6,
      conversions: {'glass': 250, 'cups': 240, 'bowl': 250, 'katori': 150},
      ingredients: 'Spinach (60g), Cucumber (120g), Lemon, Mint, Chia (1 tsp)',
    ),
    (
      name: 'Spiced Buttermilk (Chaas)',
      category: 'Juices & Infusions',
      dietType: 'Veg',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      portion: '1 glass (250 ml)',
      calories: 65,
      protein: 3.4,
      carbs: 5.2,
      fat: 3.1,
      fiber: 0.2,
      conversions: {'glass': 250, 'cups': 240, 'katori': 150},
      ingredients: 'Low-fat Curd (80g), Water (170ml), Roasted Jeera, Curry Leaves',
    ),
    (
      name: 'Tender Coconut Water',
      category: 'Juices & Infusions',
      dietType: 'Veg',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      portion: '1 glass (250 ml)',
      calories: 48,
      protein: 1.7,
      carbs: 9.6,
      fat: 0.5,
      fiber: 2.5,
      conversions: {'glass': 250, 'cups': 240},
      ingredients: 'Fresh Tender Coconut Water (250 ml)',
    ),
    (
      name: 'Idli & Sambar Combination',
      category: 'Food Combinations',
      dietType: 'Veg',
      refQty: 1,
      refUnit: FoodMeasurementUnits.servings,
      portion: '2 Steamed Idli + 1 Katori Sambar',
      calories: 211,
      protein: 8.5,
      carbs: 37.6,
      fat: 2.8,
      fiber: 4.4,
      conversions: {'g': 0.004, 'pieces': 0.5, 'katori': 0.5},
      ingredients: 'Steamed Idli (2 pcs), Toor Dal Sambar (150 ml)',
    ),
    (
      name: 'Moong Khichdi & Curd Combination',
      category: 'Food Combinations',
      dietType: 'Veg',
      refQty: 250,
      refUnit: FoodMeasurementUnits.g,
      portion: '1 bowl (250 g) + 100g Curd',
      calories: 295,
      protein: 11.4,
      carbs: 48.0,
      fat: 5.8,
      fiber: 5.6,
      conversions: {'bowl': 250, 'cups': 240, 'katori': 150},
      ingredients: 'Yellow Moong Dal (40g), Hand-Pounded Rice (50g), Ghee (1 tsp), Curd',
    ),
    (
      name: 'Whole Wheat Chapati & Dal Combination',
      category: 'Food Combinations',
      dietType: 'Veg',
      refQty: 1,
      refUnit: FoodMeasurementUnits.servings,
      portion: '2 Phulka + 1 Katori Dal',
      calories: 270,
      protein: 11.2,
      carbs: 45.0,
      fat: 4.5,
      fiber: 6.8,
      conversions: {'g': 0.0045, 'bowl': 1.0, 'katori': 0.6},
      ingredients: 'Whole Wheat Phulka (2 pcs), Cooked Moong/Toor Dal (150 ml)',
    ),
    (
      name: 'Ragi Vegetable Pongal Combination',
      category: 'Food Combinations',
      dietType: 'Veg',
      refQty: 250,
      refUnit: FoodMeasurementUnits.g,
      portion: '1 bowl (250 g)',
      calories: 268,
      protein: 9.2,
      carbs: 44.5,
      fat: 5.2,
      fiber: 6.4,
      conversions: {'bowl': 250, 'cups': 240, 'katori': 150},
      ingredients: 'Finger Millet Ragi (45g), Moong Dal (30g), Black Pepper, Ghee, Curry Leaves',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ClinicalRecipeModel> _filterRecipes(List<ClinicalRecipeModel> all) {
    final query = _searchController.text.trim().toLowerCase();
    return all.where((r) {
      final matchesQuery = query.isEmpty ||
          r.name.toLowerCase().contains(query) ||
          r.category.toLowerCase().contains(query) ||
          r.ingredients.any((i) => i.toLowerCase().contains(query)) ||
          r.tags.any((t) => t.toLowerCase().contains(query));

      final matchesCategory = _selectedCategory == 'All' ||
          r.category.toLowerCase().contains(_selectedCategory.toLowerCase());

      final matchesDiet = _selectedDiet == 'All' ||
          r.dietType.toLowerCase() == _selectedDiet.toLowerCase();

      return matchesQuery && matchesCategory && matchesDiet;
    }).toList();
  }

  void _applyFilter() {
    if (mounted) setState(() {});
  }

  void _showAddFoodDialog() => _showFoodNutritionDialog();

  Future<void> _showFoodNutritionDialog({ClinicalRecipeModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final portionCtrl =
        TextEditingController(text: existing?.portion ?? '100 g');
    final refQtyCtrl = TextEditingController(
      text: (existing?.effectiveReferenceQuantity ?? 100).toString(),
    );
    String refUnit = existing?.effectiveReferenceUnit ?? FoodMeasurementUnits.g;
    final calCtrl =
        TextEditingController(text: (existing?.calories ?? 250).toString());
    final proCtrl =
        TextEditingController(text: (existing?.protein ?? 10).toString());
    final carbCtrl =
        TextEditingController(text: (existing?.carbs ?? 35).toString());
    final fatCtrl =
        TextEditingController(text: (existing?.fat ?? 6).toString());
    final fiberCtrl =
        TextEditingController(text: (existing?.fiber ?? 4).toString());
    final ingCtrl = TextEditingController(
      text: existing != null ? existing.ingredients.join(', ') : '',
    );
    String dietType = existing?.dietType.isNotEmpty == true
        ? existing!.dietType
        : 'Veg';
    String category = existing?.category.isNotEmpty == true
        ? existing!.category
        : 'Food Combinations';
    double testQty = existing?.effectiveReferenceQuantity ?? 1;
    String testUnit = existing?.effectiveReferenceUnit ?? FoodMeasurementUnits.g;
    final testQtyCtrl = TextEditingController(
      text: testQty == testQty.roundToDouble()
          ? testQty.toInt().toString()
          : testQty.toString(),
    );
    String? selectedImageUrl = existing?.imageUrl ??
        FoodImageCatalog.resolve(
          foodId: existing?.id,
          foodName: existing?.name,
          category: category,
        );
    final customImageCtrl = TextEditingController(text: selectedImageUrl ?? '');
    bool isVerified = existing?.isNutritionVerified ?? true;
    final conversions = Map<String, double>.from(existing?.unitConversions ?? {});
    String newConvUnit = FoodMeasurementUnits.all.firstWhere(
      (u) => u != refUnit,
      orElse: () => FoodMeasurementUnits.pieces,
    );
    final newConvValueCtrl = TextEditingController();
    const microKeys = [
      'Iron (mg)',
      'Calcium (mg)',
      'Vitamin C (mg)',
      'Potassium (mg)',
      'Folate (mcg)',
      'Vitamin D (IU)',
      'Zinc (mg)',
      'Sodium (mg)',
    ];
    final microCtrls = <String, TextEditingController>{
      for (final k in microKeys)
        k: TextEditingController(
          text: existing?.micronutrients[k] != null &&
                  existing!.micronutrients[k]! > 0
              ? existing.micronutrients[k]!.toString()
              : '',
        ),
    };
    bool showMicronutrients = existing?.showMicronutrients ?? false;
    bool isUploadingImage = false;
    bool isSaving = false;
    String? errorMsg;

    try {
      await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null
                ? 'Add Clinical Food / Recipe'
                : 'Edit Verified Nutrition — ${existing.name}',
            style: AppTypography.serifHeading(fontSize: 20),
          ),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (existing == null) ...[
                    const Text(
                      'Quick-Fill Presets (Food Combinations & Juices)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _libraryQuickPresets.map((preset) {
                        return ActionChip(
                          label: Text(
                            preset.name,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () {
                            setDialogState(() {
                              nameCtrl.text = preset.name;
                              category = preset.category;
                              dietType = preset.dietType;
                              refUnit = preset.refUnit;
                              refQtyCtrl.text =
                                  preset.refQty == preset.refQty.roundToDouble()
                                      ? preset.refQty.toInt().toString()
                                      : preset.refQty.toString();
                              portionCtrl.text = preset.portion;
                              calCtrl.text = '${preset.calories}';
                              proCtrl.text = '${preset.protein}';
                              carbCtrl.text = '${preset.carbs}';
                              fatCtrl.text = '${preset.fat}';
                              fiberCtrl.text = '${preset.fiber}';
                              ingCtrl.text = preset.ingredients;
                              conversions
                                ..clear()
                                ..addAll(preset.conversions);
                              isVerified = true;
                              testUnit = FoodMeasurementUnits.all.firstWhere(
                                (u) =>
                                    preset.conversions.containsKey(u) ||
                                    u == preset.refUnit,
                                orElse: () => preset.refUnit,
                              );
                              testQty = 1;
                              testQtyCtrl.text = '1';
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: nameCtrl,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Food Combination / Juice Name',
                      hintText: 'e.g. ABC Beet-Carrot Juice or Idli & Sambar',
                    ),
                  ),
                  Builder(
                    builder: (_) {
                      final q = nameCtrl.text.trim();
                      if (q.length < 2) return const SizedBox.shrink();
                      final matches =
                          IndianFoodCompositionData.search(q, limit: 5);
                      if (matches.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: matches.map((entry) {
                            return ActionChip(
                              label: Text(
                                'Auto-fill (100g): ${entry.dishName} (${entry.caloriesPer100g.round()} kcal)',
                                style: const TextStyle(fontSize: 11),
                              ),
                              onPressed: () {
                                setDialogState(() {
                                  nameCtrl.text = entry.dishName;
                                  refUnit = FoodMeasurementUnits.g;
                                  refQtyCtrl.text = '100';
                                  portionCtrl.text = '100 g';
                                  calCtrl.text =
                                      '${entry.caloriesPer100g.round()}';
                                  proCtrl.text =
                                      entry.proteinPer100g.toStringAsFixed(1);
                                  carbCtrl.text =
                                      entry.carbsPer100g.toStringAsFixed(1);
                                  fatCtrl.text =
                                      entry.fatsPer100g.toStringAsFixed(1);
                                  fiberCtrl.text =
                                      entry.fibrePer100g.toStringAsFixed(1);
                                  microCtrls['Iron (mg)']?.text =
                                      entry.ironMgPer100g.toStringAsFixed(1);
                                  microCtrls['Calcium (mg)']?.text =
                                      entry.calciumMgPer100g.toStringAsFixed(1);
                                  microCtrls['Sodium (mg)']?.text =
                                      entry.sodiumMgPer100g.toStringAsFixed(1);
                                  if (entry.vitaminCMgPer100g != null) {
                                    microCtrls['Vitamin C (mg)']?.text = entry
                                        .vitaminCMgPer100g!
                                        .toStringAsFixed(1);
                                  }
                                  if (entry.folateMcgPer100g != null) {
                                    microCtrls['Folate (mcg)']?.text = entry
                                        .folateMcgPer100g!
                                        .toStringAsFixed(1);
                                  }
                                  testUnit = FoodMeasurementUnits.g;
                                  testQty = 100;
                                  testQtyCtrl.text = '100';
                                });
                              },
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _categories
                            .where((c) => c != 'All')
                            .contains(category)
                        ? category
                        : 'Custom Clinical Formulations',
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categories
                        .where((c) => c != 'All')
                        .map(
                          (c) => DropdownMenuItem(value: c, child: Text(c)),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: refQtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Reference Qty',
                            hintText: '100',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: refUnit,
                          decoration:
                              const InputDecoration(labelText: 'Reference Unit'),
                          items: FoodMeasurementUnits.all
                              .map((u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(
                                        FoodMeasurementUnits.displayLabel(u)),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDialogState(() {
                                refUnit = v;
                                if (newConvUnit == v) {
                                  newConvUnit = FoodMeasurementUnits.all
                                      .firstWhere(
                                    (u) => u != v,
                                    orElse: () => FoodMeasurementUnits.pieces,
                                  );
                                }
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: ['Veg', 'Non-Veg', 'Eggetarian']
                                  .contains(dietType)
                              ? dietType
                              : 'Veg',
                          decoration:
                              const InputDecoration(labelText: 'Diet Type'),
                          items: ['Veg', 'Non-Veg', 'Eggetarian']
                              .map((d) =>
                                  DropdownMenuItem(value: d, child: Text(d)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDialogState(() => dietType = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: portionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Default Display Portion',
                      hintText: 'e.g. 2 pieces or 100 g',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Nutrition per ${refQtyCtrl.text.trim().isEmpty ? '?' : refQtyCtrl.text.trim()} ${FoodMeasurementUnits.shortLabel(refUnit)}:',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AdminColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: calCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (_) => setDialogState(() {}),
                          decoration: const InputDecoration(
                              labelText: 'Calories (kcal)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: proCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (_) => setDialogState(() {}),
                          decoration:
                              const InputDecoration(labelText: 'Protein (g)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: carbCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (_) => setDialogState(() {}),
                          decoration:
                              const InputDecoration(labelText: 'Carbs (g)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: fatCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (_) => setDialogState(() {}),
                          decoration:
                              const InputDecoration(labelText: 'Fat (g)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: fiberCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (_) => setDialogState(() {}),
                          decoration:
                              const InputDecoration(labelText: 'Fiber (g)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (_) {
                      final refQtyVal =
                          double.tryParse(refQtyCtrl.text.trim()) ?? 100.0;
                      final calsVal =
                          double.tryParse(calCtrl.text.trim()) ?? 0.0;
                      final proVal = double.tryParse(proCtrl.text.trim()) ?? 0.0;
                      final carbVal =
                          double.tryParse(carbCtrl.text.trim()) ?? 0.0;
                      final fatVal = double.tryParse(fatCtrl.text.trim()) ?? 0.0;
                      final fiberVal =
                          double.tryParse(fiberCtrl.text.trim()) ?? 0.0;
                      final availableUnits =
                          FoodNutritionCalculator.availableUnitsFor(
                        referenceUnit: refUnit,
                        unitConversions: conversions,
                      );
                      final effectiveTestUnit = availableUnits.contains(testUnit)
                          ? testUnit
                          : availableUnits.first;
                      final testQtyVal =
                          double.tryParse(testQtyCtrl.text.trim()) ?? 1.0;
                      final preview = FoodNutritionCalculator.calculate(
                        selectedQuantity: testQtyVal,
                        selectedUnit: effectiveTestUnit,
                        referenceQuantity: refQtyVal,
                        referenceUnit: refUnit,
                        caloriesPerRef: calsVal,
                        proteinPerRef: proVal,
                        carbsPerRef: carbVal,
                        fatsPerRef: fatVal,
                        fiberPerRef: fiberVal,
                        hasVerifiedNutrition: isVerified,
                        unitConversions: conversions,
                      );
                      final baseMacroScale = preview.isVerified
                          ? (preview.multiplier ??
                              (calsVal > 0 ? preview.calories / calsVal : 1.0))
                          : 1.0;
                      final enteredMicroBadges = <({String label, String value})>[];
                      microCtrls.forEach((k, ctrl) {
                        final raw = double.tryParse(ctrl.text.trim());
                        if (raw != null && raw > 0) {
                          final scaled = ((raw * baseMacroScale) * 10).round() / 10.0;
                          final parts = k.split(' (');
                          final label = parts.first;
                          final unit = parts.length > 1
                              ? parts[1].replaceAll(')', '')
                              : '';
                          enteredMicroBadges.add((
                            label: label,
                            value: unit.isEmpty ? '$scaled' : '$scaled $unit',
                          ));
                        }
                      });
                      final microProfile = enteredMicroBadges.isEmpty
                          ? MicronutrientsReferenceData.resolveForFoodName(
                              nameCtrl.text,
                            )?.scaled(baseMacroScale)
                          : null;

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AdminColors.primary.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AdminColors.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Live Measurement Nutrient Preview',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AdminColors.primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: testQtyCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    decoration: const InputDecoration(
                                      labelText: 'Test Qty',
                                      isDense: true,
                                    ),
                                    onChanged: (_) => setDialogState(() {}),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: DropdownButtonFormField<String>(
                                    initialValue: effectiveTestUnit,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Test Unit',
                                      isDense: true,
                                    ),
                                    items: availableUnits
                                        .map(
                                          (u) => DropdownMenuItem(
                                            value: u,
                                            child: Text(
                                              FoodMeasurementUnits.displayLabel(
                                                  u),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) {
                                      if (v != null) {
                                        setDialogState(() => testUnit = v);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              preview.isVerified
                                  ? '${preview.calories} kcal • P ${preview.proteinGrams}g • C ${preview.carbsGrams}g • F ${preview.fatsGrams}g • Fiber ${preview.fiberGrams}g'
                                  : (preview.missingReason ??
                                      'Add a unit conversion to preview this unit.'),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (enteredMicroBadges.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: enteredMicroBadges
                                    .map(
                                      (b) => Chip(
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          '${b.label}: ${b.value}',
                                          style: const TextStyle(fontSize: 10.5),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ] else if (microProfile != null &&
                                microProfile.nonEmptyBadges.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: microProfile.nonEmptyBadges
                                    .map(
                                      (b) => Chip(
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          '${b.label}: ${b.value}',
                                          style: const TextStyle(fontSize: 10.5),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: isVerified,
                    title: const Text(
                      'Mark nutrition data as verified',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Unverified items are clearly flagged inside combo totals.',
                      style: TextStyle(fontSize: 11.5),
                    ),
                    onChanged: (v) => setDialogState(() => isVerified = v),
                  ),
                  const Divider(height: 20),
                  const Text(
                    'Verified Unit Conversions (optional)',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Only convert between weight/volume/household units when verified here.',
                    style: TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: FoodMeasurementUnits.all
                                  .where((u) => u != refUnit)
                                  .contains(newConvUnit)
                              ? newConvUnit
                              : FoodMeasurementUnits.all.firstWhere(
                                  (u) => u != refUnit,
                                  orElse: () => FoodMeasurementUnits.pieces,
                                ),
                          decoration:
                              const InputDecoration(labelText: '1 unit of...'),
                          items: FoodMeasurementUnits.all
                              .where((u) => u != refUnit)
                              .map((u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(
                                      FoodMeasurementUnits.displayLabel(u),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDialogState(() => newConvUnit = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: newConvValueCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText:
                                'Equals (${FoodMeasurementUnits.shortLabel(refUnit)})',
                            hintText: 'e.g. 45',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          final val =
                              double.tryParse(newConvValueCtrl.text.trim());
                          if (val == null || val <= 0) return;
                          setDialogState(() {
                            conversions[newConvUnit] = val;
                            newConvValueCtrl.clear();
                          });
                        },
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  if (conversions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: conversions.entries.map((entry) {
                        return Chip(
                          label: Text(
                            '1 ${FoodMeasurementUnits.shortLabel(entry.key)} = ${entry.value} ${FoodMeasurementUnits.shortLabel(refUnit)}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          onDeleted: () => setDialogState(() {
                            conversions.remove(entry.key);
                          }),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: ingCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Ingredients (comma separated)',
                      hintText: 'Moong sprouts, cucumber, lemon, salt',
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Assigned Food Image (Syncs automatically to Mobile App)',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 68,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: FoodImageCatalog.libraryOptions.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) {
                        final opt = FoodImageCatalog.libraryOptions[idx];
                        final isSel = selectedImageUrl == opt.assetPath;
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => setDialogState(() {
                            selectedImageUrl = opt.assetPath;
                            customImageCtrl.text = opt.assetPath;
                          }),
                          child: Container(
                            width: 66,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isSel
                                  ? AdminColors.secondarySoft
                                  : AdminColors.background,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSel
                                    ? AdminColors.primary
                                    : AdminColors.border,
                                width: isSel ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                FoodImageAvatar(
                                  imageUrl: opt.assetPath,
                                  foodName: opt.label,
                                  size: 38,
                                  borderRadius: 6,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  opt.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 9),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      FoodImageAvatar(
                        imageUrl: selectedImageUrl,
                        foodName: nameCtrl.text.isEmpty ? 'Food' : nameCtrl.text,
                        size: 48,
                        borderRadius: 10,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: customImageCtrl,
                          decoration: const InputDecoration(
                            labelText:
                                'Image Asset Path / Valid HTTPS URL (Optional)',
                            hintText: 'assets/images/idli.jpg or https://...',
                          ),
                          onChanged: (v) => setDialogState(() {
                            selectedImageUrl =
                                v.trim().isEmpty ? null : v.trim();
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: isUploadingImage
                            ? null
                            : () async {
                                final file = await FilePicker.pickFile(
                                  type: FileType.image,
                                );
                                if (file == null) {
                                  return;
                                }
                                final Uint8List bytes =
                                    await file.readAsBytes();
                                if (bytes.isEmpty) {
                                  setDialogState(() {
                                    errorMsg =
                                        'Could not read image bytes from device.';
                                  });
                                  return;
                                }
                                if (bytes.length >= 10 * 1024 * 1024) {
                                  setDialogState(() {
                                    errorMsg =
                                        'Image must be smaller than 10 MB.';
                                  });
                                  return;
                                }
                                setDialogState(() {
                                  isUploadingImage = true;
                                  errorMsg = null;
                                });
                                try {
                                  final lower = file.name.toLowerCase();
                                  final mime = lower.endsWith('.png')
                                      ? 'image/png'
                                      : (lower.endsWith('.webp')
                                          ? 'image/webp'
                                          : 'image/jpeg');
                                  final safeName = file.name.replaceAll(
                                    RegExp(r'[^a-zA-Z0-9._-]'),
                                    '_',
                                  );
                                  String url;
                                  if (FirebaseConfig.canUseCloudStorage) {
                                    try {
                                      final storageRef = FirebaseStorage
                                          .instance
                                          .ref()
                                          .child(
                                            'recipes/${DateTime.now().millisecondsSinceEpoch}_$safeName',
                                          );
                                      await storageRef.putData(
                                        bytes,
                                        SettableMetadata(contentType: mime),
                                      );
                                      url = await storageRef.getDownloadURL();
                                    } catch (_) {
                                      if (bytes.length <= 500 * 1024) {
                                        url =
                                            'data:$mime;base64,${base64Encode(bytes)}';
                                      } else {
                                        rethrow;
                                      }
                                    }
                                  } else if (bytes.length <= 500 * 1024) {
                                    url =
                                        'data:$mime;base64,${base64Encode(bytes)}';
                                  } else {
                                    throw Exception(
                                      'Image exceeds 500 KB inline limit while Storage is disabled.',
                                    );
                                  }
                                  if (!ctx.mounted) return;
                                  setDialogState(() {
                                    selectedImageUrl = url;
                                    customImageCtrl.text = url;
                                    isUploadingImage = false;
                                  });
                                } catch (e) {
                                  if (!ctx.mounted) return;
                                  setDialogState(() {
                                    isUploadingImage = false;
                                    errorMsg = 'Image upload failed: $e';
                                  });
                                }
                              },
                        icon: isUploadingImage
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.upload_file_rounded, size: 16),
                        label: Text(
                          isUploadingImage ? 'Uploading...' : 'Upload Image',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AdminColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AdminColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Micronutrients (Optional)',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Visible to users only when enabled and values are set.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AdminColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: showMicronutrients,
                              activeThumbColor: AdminColors.primary,
                              onChanged: (v) => setDialogState(
                                () => showMicronutrients = v,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: microKeys.map((k) {
                            return SizedBox(
                              width: 116,
                              child: TextField(
                                controller: microCtrls[k],
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: InputDecoration(
                                  labelText: k,
                                  isDense: true,
                                ),
                                onChanged: (v) {
                                  final parsed = double.tryParse(v.trim());
                                  if (parsed != null &&
                                      parsed > 0 &&
                                      !showMicronutrients) {
                                    setDialogState(
                                      () => showMicronutrients = true,
                                    );
                                  }
                                },
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorMsg!,
                      style:
                          const TextStyle(color: AdminColors.error, fontSize: 12.5),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final recipeName = nameCtrl.text.trim();
                      if (recipeName.isEmpty) {
                        setDialogState(() {
                          errorMsg = 'Please enter a recipe or dish name.';
                        });
                        return;
                      }
                      final cals = int.tryParse(calCtrl.text.trim()) ??
                          double.tryParse(calCtrl.text.trim())?.round();
                      final refQty = double.tryParse(refQtyCtrl.text.trim());
                      if (cals == null || cals < 0) {
                        setDialogState(() {
                          errorMsg = 'Please enter valid non-negative calories.';
                        });
                        return;
                      }
                      if (refQty == null || refQty <= 0) {
                        setDialogState(() {
                          errorMsg = 'Reference quantity must be greater than 0.';
                        });
                        return;
                      }

                      setDialogState(() {
                        isSaving = true;
                        errorMsg = null;
                      });

                      try {
                        final base = existing ??
                            ClinicalRecipeModel(
                              id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                              name: recipeName,
                              category: category,
                              subCategory: 'Dietitian Custom Addition',
                              dietType: dietType,
                              calories: cals,
                              protein:
                                  double.tryParse(proCtrl.text.trim()) ?? 0.0,
                              carbs:
                                  double.tryParse(carbCtrl.text.trim()) ?? 0.0,
                              fat: double.tryParse(fatCtrl.text.trim()) ?? 0.0,
                              fiber:
                                  double.tryParse(fiberCtrl.text.trim()) ?? 0.0,
                              portion: portionCtrl.text.trim().isNotEmpty
                                  ? portionCtrl.text.trim()
                                  : '$refQty ${FoodMeasurementUnits.shortLabel(refUnit)}',
                              mealSlots: const [
                                'breakfast',
                                'lunch',
                                'dinner',
                                'snacks'
                              ],
                              ingredients: const [],
                              preparationSteps: const [
                                'Prepared per dietitian formulation protocol.'
                              ],
                              tags: [dietType, 'Clinical Recipe'],
                            );
                        final parsedMicronutrients = <String, double>{};
                        microCtrls.forEach((k, ctrl) {
                          final v = double.tryParse(ctrl.text.trim());
                          if (v != null && v > 0) {
                            parsedMicronutrients[k] = v;
                          }
                        });
                        final savedRecipe = ClinicalRecipeModel(
                          id: base.id,
                          name: recipeName,
                          category: category,
                          subCategory: base.subCategory,
                          dietType: dietType,
                          calories: cals,
                          protein: double.tryParse(proCtrl.text.trim()) ?? 0.0,
                          carbs: double.tryParse(carbCtrl.text.trim()) ?? 0.0,
                          fat: double.tryParse(fatCtrl.text.trim()) ?? 0.0,
                          fiber: double.tryParse(fiberCtrl.text.trim()) ?? 0.0,
                          portion: portionCtrl.text.trim().isNotEmpty
                              ? portionCtrl.text.trim()
                              : '$refQty ${FoodMeasurementUnits.shortLabel(refUnit)}',
                          mealSlots: base.mealSlots,
                          ingredients: ingCtrl.text
                              .split(',')
                              .map((s) => s.trim())
                              .where((s) => s.isNotEmpty)
                              .toList(),
                          preparationSteps: base.preparationSteps,
                          tags: base.tags,
                          imageUrl: selectedImageUrl ?? base.imageUrl,
                          referenceQuantity: refQty,
                          referenceUnit: refUnit,
                          unitConversions: conversions,
                          isNutritionVerified: isVerified,
                          micronutrients: parsedMicronutrients,
                          showMicronutrients:
                              showMicronutrients && parsedMicronutrients.isNotEmpty,
                        );

                        final uid = ref.read(authStateProvider).value?.uid;
                        await ref
                            .read(recipeRepositoryProvider)
                            .saveRecipe(savedRecipe, updatedBy: uid);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Saved "${savedRecipe.name}" (${savedRecipe.effectiveReferenceQuantity} ${FoodMeasurementUnits.shortLabel(savedRecipe.effectiveReferenceUnit)}) to Cloud Library.',
                              ),
                              backgroundColor: AdminColors.primary,
                            ),
                          );
                        }
                      } catch (e) {
                        if (!ctx.mounted) return;
                        setDialogState(() {
                          isSaving = false;
                          errorMsg = 'Failed to save recipe: $e';
                        });
                      }
                    },
              child: Text(isSaving ? 'Saving...' : 'Save Nutrition & Units'),
            ),
          ],
        ),
      ),
    );
    } finally {
      nameCtrl.dispose();
      portionCtrl.dispose();
      refQtyCtrl.dispose();
      calCtrl.dispose();
      proCtrl.dispose();
      carbCtrl.dispose();
      fatCtrl.dispose();
      fiberCtrl.dispose();
      ingCtrl.dispose();
      customImageCtrl.dispose();
      newConvValueCtrl.dispose();
      testQtyCtrl.dispose();
      for (final c in microCtrls.values) {
        c.dispose();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final allRecipes =
        ref.watch(cloudCustomRecipesProvider).value ??
            const <ClinicalRecipeModel>[];
    final filteredRecipes = _filterRecipes(allRecipes);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AdminColors.surfaceDark : AdminColors.surfaceLight;
    final borderColor = isDark ? AdminColors.borderDark : AdminColors.borderLight;
    final textColor = isDark ? AdminColors.textDark : AdminColors.textLight;
    final secondaryTextColor =
        isDark ? AdminColors.secondaryTextDark : AdminColors.secondaryTextLight;

    return Scaffold(
      backgroundColor:
          isDark ? AdminColors.backgroundDark : AdminColors.backgroundLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Title & Add Button Row
                  LayoutBuilder(
                    builder: (context, bounds) {
                      final titleCol = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Clinical Recipe & Food Library',
                            style: AppTypography.serifHeading(
                              fontSize: 26,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Clinician-formulated recipes with authentic South Indian & clinical macro breakdowns.',
                            style: AppTypography.caption(
                              fontSize: 14,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      );
                      final addBtn = ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _showAddFoodDialog,
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: const Text(
                          'Add Custom Recipe',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      );
                      if (bounds.maxWidth < 720) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            titleCol,
                            const SizedBox(height: 12),
                            Align(alignment: Alignment.centerLeft, child: addBtn),
                          ],
                        );
                      }
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/images/foods/veg_salad.jpg',
                              width: 58,
                              height: 58,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(child: titleCol),
                          const SizedBox(width: 16),
                          addBtn,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // Search Bar
                  Container(
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                      boxShadow: AdminColors.cardShadow,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText:
                            'Search recipes, ingredients, nutrients (e.g. Idli, Fenugreek, High Protein)...',
                        hintStyle: TextStyle(color: secondaryTextColor, fontSize: 14),
                        icon: const Icon(Icons.search_rounded, color: AdminColors.primary),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  _applyFilter();
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Category Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ..._categories.map((cat) {
                          final isSelected = _selectedCategory == cat;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(cat),
                              selected: isSelected,
                              onSelected: (_) {
                                setState(() {
                                  _selectedCategory = cat;
                                  _applyFilter();
                                });
                              },
                              selectedColor:
                                  AdminColors.primary.withValues(alpha: 0.15),
                              checkmarkColor: AdminColors.primary,
                              labelStyle: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected ? AdminColors.primary : textColor,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color: isSelected
                                      ? AdminColors.primary
                                      : borderColor,
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(width: 8),
                        // Diet Type Filter
                        ...['All', 'Veg', 'Non-Veg'].map((diet) {
                          final isSelected = _selectedDiet == diet;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(diet == 'All' ? 'All Diets' : diet),
                              selected: isSelected,
                              onSelected: (_) {
                                setState(() {
                                  _selectedDiet = diet;
                                  _applyFilter();
                                });
                              },
                              selectedColor:
                                  const Color(0xFF10B981).withValues(alpha: 0.15),
                              checkmarkColor: const Color(0xFF10B981),
                              labelStyle: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? const Color(0xFF059669)
                                    : textColor,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color: isSelected
                                      ? const Color(0xFF10B981)
                                      : borderColor,
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Results Counter
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text(
                        'Showing ${filteredRecipes.length} of ${allRecipes.length} clinical formulations',
                        style: AppTypography.caption(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: secondaryTextColor,
                        ),
                      ),
                      Text(
                        'Tap any recipe to inspect full clinical protocol',
                        style: AppTypography.caption(
                          fontSize: 12,
                          color: AdminColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Recipes Grid / List
                  if (filteredRecipes.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(40),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.search_off_rounded,
                              size: 48, color: secondaryTextColor),
                          const SizedBox(height: 12),
                          Text(
                            allRecipes.isEmpty
                                ? 'No custom foods created yet.'
                                : 'No clinical recipes matched your criteria.',
                            style: AppTypography.title(fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            allRecipes.isEmpty
                                ? 'Create Food Combinations, Juices & Infusions, or your own formulations with measurement unit auto-calculation.'
                                : 'Try clearing the filters or adding a custom formulation.',
                            textAlign: TextAlign.center,
                            style: AppTypography.caption(fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  else
                    ...filteredRecipes.map((recipe) {
                      final isVeg = recipe.dietType == 'Veg';
                      final dietColor = isVeg
                          ? const Color(0xFF10B981)
                          : const Color(0xFFDC2626);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor, width: 1.1),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                  alpha: isDark ? 0.2 : 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              ClinicalRecipeDetailsSheet.show(
                                context,
                                recipe: recipe,
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Leading Dish Photography Thumbnail
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      width: 64,
                                      height: 64,
                                      decoration: BoxDecoration(
                                        color: dietColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: dietColor.withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: recipe.resolvedImage.startsWith('http')
                                          ? Image.network(
                                              recipe.resolvedImage,
                                              width: 64,
                                              height: 64,
                                              cacheWidth: 160,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) => Center(
                                                child: Icon(
                                                  Icons.restaurant_rounded,
                                                  color: dietColor,
                                                  size: 28,
                                                ),
                                              ),
                                            )
                                          : Image.asset(
                                              recipe.resolvedImage,
                                              width: 64,
                                              height: 64,
                                              cacheWidth: 160,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) => Center(
                                                child: Icon(
                                                  Icons.restaurant_rounded,
                                                  color: dietColor,
                                                  size: 28,
                                                ),
                                              ),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),

                                  // Center Recipe Details
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                recipe.cleanTitle,
                                                style: AppTypography.title(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: textColor,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: dietColor.withValues(
                                                    alpha: 0.1),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                recipe.dietType,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: dietColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Category: ${recipe.category} • Ref: ${recipe.effectiveReferenceQuantity % 1 == 0 ? recipe.effectiveReferenceQuantity.toInt() : recipe.effectiveReferenceQuantity} ${FoodMeasurementUnits.shortLabel(recipe.effectiveReferenceUnit)}${recipe.hasVerifiedNutrition ? '' : ' • Unverified nutrition'}',
                                          style: AppTypography.caption(
                                            fontSize: 12,
                                            color: recipe.hasVerifiedNutrition
                                                ? secondaryTextColor
                                                : AdminColors.amber,
                                          ),
                                        ),
                                        const SizedBox(height: 10),

                                        // Macro Nutritional Badges
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            _buildMacroPill(
                                              '${recipe.calories} kcal',
                                              const Color(0xFFEA580C),
                                              isDark,
                                            ),
                                            _buildMacroPill(
                                              '${recipe.protein}g Protein',
                                              const Color(0xFF2563EB),
                                              isDark,
                                            ),
                                            _buildMacroPill(
                                              '${recipe.carbs}g Carbs',
                                              const Color(0xFFD97706),
                                              isDark,
                                            ),
                                            _buildMacroPill(
                                              '${recipe.fiber}g Fiber',
                                              const Color(0xFF059669),
                                              isDark,
                                            ),
                                            _buildMacroPill(
                                              '${recipe.fat}g Fat',
                                              const Color(0xFF7C3AED),
                                              isDark,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),

                                  // Trailing Actions
                                  IconButton(
                                    tooltip: 'Edit nutrition & unit conversions',
                                    icon: Icon(
                                      Icons.tune_rounded,
                                      color: recipe.hasVerifiedNutrition
                                          ? AdminColors.primary
                                          : AdminColors.amber,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        _showFoodNutritionDialog(existing: recipe),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete recipe',
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AdminColors.error,
                                      size: 20,
                                    ),
                                      onPressed: () async {
                                        final messenger =
                                            ScaffoldMessenger.of(context);
                                        final confirmed = await showDialog<bool>(
                                          context: context,
                                          builder: (dialogCtx) => AlertDialog(
                                            title: const Text('Delete Custom Recipe'),
                                            content: Text(
                                              'Remove "${recipe.name}" from the shared Clinical Library?',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.of(dialogCtx).pop(false),
                                                child: const Text('Cancel'),
                                              ),
                                              ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: AdminColors.error,
                                                  foregroundColor: Colors.white,
                                                ),
                                                onPressed: () =>
                                                    Navigator.of(dialogCtx).pop(true),
                                                child: const Text('Delete'),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirmed != true) return;
                                        try {
                                          await ref
                                              .read(recipeRepositoryProvider)
                                              .deleteRecipe(recipe.id);
                                          if (!mounted) return;
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Deleted "${recipe.name}".',
                                              ),
                                            ),
                                          );
                                        } catch (e) {
                                          if (!mounted) return;
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text('Delete failed: $e'),
                                              backgroundColor: AdminColors.error,
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: secondaryTextColor,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMacroPill(String label, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isDark ? color.withValues(alpha: 0.9) : color,
        ),
      ),
    );
  }
}
