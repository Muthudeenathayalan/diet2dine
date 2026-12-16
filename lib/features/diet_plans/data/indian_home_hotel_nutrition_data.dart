import '../models/meal_combo_models.dart';

enum FoodSourceContext { home, hotel }

enum FoodCategoryGroup {
  southIndianBreakfast,
  indianBreads,
  ricePulaoBiryani,
  dalSambarGravies,
  eggPoultryMeatSeafood,
  accompanimentsChutneysSalads,
  snacksStreetFoodBakery,
  beveragesDairySweets,
}

class IndianHomeHotelEntry {
  final String name;
  final FoodCategoryGroup category;
  final FoodSourceContext context;
  final String standardPortionLabel;
  final double portionAmount; // grams or ml
  final bool isLiquid;
  final String defaultUnit;
  final double defaultUnitQty;
  final int kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;

  const IndianHomeHotelEntry({
    required this.name,
    required this.category,
    required this.context,
    required this.standardPortionLabel,
    required this.portionAmount,
    this.isLiquid = false,
    required this.defaultUnit,
    this.defaultUnitQty = 1.0,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
  });

  /// Default Unit Guardrails from the PDF:
  /// Disallow "Pieces"/"Slices" for gravies, dal, rice, or biryanis unless
  /// explicitly referring to meat/egg pieces or breads/idli/snacks.
  List<String> get allowedUnits {
    switch (category) {
      case FoodCategoryGroup.indianBreads:
        return const [
          FoodMeasurementUnits.pieces,
          FoodMeasurementUnits.g,
          FoodMeasurementUnits.servings,
        ];
      case FoodCategoryGroup.ricePulaoBiryani:
        return const [
          FoodMeasurementUnits.katori,
          FoodMeasurementUnits.bowl,
          FoodMeasurementUnits.cups,
          FoodMeasurementUnits.servings,
          FoodMeasurementUnits.g,
        ];
      case FoodCategoryGroup.dalSambarGravies:
        return isLiquid
            ? const [
                FoodMeasurementUnits.katori,
                FoodMeasurementUnits.bowl,
                FoodMeasurementUnits.cups,
                FoodMeasurementUnits.glass,
                FoodMeasurementUnits.ml,
                FoodMeasurementUnits.l,
                FoodMeasurementUnits.servings,
              ]
            : const [
                FoodMeasurementUnits.katori,
                FoodMeasurementUnits.bowl,
                FoodMeasurementUnits.cups,
                FoodMeasurementUnits.servings,
                FoodMeasurementUnits.g,
              ];
      case FoodCategoryGroup.beveragesDairySweets:
        if (isLiquid) {
          return const [
            FoodMeasurementUnits.cups,
            FoodMeasurementUnits.glass,
            FoodMeasurementUnits.katori,
            FoodMeasurementUnits.ml,
            FoodMeasurementUnits.l,
            FoodMeasurementUnits.servings,
          ];
        }
        return const [
          FoodMeasurementUnits.pieces,
          FoodMeasurementUnits.katori,
          FoodMeasurementUnits.bowl,
          FoodMeasurementUnits.g,
          FoodMeasurementUnits.servings,
        ];
      case FoodCategoryGroup.southIndianBreakfast:
      case FoodCategoryGroup.eggPoultryMeatSeafood:
      case FoodCategoryGroup.accompanimentsChutneysSalads:
      case FoodCategoryGroup.snacksStreetFoodBakery:
        return {
          defaultUnit,
          FoodMeasurementUnits.katori,
          FoodMeasurementUnits.bowl,
          FoodMeasurementUnits.cups,
          FoodMeasurementUnits.tablespoons,
          FoodMeasurementUnits.teaspoons,
          FoodMeasurementUnits.g,
          FoodMeasurementUnits.servings,
          if (defaultUnit == FoodMeasurementUnits.pieces)
            FoodMeasurementUnits.pieces,
          if (defaultUnit == FoodMeasurementUnits.slices)
            FoodMeasurementUnits.slices,
        }.toList();
    }
  }
}

class IndianHomeHotelCalculation {
  final IndianHomeHotelEntry entry;
  final FoodSourceContext effectiveContext;
  final bool usedRestaurantFallback;
  final int calories;
  final double protein;
  final double carbs;
  final double fats;
  final double fiber;
  final double scaleFactor;

  const IndianHomeHotelCalculation({
    required this.entry,
    required this.effectiveContext,
    required this.usedRestaurantFallback,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
    required this.fiber,
    required this.scaleFactor,
  });
}

/// Comprehensive 125-item Daily Indian Food Nutrition Reference Database (Home & Hotel)
/// implementing:
/// - Size Multiplier Logic: Small = 0.75x, Medium = 1.0x, Large = 1.35x
/// - Home vs. Hotel Variance (+30% kcal, +50% fat fallback when toggling Restaurant on a Home-only dish)
/// - Smart Unit Mapping & Default Unit Guardrails
class IndianHomeHotelNutritionData {
  static double sizeMultiplier(String size) {
    switch (size.trim().toLowerCase()) {
      case 'small':
        return 0.75;
      case 'large':
        return 1.35;
      case 'medium':
      default:
        return 1.0;
    }
  }

