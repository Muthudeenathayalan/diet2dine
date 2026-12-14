import '../../diet_plans/models/meal_model.dart';

/// Clinical Meal Swap Model
/// Represents a dietitian-vetted and clinically matched alternative dish
/// that patients can safely swap into their meal schedule when ingredients
/// are missing or preferences change.
class ClinicalMealSwapModel {
  final String id;
  final String slotCategory; // 'breakfast', 'lunch', 'dinner', 'pre_workout', 'bed_time'
  final String dishName;
  final String portion;
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatsGrams;
  final double fiberGrams;
  final int prepTimeMinutes;
  final String prepComplexity; // 'Quick Pantry Prep', 'No-Cook Quick Fix', '15-min Cook'
  final String clinicalRationale; // Why this swap is approved by the dietitian
  final List<String> clinicalTags; // e.g. ['Low Glycemic', 'Goitrogen Safe', 'High Fiber']
  final List<String> suitableConditions; // e.g. ['Hypothyroidism', 'Diabetes', 'Hypertension']
  final String dietaryType; // 'Vegetarian', 'Non-Vegetarian', 'Eggetarian', 'Vegan'
  final String imageAsset;
  final List<String> ingredients;
  final String instructions;
  final String verifiedBy;

  const ClinicalMealSwapModel({
    required this.id,
    required this.slotCategory,
    required this.dishName,
    required this.portion,
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatsGrams,
    required this.fiberGrams,
    required this.prepTimeMinutes,
    required this.prepComplexity,
    required this.clinicalRationale,
    required this.clinicalTags,
    this.suitableConditions = const ['General Wellness', 'Thyroid Care', 'Caloric Deficit'],
    this.dietaryType = 'Vegetarian',
    this.imageAsset = 'assets/images/rice_dal.jpg',
    this.ingredients = const [],
    this.instructions = '',
    this.verifiedBy = 'Dt. Ananya, Lead Clinical Nutritionist',
  });

  /// Converts this swap model into a standard MealModel for seamless integration
  /// with existing FocusPlateHero, MealDetailsScreen, and tracking workflows.
  MealModel toMealModel({required String mealId, required String time}) {
    return MealModel(
      mealId: mealId,
      name: dishName,
      mealType: slotCategory,
      time: time,
      portion: portion,
      description: ingredients.isNotEmpty
          ? ingredients.join(', ')
          : '$dishName prepared with clinical portion control ($calories kcal).',
      instructions: instructions.isNotEmpty
          ? instructions
          : clinicalRationale,
      imageUrl: imageAsset,
    );
  }

  ClinicalMealSwapModel copyWith({
    String? id,
    String? slotCategory,
    String? dishName,
    String? portion,
    int? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatsGrams,
    double? fiberGrams,
    int? prepTimeMinutes,
    String? prepComplexity,
    String? clinicalRationale,
    List<String>? clinicalTags,
    List<String>? suitableConditions,
    String? dietaryType,
    String? imageAsset,
    List<String>? ingredients,
    String? instructions,
    String? verifiedBy,
  }) {
    return ClinicalMealSwapModel(
      id: id ?? this.id,
      slotCategory: slotCategory ?? this.slotCategory,
      dishName: dishName ?? this.dishName,
      portion: portion ?? this.portion,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatsGrams: fatsGrams ?? this.fatsGrams,
      fiberGrams: fiberGrams ?? this.fiberGrams,
      prepTimeMinutes: prepTimeMinutes ?? this.prepTimeMinutes,
      prepComplexity: prepComplexity ?? this.prepComplexity,
      clinicalRationale: clinicalRationale ?? this.clinicalRationale,
      clinicalTags: clinicalTags ?? this.clinicalTags,
      suitableConditions: suitableConditions ?? this.suitableConditions,
      dietaryType: dietaryType ?? this.dietaryType,
      imageAsset: imageAsset ?? this.imageAsset,
      ingredients: ingredients ?? this.ingredients,
      instructions: instructions ?? this.instructions,
      verifiedBy: verifiedBy ?? this.verifiedBy,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'slotCategory': slotCategory,
      'dishName': dishName,
      'portion': portion,
      'calories': calories,
      'proteinGrams': proteinGrams,
      'carbsGrams': carbsGrams,
      'fatsGrams': fatsGrams,
      'fiberGrams': fiberGrams,
      'prepTimeMinutes': prepTimeMinutes,
      'prepComplexity': prepComplexity,
      'clinicalRationale': clinicalRationale,
      'clinicalTags': clinicalTags,
      'suitableConditions': suitableConditions,
      'dietaryType': dietaryType,
      'imageAsset': imageAsset,
      'ingredients': ingredients,
      'instructions': instructions,
      'verifiedBy': verifiedBy,
    };
  }

  factory ClinicalMealSwapModel.fromMap(Map<String, dynamic> map) {
    return ClinicalMealSwapModel(
      id: map['id'] as String? ?? '',
      slotCategory: map['slotCategory'] as String? ?? 'lunch',
      dishName: map['dishName'] as String? ?? '',
      portion: map['portion'] as String? ?? '',
      calories: (map['calories'] as num?)?.toInt() ?? 300,
      proteinGrams: (map['proteinGrams'] as num?)?.toDouble() ?? 10.0,
      carbsGrams: (map['carbsGrams'] as num?)?.toDouble() ?? 40.0,
      fatsGrams: (map['fatsGrams'] as num?)?.toDouble() ?? 6.0,
      fiberGrams: (map['fiberGrams'] as num?)?.toDouble() ?? 5.0,
      prepTimeMinutes: (map['prepTimeMinutes'] as num?)?.toInt() ?? 15,
      prepComplexity: map['prepComplexity'] as String? ?? 'Quick Pantry Prep',
      clinicalRationale: map['clinicalRationale'] as String? ?? '',
      clinicalTags: (map['clinicalTags'] as List<dynamic>?)?.cast<String>() ?? [],
      suitableConditions:
          (map['suitableConditions'] as List<dynamic>?)?.cast<String>() ?? [],
      dietaryType: map['dietaryType'] as String? ?? 'Vegetarian',
      imageAsset: map['imageAsset'] as String? ?? 'assets/images/rice_dal.jpg',
      ingredients: (map['ingredients'] as List<dynamic>?)?.cast<String>() ?? [],
      instructions: map['instructions'] as String? ?? '',
      verifiedBy: map['verifiedBy'] as String? ?? 'Dt. Ananya, Lead Clinical Nutritionist',
    );
  }
}

