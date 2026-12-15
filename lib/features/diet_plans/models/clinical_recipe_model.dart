import 'package:flutter/material.dart';
import 'meal_combo_models.dart';

/// Clinical Recipe Model representing clinician-formulated meals from Diet2Dine repository
class ClinicalRecipeModel {
  final String id;
  final String name;
  final String category;
  final String subCategory;
  final String dietType; // 'Veg', 'Non-Veg', 'Eggetarian'
  final int calories;
  final double protein;
  final double fat;
  final double carbs;
  final double fiber;
  final String portion;
  final List<String> mealSlots;
  final List<String> ingredients;
  final List<String> preparationSteps;
  final List<String> tags;
  final String? imageUrl;
  final double? referenceQuantity;
  final String? referenceUnit;
  final Map<String, double> unitConversions;
  final bool isNutritionVerified;
  final Map<String, double> micronutrients;
  final bool showMicronutrients;

  const ClinicalRecipeModel({
    required this.id,
    required this.name,
    required this.category,
    required this.subCategory,
    required this.dietType,
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.fiber,
    required this.portion,
    required this.mealSlots,
    required this.ingredients,
    required this.preparationSteps,
    required this.tags,
    this.imageUrl,
    this.referenceQuantity,
    this.referenceUnit,
    this.unitConversions = const {},
    this.isNutritionVerified = true,
    this.micronutrients = const {},
    this.showMicronutrients = false,
  });

  double get effectiveReferenceQuantity =>
      (referenceQuantity != null && referenceQuantity! > 0)
          ? referenceQuantity!
          : FoodMeasurementUnits.parsePortion(portion).quantity;

  String get effectiveReferenceUnit =>
      (referenceUnit != null && referenceUnit!.trim().isNotEmpty)
          ? FoodMeasurementUnits.normalize(referenceUnit!)
          : FoodMeasurementUnits.parsePortion(portion).unit;

  bool get hasVerifiedNutrition =>
      isNutritionVerified &&
      (calories > 0 || protein > 0 || carbs > 0 || fat > 0);

  List<String> get supportedUnits => FoodNutritionCalculator.availableUnitsFor(
        referenceUnit: effectiveReferenceUnit,
        unitConversions: unitConversions,
      );

