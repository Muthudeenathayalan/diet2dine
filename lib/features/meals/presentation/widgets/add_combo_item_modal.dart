import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../diet_plans/controllers/diet_plan_controller.dart';
import '../../../diet_plans/data/clinical_recipes_data.dart';
import '../../../diet_plans/data/indian_food_composition_data.dart';
import '../../../diet_plans/data/indian_home_hotel_nutrition_data.dart';
import '../../../diet_plans/data/micronutrients_reference_data.dart';
import '../../../diet_plans/models/clinical_recipe_model.dart';
import '../../../diet_plans/models/meal_combo_models.dart';
import '../../../diet_plans/presentation/widgets/serving_measurements_chart_sheet.dart';
import '../../../diet_plans/repositories/recipe_repository.dart';
import '../../controllers/food_tracking_carousel_controller.dart';
import '../../models/food_combination_model.dart';
import '../../models/meal_tracking_date_policy.dart';

/// Custom Food Item logger for adding extra foods eaten directly into a meal
/// combo checklist with automatic nutrient calculation from food name, quantity,
/// and measuring unit.
class AddComboItemModal extends ConsumerStatefulWidget {
  final FoodCombinationModel combo;
  final ComboFoodItem? initialItem;
  final ValueChanged<ComboFoodItem>? onSaveItem;

  const AddComboItemModal({
    super.key,
    required this.combo,
    this.initialItem,
    this.onSaveItem,
  });

  static Future<void> show(
    BuildContext context, {
    required FoodCombinationModel combo,
    ComboFoodItem? initialItem,
    ValueChanged<ComboFoodItem>? onSaveItem,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddComboItemModal(
        combo: combo,
        initialItem: initialItem,
        onSaveItem: onSaveItem,
      ),
    );
  }

  @override
  ConsumerState<AddComboItemModal> createState() => _AddComboItemModalState();
}

