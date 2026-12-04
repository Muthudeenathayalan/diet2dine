class MealModel {
  final String mealId;
  final String name;
  final String mealType; // 'breakfast', 'lunch', 'dinner', 'snack', 'custom'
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

  const MealModel({
    required this.mealId,
    required this.name,
    this.mealType = 'custom',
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
  });

  String get dietitianNote => instructions;

  factory MealModel.fromMap(Map<String, dynamic> map) {
    return MealModel(
      mealId: map['mealId'] as String? ?? '',
      name: map['name'] as String? ?? 'Meal',
      mealType: map['mealType'] as String? ?? 'custom',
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
      if (calories != null) 'calories': calories,
      if (proteinGrams != null) 'proteinGrams': proteinGrams,
      if (carbsGrams != null) 'carbsGrams': carbsGrams,
      if (fatsGrams != null) 'fatsGrams': fatsGrams,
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
    );
  }
}
