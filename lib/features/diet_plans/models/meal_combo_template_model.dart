import '../data/food_image_catalog.dart';
import 'meal_combo_models.dart';
import 'meal_model.dart';

/// Reusable admin-authored meal combo template stored independently in
/// `/meal_combo_templates/{templateId}` so it can be reused across multiple
/// patients without mutating previously published patient prescriptions.
class MealComboTemplateModel {
  final String templateId;
  final String category; // 'breakfast', 'lunch', 'dinner'
  final String name;
  final String description;
  final List<MealComboFoodItem> foodItems;
  final String? targetUserId;
  final String? targetUserName;
  final String? updatedBy;
  final DateTime? updatedAt;

  const MealComboTemplateModel({
    required this.templateId,
    required this.category,
    required this.name,
    this.description = '',
    this.foodItems = const [],
    this.targetUserId,
    this.targetUserName,
    this.updatedBy,
    this.updatedAt,
  });

  bool get isPatientSpecific =>
      (targetUserId != null && targetUserId!.isNotEmpty) ||
      templateId.startsWith('custom_');

  /// Returns true when this template belongs in [userId]'s selector grid:
  /// global reusable library templates plus custom combos created specifically
  /// for [userId]. Prevents custom combos for one patient from appearing for others.
  bool isVisibleForPatient(String userId, {String? patientName}) {
    if (targetUserId != null && targetUserId!.isNotEmpty) {
      return targetUserId == userId;
    }
    if (!templateId.startsWith('custom_')) {
      return true;
    }
    final cleanName = patientName?.trim() ?? '';
    if (cleanName.isNotEmpty) {
      return name.contains('— $cleanName') || name.contains('- $cleanName');
    }
    return false;
  }

  MealComboNutritionTotals get totals =>
      MealComboNutritionTotals.fromItems(foodItems);

  int get totalCalories => totals.totalCalories;
  double get totalProtein => totals.totalProtein;
  double get totalCarbs => totals.totalCarbs;
  double get totalFats => totals.totalFats;
  bool get hasVerifiedNutrition => totals.allItemsVerified;

  String get summaryPortion {
    if (foodItems.isEmpty) return description.isNotEmpty ? description : name;
    return foodItems.map((i) => i.summaryLine).join(' + ');
  }

  /// Produces an immutable snapshot [MealModel] for a patient's published diet plan.
  MealModel toMealModelSnapshot({
    String? mealId,
    String? time,
    int order = 0,
    String status = 'published',
    int version = 1,
  }) {
    final normCat = MealCategories.normalize(category);
    final resolvedItems = foodItems
        .map(
          (fi) => fi.copyWith(
            imageUrl: FoodImageCatalog.resolve(
              foodId: fi.foodId,
              explicitImageUrl: fi.imageUrl,
              foodName: fi.name,
            ),
          ),
        )
        .toList();
    final primaryImg = resolvedItems.isNotEmpty
        ? resolvedItems.first.imageUrl
        : null;
    return MealModel(
      mealId: mealId ?? '${normCat}_$templateId',
      name: name,
      mealType: normCat,
      time: time ?? MealCategories.defaultTime(normCat),
      portion: summaryPortion,
      description: description.isNotEmpty ? description : summaryPortion,
      instructions: description,
      imageUrl: primaryImg,
      order: order,
      calories: totalCalories,
      proteinGrams: totalProtein,
      carbsGrams: totalCarbs,
      fatsGrams: totalFats,
      foodItems: resolvedItems,
      status: status,
      version: version,
      hasVerifiedNutrition: hasVerifiedNutrition,
    );
  }

  MealComboTemplateModel copyWith({
    String? templateId,
    String? category,
    String? name,
    String? description,
    List<MealComboFoodItem>? foodItems,
    String? targetUserId,
    String? targetUserName,
    String? updatedBy,
    DateTime? updatedAt,
  }) {
    return MealComboTemplateModel(
      templateId: templateId ?? this.templateId,
      category: category ?? this.category,
      name: name ?? this.name,
      description: description ?? this.description,
      foodItems: foodItems ?? this.foodItems,
      targetUserId: targetUserId ?? this.targetUserId,
      targetUserName: targetUserName ?? this.targetUserName,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _parseDate(dynamic val) {
    if (val == null) return null;
    if (val is DateTime) return val;
    if (val is String) return DateTime.tryParse(val);
    try {
      return (val as dynamic).toDate() as DateTime?;
    } catch (_) {
      return null;
    }
  }

  factory MealComboTemplateModel.fromMap(
    Map<String, dynamic> map,
    String docId,
  ) {
    final rawItems = (map['foodItems'] as List<dynamic>?)
            ?.map(
              (e) =>
                  MealComboFoodItem.fromMap(Map<String, dynamic>.from(e as Map)),
            )
            .toList() ??
        const <MealComboFoodItem>[];

    return MealComboTemplateModel(
      templateId: docId,
      category: MealCategories.normalize(map['category'] as String? ?? 'breakfast'),
      name: map['name'] as String? ?? 'Custom Combo',
      description: map['description'] as String? ?? '',
      foodItems: rawItems,
      targetUserId: map['targetUserId'] as String?,
      targetUserName: map['targetUserName'] as String?,
      updatedBy: map['updatedBy'] as String?,
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'templateId': templateId,
      'category': MealCategories.normalize(category),
      'name': name,
      'description': description,
      'foodItems': foodItems.map((e) => e.toMap()).toList(),
      'totalCalories': totalCalories,
      'totalProtein': totalProtein,
      'totalCarbs': totalCarbs,
      'totalFats': totalFats,
      'hasVerifiedNutrition': hasVerifiedNutrition,
      if (targetUserId != null && targetUserId!.isNotEmpty)
        'targetUserId': targetUserId,
      if (targetUserName != null && targetUserName!.isNotEmpty)
        'targetUserName': targetUserName,
      if (updatedBy != null) 'updatedBy': updatedBy,
    };
  }
}

/// Patient-specific custom meal slot attached inside Plan Builder's `4. Custom` tab
/// alongside Breakfast, Lunch, and Dinner.
class CustomMealSlotAssignment {
  final String slotKey;
  final String slotLabel;
  final String categoryKey; // 'others', 'pre_workout', 'bedtime'
  final String targetTime;
  final MealComboTemplateModel template;

  const CustomMealSlotAssignment({
    required this.slotKey,
    required this.slotLabel,
    this.categoryKey = 'others',
    required this.targetTime,
    required this.template,
  });

  CustomMealSlotAssignment copyWith({
    String? slotKey,
    String? slotLabel,
    String? categoryKey,
    String? targetTime,
    MealComboTemplateModel? template,
  }) {
    return CustomMealSlotAssignment(
      slotKey: slotKey ?? this.slotKey,
      slotLabel: slotLabel ?? this.slotLabel,
      categoryKey: categoryKey ?? this.categoryKey,
      targetTime: targetTime ?? this.targetTime,
      template: template ?? this.template,
    );
  }
}