  static String normalizeQuery(String raw) => raw
      .trim()
      .toLowerCase()
      .replaceAll('briyani', 'biryani')
      .replaceAll('biriyani', 'biryani')
      .replaceAll('paratha', 'paratha')
      .replaceAll('parantha', 'paratha');

  static IndianHomeHotelEntry _e(
    String name,
    FoodCategoryGroup category,
    FoodSourceContext context,
    String portion,
    double amount,
    String unit,
    int kcal,
    double prot,
    double carb,
    double fat,
    double fiber, {
    bool isLiquid = false,
    double defaultQty = 1.0,
  }) =>
      IndianHomeHotelEntry(
        name: name,
        category: category,
        context: context,
        standardPortionLabel: portion,
        portionAmount: amount,
        isLiquid: isLiquid,
        defaultUnit: unit,
        defaultUnitQty: defaultQty,
        kcal: kcal,
        protein: prot,
        carbs: carb,
        fat: fat,
        fiber: fiber,
      );

  static const _home = FoodSourceContext.home;
  static const _hotel = FoodSourceContext.hotel;

  static final List<IndianHomeHotelEntry> entries = [
    // 1. South Indian Breakfast & Tiffin (23 items)
    _e('Idli (Steamed)', FoodCategoryGroup.southIndianBreakfast, _home, '1 Piece (40 g)', 40, FoodMeasurementUnits.pieces, 58, 2.0, 11.5, 0.2, 0.5),
    _e('Idli (Steamed)', FoodCategoryGroup.southIndianBreakfast, _hotel, '1 Piece (45 g)', 45, FoodMeasurementUnits.pieces, 65, 2.2, 13.0, 0.4, 0.5),
    _e('Plain Dosa', FoodCategoryGroup.southIndianBreakfast, _home, '1 Medium (80 g)', 80, FoodMeasurementUnits.pieces, 133, 3.0, 22.0, 3.5, 1.0),
    _e('Plain Dosa', FoodCategoryGroup.southIndianBreakfast, _hotel, '1 Large (110 g)', 110, FoodMeasurementUnits.pieces, 210, 4.0, 30.0, 8.0, 1.2),
    _e('Masala Dosa', FoodCategoryGroup.southIndianBreakfast, _home, '1 Medium (160 g)', 160, FoodMeasurementUnits.pieces, 250, 5.5, 38.0, 8.0, 3.0),
    _e('Masala Dosa', FoodCategoryGroup.southIndianBreakfast, _hotel, '1 Large (220 g)', 220, FoodMeasurementUnits.pieces, 420, 7.5, 55.0, 18.0, 4.0),
    _e('Ghee Roast Dosa', FoodCategoryGroup.southIndianBreakfast, _hotel, '1 Large (140 g)', 140, FoodMeasurementUnits.pieces, 340, 4.5, 34.0, 20.0, 1.2),
    _e('Rava Dosa', FoodCategoryGroup.southIndianBreakfast, _hotel, '1 Large (130 g)', 130, FoodMeasurementUnits.pieces, 290, 5.0, 38.0, 13.0, 1.5),
    _e('Uttapam (Onion/Veg)', FoodCategoryGroup.southIndianBreakfast, _home, '1 Medium (130 g)', 130, FoodMeasurementUnits.pieces, 210, 5.0, 34.0, 5.5, 2.5),
    _e('Medu Vada', FoodCategoryGroup.southIndianBreakfast, _hotel, '1 Piece (50 g)', 50, FoodMeasurementUnits.pieces, 145, 3.5, 14.0, 8.5, 1.2),
    _e('Ven Pongal', FoodCategoryGroup.southIndianBreakfast, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 210, 5.5, 30.0, 7.0, 1.5),
    _e('Ven Pongal', FoodCategoryGroup.southIndianBreakfast, _hotel, '1 Plate (220 g)', 220, FoodMeasurementUnits.servings, 380, 7.5, 45.0, 18.0, 2.0),
    _e('Ragi Vegetable Pongal', FoodCategoryGroup.southIndianBreakfast, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 185, 5.0, 28.0, 5.5, 3.2),
    _e('Rava Upma', FoodCategoryGroup.southIndianBreakfast, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 195, 4.5, 31.0, 5.5, 2.0),
    _e('Poha (Aval Upma)', FoodCategoryGroup.southIndianBreakfast, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 180, 3.5, 32.0, 4.0, 1.8),
    _e('Poori (Wheat)', FoodCategoryGroup.southIndianBreakfast, _home, '1 Piece (35 g)', 35, FoodMeasurementUnits.pieces, 110, 2.2, 14.0, 5.0, 1.0),
    _e('Poori (Maida/Hotel)', FoodCategoryGroup.southIndianBreakfast, _hotel, '1 Piece (45 g)', 45, FoodMeasurementUnits.pieces, 155, 2.5, 18.0, 8.0, 0.8),
    _e('Appam', FoodCategoryGroup.southIndianBreakfast, _home, '1 Piece (50 g)', 50, FoodMeasurementUnits.pieces, 95, 1.8, 18.0, 1.5, 0.6),
    _e('Idiyappam', FoodCategoryGroup.southIndianBreakfast, _home, '1 Piece (40 g)', 40, FoodMeasurementUnits.pieces, 70, 1.5, 15.0, 0.4, 0.8),
    _e('Puttu (Rice)', FoodCategoryGroup.southIndianBreakfast, _home, '1 Cup (120 g)', 120, FoodMeasurementUnits.cups, 190, 3.2, 38.0, 2.5, 1.5),
    _e('Parotta (Malabar/Maida)', FoodCategoryGroup.southIndianBreakfast, _hotel, '1 Piece (85 g)', 85, FoodMeasurementUnits.pieces, 280, 5.0, 38.0, 12.0, 1.2),
    _e('Kothu Parotta (Egg)', FoodCategoryGroup.southIndianBreakfast, _hotel, '1 Plate (300 g)', 300, FoodMeasurementUnits.servings, 680, 20.0, 75.0, 32.0, 3.5),
    _e('Kothu Parotta (Chicken)', FoodCategoryGroup.southIndianBreakfast, _hotel, '1 Plate (320 g)', 320, FoodMeasurementUnits.servings, 740, 28.0, 74.0, 35.0, 3.5),

    // 2. Indian Breads & Rotis (13 items)
    _e('Chapati / Phulka (No Oil)', FoodCategoryGroup.indianBreads, _home, '1 Piece (35 g)', 35, FoodMeasurementUnits.pieces, 85, 2.8, 16.5, 0.6, 2.0),
    _e('Chapati (With Oil/Ghee)', FoodCategoryGroup.indianBreads, _home, '1 Piece (40 g)', 40, FoodMeasurementUnits.pieces, 110, 2.8, 17.0, 3.2, 2.0),
    _e('Chapati', FoodCategoryGroup.indianBreads, _hotel, '1 Piece (45 g)', 45, FoodMeasurementUnits.pieces, 130, 3.2, 19.0, 4.5, 2.0),
    _e('Tandoori Roti (Plain)', FoodCategoryGroup.indianBreads, _hotel, '1 Piece (50 g)', 50, FoodMeasurementUnits.pieces, 125, 3.5, 24.0, 1.2, 2.2),
    _e('Tandoori Roti (Butter)', FoodCategoryGroup.indianBreads, _hotel, '1 Piece (55 g)', 55, FoodMeasurementUnits.pieces, 160, 3.5, 24.0, 5.2, 2.2),
    _e('Plain Naan', FoodCategoryGroup.indianBreads, _hotel, '1 Piece (75 g)', 75, FoodMeasurementUnits.pieces, 220, 6.0, 38.0, 4.5, 1.2),
    _e('Butter Naan', FoodCategoryGroup.indianBreads, _hotel, '1 Piece (85 g)', 85, FoodMeasurementUnits.pieces, 290, 6.2, 39.0, 11.5, 1.2),
    _e('Garlic Naan', FoodCategoryGroup.indianBreads, _hotel, '1 Piece (90 g)', 90, FoodMeasurementUnits.pieces, 310, 6.5, 41.0, 12.5, 1.5),
    _e('Aloo Paratha', FoodCategoryGroup.indianBreads, _home, '1 Piece (120 g)', 120, FoodMeasurementUnits.pieces, 240, 5.2, 36.0, 8.0, 3.5),
    _e('Aloo Paratha (With Butter)', FoodCategoryGroup.indianBreads, _hotel, '1 Piece (150 g)', 150, FoodMeasurementUnits.pieces, 350, 6.0, 42.0, 17.0, 3.8),
    _e('Paneer Paratha', FoodCategoryGroup.indianBreads, _home, '1 Piece (130 g)', 130, FoodMeasurementUnits.pieces, 290, 10.5, 33.0, 12.5, 3.0),
    _e('Ragi Roti', FoodCategoryGroup.indianBreads, _home, '1 Piece (50 g)', 50, FoodMeasurementUnits.pieces, 115, 2.5, 21.0, 2.0, 3.2),
    _e('Jowar / Bajra Bhakri', FoodCategoryGroup.indianBreads, _home, '1 Piece (55 g)', 55, FoodMeasurementUnits.pieces, 120, 3.2, 23.0, 1.5, 3.5),

    // 3. Rice, Pulao & Biryani (17 items)
    _e('Steamed White Rice', FoodCategoryGroup.ricePulaoBiryani, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 195, 4.0, 42.0, 0.4, 0.6),
    _e('Steamed White Rice', FoodCategoryGroup.ricePulaoBiryani, _hotel, '1 Full Plate (250 g)', 250, FoodMeasurementUnits.servings, 325, 6.5, 70.0, 0.8, 1.0),
    _e('Brown Rice (Cooked)', FoodCategoryGroup.ricePulaoBiryani, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 170, 3.8, 35.0, 1.4, 2.6),
    _e('Curd Rice', FoodCategoryGroup.ricePulaoBiryani, _home, '1 Katori (180 g)', 180, FoodMeasurementUnits.katori, 210, 6.0, 34.0, 5.2, 0.8),
    _e('Curd Rice (Tempered)', FoodCategoryGroup.ricePulaoBiryani, _hotel, '1 Plate (250 g)', 250, FoodMeasurementUnits.servings, 330, 8.0, 46.0, 12.0, 1.0),
    _e('Sambar Rice (Sambar Sadam)', FoodCategoryGroup.ricePulaoBiryani, _home, '1 Katori (200 g)', 200, FoodMeasurementUnits.katori, 220, 6.5, 38.0, 4.5, 3.0),
    _e('Lemon Rice / Tamarind Rice', FoodCategoryGroup.ricePulaoBiryani, _home, '1 Katori (160 g)', 160, FoodMeasurementUnits.katori, 245, 4.2, 40.0, 7.5, 1.5),
    _e('Veg Pulao', FoodCategoryGroup.ricePulaoBiryani, _home, '1 Katori (180 g)', 180, FoodMeasurementUnits.katori, 250, 5.0, 41.0, 7.0, 2.8),
    _e('Jeera Rice', FoodCategoryGroup.ricePulaoBiryani, _hotel, '1 Plate (220 g)', 220, FoodMeasurementUnits.servings, 340, 6.0, 55.0, 10.5, 1.2),
    _e('Veg Biryani', FoodCategoryGroup.ricePulaoBiryani, _hotel, '1 Plate (300 g)', 300, FoodMeasurementUnits.servings, 440, 9.0, 65.0, 15.0, 4.0),
    _e('Paneer Biryani', FoodCategoryGroup.ricePulaoBiryani, _hotel, '1 Plate (320 g)', 320, FoodMeasurementUnits.servings, 560, 18.0, 62.0, 26.0, 3.8),
    _e('Egg Biryani (2 Eggs)', FoodCategoryGroup.ricePulaoBiryani, _hotel, '1 Plate (350 g)', 350, FoodMeasurementUnits.servings, 550, 20.0, 64.0, 22.0, 2.5),
    _e('Chicken Biryani', FoodCategoryGroup.ricePulaoBiryani, _home, '1 Bowl (250 g)', 250, FoodMeasurementUnits.bowl, 360, 20.0, 42.0, 12.0, 2.0),
    _e('Chicken Biryani', FoodCategoryGroup.ricePulaoBiryani, _hotel, '1 Full Plate (350 g)', 350, FoodMeasurementUnits.servings, 580, 26.0, 62.0, 24.0, 2.5),
    _e('Mutton Biryani', FoodCategoryGroup.ricePulaoBiryani, _hotel, '1 Full Plate (350 g)', 350, FoodMeasurementUnits.servings, 680, 28.0, 60.0, 35.0, 2.2),
    _e('Veg Fried Rice', FoodCategoryGroup.ricePulaoBiryani, _hotel, '1 Plate (280 g)', 280, FoodMeasurementUnits.servings, 460, 8.5, 66.0, 17.0, 3.2),
    _e('Chicken Fried Rice', FoodCategoryGroup.ricePulaoBiryani, _hotel, '1 Plate (300 g)', 300, FoodMeasurementUnits.servings, 540, 22.0, 64.0, 21.0, 2.8),

    // 4. Dal, Sambar & Veg Gravies (17 items)
    _e('Plain Toor Dal / Moong Dal', FoodCategoryGroup.dalSambarGravies, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 130, 7.5, 20.0, 2.0, 3.5),
    _e('Dal Tadka / Dal Fry', FoodCategoryGroup.dalSambarGravies, _hotel, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 210, 8.0, 22.0, 10.0, 3.8),
    _e('Dal Makhani', FoodCategoryGroup.dalSambarGravies, _hotel, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 280, 9.0, 24.0, 16.5, 4.2),
    _e('Sambar (Mixed Veg)', FoodCategoryGroup.dalSambarGravies, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 110, 4.5, 16.0, 3.0, 3.2),
    _e('Rasam', FoodCategoryGroup.dalSambarGravies, _home, '1 Katori (150 ml)', 150, FoodMeasurementUnits.katori, 45, 1.2, 7.5, 1.2, 1.0, isLiquid: true),
    _e('Rajma Masala', FoodCategoryGroup.dalSambarGravies, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 185, 8.5, 27.0, 4.5, 5.5),
    _e('Chana Masala / Chole', FoodCategoryGroup.dalSambarGravies, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 195, 8.8, 28.0, 5.2, 5.8),
    _e('Chana Masala / Chole', FoodCategoryGroup.dalSambarGravies, _hotel, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 260, 8.5, 30.0, 11.5, 5.5),
    _e('Palak Paneer', FoodCategoryGroup.dalSambarGravies, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 210, 11.0, 9.0, 14.5, 3.0),
    _e('Paneer Butter Masala', FoodCategoryGroup.dalSambarGravies, _hotel, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 340, 12.0, 14.0, 26.0, 2.2),
    _e('Kadai Paneer', FoodCategoryGroup.dalSambarGravies, _hotel, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 295, 12.5, 12.0, 22.0, 2.8),
    _e('Matar Paneer', FoodCategoryGroup.dalSambarGravies, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 230, 11.5, 15.0, 13.5, 3.5),
    _e('Mix Veg Curry / Kurma', FoodCategoryGroup.dalSambarGravies, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 145, 3.5, 16.0, 7.5, 3.5),
    _e('Veg Kurma (Coconut/Cashew)', FoodCategoryGroup.dalSambarGravies, _hotel, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 230, 4.5, 18.0, 15.5, 3.2),
    _e('Aloo Gobi / Aloo Matar', FoodCategoryGroup.dalSambarGravies, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 155, 3.2, 22.0, 6.0, 3.2),
    _e('Bhindi Masala (Okra Fry)', FoodCategoryGroup.dalSambarGravies, _home, '1 Katori (120 g)', 120, FoodMeasurementUnits.katori, 125, 2.5, 12.0, 7.5, 3.8),
    _e('Poriyal / Thoran (Beans/Cabbage)', FoodCategoryGroup.dalSambarGravies, _home, '1 Katori (100 g)', 100, FoodMeasurementUnits.katori, 85, 2.2, 9.5, 4.2, 3.0),

    // 5. Egg, Poultry, Meat & Seafood (19 items)
    _e('Boiled Egg (Whole)', FoodCategoryGroup.eggPoultryMeatSeafood, _home, '1 Large (50 g)', 50, FoodMeasurementUnits.pieces, 78, 6.3, 0.6, 5.3, 0.0),
    _e('Boiled Egg Whites', FoodCategoryGroup.eggPoultryMeatSeafood, _home, '2 Whites (66 g)', 66, FoodMeasurementUnits.pieces, 34, 7.2, 0.4, 0.1, 0.0, defaultQty: 2.0),
    _e('Omelette (2 Eggs, Plain)', FoodCategoryGroup.eggPoultryMeatSeafood, _home, '1 Omelette (110 g)', 110, FoodMeasurementUnits.pieces, 195, 12.6, 1.5, 15.0, 0.2),
    _e('Masala Omelette (2 Eggs)', FoodCategoryGroup.eggPoultryMeatSeafood, _hotel, '1 Omelette (130 g)', 130, FoodMeasurementUnits.pieces, 240, 13.0, 4.0, 19.0, 0.8),
    _e('Egg Bhurji (2 Eggs)', FoodCategoryGroup.eggPoultryMeatSeafood, _home, '1 Katori (130 g)', 130, FoodMeasurementUnits.katori, 220, 13.5, 4.5, 16.5, 0.8),
    _e('Chicken Breast (Grilled/Boiled)', FoodCategoryGroup.eggPoultryMeatSeafood, _home, '100 g Cooked', 100, FoodMeasurementUnits.g, 165, 31.0, 0.0, 3.6, 0.0, defaultQty: 100.0),
    _e('Chicken Curry (Homestyle)', FoodCategoryGroup.eggPoultryMeatSeafood, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 230, 20.0, 7.0, 13.5, 1.2),
    _e('Chicken Gravy / Masala', FoodCategoryGroup.eggPoultryMeatSeafood, _hotel, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 285, 19.0, 10.0, 19.0, 1.5),
    _e('Butter Chicken', FoodCategoryGroup.eggPoultryMeatSeafood, _hotel, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 360, 20.0, 12.0, 26.0, 1.5),
    _e('Chicken Chettinad', FoodCategoryGroup.eggPoultryMeatSeafood, _hotel, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 295, 20.5, 9.5, 19.5, 1.8),
    _e('Tandoori Chicken (Leg/Thigh)', FoodCategoryGroup.eggPoultryMeatSeafood, _hotel, '1 Piece (140 g)', 140, FoodMeasurementUnits.pieces, 260, 26.0, 4.0, 15.0, 0.5),
    _e('Chicken Tikka (Boneless)', FoodCategoryGroup.eggPoultryMeatSeafood, _hotel, '6 Pieces (150 g)', 150, FoodMeasurementUnits.pieces, 275, 30.0, 5.0, 14.5, 0.6, defaultQty: 6.0),
    _e('Chicken 65 (Deep Fried)', FoodCategoryGroup.eggPoultryMeatSeafood, _hotel, '6 Pieces (120 g)', 120, FoodMeasurementUnits.pieces, 340, 21.0, 14.0, 22.0, 0.8, defaultQty: 6.0),
    _e('Mutton Curry / Gravy', FoodCategoryGroup.eggPoultryMeatSeafood, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 310, 22.0, 7.5, 21.5, 1.2),
    _e('Mutton Rogan Josh / Masala', FoodCategoryGroup.eggPoultryMeatSeafood, _hotel, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 370, 21.5, 9.0, 27.5, 1.4),
    _e('Fish Curry (Homestyle)', FoodCategoryGroup.eggPoultryMeatSeafood, _home, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 195, 20.0, 6.5, 9.5, 1.0),
    _e('Fish Fry (Tawa / Shallow)', FoodCategoryGroup.eggPoultryMeatSeafood, _home, '1 Slice (100 g)', 100, FoodMeasurementUnits.pieces, 210, 21.0, 5.0, 11.5, 0.5),
    _e('Fish Fry (Deep Fried)', FoodCategoryGroup.eggPoultryMeatSeafood, _hotel, '1 Slice (100 g)', 100, FoodMeasurementUnits.pieces, 275, 20.0, 10.0, 17.0, 0.5),
    _e('Prawn Masala', FoodCategoryGroup.eggPoultryMeatSeafood, _hotel, '1 Katori (150 g)', 150, FoodMeasurementUnits.katori, 240, 22.0, 8.0, 13.0, 1.0),

    // 6. Accompaniments, Chutneys & Salads (10 items)
    _e('Coconut Chutney', FoodCategoryGroup.accompanimentsChutneysSalads, _home, '2 Tbsp (30 g)', 30, FoodMeasurementUnits.tablespoons, 65, 0.8, 3.0, 5.5, 1.2, defaultQty: 2.0),
    _e('Coconut Chutney (Hotel)', FoodCategoryGroup.accompanimentsChutneysSalads, _hotel, '1 Small Cup (50 g)', 50, FoodMeasurementUnits.cups, 120, 1.4, 5.0, 10.5, 2.0),
    _e('Tomato / Kara Chutney', FoodCategoryGroup.accompanimentsChutneysSalads, _home, '2 Tbsp (30 g)', 30, FoodMeasurementUnits.tablespoons, 45, 0.7, 5.0, 2.5, 0.9, defaultQty: 2.0),
    _e('Mint / Coriander Chutney', FoodCategoryGroup.accompanimentsChutneysSalads, _home, '2 Tbsp (30 g)', 30, FoodMeasurementUnits.tablespoons, 20, 0.6, 3.2, 0.5, 1.0, defaultQty: 2.0),
    _e('Plain Curd / Dahi (Toned)', FoodCategoryGroup.accompanimentsChutneysSalads, _home, '1 Katori (100 g)', 100, FoodMeasurementUnits.katori, 62, 3.5, 4.8, 3.1, 0.0),
    _e('Vegetable Raita', FoodCategoryGroup.accompanimentsChutneysSalads, _home, '1 Katori (100 g)', 100, FoodMeasurementUnits.katori, 72, 3.6, 6.2, 3.5, 0.8),
    _e('Green Salad (Cucumber/Tomato/Carrot)', FoodCategoryGroup.accompanimentsChutneysSalads, _home, '1 Bowl (100 g)', 100, FoodMeasurementUnits.bowl, 25, 1.0, 5.0, 0.2, 2.2),
    _e('Roasted Papad', FoodCategoryGroup.accompanimentsChutneysSalads, _home, '1 Piece (15 g)', 15, FoodMeasurementUnits.pieces, 50, 3.0, 8.5, 0.3, 1.2),
    _e('Fried Papad', FoodCategoryGroup.accompanimentsChutneysSalads, _hotel, '1 Piece (18 g)', 18, FoodMeasurementUnits.pieces, 90, 3.0, 8.5, 4.8, 1.2),
    _e('Mango / Lime Pickle', FoodCategoryGroup.accompanimentsChutneysSalads, _home, '1 Tsp (10 g)', 10, FoodMeasurementUnits.teaspoons, 22, 0.1, 1.5, 1.8, 0.3),

    // 7. Snacks, Street Food & Bakery (13 items)
    _e('Samosa (Potato)', FoodCategoryGroup.snacksStreetFoodBakery, _hotel, '1 Piece (80 g)', 80, FoodMeasurementUnits.pieces, 240, 4.0, 26.0, 13.0, 2.2),
    _e('Pazham Pori (Banana Fritter)', FoodCategoryGroup.snacksStreetFoodBakery, _hotel, '1 Piece (75 g)', 75, FoodMeasurementUnits.pieces, 210, 2.2, 32.0, 8.0, 1.5),
    _e('Onion Pakoda / Bajji', FoodCategoryGroup.snacksStreetFoodBakery, _hotel, '1 Plate (100 g)', 100, FoodMeasurementUnits.servings, 290, 5.5, 28.0, 17.0, 2.8),
    _e('Pani Puri', FoodCategoryGroup.snacksStreetFoodBakery, _hotel, '6 Pieces (150 g)', 150, FoodMeasurementUnits.servings, 220, 4.5, 36.0, 6.5, 2.5),
    _e('Bhel Puri', FoodCategoryGroup.snacksStreetFoodBakery, _hotel, '1 Plate (150 g)', 150, FoodMeasurementUnits.servings, 260, 5.5, 42.0, 7.5, 3.2),
    _e('Pav Bhaji', FoodCategoryGroup.snacksStreetFoodBakery, _hotel, '1 Plate (2 Pav + Bhaji)', 300, FoodMeasurementUnits.servings, 540, 11.0, 68.0, 24.0, 5.5),
    _e('Veg Puff / Egg Puff', FoodCategoryGroup.snacksStreetFoodBakery, _hotel, '1 Piece (85 g)', 85, FoodMeasurementUnits.pieces, 270, 5.5, 26.0, 16.0, 1.2),
    _e('Chicken Puff', FoodCategoryGroup.snacksStreetFoodBakery, _hotel, '1 Piece (90 g)', 90, FoodMeasurementUnits.pieces, 295, 9.5, 25.0, 17.5, 1.0),
    _e('Veg Sandwich (Grilled)', FoodCategoryGroup.snacksStreetFoodBakery, _home, '2 Slices (140 g)', 140, FoodMeasurementUnits.pieces, 250, 7.0, 36.0, 8.5, 3.0),
    _e('Chicken Shawarma Roll', FoodCategoryGroup.snacksStreetFoodBakery, _hotel, '1 Roll (220 g)', 220, FoodMeasurementUnits.pieces, 490, 24.0, 44.0, 23.0, 2.2),
    _e('Paneer Tikka Roll / Kathi Roll', FoodCategoryGroup.snacksStreetFoodBakery, _hotel, '1 Roll (210 g)', 210, FoodMeasurementUnits.pieces, 460, 15.0, 48.0, 22.0, 3.0),
    _e('Roasted Makhana (Fox Nuts)', FoodCategoryGroup.snacksStreetFoodBakery, _home, '1 Cup (30 g)', 30, FoodMeasurementUnits.cups, 110, 2.9, 23.0, 0.5, 2.2),
    _e('Sundal (Boiled Chickpeas/Peas)', FoodCategoryGroup.snacksStreetFoodBakery, _home, '1 Katori (100 g)', 100, FoodMeasurementUnits.katori, 145, 7.5, 22.0, 2.8, 5.5),

    // 8. Beverages, Dairy & Sweets (13 items)
    _e('Filter Coffee (With Milk & Sugar)', FoodCategoryGroup.beveragesDairySweets, _hotel, '1 Cup (120 ml)', 120, FoodMeasurementUnits.cups, 95, 2.5, 13.0, 3.5, 0.0, isLiquid: true),
    _e('Masala Chai / Tea (With Sugar)', FoodCategoryGroup.beveragesDairySweets, _home, '1 Cup (120 ml)', 120, FoodMeasurementUnits.cups, 85, 2.2, 12.5, 2.8, 0.0, isLiquid: true),
    _e('Black Coffee / Black Tea (No Sugar)', FoodCategoryGroup.beveragesDairySweets, _home, '1 Cup (150 ml)', 150, FoodMeasurementUnits.cups, 5, 0.2, 0.8, 0.0, 0.0, isLiquid: true),
    _e('Toned Milk (Boiled, No Sugar)', FoodCategoryGroup.beveragesDairySweets, _home, '1 Glass (200 ml)', 200, FoodMeasurementUnits.glass, 120, 6.4, 9.6, 6.0, 0.0, isLiquid: true),
    _e('Buttermilk / Neer Mor (Spiced)', FoodCategoryGroup.beveragesDairySweets, _home, '1 Glass (200 ml)', 200, FoodMeasurementUnits.glass, 40, 2.0, 3.5, 1.8, 0.2, isLiquid: true),
    _e('Tender Coconut Water', FoodCategoryGroup.beveragesDairySweets, _home, '1 Glass (240 ml)', 240, FoodMeasurementUnits.glass, 46, 1.7, 9.0, 0.5, 2.6, isLiquid: true),
    _e('Fresh Lime Juice (With Sugar)', FoodCategoryGroup.beveragesDairySweets, _hotel, '1 Glass (250 ml)', 250, FoodMeasurementUnits.glass, 90, 0.3, 22.0, 0.1, 0.3, isLiquid: true),
    _e('Banana (Robusta / Yelakki)', FoodCategoryGroup.beveragesDairySweets, _home, '1 Medium (100 g)', 100, FoodMeasurementUnits.pieces, 95, 1.1, 23.0, 0.3, 2.6),
    _e('Apple / Guava / Orange', FoodCategoryGroup.beveragesDairySweets, _home, '1 Medium (130 g)', 130, FoodMeasurementUnits.pieces, 70, 0.8, 17.0, 0.3, 3.2),
    _e('Gulab Jamun', FoodCategoryGroup.beveragesDairySweets, _hotel, '1 Piece (50 g)', 50, FoodMeasurementUnits.pieces, 175, 2.0, 26.0, 7.0, 0.4),
    _e('Mysore Pak (Ghee)', FoodCategoryGroup.beveragesDairySweets, _hotel, '1 Piece (40 g)', 40, FoodMeasurementUnits.pieces, 210, 2.2, 22.0, 12.5, 0.8),
    _e('Rava Kesari / Sheera', FoodCategoryGroup.beveragesDairySweets, _hotel, '1 Katori (100 g)', 100, FoodMeasurementUnits.katori, 260, 2.5, 38.0, 11.0, 0.8),
    _e('Payasam / Kheer', FoodCategoryGroup.beveragesDairySweets, _home, '1 Katori (120 ml)', 120, FoodMeasurementUnits.katori, 195, 4.2, 30.0, 6.5, 0.5, isLiquid: true),
  ];

