import 'dart:math';

/// Canonical measurement units supported by the Diet2Dine Meal Combo Builder.
class FoodMeasurementUnits {
  static const String g = 'g';
  static const String kg = 'kg';
  static const String ml = 'ml';
  static const String l = 'l';
  static const String pieces = 'pieces';
  static const String glass = 'glass';
  static const String katori = 'katori';
  static const String bowl = 'bowl';
  static const String cups = 'cups';
  static const String tablespoons = 'tablespoons';
  static const String teaspoons = 'teaspoons';
  static const String slices = 'slices';
  static const String servings = 'servings';

  static const List<String> all = [
    g,
    kg,
    ml,
    l,
    pieces,
    glass,
    katori,
    bowl,
    cups,
    tablespoons,
    teaspoons,
    slices,
    servings,
  ];

  static String displayLabel(String unit) {
    switch (normalize(unit)) {
      case g:
        return 'Grams (g)';
      case kg:
        return 'Kilograms (kg)';
      case ml:
        return 'Millilitres (ml)';
      case l:
        return 'Litres (L)';
      case pieces:
        return 'Pieces';
      case glass:
        return 'Glass (~250 ml)';
      case katori:
        return 'Katori (~150 g)';
      case bowl:
        return 'Bowl (~250 g)';
      case cups:
        return 'Cups (~200 g)';
      case tablespoons:
        return 'Tablespoons (~15 g)';
      case teaspoons:
        return 'Teaspoons (~5 g)';
      case slices:
        return 'Slices';
      case servings:
        return 'Servings';
      default:
        return unit;
    }
  }

  static String shortLabel(String unit) {
    switch (normalize(unit)) {
      case l:
        return 'L';
      case glass:
        return 'glass';
      case katori:
        return 'katori';
      case bowl:
        return 'bowl';
      case tablespoons:
        return 'tbsp';
      case teaspoons:
        return 'tsp';
      default:
        return normalize(unit);
    }
  }

  /// Default weight/volume equivalent for one unit (`250 ml` per glass, `150 g` per katori, etc.).
  static double? defaultMeasureAmount(String unit) {
    switch (normalize(unit)) {
      case g:
        return 1.0;
      case kg:
        return 1.0;
      case ml:
        return 1.0;
      case l:
        return 1.0;
      case glass:
        return 250.0;
      case katori:
        return 150.0;
      case bowl:
        return 250.0;
      case cups:
        return 200.0;
      case tablespoons:
        return 15.0;
      case teaspoons:
        return 5.0;
      default:
        return null;
    }
  }

  /// Default base unit (`ml` for liquids/glass, `g` for solid household measures, `kg`/`l` for bulk).
  static String defaultMeasureUnit(String unit) {
    switch (normalize(unit)) {
      case glass:
      case ml:
        return ml;
      case l:
        return l;
      case kg:
        return kg;
      default:
        return g;
    }
  }

  static String normalize(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower == 'gram' || lower == 'grams' || lower == 'gm' || lower == 'gms' || lower == 'g') {
      return g;
    }
    if (lower == 'kilogram' || lower == 'kilograms' || lower == 'kg' || lower == 'kgs') {
      return kg;
    }
    if (lower == 'millilitre' ||
        lower == 'millilitres' ||
        lower == 'milliliter' ||
        lower == 'milliliters' ||
        lower == 'ml') {
      return ml;
    }
    if (lower == 'litre' || lower == 'litres' || lower == 'liter' || lower == 'liters' || lower == 'l') {
      return l;
    }
    if (lower == 'piece' || lower == 'pieces' || lower == 'pc' || lower == 'pcs' || lower == 'no' || lower == 'nos') {
      return pieces;
    }
    if (lower == 'glass' || lower == 'glasses') {
      return glass;
    }
    if (lower == 'katori' || lower == 'katoris') {
      return katori;
    }
    if (lower == 'bowl' || lower == 'bowls') {
      return bowl;
    }
    if (lower == 'cup' || lower == 'cups') {
      return cups;
    }
    if (lower == 'tbsp' || lower == 'tablespoon' || lower == 'tablespoons') {
      return tablespoons;
    }
    if (lower == 'tsp' || lower == 'teaspoon' || lower == 'teaspoons') {
      return teaspoons;
    }
    if (lower == 'slice' || lower == 'slices') {
      return slices;
    }
    if (lower == 'serving' || lower == 'servings' || lower == 'plate') {
      return servings;
    }
    return lower.isEmpty ? servings : lower;
  }

  /// Parses an existing free-text portion string into `(quantity, normalizedUnit)`
  /// when unambiguous; falls back to `(1.0, 'servings')`.
  static ({double quantity, String unit}) parsePortion(String portion) {
    final lower = portion.trim().toLowerCase();
    final metricMatch = RegExp(
      r'(\d+(?:\.\d+)?)\s*(kg|kgs|gm|gms|grams|gram|g|ml|l|litres|liters|katoris?|bowls?|cups?|pieces?|pcs?|nos?|slices?|tbsp|tablespoons?|tsp|teaspoons?|servings?|plates?|glasses?)',
    ).firstMatch(lower);
    if (metricMatch != null) {
      final qty = double.tryParse(metricMatch.group(1) ?? '') ?? 1.0;
      final unit = normalize(metricMatch.group(2) ?? servings);
      return (quantity: qty > 0 ? qty : 1.0, unit: unit);
    }
    return (quantity: 1.0, unit: servings);
  }
}

