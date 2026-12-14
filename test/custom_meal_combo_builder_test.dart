import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:diet2dine/features/diet_plans/models/clinical_recipe_model.dart';
import 'package:diet2dine/features/diet_plans/models/diet_plan_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_models.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';
import 'package:diet2dine/features/diet_plans/presentation/screens/user_diet_plan_screen.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/custom_meal_combo_builder.dart';
import 'package:diet2dine/features/meals/controllers/meal_controller.dart';
import 'package:diet2dine/features/meals/controllers/meal_swap_controller.dart';
import 'package:diet2dine/features/meals/models/clinical_meal_swap_model.dart';
import 'package:diet2dine/features/meals/models/meal_log_model.dart';
import 'package:diet2dine/features/meals/presentation/screens/meal_details_screen.dart';
import 'package:diet2dine/features/meals/presentation/screens/track_my_food_screen.dart';

void main() {
  final sampleFoods = <ClinicalRecipeModel>[
    const ClinicalRecipeModel(
      id: 'food_rice',
      name: 'Steamed Red Rice',
      category: 'South Indian',
      subCategory: 'Whole Grains',
      dietType: 'Veg',
      calories: 100,
      protein: 2.5,
      carbs: 22.0,
      fat: 0.4,
      fiber: 1.8,
      portion: '100 g',
      mealSlots: ['lunch', 'dinner'],
      ingredients: ['Red rice'],
      preparationSteps: ['Steamed'],
      tags: ['Veg', 'Grain'],
      referenceQuantity: 100,
      referenceUnit: 'g',
      unitConversions: {'cups': 180},
      isNutritionVerified: true,
    ),
    const ClinicalRecipeModel(
      id: 'food_idli',
      name: 'Steamed Idli',
      category: 'South Indian',
      subCategory: 'Breakfast Tiffin',
      dietType: 'Veg',
      calories: 140,
      protein: 4.0,
      carbs: 28.0,
      fat: 1.0,
      fiber: 1.5,
      portion: '2 pieces',
      mealSlots: ['breakfast'],
      ingredients: ['Rice batter', 'Urad dal'],
      preparationSteps: ['Steam'],
      tags: ['Veg', 'Fermented'],
      referenceQuantity: 2,
      referenceUnit: 'pieces',
      unitConversions: {},
      isNutritionVerified: true,
    ),
    const ClinicalRecipeModel(
      id: 'food_milk',
      name: 'Toned Milk',
      category: 'Beverages',
      subCategory: 'Dairy',
      dietType: 'Veg',
      calories: 60,
      protein: 3.0,
      carbs: 5.0,
      fat: 3.0,
      fiber: 0.0,
      portion: '100 ml',
      mealSlots: ['bedtime'],
      ingredients: ['Milk'],
      preparationSteps: ['Warm'],
      tags: ['Veg', 'Calcium'],
      referenceQuantity: 100,
      referenceUnit: 'ml',
      unitConversions: {},
      isNutritionVerified: true,
    ),
  ];

  group('FoodNutritionCalculator unit & calculation rules', () {
    test('calculates proportional nutrients accurately (100 kcal/100g -> 150g = 150 kcal)', () {
      final res = FoodNutritionCalculator.calculate(
        selectedQuantity: 150,
        selectedUnit: 'g',
        referenceQuantity: 100,
        referenceUnit: 'g',
        caloriesPerRef: 100,
        proteinPerRef: 2.5,
        carbsPerRef: 22.0,
        fatsPerRef: 0.4,
      );

      expect(res.isVerified, isTrue);
      expect(res.calories, 150);
      expect(res.proteinGrams, closeTo(3.8, 0.1));
      expect(res.carbsGrams, closeTo(33.0, 0.1));
      expect(res.fatsGrams, closeTo(0.6, 0.1));
    });

    test('converts g <-> kg, ml <-> l, tablespoons <-> teaspoons reliably', () {
      final kgRes = FoodNutritionCalculator.calculate(
        selectedQuantity: 0.25,
        selectedUnit: 'kg',
        referenceQuantity: 100,
        referenceUnit: 'g',
        caloriesPerRef: 100,
        proteinPerRef: 4,
        carbsPerRef: 20,
        fatsPerRef: 1,
      );
      expect(kgRes.isVerified, isTrue);
      expect(kgRes.calories, 250);

      final tspRes = FoodNutritionCalculator.calculate(
        selectedQuantity: 3,
        selectedUnit: 'teaspoons',
        referenceQuantity: 1,
        referenceUnit: 'tablespoons',
        caloriesPerRef: 45,
        proteinPerRef: 0,
        carbsPerRef: 0,
        fatsPerRef: 5,
      );
      expect(tspRes.isVerified, isTrue);
      expect(tspRes.calories, 45);
      expect(tspRes.fatsGrams, closeTo(5.0, 0.05));
    });

    test('supports katori (150 ml) and bowl (250 ml) liquid volume conversions accurately', () {
      final katoriRes = FoodNutritionCalculator.calculate(
        selectedQuantity: 1,
        selectedUnit: 'katori',
        referenceQuantity: 100,
        referenceUnit: 'ml',
        caloriesPerRef: 60,
        proteinPerRef: 3,
        carbsPerRef: 5,
        fatsPerRef: 3,
      );
      expect(katoriRes.isVerified, isTrue);
      expect(katoriRes.calories, 90);

      final bowlRes = FoodNutritionCalculator.calculate(
        selectedQuantity: 1,
        selectedUnit: 'bowl',
        referenceQuantity: 100,
        referenceUnit: 'ml',
        caloriesPerRef: 60,
        proteinPerRef: 3,
        carbsPerRef: 5,
        fatsPerRef: 3,
      );
      expect(bowlRes.isVerified, isTrue);
      expect(bowlRes.calories, 150);
    });

    test('refuses unverified unit conversion rather than inventing equivalency', () {
      final res = FoodNutritionCalculator.calculate(
        selectedQuantity: 2,
        selectedUnit: 'pieces',
        referenceQuantity: 100,
        referenceUnit: 'g',
        caloriesPerRef: 60,
        proteinPerRef: 3,
        carbsPerRef: 5,
        fatsPerRef: 3,
      );

      expect(res.isVerified, isFalse);
      expect(res.needsReferenceConversion, isTrue);
      expect(res.calories, 0);
      expect(res.missingReason, contains('No verified conversion'));
    });

    test('uses verified food-specific unit conversion when provided', () {
      final res = FoodNutritionCalculator.calculate(
        selectedQuantity: 1,
        selectedUnit: 'cups',
        referenceQuantity: 100,
        referenceUnit: 'g',
        caloriesPerRef: 100,
        proteinPerRef: 2.5,
        carbsPerRef: 22.0,
        fatsPerRef: 0.4,
        unitConversions: const {'cups': 180},
      );

      expect(res.isVerified, isTrue);
      expect(res.calories, 180);
    });

    test('MealModel immutable snapshot preserves foodItems and macro totals', () {
      final meal = MealModel(
        mealId: 'breakfast',
        mealType: 'breakfast',
        name: 'Custom Breakfast Combo',
        time: '08:30 AM',
        portion: 'Steamed Idli (4 pcs)',
        description: 'Steamed Idli',
        calories: 280,
        proteinGrams: 8.0,
        carbsGrams: 56.0,
        fatsGrams: 2.0,
        foodItems: [
          _itemFromRecipe(
            sampleFoods[1],
            itemId: 'i1',
            quantity: 4,
            unit: 'pieces',
          ),
        ],
      );

      final roundTrip = MealModel.fromMap(meal.toMap());
      expect(roundTrip.foodItems.length, 1);
      expect(roundTrip.effectiveCalories, 280);
      expect(roundTrip.effectiveProtein, 8.0);
    });
  });

  group('CustomMealComboBuilder UI workflow', () {
    testWidgets('adds multiple foods, recalculates live, previews, saves draft & publishes',
        (tester) async {
      MealModel? savedDraft;
      MealModel? publishedCombo;
      String? publishedDate;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CustomMealComboBuilder(
                patientId: 'p1',
                patientName: 'Aarav Sharma',
                recipes: sampleFoods,
                onSaveDraft: (combo, date) async {
                  savedDraft = combo;
                },
                onPublish: (combo, date) async {
                  publishedCombo = combo;
                  publishedDate = date;
                },
              ),
            ),
          ),
        ),
      );

      // Select Pre-workout category
      await tester.tap(find.text('Pre-workout'));
      await tester.pumpAndSettle();

      // Search & add Steamed Red Rice (100g = 100 kcal) and Toned Milk (100ml = 60 kcal)
      await tester.enterText(find.byType(TextField).at(3), 'Steamed Red Rice');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();

      expect(find.text('100 kcal'), findsWidgets);

      await tester.enterText(find.byType(TextField).at(3), 'Toned Milk');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();

      // Combined total = 160 kcal
      expect(find.text('160 kcal'), findsOneWidget);

      // Save as draft first
      await tester.ensureVisible(find.text('Save as Draft'));
      await tester.tap(find.text('Save as Draft'));
      await tester.pumpAndSettle();

      expect(savedDraft, isNotNull);
      expect(savedDraft!.status, 'draft');
      expect(savedDraft!.mealType, 'pre_workout');
      expect(savedDraft!.foodItems.length, 2);

      // Open Preview & confirm publish
      await tester.ensureVisible(find.text('Preview Meal'));
      await tester.tap(find.text('Preview Meal'));
      await tester.pumpAndSettle();

      expect(find.text('Admin Meal Combo Preview'), findsOneWidget);
      expect(find.text('Aarav Sharma'), findsWidgets);

      await tester.tap(find.text('Confirm & Assign Meal'));
      await tester.pumpAndSettle();

      expect(publishedCombo, isNotNull);
      expect(publishedCombo!.calories, 160);
      expect(publishedDate, isNotEmpty);
    });
  });

  group('Mobile sync consistency across My Plan, MealDetails & TrackMyFood', () {
    final testUser = UserModel(
      uid: 'patient_sync_1',
      email: 'patient@diet2dine.app',
      displayName: 'Meera Patient',
      role: 'user',
      hasActivePlan: true,
    );

    final assignedComboMeal = MealModel(
      mealId: 'breakfast',
      mealType: 'breakfast',
      name: 'Prescribed Idli & Milk Combo',
      time: '08:30 AM',
      portion: 'Steamed Idli (2 pcs) + Toned Milk (200 ml)',
      description: 'Steamed Idli, Toned Milk',
      instructions: 'Consume warm before 9 AM.',
      calories: 260,
      proteinGrams: 10.0,
      carbsGrams: 38.0,
      fatsGrams: 7.0,
      status: 'published',
      hasVerifiedNutrition: true,
      foodItems: [
        _itemFromRecipe(
          sampleFoods[1],
          itemId: 'fi_1',
          quantity: 2,
          unit: 'pieces',
        ),
        _itemFromRecipe(
          sampleFoods[2],
          itemId: 'fi_2',
          quantity: 200,
          unit: 'ml',
        ),
      ],
    );

    final activePlan = DietPlanModel(
      planId: 'plan_patient_sync_1_v2',
      userId: 'patient_sync_1',
      title: 'Clinical Custom Combo Plan',
      effectiveStartDate: '2026-12-05',
      status: 'published',
      version: 2,
      meals: [assignedComboMeal],
    );

    buildMobileOverrides() => [
          currentUserModelProvider.overrideWithValue(AsyncValue.data(testUser)),
          userActivePlanProvider.overrideWith((ref, params) {
            return Stream.value(activePlan);
          }),
          todayMealLogsProvider.overrideWith((ref, params) {
            return Stream.value(<String, MealLogModel>{});
          }),
          mealSwapProvider.overrideWith(
            () => _NoopSwapNotifier(),
          ),
        ];

    testWidgets('My Plan and Track My Food both display the published custom combo',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: buildMobileOverrides(),
          child: const MaterialApp(home: UserDietPlanScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Prescribed Idli & Milk Combo'), findsOneWidget);
      expect(find.textContaining('260 kcal'), findsWidgets);
      expect(find.textContaining('Steamed Idli (2 pcs)'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          overrides: buildMobileOverrides(),
          child: const MaterialApp(
            home: TrackMyFoodScreen(initialCategory: 'breakfast'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Prescribed Idli & Milk Combo'), findsWidgets);
      expect(find.text('PRESCRIBED PLAN'), findsWidgets);
    });

    testWidgets('MealDetailsScreen renders exact foodItems and total macros',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: buildMobileOverrides(),
          child: MaterialApp(
            home: MealDetailsScreen(
              meal: assignedComboMeal,
              planId: activePlan.planId,
              planVersion: 2,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Prescribed Idli & Milk Combo'), findsWidgets);
      expect(find.text('260 kcal', findRichText: true), findsWidgets);
      expect(find.text('10.0 g', findRichText: true), findsWidgets);
      expect(find.text('38.0 g', findRichText: true), findsWidgets);
      expect(find.text('7.0 g', findRichText: true), findsWidgets);
      expect(find.textContaining('Steamed Idli — 2 pieces'), findsWidgets);
      expect(find.textContaining('Toned Milk — 200 ml'), findsWidgets);
    });
  });
}

MealComboFoodItem _itemFromRecipe(
  ClinicalRecipeModel r, {
  required String itemId,
  required double quantity,
  required String unit,
}) {
  final calc = FoodNutritionCalculator.calculate(
    selectedQuantity: quantity,
    selectedUnit: unit,
    referenceQuantity: r.effectiveReferenceQuantity,
    referenceUnit: r.effectiveReferenceUnit,
    caloriesPerRef: r.calories.toDouble(),
    proteinPerRef: r.protein,
    carbsPerRef: r.carbs,
    fatsPerRef: r.fat,
    hasVerifiedNutrition: r.hasVerifiedNutrition,
    unitConversions: r.unitConversions,
  );
  return MealComboFoodItem(
    itemId: itemId,
    foodId: r.id,
    name: r.name,
    quantity: quantity,
    unit: unit,
    calories: calc.calories,
    proteinGrams: calc.proteinGrams,
    carbsGrams: calc.carbsGrams,
    fatsGrams: calc.fatsGrams,
    hasVerifiedNutrition: calc.isVerified,
    referenceQuantity: r.effectiveReferenceQuantity,
    referenceUnit: r.effectiveReferenceUnit,
    caloriesPerRef: r.calories.toDouble(),
    proteinPerRef: r.protein,
    carbsPerRef: r.carbs,
    fatsPerRef: r.fat,
    unitConversions: r.unitConversions,
  );
}

class _NoopSwapNotifier extends MealSwapController {
  @override
  Map<String, ClinicalMealSwapModel> build() => const {};
}
