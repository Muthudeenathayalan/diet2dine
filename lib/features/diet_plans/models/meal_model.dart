import 'meal_combo_models.dart';

class MealModel {
  final String mealId;
  final String name;
  final String mealType; // 'breakfast', 'lunch', 'dinner', 'pre_workout', 'bedtime', 'others'
  final String time; // e.g. "08:00 AM"
  final String portion; // e.g. "1 bowl (250g)"
  final String description; // ingredients & summary
  final String instructions; // clinical/eating instructions
  final String? imageUrl;
  final String? videoUrl;
  final int order;
  final int? calories;
  final double? proteinGrams;
  final double? carbsGrams;
  final double? fatsGrams;
  final List<MealComboFoodItem> foodItems;
  final String status; // 'draft', 'published', 'updated', 'archived'
  final int version;
  final bool hasVerifiedNutrition;
  final String? customSlotName;

  const MealModel({
    required this.mealId,
    required this.name,
    this.mealType = 'others',
    required this.time,
    required this.portion,
    required this.description,
    this.instructions = '',
    this.imageUrl,
    this.videoUrl,
    this.order = 0,
    this.calories,
    this.proteinGrams,
    this.carbsGrams,
    this.fatsGrams,
    this.foodItems = const [],
    this.status = 'published',
    this.version = 1,
    this.hasVerifiedNutrition = true,
    this.customSlotName,
  });

  String get dietitianNote => instructions;

  MealComboNutritionTotals? get comboTotals => foodItems.isNotEmpty
      ? MealComboNutritionTotals.fromItems(foodItems)
      : null;

  int? get effectiveCalories => comboTotals?.totalCalories ?? calories;
  double? get effectiveProtein => comboTotals?.totalProtein ?? proteinGrams;
  double? get effectiveCarbs => comboTotals?.totalCarbs ?? carbsGrams;
  double? get effectiveFats => comboTotals?.totalFats ?? fatsGrams;

  factory MealModel.fromMap(Map<String, dynamic> map) {
    final rawFoodItems = (map['foodItems'] as List<dynamic>?)
            ?.whereType<Map>()
            .map((e) => MealComboFoodItem.fromMap(Map<String, dynamic>.from(e)))
            .toList() ??
        const <MealComboFoodItem>[];

    return MealModel(
      mealId: map['mealId'] as String? ?? '',
      name: map['name'] as String? ?? 'Meal',
      mealType: map['mealType'] as String? ?? 'others',
      time: map['time'] as String? ?? '12:00 PM',
      portion: map['portion'] as String? ?? '1 serving',
      description: map['description'] as String? ?? '',
      instructions: map['instructions'] as String? ?? '',
      imageUrl: map['imageUrl'] as String?,
      videoUrl: map['videoUrl'] as String?,
      order: (map['order'] as num?)?.toInt() ?? 0,
      calories: (map['calories'] as num?)?.toInt(),
      proteinGrams: (map['proteinGrams'] as num?)?.toDouble(),
      carbsGrams: (map['carbsGrams'] as num?)?.toDouble(),
      fatsGrams: (map['fatsGrams'] as num?)?.toDouble(),
      foodItems: rawFoodItems,
      status: map['status'] as String? ?? 'published',
      version: (map['version'] as num?)?.toInt() ?? 1,
      hasVerifiedNutrition: map['hasVerifiedNutrition'] as bool? ?? true,
      customSlotName: map['customSlotName'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'mealId': mealId,
      'name': name,
      'mealType': mealType,
      'time': time,
      'portion': portion,
      'description': description,
      'instructions': instructions,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (videoUrl != null) 'videoUrl': videoUrl,
      'order': order,
      if (effectiveCalories != null) 'calories': effectiveCalories,
      if (effectiveProtein != null) 'proteinGrams': effectiveProtein,
      if (effectiveCarbs != null) 'carbsGrams': effectiveCarbs,
      if (effectiveFats != null) 'fatsGrams': effectiveFats,
      if (foodItems.isNotEmpty)
        'foodItems': foodItems.map((e) => e.toMap()).toList(),
      'status': status,
      'version': version,
      'hasVerifiedNutrition': hasVerifiedNutrition,
      if (customSlotName != null && customSlotName!.trim().isNotEmpty)
        'customSlotName': customSlotName!.trim(),
    };
  }

  MealModel copyWith({
    String? mealId,
    String? name,
    String? mealType,
    String? time,
    String? portion,
    String? description,
    String? instructions,
    String? imageUrl,
    String? videoUrl,
    int? order,
    int? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatsGrams,
    List<MealComboFoodItem>? foodItems,
    String? status,
    int? version,
    bool? hasVerifiedNutrition,
    String? customSlotName,
  }) {
    return MealModel(
      mealId: mealId ?? this.mealId,
      name: name ?? this.name,
      mealType: mealType ?? this.mealType,
      time: time ?? this.time,
      portion: portion ?? this.portion,
      description: description ?? this.description,
      instructions: instructions ?? this.instructions,
      imageUrl: imageUrl ?? this.imageUrl,
      videoUrl: videoUrl ?? this.videoUrl,
      order: order ?? this.order,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatsGrams: fatsGrams ?? this.fatsGrams,
      foodItems: foodItems ?? this.foodItems,
      status: status ?? this.status,
      version: version ?? this.version,
      hasVerifiedNutrition: hasVerifiedNutrition ?? this.hasVerifiedNutrition,
      customSlotName: customSlotName ?? this.customSlotName,
    );
  }
}