  /// Resolves the best matching dish from [entries] for the requested [preferHotel]
  /// context. When a dish exists in both Home and Hotel forms, selects the matching
  /// context; otherwise defaults to the available entry (Home preferred).
  static IndianHomeHotelEntry? resolve(
    String rawName, {
    bool preferHotel = false,
  }) {
    final q = normalizeQuery(rawName);
    if (q.length < 2) return null;

    final matches = <({IndianHomeHotelEntry entry, int score})>[];
    final tokens = q
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 2)
        .toList();

    for (final e in entries) {
      final lower = normalizeQuery(e.name);
      int score = 0;
      if (lower == q) {
        score = 100;
      } else if (lower.startsWith(q)) {
        score = 90;
      } else if (tokens.isNotEmpty) {
        final eTokens = lower
            .split(RegExp(r'[^a-z0-9]+'))
            .where((t) => t.length >= 2)
            .toSet();
        final exactHits = tokens.where(eTokens.contains).length;
        if (exactHits == tokens.length) {
          score = 85;
        } else if (lower.contains(q) && q.length >= 4) {
          score = 70;
        } else if (exactHits > 0 && tokens.length == 1) {
          score = 55;
        }
      }
      if (score >= 55) {
        matches.add((entry: e, score: score));
      }
    }

