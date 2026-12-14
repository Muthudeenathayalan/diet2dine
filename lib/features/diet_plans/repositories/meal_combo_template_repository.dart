import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../data/food_image_catalog.dart';
import '../models/meal_combo_models.dart';
import '../models/meal_combo_template_model.dart';

final mealComboTemplateRepositoryProvider =
    Provider<MealComboTemplateRepository>((ref) {
  return MealComboTemplateRepository(firestore: FirebaseConfig.firestore);
});

final mealComboTemplatesProvider =
    StreamProvider<List<MealComboTemplateModel>>((ref) {
  return ref.watch(mealComboTemplateRepositoryProvider).streamTemplates();
});

final patientCustomCombosProvider =
    StreamProvider.family<List<MealComboTemplateModel>, String>((ref, userId) {
  if (!FirebaseConfig.isFirebaseInitialized || userId.isEmpty) {
    return Stream.value(const []);
  }
  return ref
      .watch(mealComboTemplateRepositoryProvider)
      .streamPatientCustomTemplates(userId)
      .handleError((_) => <MealComboTemplateModel>[]);
});

/// Manages reusable Breakfast, Lunch, and Dinner meal combo templates in
/// `/meal_combo_templates`.
class MealComboTemplateRepository {
  final FirebaseFirestore _firestore;

  MealComboTemplateRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseConfig.firestore;

  Stream<List<MealComboTemplateModel>> streamTemplates({int limit = 300}) {
    return _firestore
        .collection('meal_combo_templates')
        .limit(limit)
        .snapshots()
        .map((snap) {
      if (snap.docs.isEmpty) {
        return const <MealComboTemplateModel>[];
      }
      final list = snap.docs
          .map((d) => MealComboTemplateModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => a.name.compareTo(b.name));
      return list;
    });
  }

