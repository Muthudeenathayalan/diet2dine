import 'package:diet2dine/features/diet_plans/data/indian_home_hotel_nutrition_data.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('IndianHomeHotelNutritionData (125-item PDF Reference)', () {
    test('contains all 125 items from the 5-page PDF', () {
      expect(IndianHomeHotelNutritionData.entries.length, 125);
    });

    test('resolves Chicken Biryani and briyani typo to Home & Hotel variants', () {
      final home = IndianHomeHotelNutritionData.resolve(
        'Chicken Biryani',
        preferHotel: false,
      );
      expect(home, isNotNull);
      expect(home!.context, FoodSourceContext.home);
      expect(home.defaultUnit, FoodMeasurementUnits.bowl);
      expect(home.kcal, 360);

      final hotel = IndianHomeHotelNutritionData.resolve(
        'chicken briyani',
        preferHotel: true,
      );
      expect(hotel, isNotNull);
      expect(hotel!.context, FoodSourceContext.hotel);
      expect(hotel.defaultUnit, FoodMeasurementUnits.servings);
      expect(hotel.kcal, 580);
    });

    test('applies PDF Size Multiplier Logic: Small=0.75x, Medium=1.0x, Large=1.35x', () {
      final entry = IndianHomeHotelNutritionData.resolve(
        'Chicken Biryani',
        preferHotel: false,
      )!;

      final small = IndianHomeHotelNutritionData.calculate(
        entry: entry,
        quantity: 1,
        unit: FoodMeasurementUnits.bowl,
        size: 'Small',
        isHotelMode: false,
      );
      final med = IndianHomeHotelNutritionData.calculate(
        entry: entry,
        quantity: 1,
        unit: FoodMeasurementUnits.bowl,
        size: 'Medium',
        isHotelMode: false,
      );
      final large = IndianHomeHotelNutritionData.calculate(
        entry: entry,
        quantity: 1,
        unit: FoodMeasurementUnits.bowl,
        size: 'Large',
        isHotelMode: false,
      );

      expect(small.calories, 270); // 360 * 0.75
      expect(small.protein, 15.0); // 20 * 0.75
      expect(med.calories, 360);
      expect(large.calories, 486); // 360 * 1.35
      expect(large.protein, 27.0); // 20 * 1.35
    });

    test('applies +30% kcal and +50% fat when toggling Hotel on a Home-only dish', () {
      final palakPaneer = IndianHomeHotelNutritionData.resolve(
        'Palak Paneer',
        preferHotel: true,
      )!;
      expect(palakPaneer.context, FoodSourceContext.home);

      final hotelRes = IndianHomeHotelNutritionData.calculate(
        entry: palakPaneer,
        quantity: 1,
        unit: FoodMeasurementUnits.katori,
        size: 'Medium',
        isHotelMode: true,
      );
      expect(hotelRes.usedRestaurantFallback, isTrue);
      expect(hotelRes.calories, (210 * 1.30).round()); // 273
      expect(hotelRes.fats, ((14.5 * 1.50) * 10).round() / 10.0); // 21.8
    });

    test('enforces Default Unit Guardrails for rice, biryanis, and gravies', () {
      final biryani = IndianHomeHotelNutritionData.resolve('Chicken Biryani')!;
      expect(biryani.allowedUnits, isNot(contains(FoodMeasurementUnits.pieces)));
      expect(biryani.allowedUnits, isNot(contains(FoodMeasurementUnits.slices)));

      final dal = IndianHomeHotelNutritionData.resolve('Plain Toor Dal')!;
      expect(dal.allowedUnits, isNot(contains(FoodMeasurementUnits.pieces)));
      expect(dal.allowedUnits, contains(FoodMeasurementUnits.katori));
    });
  });
}