  factory ClinicalRecipeModel.fromMap(Map<String, dynamic> map, String docId) {
    final rawConv = map['unitConversions'];
    final parsedConv = <String, double>{};
    if (rawConv is Map) {
      rawConv.forEach((k, v) {
        final d = (v as num?)?.toDouble();
        if (d != null && d > 0) parsedConv[k.toString()] = d;
      });
    }
    final rawMicro = map['micronutrients'];
    final parsedMicro = <String, double>{};
    if (rawMicro is Map) {
      rawMicro.forEach((k, v) {
        final d = (v as num?)?.toDouble();
        if (d != null && d > 0) parsedMicro[k.toString()] = d;
      });
    }
    return ClinicalRecipeModel(
      id: map['id'] as String? ?? docId,
      name: map['name'] as String? ?? 'Recipe',
      category: map['category'] as String? ?? 'Custom Clinical Formulations',
      subCategory: map['subCategory'] as String? ?? '',
      dietType: map['dietType'] as String? ?? 'Veg',
      calories: (map['calories'] as num?)?.toInt() ?? 0,
      protein: (map['protein'] as num?)?.toDouble() ?? 0.0,
      fat: (map['fat'] as num?)?.toDouble() ?? 0.0,
      carbs: (map['carbs'] as num?)?.toDouble() ?? 0.0,
      fiber: (map['fiber'] as num?)?.toDouble() ?? 0.0,
      portion: map['portion'] as String? ?? '1 serving',
      mealSlots: (map['mealSlots'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      ingredients: (map['ingredients'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      preparationSteps: (map['preparationSteps'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      tags: (map['tags'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      imageUrl: map['imageUrl'] as String?,
      referenceQuantity: (map['referenceQuantity'] as num?)?.toDouble(),
      referenceUnit: map['referenceUnit'] as String?,
      unitConversions: parsedConv,
      isNutritionVerified: map['isNutritionVerified'] as bool? ?? true,
      micronutrients: parsedMicro,
      showMicronutrients: map['showMicronutrients'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'subCategory': subCategory,
      'dietType': dietType,
      'calories': calories,
      'protein': protein,
      'fat': fat,
      'carbs': carbs,
      'fiber': fiber,
      'portion': portion,
      'mealSlots': mealSlots,
      'ingredients': ingredients,
      'preparationSteps': preparationSteps,
      'tags': tags,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
      'referenceQuantity': effectiveReferenceQuantity,
      'referenceUnit': effectiveReferenceUnit,
      if (unitConversions.isNotEmpty) 'unitConversions': unitConversions,
      'isNutritionVerified': hasVerifiedNutrition,
      if (micronutrients.isNotEmpty) 'micronutrients': micronutrients,
      'showMicronutrients': showMicronutrients && micronutrients.isNotEmpty,
    };
  }

  List<({String label, String value})> get visibleMicronutrientBadges {
    if (!showMicronutrients || micronutrients.isEmpty) return const [];
    final badges = <({String label, String value})>[];
    micronutrients.forEach((key, val) {
      if (val <= 0) return;
      final formatted = val == val.roundToDouble()
          ? val.toInt().toString()
          : val.toStringAsFixed(1);
      final match = RegExp(r'^(.+?)\s*\(([^)]+)\)$').firstMatch(key.trim());
      if (match != null) {
        badges.add((
          label: match.group(1)!.trim(),
          value: '$formatted ${match.group(2)!.trim()}',
        ));
      } else {
        badges.add((label: key.trim(), value: formatted));
      }
    });
    return badges;
  }

  bool get isVeg => dietType == 'Veg';
  bool get isEggetarian => dietType == 'Eggetarian';
  bool get isNonVeg => dietType == 'Non-Veg';

  String get cleanTitle {
    String clean = name;
    if (clean.startsWith('-') && clean.contains('- -')) {
      clean = clean.replaceAll('-', '').trim();
    } else {
      clean = clean.replaceAll(RegExp(r'^-+|-+$'), '').trim();
    }
    clean = clean.replaceAll(RegExp(r'\s+'), ' ');
    return clean.isEmpty ? name : clean;
  }

  Color get dietColor {
    switch (dietType) {
      case 'Veg':
        return const Color(0xFF10B981);
      case 'Eggetarian':
        return Colors.amber[700]!;
      case 'Non-Veg':
      default:
        return const Color(0xFFEF4444);
    }
  }

  IconData get dietIcon {
    switch (dietType) {
      case 'Veg':
        return Icons.eco_rounded;
      case 'Eggetarian':
        return Icons.egg_rounded;
      case 'Non-Veg':
      default:
        return Icons.restaurant_rounded;
    }
  }

  String get resolvedImage {
    if (imageUrl != null && imageUrl!.isNotEmpty) return imageUrl!;
    final lower = name.toLowerCase();
    final catLower = category.toLowerCase();

    // Specific dish category mappings with high-res clinical culinary photography
    if (lower.contains('smoothie') || lower.contains('shake') || lower.contains('banana') || catLower.contains('smoothie')) {
      return 'https://images.unsplash.com/photo-1553530666-ba11a7da3888?auto=format&fit=crop&w=600&q=80';
    }
    if (lower.contains('detox') || lower.contains('infused') || lower.contains('water') || lower.contains('ajwain')) {
      return 'https://images.unsplash.com/photo-1560512823-829485b8bf24?auto=format&fit=crop&w=600&q=80';
    }
    if (lower.contains('tea') || lower.contains('kashayam') || lower.contains('decoction') || lower.contains('infusion') || lower.contains('haldi')) {
      return 'https://images.unsplash.com/photo-1597481499750-3e6b22637e12?auto=format&fit=crop&w=600&q=80';
    }
    if (lower.contains('chutney') || catLower.contains('chutney') || lower.contains('thuvaiyal') || lower.contains('dip')) {
      return 'https://images.unsplash.com/photo-1626777552726-4a6b54c97e46?auto=format&fit=crop&w=600&q=80';
    }
    if (lower.contains('salad') || lower.contains('sprout') || lower.contains('sundal') || catLower.contains('salad')) {
      return 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=600&q=80';
    }
    if (lower.contains('soup') || lower.contains('rasam') || lower.contains('broth')) {
      return 'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=600&q=80';
    }
    if (lower.contains('makhana') || lower.contains('nuts') || lower.contains('seed') || lower.contains('snack') || lower.contains('roast')) {
      return 'https://images.unsplash.com/photo-1544787219-7f47ccb76574?auto=format&fit=crop&w=600&q=80';
    }
    if (lower.contains('fish') || lower.contains('salmon') || lower.contains('prawn') || lower.contains('seafood')) {
      return 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?auto=format&fit=crop&w=600&q=80';
    }
    if (lower.contains('egg') || lower.contains('omelette') || lower.contains('bhurji')) {
      return 'https://images.unsplash.com/photo-1525351484163-7529414344d8?auto=format&fit=crop&w=600&q=80';
    }
    if (lower.contains('idli')) return 'assets/images/idli.jpg';
    if (lower.contains('dosa') || lower.contains('adai') || lower.contains('thepla') || lower.contains('poori') || lower.contains('chapati') || lower.contains('roti')) {
      return 'assets/images/chapati.jpg';
    }
    return 'assets/images/rice_dal.jpg';
  }
}