  Stream<List<MealComboTemplateModel>> streamPatientCustomTemplates(
    String userId, {
    int limit = 100,
  }) {
    if (userId.isEmpty) return Stream.value(const []);
    return _firestore
        .collection('meal_combo_templates')
        .where('targetUserId', isEqualTo: userId)
        .limit(limit)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => MealComboTemplateModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) {
        final ua = a.updatedAt;
        final ub = b.updatedAt;
        if (ua == null && ub == null) return a.name.compareTo(b.name);
        if (ua == null) return 1;
        if (ub == null) return -1;
        return ub.compareTo(ua);
      });
      return list;
    });
  }

  Future<void> saveTemplate(
    MealComboTemplateModel template, {
    String? updatedBy,
  }) async {
    try {
      await _firestore
          .collection('meal_combo_templates')
          .doc(template.templateId)
          .set({
        ...template.toMap(),
        'updatedBy': ?updatedBy,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[MealComboTemplateRepository] saveTemplate error: $e');
      rethrow;
    }
  }

  Future<MealComboTemplateModel> duplicateTemplate(
    MealComboTemplateModel source, {
    String? updatedBy,
  }) async {
    final newId =
        '${source.category}_combo_${DateTime.now().millisecondsSinceEpoch}';
    final duplicated = source.copyWith(
      templateId: newId,
      name: '${source.name} (Copy)',
      updatedBy: updatedBy,
    );
    await saveTemplate(duplicated, updatedBy: updatedBy);
    return duplicated;
  }

  Future<void> deleteTemplate(String templateId) async {
    await _firestore
        .collection('meal_combo_templates')
        .doc(templateId)
        .delete();
  }

  /// Ensures baseline reusable combos (Breakfast 1..5, Lunch 1..5, Dinner 1..5)
  /// are seeded into Firestore on first access so edits persist across sessions.
  Future<void> ensureStarterTemplatesSeeded({String? adminId}) async {
    final snap =
        await _firestore.collection('meal_combo_templates').limit(1).get();
    if (snap.docs.isNotEmpty) return;

    final batch = _firestore.batch();
    for (final t in starterTemplates) {
      final ref =
          _firestore.collection('meal_combo_templates').doc(t.templateId);
      batch.set(ref, {
        ...t.toMap(),
        'updatedBy': ?adminId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  static MealComboFoodItem _verifiedItem({
    required String itemId,
    required String foodId,
    required String name,
    required double quantity,
    required String unit,
    required double refQty,
    required String refUnit,
    required double kcalPerRef,
    required double pPerRef,
    required double cPerRef,
    required double fPerRef,
    Map<String, double> conversions = const {},
    String? imageUrl,
  }) {
    final res = FoodNutritionCalculator.calculate(
      selectedQuantity: quantity,
      selectedUnit: unit,
      referenceQuantity: refQty,
      referenceUnit: refUnit,
      caloriesPerRef: kcalPerRef,
      proteinPerRef: pPerRef,
      carbsPerRef: cPerRef,
      fatsPerRef: fPerRef,
      unitConversions: conversions,
    );
    return MealComboFoodItem(
      itemId: itemId,
      foodId: foodId,
      name: name,
      quantity: quantity,
      unit: unit,
      calories: res.calories,
      proteinGrams: res.proteinGrams,
      carbsGrams: res.carbsGrams,
      fatsGrams: res.fatsGrams,
      hasVerifiedNutrition: res.isVerified,
      referenceQuantity: refQty,
      referenceUnit: refUnit,
      caloriesPerRef: kcalPerRef,
      proteinPerRef: pPerRef,
      carbsPerRef: cPerRef,
      fatsPerRef: fPerRef,
      unitConversions: conversions,
      imageUrl: FoodImageCatalog.resolve(
        foodId: foodId,
        explicitImageUrl: imageUrl,
        foodName: name,
      ),
    );
  }

  static final List<MealComboTemplateModel> starterTemplates = [
    // ==================== BREAKFAST COMBOS 1..5 ====================
    MealComboTemplateModel(
      templateId: 'breakfast_template_1',
      category: 'breakfast',
      name: 'Breakfast Combo 1 — Steamed Idli & Sambar',
      description: 'Light fermented steamed breakfast with lentil sambar',
      foodItems: [
        _verifiedItem(
          itemId: 'bt1_idli',
          foodId: 'std_idli',
          name: 'Steamed Idli',
          quantity: 2,
          unit: FoodMeasurementUnits.pieces,
          refQty: 2,
          refUnit: FoodMeasurementUnits.pieces,
          kcalPerRef: 140,
          pPerRef: 4.0,
          cPerRef: 28.0,
          fPerRef: 1.0,
        ),
        _verifiedItem(
          itemId: 'bt1_sambar',
          foodId: 'std_sambar',
          name: 'Vegetable Sambar',
          quantity: 150,
          unit: FoodMeasurementUnits.ml,
          refQty: 150,
          refUnit: FoodMeasurementUnits.ml,
          kcalPerRef: 95,
          pPerRef: 4.5,
          cPerRef: 14.0,
          fPerRef: 2.2,
        ),
      ],
    ),
    MealComboTemplateModel(
      templateId: 'breakfast_template_2',
      category: 'breakfast',
      name: 'Breakfast Combo 2 — Pesarattu & Mint Chutney',
      description: 'High-protein green moong dosa with fresh chutney',
      foodItems: [
        _verifiedItem(
          itemId: 'bt2_pesarattu',
          foodId: 'std_pesarattu',
          name: 'Green Gram Pesarattu',
          quantity: 2,
          unit: FoodMeasurementUnits.pieces,
          refQty: 1,
          refUnit: FoodMeasurementUnits.pieces,
          kcalPerRef: 115,
          pPerRef: 5.5,
          cPerRef: 18.0,
          fPerRef: 2.0,
        ),
        _verifiedItem(
          itemId: 'bt2_chutney',
          foodId: 'std_chutney',
          name: 'Mint Coriander Chutney',
          quantity: 50,
          unit: FoodMeasurementUnits.g,
          refQty: 50,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 55,
          pPerRef: 1.5,
          cPerRef: 5.0,
          fPerRef: 3.0,
        ),
      ],
    ),
    MealComboTemplateModel(
      templateId: 'breakfast_template_3',
      category: 'breakfast',
      name: 'Breakfast Combo 3 — Oats Porridge & Soaked Almonds',
      description: 'Low-GI soluble fiber oats with soaked almonds',
      foodItems: [
        _verifiedItem(
          itemId: 'bt3_oats',
          foodId: 'std_oats',
          name: 'Cooked Rolled Oats',
          quantity: 150,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 110,
          pPerRef: 4.0,
          cPerRef: 19.0,
          fPerRef: 2.0,
        ),
        _verifiedItem(
          itemId: 'bt3_almonds',
          foodId: 'std_almonds',
          name: 'Soaked Almonds',
          quantity: 10,
          unit: FoodMeasurementUnits.pieces,
          refQty: 10,
          refUnit: FoodMeasurementUnits.pieces,
          kcalPerRef: 70,
          pPerRef: 2.6,
          cPerRef: 2.4,
          fPerRef: 6.0,
        ),
      ],
    ),
    MealComboTemplateModel(
      templateId: 'breakfast_template_4',
      category: 'breakfast',
      name: 'Breakfast Combo 4 — Boiled Eggs & Whole Wheat Toast',
      description: 'High bioavailable protein morning plate',
      foodItems: [
        _verifiedItem(
          itemId: 'bt4_eggs',
          foodId: 'std_egg',
          name: 'Boiled Eggs',
          quantity: 2,
          unit: FoodMeasurementUnits.pieces,
          refQty: 1,
          refUnit: FoodMeasurementUnits.pieces,
          kcalPerRef: 78,
          pPerRef: 6.3,
          cPerRef: 0.6,
          fPerRef: 5.3,
        ),
        _verifiedItem(
          itemId: 'bt4_toast',
          foodId: 'std_bread',
          name: 'Whole Wheat Toast',
          quantity: 2,
          unit: FoodMeasurementUnits.slices,
          refQty: 1,
          refUnit: FoodMeasurementUnits.slices,
          kcalPerRef: 70,
          pPerRef: 2.6,
          cPerRef: 13.0,
          fPerRef: 0.9,
        ),
      ],
    ),
    MealComboTemplateModel(
      templateId: 'breakfast_template_5',
      category: 'breakfast',
      name: 'Breakfast Combo 5 — Vegetable Poha & Curd',
      description: 'Flattened rice with peanuts, peas, and probiotic curd',
      foodItems: [
        _verifiedItem(
          itemId: 'bt5_poha',
          foodId: 'std_poha',
          name: 'Vegetable Poha',
          quantity: 180,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 130,
          pPerRef: 3.0,
          cPerRef: 24.0,
          fPerRef: 2.5,
        ),
        _verifiedItem(
          itemId: 'bt5_curd',
          foodId: 'std_curd',
          name: 'Low-Fat Curd',
          quantity: 100,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 60,
          pPerRef: 3.2,
          cPerRef: 4.8,
          fPerRef: 3.0,
        ),
      ],
    ),

    // ==================== LUNCH COMBOS 1..5 ====================
    MealComboTemplateModel(
      templateId: 'lunch_template_1',
      category: 'lunch',
      name: 'Lunch Combo 1 — Brown Rice, Dal & Greens',
      description: 'Balanced midday complex carb, lentil & greens plate',
      foodItems: [
        _verifiedItem(
          itemId: 'lt1_rice',
          foodId: 'std_brown_rice',
          name: 'Cooked Brown Rice',
          quantity: 150,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 112,
          pPerRef: 2.6,
          cPerRef: 23.5,
          fPerRef: 0.9,
        ),
        _verifiedItem(
          itemId: 'lt1_dal',
          foodId: 'std_dal',
          name: 'Moong Dal Tadka',
          quantity: 150,
          unit: FoodMeasurementUnits.ml,
          refQty: 150,
          refUnit: FoodMeasurementUnits.ml,
          kcalPerRef: 135,
          pPerRef: 7.0,
          cPerRef: 19.0,
          fPerRef: 3.0,
        ),
        _verifiedItem(
          itemId: 'lt1_greens',
          foodId: 'std_poriyal',
          name: 'Stir-Fried Spinach Greens',
          quantity: 100,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 65,
          pPerRef: 2.5,
          cPerRef: 7.0,
          fPerRef: 3.0,
        ),
      ],
    ),
    MealComboTemplateModel(
      templateId: 'lunch_template_2',
      category: 'lunch',
      name: 'Lunch Combo 2 — Phulka Roti, Paneer & Cucumber Salad',
      description: 'High-protein vegetarian roti thali',
      foodItems: [
        _verifiedItem(
          itemId: 'lt2_roti',
          foodId: 'std_roti',
          name: 'Whole Wheat Phulka',
          quantity: 2,
          unit: FoodMeasurementUnits.pieces,
          refQty: 1,
          refUnit: FoodMeasurementUnits.pieces,
          kcalPerRef: 85,
          pPerRef: 3.0,
          cPerRef: 17.0,
          fPerRef: 0.6,
        ),
        _verifiedItem(
          itemId: 'lt2_paneer',
          foodId: 'std_paneer',
          name: 'Grilled Paneer Curry',
          quantity: 120,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 185,
          pPerRef: 11.0,
          cPerRef: 6.0,
          fPerRef: 13.0,
        ),
        _verifiedItem(
          itemId: 'lt2_salad',
          foodId: 'std_salad',
          name: 'Cucumber Tomato Salad',
          quantity: 100,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 25,
          pPerRef: 1.0,
          cPerRef: 5.0,
          fPerRef: 0.2,
        ),
      ],
    ),
    MealComboTemplateModel(
      templateId: 'lunch_template_3',
      category: 'lunch',
      name: 'Lunch Combo 3 — Millet Khichdi & Buttermilk',
      description: 'Foxtail millet khichdi with probiotic chaas',
      foodItems: [
        _verifiedItem(
          itemId: 'lt3_khichdi',
          foodId: 'std_khichdi',
          name: 'Foxtail Millet Khichdi',
          quantity: 220,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 135,
          pPerRef: 4.5,
          cPerRef: 23.0,
          fPerRef: 2.5,
        ),
        _verifiedItem(
          itemId: 'lt3_chaas',
          foodId: 'std_chaas',
          name: 'Spiced Buttermilk',
          quantity: 200,
          unit: FoodMeasurementUnits.ml,
          refQty: 200,
          refUnit: FoodMeasurementUnits.ml,
          kcalPerRef: 45,
          pPerRef: 2.5,
          cPerRef: 4.5,
          fPerRef: 1.5,
        ),
      ],
    ),
    MealComboTemplateModel(
      templateId: 'lunch_template_4',
      category: 'lunch',
      name: 'Lunch Combo 4 — Grilled Chicken, Quinoa & Greens',
      description: 'Lean poultry & quinoa metabolic bowl',
      foodItems: [
        _verifiedItem(
          itemId: 'lt4_chicken',
          foodId: 'std_chicken',
          name: 'Grilled Herb Chicken Breast',
          quantity: 120,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 165,
          pPerRef: 31.0,
          cPerRef: 0.0,
          fPerRef: 3.6,
        ),
        _verifiedItem(
          itemId: 'lt4_quinoa',
          foodId: 'std_quinoa',
          name: 'Steamed Quinoa',
          quantity: 120,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 120,
          pPerRef: 4.4,
          cPerRef: 21.3,
          fPerRef: 1.9,
        ),
      ],
    ),
    MealComboTemplateModel(
      templateId: 'lunch_template_5',
      category: 'lunch',
      name: 'Lunch Combo 5 — Red Rice, Rasam & Curd',
      description: 'Light south Indian gut-friendly lunch',
      foodItems: [
        _verifiedItem(
          itemId: 'lt5_rice',
          foodId: 'std_red_rice',
          name: 'Cooked Red Rice',
          quantity: 150,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 110,
          pPerRef: 2.5,
          cPerRef: 23.0,
          fPerRef: 0.8,
        ),
        _verifiedItem(
          itemId: 'lt5_rasam',
          foodId: 'std_rasam',
          name: 'Pepper Jeera Rasam',
          quantity: 150,
          unit: FoodMeasurementUnits.ml,
          refQty: 150,
          refUnit: FoodMeasurementUnits.ml,
          kcalPerRef: 45,
          pPerRef: 1.5,
          cPerRef: 7.0,
          fPerRef: 1.0,
        ),
        _verifiedItem(
          itemId: 'lt5_curd',
          foodId: 'std_curd',
          name: 'Low-Fat Curd',
          quantity: 100,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 60,
          pPerRef: 3.2,
          cPerRef: 4.8,
          fPerRef: 3.0,
        ),
      ],
    ),

    // ==================== DINNER COMBOS 1..5 ====================
    MealComboTemplateModel(
      templateId: 'dinner_template_1',
      category: 'dinner',
      name: 'Dinner Combo 1 — Chapati & Bottle Gourd Sabzi',
      description: 'Light easily digestible dinner for circadian repair',
      foodItems: [
        _verifiedItem(
          itemId: 'dt1_chapati',
          foodId: 'std_roti',
          name: 'Whole Wheat Chapati',
          quantity: 2,
          unit: FoodMeasurementUnits.pieces,
          refQty: 1,
          refUnit: FoodMeasurementUnits.pieces,
          kcalPerRef: 85,
          pPerRef: 3.0,
          cPerRef: 17.0,
          fPerRef: 0.6,
        ),
        _verifiedItem(
          itemId: 'dt1_sabzi',
          foodId: 'std_gourd',
          name: 'Bottle Gourd & Dal Curry',
          quantity: 150,
          unit: FoodMeasurementUnits.g,
          refQty: 150,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 110,
          pPerRef: 4.5,
          cPerRef: 16.0,
          fPerRef: 2.8,
        ),
      ],
    ),
    MealComboTemplateModel(
      templateId: 'dinner_template_2',
      category: 'dinner',
      name: 'Dinner Combo 2 — Moong Dal Chilla & Mint Chutney',
      description: 'High-protein low-carb savory lentil pancakes',
      foodItems: [
        _verifiedItem(
          itemId: 'dt2_chilla',
          foodId: 'std_chilla',
          name: 'Moong Dal Chilla',
          quantity: 2,
          unit: FoodMeasurementUnits.pieces,
          refQty: 1,
          refUnit: FoodMeasurementUnits.pieces,
          kcalPerRef: 115,
          pPerRef: 6.0,
          cPerRef: 16.0,
          fPerRef: 2.5,
        ),
        _verifiedItem(
          itemId: 'dt2_chutney',
          foodId: 'std_chutney',
          name: 'Coriander Mint Chutney',
          quantity: 50,
          unit: FoodMeasurementUnits.g,
          refQty: 50,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 40,
          pPerRef: 1.2,
          cPerRef: 4.0,
          fPerRef: 2.0,
        ),
      ],
    ),
    MealComboTemplateModel(
      templateId: 'dinner_template_3',
      category: 'dinner',
      name: 'Dinner Combo 3 — Roasted Vegetable & Paneer Soup',
      description: 'Warm calorie-controlled evening dinner',
      foodItems: [
        _verifiedItem(
          itemId: 'dt3_soup',
          foodId: 'std_soup',
          name: 'Clear Vegetable Broth',
          quantity: 250,
          unit: FoodMeasurementUnits.ml,
          refQty: 250,
          refUnit: FoodMeasurementUnits.ml,
          kcalPerRef: 75,
          pPerRef: 2.5,
          cPerRef: 12.0,
          fPerRef: 1.5,
        ),
        _verifiedItem(
          itemId: 'dt3_paneer',
          foodId: 'std_paneer_grill',
          name: 'Herb Tossed Paneer Cubes',
          quantity: 80,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 210,
          pPerRef: 14.0,
          cPerRef: 4.0,
          fPerRef: 15.0,
        ),
      ],
    ),
    MealComboTemplateModel(
      templateId: 'dinner_template_4',
      category: 'dinner',
      name: 'Dinner Combo 4 — Millet Dosa & Tomato Chutney',
      description: 'Crispy little-millet dosa for glycemic control',
      foodItems: [
        _verifiedItem(
          itemId: 'dt4_dosa',
          foodId: 'std_millet_dosa',
          name: 'Little Millet (Samai) Dosa',
          quantity: 2,
          unit: FoodMeasurementUnits.pieces,
          refQty: 1,
          refUnit: FoodMeasurementUnits.pieces,
          kcalPerRef: 105,
          pPerRef: 3.2,
          cPerRef: 19.0,
          fPerRef: 1.8,
        ),
        _verifiedItem(
          itemId: 'dt4_chutney',
          foodId: 'std_tomato_chutney',
          name: 'Roasted Tomato Chutney',
          quantity: 50,
          unit: FoodMeasurementUnits.g,
          refQty: 50,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 50,
          pPerRef: 1.2,
          cPerRef: 7.0,
          fPerRef: 2.0,
        ),
      ],
    ),
    MealComboTemplateModel(
      templateId: 'dinner_template_5',
      category: 'dinner',
      name: 'Dinner Combo 5 — Steamed Fish / Tofu & Stir-Fry Veggies',
      description: 'Light lean protein & steamed cruciferous veggies',
      foodItems: [
        _verifiedItem(
          itemId: 'dt5_tofu',
          foodId: 'std_tofu',
          name: 'Steamed Spiced Tofu',
          quantity: 120,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 95,
          pPerRef: 10.0,
          cPerRef: 3.0,
          fPerRef: 4.8,
        ),
        _verifiedItem(
          itemId: 'dt5_veggies',
          foodId: 'std_broccoli',
          name: 'Sauteed Broccoli & Bell Peppers',
          quantity: 150,
          unit: FoodMeasurementUnits.g,
          refQty: 100,
          refUnit: FoodMeasurementUnits.g,
          kcalPerRef: 45,
          pPerRef: 2.8,
          cPerRef: 7.0,
          fPerRef: 0.8,
        ),
      ],
    ),
  ];
}