class _AddComboItemModalState extends ConsumerState<AddComboItemModal> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController(text: '1');
  final TextEditingController _caloriesController = TextEditingController();
  final TextEditingController _proteinController = TextEditingController();

  String _selectedUnit = FoodMeasurementUnits.pieces;
  String _selectedSize = 'Medium';
  String _selectedType = 'side';

  double _carbsGrams = 0.0;
  double _fatsGrams = 0.0;
  double _fibreGrams = 0.0;
  double _ironMg = 0.0;
  double _calciumMg = 0.0;
  double _vitaminCMg = 0.0;
  double _potassiumMg = 0.0;
  double _folateMcg = 0.0;
  bool _manualNutritionOverride = false;
  bool _isHotelMode = false;
  bool _userToggledContext = false;
  ClinicalRecipeModel? _matchedRecipe;
  IndianHomeHotelEntry? _matchedHomeHotelEntry;
  String? _lastAutoUnitDishKey;
  String? _calcStatusNote;

  static const List<_QuickPreset> _quickPresets = [
    // Juices & Infusions (with verified 250 ml glass / volume / katori / cup conversions)
    _QuickPreset(
      label: 'ABC Beet-Carrot Juice',
      emoji: '🧃',
      group: 'juice',
      unit: FoodMeasurementUnits.glass,
      qty: '1',
      type: 'drink',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      caloriesPerRef: 92,
      proteinPerRef: 1.8,
      carbsPerRef: 21.0,
      fatsPerRef: 0.3,
      fiberPerRef: 2.8,
      conversions: {
        'glass': 250,
        'cups': 240,
        'bowl': 250,
        'katori': 150,
      },
    ),
    _QuickPreset(
      label: 'Ash Gourd Juice',
      emoji: '🥒',
      group: 'juice',
      unit: FoodMeasurementUnits.glass,
      qty: '1',
      type: 'drink',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      caloriesPerRef: 32,
      proteinPerRef: 0.9,
      carbsPerRef: 6.8,
      fatsPerRef: 0.2,
      fiberPerRef: 1.6,
      conversions: {'glass': 250, 'cups': 240, 'bowl': 250, 'katori': 150},
    ),
    _QuickPreset(
      label: 'Amla Mint Juice',
      emoji: '🍏',
      group: 'juice',
      unit: FoodMeasurementUnits.glass,
      qty: '1',
      type: 'drink',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      caloriesPerRef: 44,
      proteinPerRef: 0.8,
      carbsPerRef: 9.8,
      fatsPerRef: 0.2,
      fiberPerRef: 2.2,
      conversions: {'glass': 250, 'cups': 240, 'katori': 150, 'tablespoons': 15},
    ),
    _QuickPreset(
      label: 'Spinach Cucumber Green Juice',
      emoji: '🥬',
      group: 'juice',
      unit: FoodMeasurementUnits.glass,
      qty: '1',
      type: 'drink',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      caloriesPerRef: 48,
      proteinPerRef: 2.4,
      carbsPerRef: 8.6,
      fatsPerRef: 0.4,
      fiberPerRef: 2.6,
      conversions: {'glass': 250, 'cups': 240, 'bowl': 250, 'katori': 150},
    ),
    _QuickPreset(
      label: 'Tender Coconut Water',
      emoji: '🥥',
      group: 'juice',
      unit: FoodMeasurementUnits.glass,
      qty: '1',
      type: 'drink',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      caloriesPerRef: 48,
      proteinPerRef: 1.7,
      carbsPerRef: 9.6,
      fatsPerRef: 0.5,
      fiberPerRef: 2.5,
      conversions: {'glass': 250, 'cups': 240},
    ),
    _QuickPreset(
      label: 'Buttermilk / Chaas',
      emoji: '🥛',
      group: 'juice',
      unit: FoodMeasurementUnits.glass,
      qty: '1',
      type: 'drink',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      caloriesPerRef: 65,
      proteinPerRef: 3.4,
      carbsPerRef: 5.2,
      fatsPerRef: 3.1,
      fiberPerRef: 0.2,
      conversions: {'glass': 250, 'cups': 240, 'katori': 150},
    ),
    _QuickPreset(
      label: 'Jeera-Ajwain Detox Water',
      emoji: '🫖',
      group: 'juice',
      unit: FoodMeasurementUnits.glass,
      qty: '1',
      type: 'drink',
      refQty: 250,
      refUnit: FoodMeasurementUnits.ml,
      caloriesPerRef: 12,
      proteinPerRef: 0.4,
      carbsPerRef: 2.1,
      fatsPerRef: 0.2,
      fiberPerRef: 0.5,
      conversions: {'glass': 250, 'cups': 240},
    ),
    // Food Combinations (with household bowl / katori / serving conversions)
    _QuickPreset(
      label: 'Idli & Sambar Combo',
      emoji: '🍽️',
      group: 'combo',
      unit: FoodMeasurementUnits.servings,
      qty: '1',
      type: 'tiffin',
      refQty: 1,
      refUnit: FoodMeasurementUnits.servings,
      caloriesPerRef: 211,
      proteinPerRef: 8.5,
      carbsPerRef: 37.6,
      fatsPerRef: 2.8,
      fiberPerRef: 4.4,
      conversions: {'pieces': 0.5, 'g': 0.004, 'bowl': 1.0, 'katori': 0.5},
    ),
    _QuickPreset(
      label: 'Moong Khichdi & Curd',
      emoji: '🍲',
      group: 'combo',
      unit: FoodMeasurementUnits.bowl,
      qty: '1',
      type: 'rice',
      refQty: 250,
      refUnit: FoodMeasurementUnits.g,
      caloriesPerRef: 295,
      proteinPerRef: 11.4,
      carbsPerRef: 48.0,
      fatsPerRef: 5.8,
      fiberPerRef: 5.6,
      conversions: {'bowl': 250, 'cups': 240, 'katori': 150},
    ),
    _QuickPreset(
      label: 'Ragi Vegetable Pongal',
      emoji: '🥣',
      group: 'combo',
      unit: FoodMeasurementUnits.bowl,
      qty: '1',
      type: 'tiffin',
      refQty: 250,
      refUnit: FoodMeasurementUnits.g,
      caloriesPerRef: 268,
      proteinPerRef: 9.2,
      carbsPerRef: 44.5,
      fatsPerRef: 5.2,
      fiberPerRef: 6.4,
      conversions: {'bowl': 250, 'cups': 240, 'katori': 150},
    ),
    _QuickPreset(
      label: 'Chapati & Dal Combo',
      emoji: '🫓',
      group: 'combo',
      unit: FoodMeasurementUnits.servings,
      qty: '1',
      type: 'tiffin',
      refQty: 1,
      refUnit: FoodMeasurementUnits.servings,
      caloriesPerRef: 270,
      proteinPerRef: 11.2,
      carbsPerRef: 45.0,
      fatsPerRef: 4.5,
      fiberPerRef: 6.8,
      conversions: {'pieces': 0.5, 'bowl': 1.0, 'katori': 0.6, 'g': 0.0045},
    ),
    _QuickPreset(
      label: 'Steamed Idli',
      emoji: '🍘',
      group: 'staple',
      unit: FoodMeasurementUnits.pieces,
      qty: '2',
      type: 'tiffin',
      refQty: 2,
      refUnit: FoodMeasurementUnits.pieces,
      caloriesPerRef: 116,
      proteinPerRef: 4.0,
      carbsPerRef: 23.6,
      fatsPerRef: 0.6,
      fiberPerRef: 1.8,
      conversions: {'g': 0.025, 'servings': 1.0},
    ),
    _QuickPreset(
      label: 'Boiled Egg',
      emoji: '🥚',
      group: 'staple',
      unit: FoodMeasurementUnits.pieces,
      qty: '1',
      type: 'protein',
      refQty: 1,
      refUnit: FoodMeasurementUnits.pieces,
      caloriesPerRef: 78,
      proteinPerRef: 6.3,
      carbsPerRef: 0.6,
      fatsPerRef: 5.3,
      fiberPerRef: 0.0,
      conversions: {'g': 0.02}, // 50g = 1 piece -> 1g = 0.02 pc
    ),
    _QuickPreset(
      label: 'Coconut Chutney',
      emoji: '🥥',
      group: 'staple',
      unit: FoodMeasurementUnits.g,
      qty: '50',
      type: 'chutney',
      refQty: 50,
      refUnit: FoodMeasurementUnits.g,
      caloriesPerRef: 65,
      proteinPerRef: 1.5,
      carbsPerRef: 4.5,
      fatsPerRef: 4.8,
      fiberPerRef: 2.1,
      conversions: {'tablespoons': 15, 'teaspoons': 5, 'cups': 120},
    ),
    _QuickPreset(
      label: 'Sambar / Dal',
      emoji: '🥣',
      group: 'staple',
      unit: FoodMeasurementUnits.ml,
      qty: '150',
      type: 'side',
      refQty: 150,
      refUnit: FoodMeasurementUnits.ml,
      caloriesPerRef: 95,
      proteinPerRef: 4.5,
      carbsPerRef: 14.0,
      fatsPerRef: 2.2,
      fiberPerRef: 2.8,
      conversions: {
        'cups': 200,
        'bowl': 250,
        'katori': 150,
        'tablespoons': 15,
      },
    ),
    _QuickPreset(
      label: 'Curd / Raita',
      emoji: '🥛',
      group: 'staple',
      unit: FoodMeasurementUnits.g,
      qty: '100',
      type: 'side',
      refQty: 100,
      refUnit: FoodMeasurementUnits.g,
      caloriesPerRef: 60,
      proteinPerRef: 3.2,
      carbsPerRef: 4.8,
      fatsPerRef: 3.0,
      fiberPerRef: 0.0,
      conversions: {
        'cups': 240,
        'katori': 150,
        'bowl': 250,
        'tablespoons': 15,
      },
    ),
    _QuickPreset(
      label: 'Green Salad',
      emoji: '🥗',
      group: 'staple',
      unit: FoodMeasurementUnits.g,
      qty: '100',
      type: 'salad',
      refQty: 100,
      refUnit: FoodMeasurementUnits.g,
      caloriesPerRef: 35,
      proteinPerRef: 1.8,
      carbsPerRef: 6.5,
      fatsPerRef: 0.3,
      fiberPerRef: 2.8,
      conversions: {
        'cups': 80,
        'katori': 80,
        'bowl': 160,
        'servings': 100,
      },
    ),
    _QuickPreset(
      label: 'Chapati / Roti',
      emoji: '🫓',
      group: 'staple',
      unit: FoodMeasurementUnits.pieces,
      qty: '1',
      type: 'tiffin',
      refQty: 1,
      refUnit: FoodMeasurementUnits.pieces,
      caloriesPerRef: 85,
      proteinPerRef: 3.0,
      carbsPerRef: 17.0,
      fatsPerRef: 0.6,
      fiberPerRef: 2.6,
      conversions: {'g': 0.03},
    ),
    _QuickPreset(
      label: 'Milk',
      emoji: '🥛',
      group: 'staple',
      unit: FoodMeasurementUnits.ml,
      qty: '200',
      type: 'drink',
      refQty: 100,
      refUnit: FoodMeasurementUnits.ml,
      caloriesPerRef: 60,
      proteinPerRef: 3.2,
      carbsPerRef: 4.8,
      fatsPerRef: 3.0,
      fiberPerRef: 0.0,
      conversions: {'cups': 240, 'glass': 250},
    ),
  ];

  // Fallback per-unit reference estimates for common pantry names when no exact Food Library entry matches
  static const Map<String, Map<String, double>> _unitNutritionDefaults = {
    FoodMeasurementUnits.g: {'ref': 100, 'kcal': 130, 'p': 4.0, 'c': 20.0, 'f': 3.5, 'fb': 2.0},
    FoodMeasurementUnits.kg: {'ref': 1, 'kcal': 1300, 'p': 40.0, 'c': 200.0, 'f': 35.0, 'fb': 20.0},
    FoodMeasurementUnits.ml: {'ref': 100, 'kcal': 55, 'p': 2.5, 'c': 6.0, 'f': 2.0, 'fb': 0.5},
    FoodMeasurementUnits.l: {'ref': 1, 'kcal': 550, 'p': 25.0, 'c': 60.0, 'f': 20.0, 'fb': 5.0},
    FoodMeasurementUnits.pieces: {'ref': 1, 'kcal': 80, 'p': 3.0, 'c': 14.0, 'f': 1.5, 'fb': 1.2},
    FoodMeasurementUnits.glass: {'ref': 1, 'kcal': 138, 'p': 6.0, 'c': 14.0, 'f': 5.0, 'fb': 1.0},
    FoodMeasurementUnits.katori: {'ref': 1, 'kcal': 140, 'p': 5.0, 'c': 20.0, 'f': 3.5, 'fb': 2.5},
    FoodMeasurementUnits.bowl: {'ref': 1, 'kcal': 220, 'p': 8.0, 'c': 32.0, 'f': 5.5, 'fb': 3.8},
    FoodMeasurementUnits.cups: {'ref': 1, 'kcal': 150, 'p': 5.0, 'c': 24.0, 'f': 3.5, 'fb': 2.5},
    FoodMeasurementUnits.tablespoons: {'ref': 1, 'kcal': 45, 'p': 0.8, 'c': 3.0, 'f': 3.5, 'fb': 0.4},
    FoodMeasurementUnits.teaspoons: {'ref': 1, 'kcal': 15, 'p': 0.3, 'c': 1.0, 'f': 1.2, 'fb': 0.1},
    FoodMeasurementUnits.slices: {'ref': 1, 'kcal': 70, 'p': 2.5, 'c': 13.0, 'f': 0.8, 'fb': 1.0},
    FoodMeasurementUnits.servings: {'ref': 1, 'kcal': 120, 'p': 4.0, 'c': 18.0, 'f': 3.0, 'fb': 2.0},
  };

  @override
  void initState() {
    super.initState();
    final initial = widget.initialItem;
    if (initial != null) {
      _nameController.text = initial.name;
      _qtyController.text =
          initial.quantity.isNotEmpty ? initial.quantity : '1';
      if (initial.unit.isNotEmpty) {
        final norm = FoodMeasurementUnits.normalize(initial.unit);
        _selectedUnit = FoodMeasurementUnits.all.contains(norm)
            ? norm
            : FoodMeasurementUnits.servings;
      }
      if (initial.size != null && initial.size!.isNotEmpty) {
        _selectedSize = initial.size!;
      }
      if (initial.foodType.isNotEmpty) {
        _selectedType = initial.foodType;
      }
      _caloriesController.text = '${initial.calories}';
      _proteinController.text = initial.proteinGrams.toStringAsFixed(1);
      _carbsGrams = initial.carbsGrams;
      _fatsGrams = initial.fatsGrams;
      _fibreGrams = initial.fibreGrams;
      _ironMg = initial.ironMg;
      _calciumMg = initial.calciumMg;
      _vitaminCMg = initial.vitaminCMg;
      _potassiumMg = initial.potassiumMg;
      _folateMcg = initial.folateMcg;
      _manualNutritionOverride = true;
      _calcStatusNote = 'Editing "${initial.name}" (change qty/unit to recalculate)';
    } else {
      _recalculateNutrients();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _qtyController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    super.dispose();
  }

  ClinicalRecipeModel? _findMatchingFood(
    String name,
    List<ClinicalRecipeModel> library,
  ) {
    final q = name.trim().toLowerCase().replaceAll('briyani', 'biryani');
    if (q.length < 2) return null;
    for (final r in library) {
      if (r.name.trim().toLowerCase() == q) return r;
    }

    ClinicalRecipeModel? best;
    int bestScore = 0;
    final tokens = q
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 2)
        .toList();

    for (final r in library) {
      final lower = r.name.trim().toLowerCase();
      int score = 0;
      if (lower.startsWith(q)) {
        score = 90;
      } else if (tokens.isNotEmpty) {
        final rTokens = lower
            .split(RegExp(r'[^a-z0-9]+'))
            .where((t) => t.length >= 2)
            .toSet();
        final exactTokenHits = tokens.where(rTokens.contains).length;
        if (exactTokenHits == tokens.length) {
          score = 80;
        } else if (lower.contains(q) && q.length >= 4) {
          score = 65;
        } else if (exactTokenHits > 0 && tokens.length == 1) {
          score = 50;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = r;
      }
    }
    return bestScore >= 50 ? best : null;
  }

  _QuickPreset? _findPreset(String name) {
    final q = name.trim().toLowerCase().replaceAll('briyani', 'biryani');
    if (q.length < 2) return null;
    for (final p in _quickPresets) {
      if (p.label.toLowerCase() == q) return p;
    }
    for (final p in _quickPresets) {
      final pLower = p.label.toLowerCase();
      if (pLower.contains(q) || q.contains(pLower)) {
        return p;
      }
    }
    return null;
  }

  List<ClinicalRecipeModel> _matchingLibrarySuggestions(
    String name,
    List<ClinicalRecipeModel> library,
  ) {
    final q = name.trim().toLowerCase().replaceAll('briyani', 'biryani');
    if (q.length < 2) return const [];
    return library
        .where((r) =>
            r.name.toLowerCase().contains(q) ||
            r.category.toLowerCase().contains(q))
        .take(5)
        .toList();
  }

  void _syncMicros(String lookupName, double scaleFactor) {
    final profile = MicronutrientsReferenceData.resolveForFoodName(lookupName)
        ?.scaled(scaleFactor);
    _ironMg = profile?.ironMg ?? 0.0;
    _calciumMg = profile?.calciumMg ?? 0.0;
    _vitaminCMg = profile?.vitaminCMg ?? 0.0;
    _potassiumMg = profile?.potassiumMg ?? 0.0;
    _folateMcg = profile?.folateMcg ?? 0.0;
  }

  void _syncMicrosForRecipe(ClinicalRecipeModel recipe, double scaleFactor) {
    if (recipe.micronutrients.isNotEmpty) {
      double round1(double v) => ((v * scaleFactor) * 10).round() / 10.0;
      final iron = round1(recipe.micronutrients['Iron (mg)'] ?? 0.0);
      final calcium = round1(recipe.micronutrients['Calcium (mg)'] ?? 0.0);
      final vitC = round1(recipe.micronutrients['Vitamin C (mg)'] ?? 0.0);
      final potassium = round1(recipe.micronutrients['Potassium (mg)'] ?? 0.0);
      final folate = round1(recipe.micronutrients['Folate (mcg)'] ?? 0.0);
      if (iron > 0 || calcium > 0 || vitC > 0 || potassium > 0 || folate > 0) {
        _ironMg = iron;
        _calciumMg = calcium;
        _vitaminCMg = vitC;
        _potassiumMg = potassium;
        _folateMcg = folate;
        return;
      }
    }
    _syncMicros(recipe.name, scaleFactor);
  }

  void _recalculateNutrients() {
    if (_manualNutritionOverride) return;

    final rawName = _nameController.text.trim();
    final qty = double.tryParse(_qtyController.text.trim()) ?? 0;
    final recipes =
        ref.read(clinicalRecipesProvider).value ??
            ClinicalRecipesData.recipes;

    final normUnit = FoodMeasurementUnits.normalize(_selectedUnit);
    final isExactMassOrVol = normUnit == FoodMeasurementUnits.g ||
        normUnit == FoodMeasurementUnits.kg ||
        normUnit == FoodMeasurementUnits.ml ||
        normUnit == FoodMeasurementUnits.l;
    final sizeFactor = isExactMassOrVol
        ? 1.0
        : IndianHomeHotelNutritionData.sizeMultiplier(_selectedSize);

    final lowerName = rawName.toLowerCase().replaceAll('briyani', 'biryani');
    final customCloudRecipes =
        ref.read(cloudCustomRecipesProvider).value ??
            const <ClinicalRecipeModel>[];
    final exactCloudRecipe = customCloudRecipes
        .where((r) => r.name.trim().toLowerCase() == lowerName)
        .firstOrNull;
    final exactCompEntry = IndianFoodCompositionData.entries
        .where((e) => e.dishName.toLowerCase() == lowerName)
        .firstOrNull;
    final exactPreset = _quickPresets
        .where((p) => p.label.toLowerCase() == lowerName)
        .firstOrNull;

    _matchedHomeHotelEntry = null;
    _matchedRecipe = null;

    if (qty <= 0) {
      _caloriesController.text = '0';
      _proteinController.text = '0.0';
      _carbsGrams = 0.0;
      _fatsGrams = 0.0;
      _fibreGrams = 0.0;
      _syncMicros('', 0.0);
      _calcStatusNote = 'Enter quantity greater than 0.';
      return;
    }

    // 1. Custom clinic-authored Firestore override (exact match)
    if (exactCloudRecipe != null) {
      _matchedRecipe = exactCloudRecipe;
      final calc = FoodNutritionCalculator.calculate(
        selectedQuantity: qty * sizeFactor,
        selectedUnit: _selectedUnit,
        referenceQuantity: exactCloudRecipe.effectiveReferenceQuantity,
        referenceUnit: exactCloudRecipe.effectiveReferenceUnit,
        caloriesPerRef: exactCloudRecipe.calories.toDouble(),
        proteinPerRef: exactCloudRecipe.protein,
        carbsPerRef: exactCloudRecipe.carbs,
        fatsPerRef: exactCloudRecipe.fat,
        fiberPerRef: exactCloudRecipe.fiber,
        hasVerifiedNutrition: exactCloudRecipe.hasVerifiedNutrition,
        unitConversions: exactCloudRecipe.unitConversions,
      );
      if (calc.isVerified) {
        _caloriesController.text = '${calc.calories}';
        _proteinController.text = calc.proteinGrams.toStringAsFixed(1);
        _carbsGrams = calc.carbsGrams;
        _fatsGrams = calc.fatsGrams;
        _fibreGrams = calc.fiberGrams;
        final factor = calc.multiplier ??
            (exactCloudRecipe.calories > 0
                ? calc.calories / exactCloudRecipe.calories
                : 1.0);
        _syncMicrosForRecipe(exactCloudRecipe, factor);
        _calcStatusNote =
            'Auto-calculated from clinic library: ${exactCloudRecipe.name} ($_selectedSize)';
        return;
      }
      _matchedRecipe = null;
    }

    // 2. 125-item Daily Indian Food Nutrition Reference Database (Home & Hotel PDF)
    final hhEntry = exactPreset == null
        ? IndianHomeHotelNutritionData.resolve(
            rawName,
            preferHotel: _isHotelMode,
          )
        : null;
    if (hhEntry != null) {
      _matchedHomeHotelEntry = hhEntry;
      if (!_userToggledContext) {
        _isHotelMode = hhEntry.context == FoodSourceContext.hotel;
      }
      final dishKey = IndianHomeHotelNutritionData.normalizeQuery(hhEntry.name);
      if (_lastAutoUnitDishKey != dishKey) {
        _lastAutoUnitDishKey = dishKey;
        if (!hhEntry.allowedUnits.contains(normUnit)) {
          _selectedUnit = hhEntry.defaultUnit;
        }
      } else if (!hhEntry.allowedUnits.contains(normUnit)) {
        _selectedUnit = hhEntry.defaultUnit;
      }

      final res = IndianHomeHotelNutritionData.calculate(
        entry: hhEntry,
        quantity: qty,
        unit: _selectedUnit,
        size: _selectedSize,
        isHotelMode: _isHotelMode,
      );
      _caloriesController.text = '${res.calories}';
      _proteinController.text = res.protein.toStringAsFixed(1);
      _carbsGrams = res.carbs;
      _fatsGrams = res.fats;
      _fibreGrams = res.fiber;
      _syncMicros(hhEntry.name, res.scaleFactor);
      final ctxLabel = res.effectiveContext == FoodSourceContext.hotel
          ? (res.usedRestaurantFallback
              ? 'Hotel/Restaurant (+30% kcal, +50% fat)'
              : 'Hotel')
          : 'Home';
      _calcStatusNote =
          'Auto-calculated ($ctxLabel): ${hhEntry.name} ($_selectedSize)';
      return;
    }
    _lastAutoUnitDishKey = null;

    // 3. Curated Clinical Recipes
    final exactRecipe = recipes
        .where((r) => r.name.trim().toLowerCase() == lowerName)
        .firstOrNull;
    final recipe = exactRecipe ??
        (exactCompEntry == null && exactPreset == null
            ? _findMatchingFood(rawName, recipes)
            : null);
    _matchedRecipe = recipe;

    ClinicalRecipeModel? recipeMissingUnitConv;
    if (recipe != null) {
      final calc = FoodNutritionCalculator.calculate(
        selectedQuantity: qty * sizeFactor,
        selectedUnit: _selectedUnit,
        referenceQuantity: recipe.effectiveReferenceQuantity,
        referenceUnit: recipe.effectiveReferenceUnit,
        caloriesPerRef: recipe.calories.toDouble(),
        proteinPerRef: recipe.protein,
        carbsPerRef: recipe.carbs,
        fatsPerRef: recipe.fat,
        fiberPerRef: recipe.fiber,
        hasVerifiedNutrition: recipe.hasVerifiedNutrition,
        unitConversions: recipe.unitConversions,
      );
      if (calc.isVerified) {
        _caloriesController.text = '${calc.calories}';
        _proteinController.text = calc.proteinGrams.toStringAsFixed(1);
        _carbsGrams = calc.carbsGrams;
        _fatsGrams = calc.fatsGrams;
        _fibreGrams = calc.fiberGrams;
        final factor = calc.multiplier ??
            (recipe.calories > 0 ? calc.calories / recipe.calories : 1.0);
        _syncMicrosForRecipe(recipe, factor);
        _calcStatusNote =
            'Auto-calculated from library: ${recipe.name} ($_selectedSize)';
        return;
      }
      recipeMissingUnitConv = recipe;
      _matchedRecipe = null;
    }

    final compEntry =
        exactCompEntry ?? IndianFoodCompositionData.resolve(rawName);
    if (compEntry != null && exactPreset == null) {
      final res = compEntry.calculateFor(
        quantity: qty,
        unit: _selectedUnit,
        sizeFactor: sizeFactor,
      );
      final grams = compEntry.gramsFor(
        quantity: qty,
        unit: _selectedUnit,
        sizeFactor: sizeFactor,
      );
      final refMicros =
          MicronutrientsReferenceData.resolveForFoodName(compEntry.dishName)
              ?.scaled(grams / 100.0);
      _caloriesController.text = '${res.calories}';
      _proteinController.text = res.protein.toStringAsFixed(1);
      _carbsGrams = res.carbs;
      _fatsGrams = res.fats;
      _fibreGrams = res.fiber;
      _ironMg = res.ironMg;
      _calciumMg = res.calciumMg;
      _vitaminCMg = res.vitaminCMg ?? refMicros?.vitaminCMg ?? 0.0;
      _potassiumMg = refMicros?.potassiumMg ?? 0.0;
      _folateMcg = res.folateMcg ?? refMicros?.folateMcg ?? 0.0;
      _calcStatusNote =
          'Auto-calculated from Indian Food Table: ${compEntry.dishName} ($_selectedSize)';
      return;
    }

    final preset = exactPreset ?? _findPreset(rawName);
    if (preset != null) {
      final calc = FoodNutritionCalculator.calculate(
        selectedQuantity: qty * sizeFactor,
        selectedUnit: _selectedUnit,
        referenceQuantity: preset.refQty,
        referenceUnit: preset.refUnit,
        caloriesPerRef: preset.caloriesPerRef,
        proteinPerRef: preset.proteinPerRef,
        carbsPerRef: preset.carbsPerRef,
        fatsPerRef: preset.fatsPerRef,
        fiberPerRef: preset.fiberPerRef,
        unitConversions: preset.conversions,
      );
      if (calc.isVerified) {
        _caloriesController.text = '${calc.calories}';
        _proteinController.text = calc.proteinGrams.toStringAsFixed(1);
        _carbsGrams = calc.carbsGrams;
        _fatsGrams = calc.fatsGrams;
        _fibreGrams = calc.fiberGrams;
        final factor = calc.multiplier ??
            (preset.caloriesPerRef > 0
                ? calc.calories / preset.caloriesPerRef
                : 1.0);
        _syncMicros(preset.label, factor);
        _calcStatusNote =
            'Auto-calculated all nutrients from "${preset.label}" ($_selectedSize)';
        return;
      }
    }

    // Standard per-unit portion scaling for free-text custom foods
    final def = _unitNutritionDefaults[normUnit] ??
        _unitNutritionDefaults[FoodMeasurementUnits.servings]!;
    final mult = (qty / def['ref']!) * sizeFactor;
    final cal = (def['kcal']! * mult).round();
    final pro = ((def['p']! * mult) * 10).round() / 10.0;
    final carbs = ((def['c']! * mult) * 10).round() / 10.0;
    final fats = ((def['f']! * mult) * 10).round() / 10.0;
    final fiber = (((def['fb'] ?? 1.5) * mult) * 10).round() / 10.0;

    _caloriesController.text = '$cal';
    _proteinController.text = pro.toStringAsFixed(1);
    _carbsGrams = carbs;
    _fatsGrams = fats;
    _fibreGrams = fiber;
    _syncMicros(rawName, mult);
    _calcStatusNote = rawName.isEmpty
        ? 'Enter food name, quantity & measuring unit to auto-calculate nutrients.'
        : recipeMissingUnitConv != null
            ? 'Estimated for $qty ${FoodMeasurementUnits.shortLabel(normUnit)} (no ${FoodMeasurementUnits.shortLabel(normUnit)} conversion for ${recipeMissingUnitConv.name}; editable below)'
            : 'Estimated for $qty ${FoodMeasurementUnits.shortLabel(normUnit)} (editable below)';
  }

  void _applyQuickPreset(_QuickPreset preset) {
    HapticFeedback.selectionClick();
    setState(() {
      _manualNutritionOverride = false;
      _nameController.text = preset.label;
      _qtyController.text = preset.qty;
      _selectedUnit = preset.unit;
      _selectedType = preset.type;
      _recalculateNutrients();
    });
  }

  Future<void> _addCustomItem() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    HapticFeedback.mediumImpact();

    final calories = int.tryParse(_caloriesController.text.trim()) ?? 0;
    final protein = double.tryParse(_proteinController.text.trim()) ?? 0.0;
    final qtyStr =
        _qtyController.text.trim().isEmpty ? '1' : _qtyController.text.trim();

    final newItem = ComboFoodItem(
      id: widget.initialItem?.id ??
          'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      quantity: qtyStr,
      unit: FoodMeasurementUnits.shortLabel(_selectedUnit),
      size: _selectedSize,
      foodType: _selectedType,
      calories: calories,
      proteinGrams: protein,
      carbsGrams: _carbsGrams,
      fatsGrams: _fatsGrams,
      fibreGrams: _fibreGrams,
      ironMg: _ironMg,
      calciumMg: _calciumMg,
      vitaminCMg: _vitaminCMg,
      potassiumMg: _potassiumMg,
      folateMcg: _folateMcg,
      foodId: _matchedRecipe?.id ?? widget.initialItem?.foodId,
      imageUrl: _matchedRecipe?.imageUrl ?? widget.initialItem?.imageUrl,
      isAddOn: true,
      isChecked: true,
    );

    if (widget.onSaveItem != null) {
      widget.onSaveItem!(newItem);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF10B981), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${widget.initialItem != null ? 'Updated' : 'Logged'} "$name" ($qtyStr ${FoodMeasurementUnits.shortLabel(_selectedUnit)} • $calories kcal)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final trackerNotifier = ref.read(foodTrackingCarouselProvider.notifier);
    trackerNotifier.addCustomItem(widget.combo.id, newItem);

    bool savedToCloud = false;
    if (FirebaseConfig.isFirebaseInitialized) {
      try {
        final user = ref.read(authStateProvider).value;
        if (user != null) {
          final todayStr = MealTrackingDatePolicy.formatYmd(
            MealTrackingDatePolicy.clinicToday(),
          );
          if (MealTrackingDatePolicy.validateString(todayStr).canLog) {
            final activePlan = ref
                .read(
                  userActivePlanProvider(
                    ActivePlanParams(userId: user.uid, localDate: todayStr),
                  ),
                )
                .value;
            await trackerNotifier.tickCombination(
              combination: widget.combo,
              userId: user.uid,
              planId: activePlan?.planId ?? 'diet2dine_plan_standard',
              planVersion: activePlan?.version ?? 1,
              totalAssignedMeals: (activePlan?.meals.isNotEmpty ?? false)
                  ? activePlan!.meals.length
                  : 3,
              status: 'completed',
              patientNote:
                  'Added extra food: ${newItem.displayText} (+$calories kcal, P ${protein.toStringAsFixed(1)}g, C ${_carbsGrams.toStringAsFixed(1)}g, F ${_fatsGrams.toStringAsFixed(1)}g)',
              localDate: todayStr,
            );
            savedToCloud = true;
          }
        }
      } catch (e) {
        debugPrint('[AddComboItemModal] Cloud sync note: $e');
      }
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();

    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Color(0xFF10B981), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                savedToCloud
                    ? 'Saved "$name" ($qtyStr ${FoodMeasurementUnits.shortLabel(_selectedUnit)} • +$calories kcal) to combo & cloud log!'
                    : 'Added "$name" ($qtyStr ${FoodMeasurementUnits.shortLabel(_selectedUnit)} • +$calories kcal) to combo checklist!',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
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

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: MediaQuery.of(context).size.height * 0.88,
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

                // Top Header (Custom Food Only)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 3.5),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.restaurant_menu_rounded,
                                      size: 13, color: primaryColor),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      widget.combo.title,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: primaryColor,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Food I Ate',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.close_rounded,
                              size: 19, color: secondaryTextColor),
                        ),
                      ),
                    ],
                  ),
                ),

                Divider(height: 1, color: borderColor.withValues(alpha: 0.6)),

                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'JUICES & INFUSIONS (MEASUREMENT AUTO-CALC)',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: secondaryTextColor,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _quickPresets
                                .where((p) => p.group == 'juice')
                                .length,
                            separatorBuilder: (_, _) => const SizedBox(width: 6),
                            itemBuilder: (_, idx) {
                              final preset = _quickPresets
                                  .where((p) => p.group == 'juice')
                                  .elementAt(idx);
                              final isSelected = _nameController.text
                                      .trim()
                                      .toLowerCase() ==
                                  preset.label.toLowerCase();
                              return ActionChip(
                                avatar: Text(preset.emoji,
                                    style: const TextStyle(fontSize: 13)),
                                label: Text(
                                  preset.label,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected ? primaryColor : textColor,
                                  ),
                                ),
                                backgroundColor: isSelected
                                    ? primaryColor.withValues(alpha: 0.14)
                                    : (isDark
                                        ? Colors.grey.withValues(alpha: 0.12)
                                        : const Color(0xFFF3F4F6)),
                                side: BorderSide(
                                  color: isSelected
                                      ? primaryColor
                                      : borderColor.withValues(alpha: 0.6),
                                ),
                                onPressed: () => _applyQuickPreset(preset),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'FOOD COMBINATIONS & STAPLES',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: secondaryTextColor,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _quickPresets
                              .where((p) => p.group != 'juice')
                              .map((preset) {
                            final isSelected = _nameController.text
                                    .trim()
                                    .toLowerCase() ==
                                preset.label.toLowerCase();
                            return ActionChip(
                              avatar: Text(preset.emoji,
                                  style: const TextStyle(fontSize: 13)),
                              label: Text(
                                preset.label,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected ? primaryColor : textColor,
                                ),
                              ),
                              backgroundColor: isSelected
                                  ? primaryColor.withValues(alpha: 0.14)
                                  : (isDark
                                      ? Colors.grey.withValues(alpha: 0.12)
                                      : const Color(0xFFF3F4F6)),
                              side: BorderSide(
                                color: isSelected
                                    ? primaryColor
                                    : borderColor.withValues(alpha: 0.6),
                              ),
                              onPressed: () => _applyQuickPreset(preset),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),

                        // Food Name Field
                        TextField(
                          controller: _nameController,
                          onChanged: (_) => setState(() {
                            _manualNutritionOverride = false;
                            _userToggledContext = false;
                            _recalculateNutrients();
                          }),
                          decoration: InputDecoration(
                            labelText: 'Food Name',
                            hintText: 'e.g., Idli, Boiled Egg, Coconut Chutney, Milk',
                            prefixIcon: Icon(Icons.restaurant_rounded,
                                color: primaryColor, size: 20),
                            suffixIcon: _nameController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 18),
                                    onPressed: () {
                                      _nameController.clear();
                                      setState(() {
                                        _manualNutritionOverride = false;
                                        _userToggledContext = false;
                                        _isHotelMode = false;
                                        _recalculateNutrients();
                                      });
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: isDark
                                ? Colors.grey.withValues(alpha: 0.08)
                                : const Color(0xFFFAFAFA),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: borderColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: primaryColor, width: 1.8),
                            ),
                          ),
                        ),
                        Builder(
                          builder: (_) {
                            final hhMatches = IndianHomeHotelNutritionData.search(
                              _nameController.text,
                              limit: 5,
                            );
                            final recipes =
                                ref.watch(clinicalRecipesProvider).value ??
                                    ClinicalRecipesData.recipes;
                            final matches = _matchingLibrarySuggestions(
                              _nameController.text,
                              recipes,
                            );
                            if (hhMatches.isEmpty && matches.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            final typedLower =
                                _nameController.text.trim().toLowerCase();
                            if (hhMatches.isNotEmpty &&
                                typedLower == hhMatches.first.name.toLowerCase()) {
                              return const SizedBox.shrink();
                            }
                            if (hhMatches.isEmpty &&
                                matches.isNotEmpty &&
                                typedLower == matches.first.name.toLowerCase()) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: SizedBox(
                                height: 34,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  children: [
                                    ...hhMatches.map((hh) => Padding(
                                          padding:
                                              const EdgeInsets.only(right: 6),
                                          child: ActionChip(
                                            label: Text(
                                              '${hh.name} • ${hh.kcal} kcal (${hh.standardPortionLabel})',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: textColor,
                                              ),
                                            ),
                                            backgroundColor: primaryColor
                                                .withValues(alpha: 0.08),
                                            side: BorderSide(
                                              color: primaryColor
                                                  .withValues(alpha: 0.25),
                                            ),
                                            onPressed: () {
                                              HapticFeedback.selectionClick();
                                              setState(() {
                                                _manualNutritionOverride =
                                                    false;
                                                _userToggledContext = false;
                                                _nameController.text = hh.name;
                                                _qtyController.text = hh
                                                            .defaultUnitQty ==
                                                        hh.defaultUnitQty
                                                            .roundToDouble()
                                                    ? hh.defaultUnitQty
                                                        .toInt()
                                                        .toString()
                                                    : hh.defaultUnitQty
                                                        .toString();
                                                _selectedUnit = hh.defaultUnit;
                                                _isHotelMode = hh.context ==
                                                    FoodSourceContext.hotel;
                                                _recalculateNutrients();
                                              });
                                            },
                                          ),
                                        )),
                                    ...matches
                                        .where((r) => !hhMatches.any((hh) =>
                                            hh.name.toLowerCase() ==
                                            r.name.toLowerCase()))
                                        .map((r) => Padding(
                                              padding: const EdgeInsets.only(
                                                  right: 6),
                                              child: ActionChip(
                                                label: Text(
                                                  '${r.name} • ${r.calories} kcal',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: textColor,
                                                  ),
                                                ),
                                                backgroundColor: primaryColor
                                                    .withValues(alpha: 0.08),
                                                side: BorderSide(
                                                  color: primaryColor
                                                      .withValues(alpha: 0.25),
                                                ),
                                                onPressed: () {
                                                  HapticFeedback
                                                      .selectionClick();
                                                  setState(() {
                                                    _manualNutritionOverride =
                                                        false;
                                                    _userToggledContext = false;
                                                    _nameController.text =
                                                        r.name;
                                                    _qtyController.text = r
                                                                .effectiveReferenceQuantity ==
                                                            r.effectiveReferenceQuantity
                                                                .roundToDouble()
                                                        ? r
                                                            .effectiveReferenceQuantity
                                                            .toInt()
                                                            .toString()
                                                        : r
                                                            .effectiveReferenceQuantity
                                                            .toString();
                                                    final refUnit = r
                                                        .effectiveReferenceUnit;
                                                    _selectedUnit =
                                                        FoodMeasurementUnits.all
                                                                .contains(
                                                                    refUnit)
                                                            ? refUnit
                                                            : FoodMeasurementUnits
                                                                .servings;
                                                    _recalculateNutrients();
                                                  });
                                                },
                                              ),
                                            )),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 12),

                        // Quantity & Measuring Unit Row
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: _qtyController,
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true),
                                onChanged: (_) => setState(() {
                                  _manualNutritionOverride = false;
                                  _recalculateNutrients();
                                }),
                                decoration: InputDecoration(
                                  labelText: 'Quantity',
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 14),
                                  prefixIcon: Icon(Icons.numbers_rounded,
                                      color: secondaryTextColor, size: 18),
                                  prefixIconConstraints: const BoxConstraints(
                                      minWidth: 36, minHeight: 36),
                                  filled: true,
                                  fillColor: isDark
                                      ? Colors.grey.withValues(alpha: 0.08)
                                      : const Color(0xFFFAFAFA),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(color: borderColor),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 3,
                              child: Builder(
                                builder: (_) {
                                  final allowedUnits =
                                      _matchedHomeHotelEntry?.allowedUnits ??
                                          FoodMeasurementUnits.all;
                                  final dropdownUnit =
                                      allowedUnits.contains(_selectedUnit)
                                          ? _selectedUnit
                                          : allowedUnits.first;
                                  return DropdownButtonFormField<String>(
                                    key: ValueKey('$dropdownUnit-${allowedUnits.length}'),
                                    initialValue: dropdownUnit,
                                    isExpanded: true,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: textColor,
                                    ),
                                    decoration: InputDecoration(
                                      labelText: 'Unit',
                                      contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 14),
                                      filled: true,
                                      fillColor: isDark
                                          ? Colors.grey.withValues(alpha: 0.08)
                                          : const Color(0xFFFAFAFA),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: BorderSide(color: borderColor),
                                      ),
                                    ),
                                    items: allowedUnits.map((u) {
                                      return DropdownMenuItem(
                                        value: u,
                                        child: Text(
                                          FoodMeasurementUnits.displayLabel(u),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() {
                                          _selectedUnit = val;
                                          _manualNutritionOverride = false;
                                          _recalculateNutrients();
                                        });
                                      }
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        Align(
                          alignment: Alignment.centerRight,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => ServingMeasurementsChartSheet.show(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.09),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: primaryColor.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.straighten_rounded,
                                    size: 14,
                                    color: primaryColor,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      'Measurements Value Chart',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Portion Size Selector
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Text(
                                'Size:',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                            ),
                            ...['Small', 'Medium', 'Large'].map((s) {
                              final isSel = _selectedSize == s;
                              return InkWell(
                                onTap: () => setState(() {
                                  _selectedSize = s;
                                  _manualNutritionOverride = false;
                                  _recalculateNutrients();
                                }),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isSel
                                        ? primaryColor
                                        : (isDark
                                            ? Colors.grey.withValues(alpha: 0.12)
                                            : const Color(0xFFF3F4F6)),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSel
                                          ? primaryColor
                                          : borderColor.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Text(
                                    s,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight:
                                          isSel ? FontWeight.bold : FontWeight.w500,
                                      color: isSel ? Colors.white : textColor,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Source Context Toggle: Home vs. Hotel / Restaurant
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Text(
                                'Source:',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                            ),
                            ...[
                              (label: 'Home', isHotel: false),
                              (label: 'Hotel / Restaurant', isHotel: true),
                            ].map((opt) {
                              final isSel = _isHotelMode == opt.isHotel;
                              return InkWell(
                                onTap: () => setState(() {
                                  _isHotelMode = opt.isHotel;
                                  _userToggledContext = true;
                                  _manualNutritionOverride = false;
                                  _recalculateNutrients();
                                }),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isSel
                                        ? primaryColor
                                        : (isDark
                                            ? Colors.grey.withValues(alpha: 0.12)
                                            : const Color(0xFFF3F4F6)),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSel
                                          ? primaryColor
                                          : borderColor.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Text(
                                    opt.label,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isSel
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                      color: isSel ? Colors.white : textColor,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Auto-Calculated Nutrients Summary Card
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: primaryColor.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    _matchedRecipe != null
                                        ? Icons.verified_rounded
                                        : Icons.calculate_rounded,
                                    size: 16,
                                    color: primaryColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      _calcStatusNote ??
                                          'Auto-Calculated Nutrients',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _caloriesController,
                                      keyboardType: TextInputType.number,
                                      onChanged: (_) =>
                                          _manualNutritionOverride = true,
                                      decoration: InputDecoration(
                                        labelText: 'Calories (kcal)',
                                        prefixIcon: const Icon(
                                            Icons.local_fire_department_rounded,
                                            color: Colors.amber,
                                            size: 20),
                                        filled: true,
                                        fillColor: surfaceColor,
                                        contentPadding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 10),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide:
                                              BorderSide(color: borderColor),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: _proteinController,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                              decimal: true),
                                      onChanged: (_) =>
                                          _manualNutritionOverride = true,
                                      decoration: InputDecoration(
                                        labelText: 'Protein (g)',
                                        prefixIcon: Icon(
                                            Icons.fitness_center_rounded,
                                            color: primaryColor,
                                            size: 20),
                                        filled: true,
                                        fillColor: surfaceColor,
                                        contentPadding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 10),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide:
                                              BorderSide(color: borderColor),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Carbs: ${_carbsGrams.toStringAsFixed(1)} g  •  Fats: ${_fatsGrams.toStringAsFixed(1)} g  •  Fiber: ${_fibreGrams.toStringAsFixed(1)} g',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: secondaryTextColor,
                                ),
                              ),
                              Builder(
                                builder: (_) {
                                  final matched = _matchedRecipe;
                                  if (matched == null ||
                                      !matched.showMicronutrients ||
                                      matched.visibleMicronutrientBadges.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  final badges =
                                      matched.visibleMicronutrientBadges;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: surfaceColor,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: borderColor.withValues(alpha: 0.8),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Key Micronutrients (${matched.name})',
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
                                            children: badges
                                                .map(
                                                  (b) => Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: primaryColor
                                                          .withValues(alpha: 0.08),
                                                      borderRadius:
                                                          BorderRadius.circular(8),
                                                    ),
                                                    child: Text(
                                                      '${b.label}: ${b.value}',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.w600,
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
                        ),
                        const SizedBox(height: 16),

                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            disabledBackgroundColor:
                                Colors.grey.withValues(alpha: 0.3),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 2,
                          ),
                          onPressed: _nameController.text.trim().isNotEmpty
                              ? _addCustomItem
                              : null,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.add_task_rounded, size: 18),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _nameController.text.trim().isNotEmpty
                                      ? 'Add "${_nameController.text.trim()}" to Combo Checklist'
                                      : 'Add to Combo Checklist',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickPreset {
  final String label;
  final String emoji;
  final String group;
  final String unit;
  final String qty;
  final String type;
  final double refQty;
  final String refUnit;
  final double caloriesPerRef;
  final double proteinPerRef;
  final double carbsPerRef;
  final double fatsPerRef;
  final double fiberPerRef;
  final Map<String, double> conversions;

  const _QuickPreset({
    required this.label,
    required this.emoji,
    this.group = 'staple',
    required this.unit,
    required this.qty,
    required this.type,
    required this.refQty,
    required this.refUnit,
    required this.caloriesPerRef,
    required this.proteinPerRef,
    required this.carbsPerRef,
    required this.fatsPerRef,
    this.fiberPerRef = 0.0,
    this.conversions = const {},
  });
}