/// Supported Meal Categories across Admin Combo Builder and Mobile Track My Food / My Plan.
class MealCategories {
  static const String earlyMorning = 'early_morning';
  static const String breakfast = 'breakfast';
  static const String lunch = 'lunch';
  static const String dinner = 'dinner';
  static const String preWorkout = 'pre_workout';
  static const String bedtime = 'bedtime';
  static const String others = 'others';

  static const List<String> all = [
    earlyMorning,
    breakfast,
    lunch,
    preWorkout,
    dinner,
    bedtime,
    others,
  ];

  static String normalize(String raw) {
    final lower = raw.trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    if (lower.contains('early') && lower.contains('morning')) {
      return earlyMorning;
    }
    if (lower.startsWith('breakfast')) return breakfast;
    if (lower.startsWith('lunch')) return lunch;
    if (lower.startsWith('dinner')) return dinner;
    if (lower.contains('pre') && lower.contains('workout')) return preWorkout;
    if (lower.contains('bed') && lower.contains('time')) return bedtime;
    if (lower == 'snack' || lower == 'evening_snack' || lower == 'others') {
      return others;
    }
    return all.contains(lower) ? lower : others;
  }

  static String label(String category) {
    switch (normalize(category)) {
      case earlyMorning:
        return 'Early Morning';
      case breakfast:
        return 'Breakfast';
      case lunch:
        return 'Lunch';
      case dinner:
        return 'Dinner';
      case preWorkout:
        return 'Pre-workout';
      case bedtime:
        return 'Bedtime';
      case others:
      default:
        return 'Others';
    }
  }

  static String defaultTime(String category) {
    switch (normalize(category)) {
      case earlyMorning:
        return '05:30 AM';
      case breakfast:
        return '08:30 AM';
      case lunch:
        return '01:30 PM';
      case preWorkout:
        return '05:00 PM';
      case dinner:
        return '08:00 PM';
      case bedtime:
        return '10:00 PM';
      case others:
      default:
        return '11:00 AM';
    }
  }

  /// Maps normalized Admin meal category to TrackMyFoodScreen carousel category keys.
  static String toTrackingKey(String category) {
    switch (normalize(category)) {
      case bedtime:
        return 'bed_time';
      default:
        return normalize(category);
    }
  }
}

/// Result of scaling a food item's nutrients for a selected `(quantity, unit)`.
class NutritionCalculationResult {
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatsGrams;
  final double fiberGrams;
  final bool isVerified;
  final bool needsReferenceConversion;
  final String? missingReason;
  final double? multiplier;

  const NutritionCalculationResult({
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatsGrams,
    this.fiberGrams = 0.0,
    required this.isVerified,
    this.needsReferenceConversion = false,
    this.missingReason,
    this.multiplier,
  });
}

/// Verified nutrient calculator enforcing compatible unit conversions without inventing values.
class FoodNutritionCalculator {
  static double _round1(double val) => (val * 10).round() / 10.0;

  static const Map<String, double> _volumeToMl = {
    FoodMeasurementUnits.ml: 1.0,
    FoodMeasurementUnits.l: 1000.0,
    FoodMeasurementUnits.teaspoons: 5.0,
    FoodMeasurementUnits.tablespoons: 15.0,
    FoodMeasurementUnits.katori: 150.0,
    FoodMeasurementUnits.cups: 200.0,
    FoodMeasurementUnits.bowl: 250.0,
    FoodMeasurementUnits.glass: 250.0,
  };

