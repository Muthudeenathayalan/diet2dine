import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:diet2dine/features/meals/models/food_combination_model.dart';
import 'package:diet2dine/features/meals/repositories/food_combinations_data.dart';
import 'package:diet2dine/features/meals/controllers/food_tracking_carousel_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Food Combinations & Tracking Tests (Handwritten Notes Specification)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('FoodCombinationsData provides combinations for Breakfast, Lunch, Dinner, Pre-workout, Bedtime', () {
      final categories = [
        'breakfast',
        'lunch',
        'dinner',
        'pre_workout',
        'bed_time',
        'others'
      ];

      for (final cat in categories) {
        final combos = FoodCombinationsData.getByCategory(cat);
        expect(
          combos.isNotEmpty,
          isTrue,
          reason: '$cat must have food combinations',
        );

        for (final combo in combos) {
          expect(combo.id.isNotEmpty, isTrue);
          expect(combo.title.isNotEmpty, isTrue);
          expect(combo.portion.isNotEmpty, isTrue);
          expect(combo.calories > 0, isTrue);
          expect(combo.proteinGrams > 0, isTrue);
          expect(combo.itemDetails.isNotEmpty, isTrue);
          expect(combo.clinicalTip.isNotEmpty, isTrue);
          expect(combo.imageAsset.isNotEmpty, isTrue);
        }
      }
    });

    test('Breakfast Combo 1 contains Dosa, Chutney, and Egg as shown in handwritten notes', () {
      final breakfastCombos = FoodCombinationsData.getByCategory('breakfast');
      final combo1 = breakfastCombos.firstWhere((c) => c.comboNumber == 1);

      expect(combo1.title, contains('Dosa'));
      final itemNames = combo1.itemDetails.map((i) => i.name.toLowerCase()).toList();

      expect(itemNames.any((n) => n.contains('dosa')), isTrue);
      expect(itemNames.any((n) => n.contains('chutney')), isTrue);
      expect(itemNames.any((n) => n.contains('egg')), isTrue);

      final dosaItem = combo1.itemDetails.firstWhere((i) => i.name.toLowerCase().contains('dosa'));
      expect(dosaItem.quantity, equals('2'));
      expect(dosaItem.unit, equals('piece'));
      expect(dosaItem.size, equals('Medium'));

      final chutneyItem = combo1.itemDetails.firstWhere((i) => i.name.toLowerCase().contains('chutney'));
      expect(chutneyItem.quantity, equals('50'));
      expect(chutneyItem.unit, equals('grams'));
    });

    test('Rice and Grains use Katori, Cup, Bowl, Small Bowl, and Grams units', () {
      final lunchCombos = FoodCombinationsData.getByCategory('lunch');
      final allItems = lunchCombos.expand((c) => c.itemDetails).toList();

      final units = allItems.map((i) => i.unit.toLowerCase()).toSet();
      expect(units.contains('katori') || units.contains('bowl') || units.contains('cup'), isTrue);
    });

    test('Ticking and unticking individual items in a combo works properly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(foodTrackingCarouselProvider.notifier);
      const comboId = 'breakfast_combo_1';
      const itemId = 'b1_dosa';

      // Initially item is checked
      expect(container.read(foodTrackingCarouselProvider).isItemChecked(comboId, itemId), isTrue);

      // Toggle off
      notifier.toggleItemChecked(comboId, itemId);
      expect(container.read(foodTrackingCarouselProvider).isItemChecked(comboId, itemId), isFalse);

      // Toggle back on
      notifier.toggleItemChecked(comboId, itemId);
      expect(container.read(foodTrackingCarouselProvider).isItemChecked(comboId, itemId), isTrue);
    });

    test('Adding custom item to combo via Add Item updates state', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(foodTrackingCarouselProvider.notifier);
      const comboId = 'breakfast_combo_1';

      const customItem = ComboFoodItem(
        id: 'custom_egg_extra',
        name: 'Extra Boiled Egg',
        quantity: '1',
        unit: 'piece',
        size: 'Medium',
        isAddOn: true,
      );

      notifier.addCustomItem(comboId, customItem);

      final state = container.read(foodTrackingCarouselProvider);
      final customList = state.customAddedItems[comboId] ?? [];
      expect(customList.length, equals(1));
      expect(customList.first.name, equals('Extra Boiled Egg'));
    });

    test('Ticking entire combination marks category tracked', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(foodTrackingCarouselProvider.notifier);
      final breakfastCombos = FoodCombinationsData.getByCategory('breakfast');
      final firstCombo = breakfastCombos.first;

      final isNowTracked = await notifier.tickCombination(
        combination: firstCombo,
        userId: 'test_user_1',
        planId: 'plan_123',
        planVersion: 1,
      );

      expect(isNowTracked, isTrue);
      expect(container.read(foodTrackingCarouselProvider).trackedCategories['breakfast'], isTrue);
    });

    test('Unticking Egg dynamically recalculates macros for Dosa and Chutney', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(foodTrackingCarouselProvider.notifier);
      final breakfastCombos = FoodCombinationsData.getByCategory('breakfast');
      final combo1 = breakfastCombos.firstWhere((c) => c.id == 'breakfast_combo_1');

      // Initial nutrients with all 3 items selected
      final initialNutrients = notifier.getNutrientsForCombo(combo1);
      expect(initialNutrients.totalCalories, equals(340));
      expect(initialNutrients.totalProtein, equals(14.5));
      expect(initialNutrients.selectedCount, equals(3));
      expect(initialNutrients.isAllSelected, isTrue);

      // Untick Egg (75 kcal, 8.5g protein)
      notifier.toggleItemChecked(combo1.id, 'b1_egg');
      final updatedNutrients = notifier.getNutrientsForCombo(combo1);

      // 340 - 75 = 265 kcal; 14.5 - 8.5 = 6.0g protein
      expect(updatedNutrients.totalCalories, equals(265));
      expect(updatedNutrients.totalProtein, equals(6.0));
      expect(updatedNutrients.selectedCount, equals(2));
      expect(updatedNutrients.isPartialSelected, isTrue);
    });

    test('Select All and Deselect All items works correctly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(foodTrackingCarouselProvider.notifier);
      final breakfastCombos = FoodCombinationsData.getByCategory('breakfast');
      final combo1 = breakfastCombos.firstWhere((c) => c.id == 'breakfast_combo_1');

      // Deselect all items
      notifier.deselectAllItems(combo1.id, combo1.itemDetails);
      final emptyNutrients = notifier.getNutrientsForCombo(combo1);
      expect(emptyNutrients.selectedCount, equals(0));
      expect(emptyNutrients.totalCalories, equals(0));
      expect(emptyNutrients.isNoneSelected, isTrue);

      // Select all items
      notifier.selectAllItems(combo1.id);
      final fullNutrients = notifier.getNutrientsForCombo(combo1);
      expect(fullNutrients.selectedCount, equals(3));
      expect(fullNutrients.totalCalories, equals(340));
      expect(fullNutrients.isAllSelected, isTrue);
    });
  });
}
