import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';
import 'package:diet2dine/features/meals/controllers/meal_swap_controller.dart';
import 'package:diet2dine/features/meals/repositories/clinical_meal_swaps_data.dart';
import 'package:diet2dine/features/meals/presentation/widgets/swap_my_plate_sheet.dart';
import 'package:diet2dine/features/questionnaires/models/clinical_intake_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Clinical Meal Swaps Data & Rules Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('ClinicalMealSwapsData provides swaps across all meal categories', () {
      final categories = ['breakfast', 'lunch', 'dinner', 'pre_workout', 'bed_time'];

      for (final cat in categories) {
        final swaps = ClinicalMealSwapsData.getSwapsForCategory(cat);
        expect(swaps.isNotEmpty, isTrue, reason: '$cat must have approved swaps');

        for (final swap in swaps) {
          expect(swap.id.isNotEmpty, isTrue);
          expect(swap.dishName.isNotEmpty, isTrue);
          expect(swap.portion.isNotEmpty, isTrue);
          expect(swap.calories > 0, isTrue);
          expect(swap.proteinGrams > 0, isTrue);
          expect(swap.clinicalRationale.isNotEmpty, isTrue);
          expect(swap.clinicalTags.isNotEmpty, isTrue);
          expect(swap.ingredients.isNotEmpty, isTrue);
          expect(swap.instructions.isNotEmpty, isTrue);
          expect(swap.verifiedBy.isNotEmpty, isTrue);
        }
      }
    });

    test('Vegetarian filter removes non-veg options like eggs', () {
      final vegProfile = const ClinicalIntakeProfile(
        userId: 'test_veg_user',
        gender: 'Female',
        age: 35,
        heightCm: 160,
        weightKg: 60,
        primaryGoal: 'Thyroid Care',
        dietPreference: 'Vegetarian',
        allergies: [],
        dislikes: [],
        medicalConditions: ['Hypothyroidism'],
        wakeUpTime: '06:00 AM',
        bedTime: '10:00 PM',
        breakfastTime: '08:00 AM',
        lunchTime: '01:00 PM',
        dinnerTime: '08:00 PM',
      );

      final breakfastSwaps = ClinicalMealSwapsData.getSwapsForCategory(
        'breakfast',
        profile: vegProfile,
      );

      final hasEgg = breakfastSwaps.any((s) => s.dietaryType == 'Eggetarian');
      expect(hasEgg, isFalse, reason: 'Vegetarian profile must not receive Eggetarian swaps');
    });

    test('Profile with Hypothyroidism prioritizes Goitrogen Safe and Thyroid friendly swaps', () {
      final thyroidProfile = const ClinicalIntakeProfile(
        userId: 'test_thyroid_user',
        gender: 'Female',
        age: 72,
        heightCm: 154,
        weightKg: 65,
        primaryGoal: 'Thyroid Care & Caloric Deficit',
        dietPreference: 'Vegetarian',
        allergies: [],
        dislikes: [],
        medicalConditions: ['Hypothyroidism'],
        wakeUpTime: '06:30 AM',
        bedTime: '10:30 PM',
        breakfastTime: '11:00 AM',
        lunchTime: '03:00 PM',
        dinnerTime: '08:30 PM',
      );

      final lunchSwaps = ClinicalMealSwapsData.getSwapsForCategory(
        'lunch',
        profile: thyroidProfile,
      );

      expect(lunchSwaps.isNotEmpty, isTrue);
      // Top swap must be suitable for Hypothyroidism
      expect(
        lunchSwaps.first.suitableConditions.contains('Hypothyroidism'),
        isTrue,
        reason: 'Highest ranked swap must directly address Hypothyroidism',
      );
    });

    test('toMealModel converts ClinicalMealSwapModel seamlessly into MealModel', () {
      final swap = ClinicalMealSwapsData.allSwaps.first;
      final mealModel = swap.toMealModel(mealId: 'test_m1', time: '08:30 AM');

      expect(mealModel.mealId, 'test_m1');
      expect(mealModel.time, '08:30 AM');
      expect(mealModel.name, swap.dishName);
      expect(mealModel.portion, swap.portion);
      expect(mealModel.imageUrl, swap.imageAsset);
    });
  });

  group('MealSwapController State Management Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('Initial swap state is empty', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(mealSwapProvider.notifier);
      expect(controller.isSlotSwapped('breakfast'), isFalse);
      expect(controller.getActiveSwap('breakfast'), isNull);
    });

    test('swapMeal updates active swap and resolveMeal returns swapped dish', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(mealSwapProvider.notifier);
      final swap = ClinicalMealSwapsData.allSwaps.firstWhere((s) => s.slotCategory == 'breakfast');

      await controller.swapMeal('breakfast', swap);

      expect(controller.isSlotSwapped('breakfast'), isTrue);
      expect(controller.getActiveSwap('breakfast')?.id, swap.id);

      const originalMeal = MealModel(
        mealId: 'b1',
        name: 'Idli with sambar',
        mealType: 'breakfast',
        time: '08:30 AM',
        portion: '2 idlis',
        description: 'Original idlis',
      );

      final effectiveMeal = controller.resolveMeal('breakfast', originalMeal);
      expect(effectiveMeal.name, swap.dishName);
      expect(effectiveMeal.portion, swap.portion);
      expect(effectiveMeal.time, '08:30 AM');
    });

    test('revertMeal restores original meal model', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(mealSwapProvider.notifier);
      final swap = ClinicalMealSwapsData.allSwaps.firstWhere((s) => s.slotCategory == 'breakfast');

      await controller.swapMeal('breakfast', swap);
      expect(controller.isSlotSwapped('breakfast'), isTrue);

      await controller.revertMeal('breakfast');
      expect(controller.isSlotSwapped('breakfast'), isFalse);
      expect(controller.getActiveSwap('breakfast'), isNull);

      const originalMeal = MealModel(
        mealId: 'b1',
        name: 'Idli with sambar',
        mealType: 'breakfast',
        time: '08:30 AM',
        portion: '2 idlis',
        description: 'Original idlis',
      );

      final effectiveMeal = controller.resolveMeal('breakfast', originalMeal);
      expect(effectiveMeal.name, 'Idli with sambar');
    });
  });

  group('SwapMyPlateSheet Widget Flow Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('Renders Swap My Plate Sheet with assigned dish, alternatives, and swap actions',
        (tester) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const originalMeal = MealModel(
        mealId: 'meal_breakfast_1',
        name: 'Idli with sambar',
        mealType: 'breakfast',
        time: '08:30 AM',
        portion: '2 steamed idlis with 1 cup sambar',
        description: 'Original fermented idlis',
      );

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SwapMyPlateSheet(
                slotId: 'breakfast',
                originalMeal: originalMeal,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Swap My Plate'), findsOneWidget);
      expect(find.text('BREAKFAST'), findsOneWidget);
      expect(find.text('ORIGINAL ASSIGNED DISH'), findsOneWidget);
      expect(find.text('Idli with sambar'), findsOneWidget);
      expect(find.text('Dt. Ananya Verified'), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is ButtonStyleButton), findsWidgets);
      expect(find.text('Swap to This Plate'), findsWidgets);
    });
  });
}