  /// Standard clinical household-measure-to-grams equivalents for solid/semi-solid foods.
  static const Map<String, double> _householdToGrams = {
    FoodMeasurementUnits.g: 1.0,
    FoodMeasurementUnits.kg: 1000.0,
    FoodMeasurementUnits.teaspoons: 5.0,
    FoodMeasurementUnits.tablespoons: 15.0,
    FoodMeasurementUnits.katori: 150.0,
    FoodMeasurementUnits.cups: 200.0,
    FoodMeasurementUnits.bowl: 250.0,
    FoodMeasurementUnits.glass: 250.0,
  };

  /// Returns the conversion factor between compatible physical units (`target = source * factor`).
  /// Supports metric weight/volume conversions and gram/ml household measures
  /// (`glass`, `katori`, `bowl`, `cups`, `tablespoons`, `teaspoons`).
  static double? compatibleUnitFactor(String fromUnit, String toUnit) {
    final from = FoodMeasurementUnits.normalize(fromUnit);
    final to = FoodMeasurementUnits.normalize(toUnit);
    if (from == to) return 1.0;
    final fromG = _householdToGrams[from];
    final toG = _householdToGrams[to];
    if (fromG != null && toG != null) {
      return fromG / toG;
    }
    final fromMl = _volumeToMl[from];
    final toMl = _volumeToMl[to];
    if (fromMl != null && toMl != null) {
      return fromMl / toMl;
    }
    // Bridge metric weight <-> volume (g/kg <-> ml/L) at 1g ≈ 1ml when needed
    final bridgeFrom = _householdToGrams[from] ?? _volumeToMl[from];
    final bridgeTo = _householdToGrams[to] ?? _volumeToMl[to];
    if (bridgeFrom != null && bridgeTo != null) {
      return bridgeFrom / bridgeTo;
    }
    return null;
  }

  /// Lists all units that currently have a mathematically verified conversion path from
  /// [referenceUnit] and [unitConversions].
  static List<String> availableUnitsFor({
    required String referenceUnit,
    Map<String, double> unitConversions = const {},
  }) {
    final normalizedRef = FoodMeasurementUnits.normalize(referenceUnit);
    final available = <String>{normalizedRef};

    void addCompatibleFamily(String unit) {
      for (final candidate in FoodMeasurementUnits.all) {
        if (compatibleUnitFactor(unit, candidate) != null) {
          available.add(candidate);
        }
      }
    }

    addCompatibleFamily(normalizedRef);
    for (final entry in unitConversions.entries) {
      if (entry.value > 0) {
        final normKey = FoodMeasurementUnits.normalize(entry.key);
        available.add(normKey);
        addCompatibleFamily(normKey);
      }
    }

    return FoodMeasurementUnits.all.where(available.contains).toList();
  }

  /// Calculates item nutrients using:
  /// `Nutrient for selected quantity = Nutrient per reference quantity * Selected quantity / Reference quantity`.
  static NutritionCalculationResult calculate({
    required double selectedQuantity,
    required String selectedUnit,
    required double referenceQuantity,
    required String referenceUnit,
    required double caloriesPerRef,
    required double proteinPerRef,
    required double carbsPerRef,
    required double fatsPerRef,
    double fiberPerRef = 0.0,
    bool hasVerifiedNutrition = true,
    Map<String, double> unitConversions = const {},
  }) {
    if (!hasVerifiedNutrition ||
        (caloriesPerRef <= 0 &&
            proteinPerRef <= 0 &&
            carbsPerRef <= 0 &&
            fatsPerRef <= 0)) {
      return const NutritionCalculationResult(
        calories: 0,
        proteinGrams: 0,
        carbsGrams: 0,
        fatsGrams: 0,
        fiberGrams: 0,
        isVerified: false,
        missingReason: 'Missing verified nutrition data for this food.',
      );
    }

    if (selectedQuantity <= 0 || referenceQuantity <= 0) {
      return const NutritionCalculationResult(
        calories: 0,
        proteinGrams: 0,
        carbsGrams: 0,
        fatsGrams: 0,
        fiberGrams: 0,
        isVerified: false,
        missingReason: 'Quantity and reference quantity must be greater than zero.',
      );
    }

    final normSelected = FoodMeasurementUnits.normalize(selectedUnit);
    final normRef = FoodMeasurementUnits.normalize(referenceUnit);
    double? multiplier;

    if (normSelected == normRef) {
      multiplier = selectedQuantity / referenceQuantity;
    } else {
      // Honor explicit per-food density conversions first (e.g., 1 cup Red Rice = 180g)
      for (final entry in unitConversions.entries) {
        if (entry.value <= 0) continue;
        final convUnit = FoodMeasurementUnits.normalize(entry.key);
        if (normSelected == convUnit) {
          multiplier = (selectedQuantity * entry.value) / referenceQuantity;
          break;
        }
      }
      multiplier ??= () {
        final directFactor = compatibleUnitFactor(normSelected, normRef);
        if (directFactor != null) {
          return (selectedQuantity * directFactor) / referenceQuantity;
        }
        for (final entry in unitConversions.entries) {
          if (entry.value <= 0) continue;
          final convUnit = FoodMeasurementUnits.normalize(entry.key);
          final factorFromSelectedToConv = compatibleUnitFactor(normSelected, convUnit);
          if (factorFromSelectedToConv != null) {
            return (selectedQuantity * factorFromSelectedToConv * entry.value) /
                referenceQuantity;
          }
        }
        return null;
      }();
    }

    if (multiplier == null) {
      return NutritionCalculationResult(
        calories: 0,
        proteinGrams: 0,
        carbsGrams: 0,
        fatsGrams: 0,
        isVerified: false,
        needsReferenceConversion: true,
        missingReason:
            'No verified conversion from $normSelected to $referenceQuantity $normRef.',
      );
    }

    return NutritionCalculationResult(
      calories: max(0, (caloriesPerRef * multiplier).round()),
      proteinGrams: _round1(max(0.0, proteinPerRef * multiplier)),
      carbsGrams: _round1(max(0.0, carbsPerRef * multiplier)),
      fatsGrams: _round1(max(0.0, fatsPerRef * multiplier)),
      fiberGrams: _round1(max(0.0, fiberPerRef * multiplier)),
      isVerified: true,
      multiplier: multiplier,
    );
  }
}