    if (matches.isEmpty) return null;
    matches.sort((a, b) {
      final scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;
      final aPref = (a.entry.context == _hotel) == preferHotel ? 1 : 0;
      final bPref = (b.entry.context == _hotel) == preferHotel ? 1 : 0;
      if (aPref != bPref) return bPref.compareTo(aPref);
      // Tie-break: shorter name (more exact) first
      return a.entry.name.length.compareTo(b.entry.name.length);
    });
    return matches.first.entry;
  }

  /// Searches unique dish names (preferring Home context when both exist) for chips.
  static List<IndianHomeHotelEntry> search(String query, {int limit = 6}) {
    final q = normalizeQuery(query);
    if (q.length < 2) return const [];
    final seen = <String>{};
    final starts = <IndianHomeHotelEntry>[];
    final contains = <IndianHomeHotelEntry>[];
    for (final e in entries) {
      final lower = normalizeQuery(e.name);
      if (seen.contains(lower)) continue;
      if (lower.startsWith(q)) {
        seen.add(lower);
        starts.add(e);
      } else if (lower.contains(q)) {
        seen.add(lower);
        contains.add(e);
      }
    }
    return [...starts, ...contains].take(limit).toList();
  }

  /// Calculates nutrients using the PDF's exact rules:
  /// - Base Scaling Formula: Base Nutrient × Quantity × Size Multiplier (0.75 / 1.0 / 1.35)
  /// - Exact gram/ml scaling when `g`, `kg`, `ml`, `l`, or compatible household units are chosen
  /// - Source-Based Fallback: If user toggles Hotel/Restaurant on a Home-only item,
  ///   applies +30% kcal and +50% fat.
  static IndianHomeHotelCalculation calculate({
    required IndianHomeHotelEntry entry,
    required double quantity,
    required String unit,
    required String size,
    required bool isHotelMode,
  }) {
    final normUnit = FoodMeasurementUnits.normalize(unit);
    final isExactMassOrVol = normUnit == FoodMeasurementUnits.g ||
        normUnit == FoodMeasurementUnits.kg ||
        normUnit == FoodMeasurementUnits.ml ||
        normUnit == FoodMeasurementUnits.l;
    final sizeMult = isExactMassOrVol ? 1.0 : sizeMultiplier(size);

    double unitScale;
    if (normUnit == entry.defaultUnit) {
      unitScale = quantity / entry.defaultUnitQty;
    } else if (isExactMassOrVol) {
      final inBase = (normUnit == FoodMeasurementUnits.kg ||
              normUnit == FoodMeasurementUnits.l)
          ? quantity * 1000.0
          : quantity;
      unitScale = entry.portionAmount > 0 ? inBase / entry.portionAmount : 1.0;
    } else {
      final factor = FoodNutritionCalculator.compatibleUnitFactor(
        normUnit,
        entry.isLiquid ? FoodMeasurementUnits.ml : FoodMeasurementUnits.g,
      );
      if (factor != null && entry.portionAmount > 0) {
        unitScale = (quantity * factor) / entry.portionAmount;
      } else {
        unitScale = quantity / entry.defaultUnitQty;
      }
    }

    final totalScale = unitScale * sizeMult;
    final applyHotelFallback = isHotelMode && entry.context == _home;
    final kcalMult = applyHotelFallback ? 1.30 : 1.0;
    final fatMult = applyHotelFallback ? 1.50 : 1.0;

    double r1(double v) => (v * 10).round() / 10.0;

    return IndianHomeHotelCalculation(
      entry: entry,
      effectiveContext: isHotelMode ? _hotel : entry.context,
      usedRestaurantFallback: applyHotelFallback,
      calories: (entry.kcal * totalScale * kcalMult).round(),
      protein: r1(entry.protein * totalScale),
      carbs: r1(entry.carbs * totalScale),
      fats: r1(entry.fat * totalScale * fatMult),
      fiber: r1(entry.fiber * totalScale),
      scaleFactor: totalScale,
    );
  }
}
