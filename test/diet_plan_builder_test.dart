import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/core/widgets/meal_plan_editor.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/diet_plans/models/clinical_recipe_model.dart';
import 'package:diet2dine/features/diet_plans/models/diet_plan_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';
import 'package:diet2dine/features/diet_plans/presentation/screens/admin_meal_plan_builder_screen.dart';

void main() {
  group('Diet Plan Builder & Recipe Models (Module 5)', () {
    test('MealModel serializes and parses nutrition fields cleanly', () {
      const meal = MealModel(
        mealId: 'breakfast',
        name: 'Idli with Sambar',
        mealType: 'breakfast',
        time: '08:30 AM',
        portion: '2 steamed idlis',
        description: 'Warm fermented cakes',
        instructions: 'Chew slowly',
        calories: 320,
        proteinGrams: 11.5,
        carbsGrams: 54.0,
        fatsGrams: 4.5,
      );

      final roundtrip = MealModel.fromMap(meal.toMap());
      expect(roundtrip.calories, 320);
      expect(roundtrip.proteinGrams, 11.5);
      expect(roundtrip.carbsGrams, 54.0);
      expect(roundtrip.fatsGrams, 4.5);
    });

    test('ClinicalRecipeModel roundtrips through Firestore map', () {
      const recipe = ClinicalRecipeModel(
        id: 'custom_123',
        name: 'Sprouted Moong Salad',
        category: 'Salads',
        subCategory: 'High Protein',
        dietType: 'Veg',
        calories: 210,
        protein: 14.0,
        fat: 3.0,
        carbs: 32.0,
        fiber: 7.5,
        portion: '1 bowl',
        mealSlots: ['lunch', 'snack'],
        ingredients: ['Moong sprouts', 'Cucumber', 'Lemon'],
        preparationSteps: ['Toss together fresh'],
        tags: ['Veg', 'High Protein'],
      );

      final parsed = ClinicalRecipeModel.fromMap(recipe.toMap(), recipe.id);
      expect(parsed.id, 'custom_123');
      expect(parsed.calories, 210);
      expect(parsed.protein, 14.0);
      expect(parsed.ingredients, ['Moong sprouts', 'Cucumber', 'Lemon']);
    });

    test('DietPlanModel distinguishes draft vs published versions', () {
      const draft = DietPlanModel(
        planId: 'draft_u1_1',
        userId: 'u1',
        title: 'Draft Plan',
        effectiveStartDate: '2026-12-05',
        status: 'draft',
      );
      const published = DietPlanModel(
        planId: 'plan_u1_v2',
        userId: 'u1',
        title: 'Live Plan',
        effectiveStartDate: '2026-12-05',
        status: 'published',
        version: 2,
      );

      expect(draft.isDraft, isTrue);
      expect(draft.isPublished, isFalse);
      expect(published.isPublished, isTrue);
      expect(published.isDraft, isFalse);
    });

    test('PlanSlotDraft carries optional nutrition breakdown into map', () {
      final draftSlot = PlanSlotDraft(
        slotId: 'evening_snack',
        label: 'Snack',
        foodId: 'makhana',
        name: 'Roasted Makhana',
        portion: '30g',
        time: '04:45 PM',
        dietitianNote: 'Light crunch',
        calories: 140,
        proteinGrams: 4.0,
        carbsGrams: 22.0,
        fatsGrams: 3.0,
      );

      final map = draftSlot.toMap();
      expect(map['calories'], 140);
      expect(map['proteinGrams'], 4.0);
    });

    testWidgets(
      'AdminMealPlanBuilderScreen renders clean empty state with no fake demo patients',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              allPatientsProvider.overrideWith(
                (ref) => Stream.value(const <UserModel>[]),
              ),
            ],
            child: const MaterialApp(home: AdminMealPlanBuilderScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('No patients assigned to your care yet.'), findsOneWidget);
        expect(find.textContaining('Martha Jenkins'), findsNothing);
        expect(find.textContaining('David Vance'), findsNothing);
      },
    );
  });
}