/// Immutable food entry snapshot stored inside a prescribed meal combo / diet plan.
class MealComboFoodItem {
  final String itemId;
  final String foodId;
  final String name;
  final double quantity;
  final String unit;
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatsGrams;
  final bool hasVerifiedNutrition;
  final double referenceQuantity;
  final String referenceUnit;
  final double caloriesPerRef;
  final double proteinPerRef;
  final double carbsPerRef;
  final double fatsPerRef;
  final Map<String, double> unitConversions;
  final String? imageUrl;

  const MealComboFoodItem({
    required this.itemId,
    required this.foodId,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatsGrams,
    this.hasVerifiedNutrition = true,
    this.referenceQuantity = 1.0,
    this.referenceUnit = FoodMeasurementUnits.servings,
    this.caloriesPerRef = 0.0,
    this.proteinPerRef = 0.0,
    this.carbsPerRef = 0.0,
    this.fatsPerRef = 0.0,
    this.unitConversions = const {},
    this.imageUrl,
  });

  String get formattedQuantity {
    final qtyStr = quantity == quantity.roundToDouble()
        ? quantity.toInt().toString()
        : quantity.toStringAsFixed(1);
    return '$qtyStr ${FoodMeasurementUnits.shortLabel(unit)}';
  }

  String get summaryLine => '$name ($formattedQuantity)';

  MealComboFoodItem recalculate(double newQuantity, String newUnit) {
    final res = FoodNutritionCalculator.calculate(
      selectedQuantity: newQuantity,
      selectedUnit: newUnit,
      referenceQuantity: referenceQuantity,
      referenceUnit: referenceUnit,
      caloriesPerRef: caloriesPerRef,
      proteinPerRef: proteinPerRef,
      carbsPerRef: carbsPerRef,
      fatsPerRef: fatsPerRef,
      hasVerifiedNutrition: hasVerifiedNutrition,
      unitConversions: unitConversions,
    );
    return copyWith(
      quantity: newQuantity,
      unit: FoodMeasurementUnits.normalize(newUnit),
      calories: res.calories,
      proteinGrams: res.proteinGrams,
      carbsGrams: res.carbsGrams,
      fatsGrams: res.fatsGrams,
      hasVerifiedNutrition: res.isVerified,
    );
  }

  MealComboFoodItem copyWith({
    String? itemId,
    String? foodId,
    String? name,
    double? quantity,
    String? unit,
    int? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatsGrams,
    bool? hasVerifiedNutrition,
    double? referenceQuantity,
    String? referenceUnit,
    double? caloriesPerRef,
    double? proteinPerRef,
    double? carbsPerRef,
    double? fatsPerRef,
    Map<String, double>? unitConversions,
    String? imageUrl,
  }) {
    return MealComboFoodItem(
      itemId: itemId ?? this.itemId,
      foodId: foodId ?? this.foodId,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatsGrams: fatsGrams ?? this.fatsGrams,
      hasVerifiedNutrition: hasVerifiedNutrition ?? this.hasVerifiedNutrition,
      referenceQuantity: referenceQuantity ?? this.referenceQuantity,
      referenceUnit: referenceUnit ?? this.referenceUnit,
      caloriesPerRef: caloriesPerRef ?? this.caloriesPerRef,
      proteinPerRef: proteinPerRef ?? this.proteinPerRef,
      carbsPerRef: carbsPerRef ?? this.carbsPerRef,
      fatsPerRef: fatsPerRef ?? this.fatsPerRef,
      unitConversions: unitConversions ?? this.unitConversions,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'itemId': itemId,
      'foodId': foodId,
      'name': name,
      'quantity': quantity,
      'unit': unit,
      'calories': calories,
      'proteinGrams': proteinGrams,
      'carbsGrams': carbsGrams,
      'fatsGrams': fatsGrams,
      'hasVerifiedNutrition': hasVerifiedNutrition,
      'referenceQuantity': referenceQuantity,
      'referenceUnit': referenceUnit,
      'caloriesPerRef': caloriesPerRef,
      'proteinPerRef': proteinPerRef,
      'carbsPerRef': carbsPerRef,
      'fatsPerRef': fatsPerRef,
      if (unitConversions.isNotEmpty) 'unitConversions': unitConversions,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
    };
  }

  factory MealComboFoodItem.fromMap(Map<String, dynamic> map) {
    final rawConv = map['unitConversions'];
    final parsedConv = <String, double>{};
    if (rawConv is Map) {
      rawConv.forEach((k, v) {
        final d = (v as num?)?.toDouble();
        if (d != null && d > 0) parsedConv[k.toString()] = d;
      });
    }
    return MealComboFoodItem(
      itemId: map['itemId'] as String? ?? '',
      foodId: map['foodId'] as String? ?? '',
      name: map['name'] as String? ?? 'Food Item',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 1.0,
      unit: map['unit'] as String? ?? FoodMeasurementUnits.servings,
      calories: (map['calories'] as num?)?.toInt() ?? 0,
      proteinGrams: (map['proteinGrams'] as num?)?.toDouble() ?? 0.0,
      carbsGrams: (map['carbsGrams'] as num?)?.toDouble() ?? 0.0,
      fatsGrams: (map['fatsGrams'] as num?)?.toDouble() ?? 0.0,
      hasVerifiedNutrition: map['hasVerifiedNutrition'] as bool? ?? true,
      referenceQuantity: (map['referenceQuantity'] as num?)?.toDouble() ?? 1.0,
      referenceUnit:
          map['referenceUnit'] as String? ?? FoodMeasurementUnits.servings,
      caloriesPerRef: (map['caloriesPerRef'] as num?)?.toDouble() ?? 0.0,
      proteinPerRef: (map['proteinPerRef'] as num?)?.toDouble() ?? 0.0,
      carbsPerRef: (map['carbsPerRef'] as num?)?.toDouble() ?? 0.0,
      fatsPerRef: (map['fatsPerRef'] as num?)?.toDouble() ?? 0.0,
      unitConversions: parsedConv,
      imageUrl: map['imageUrl'] as String?,
    );
  }
}

/// Aggregated nutritional summary for a custom meal combo.
class MealComboNutritionTotals {
  final int totalCalories;
  final double totalProtein;
  final double totalCarbs;
  final double totalFats;
  final bool allItemsVerified;
  final int unverifiedCount;

  const MealComboNutritionTotals({
    required this.totalCalories,
    required this.totalProtein,
    required this.totalCarbs,
    required this.totalFats,
    required this.allItemsVerified,
    required this.unverifiedCount,
  });

  factory MealComboNutritionTotals.fromItems(List<MealComboFoodItem> items) {
    int cal = 0;
    double pro = 0.0;
    double carbs = 0.0;
    double fats = 0.0;
    int unverified = 0;

    for (final item in items) {
      if (item.hasVerifiedNutrition) {
        cal += item.calories;
        pro += item.proteinGrams;
        carbs += item.carbsGrams;
        fats += item.fatsGrams;
      } else {
        unverified++;
      }
    }

    double r1(double v) => (v * 10).round() / 10.0;
    return MealComboNutritionTotals(
      totalCalories: cal,
      totalProtein: r1(pro),
      totalCarbs: r1(carbs),
      totalFats: r1(fats),
      allItemsVerified: items.isNotEmpty && unverified == 0,
      unverifiedCount: unverified,
    );
  }
}
