import '../models/meal_combo_models.dart';

/// Per-100g nutritional composition entry from the user's clinical Indian Food
/// Composition dataset (IFCT / ICMR-NIN derived).
class IndianFoodCompositionEntry {
  final String dishName;
  final double caloriesPer100g;
  final double carbsPer100g;
  final double proteinPer100g;
  final double fatsPer100g;
  final double freeSugarPer100g;
  final double fibrePer100g;
  final double sodiumMgPer100g;
  final double calciumMgPer100g;
  final double ironMgPer100g;
  final double? vitaminCMgPer100g;
  final double? folateMcgPer100g;

  const IndianFoodCompositionEntry({
    required this.dishName,
    required this.caloriesPer100g,
    required this.carbsPer100g,
    required this.proteinPer100g,
    required this.fatsPer100g,
    required this.freeSugarPer100g,
    required this.fibrePer100g,
    required this.sodiumMgPer100g,
    required this.calciumMgPer100g,
    required this.ironMgPer100g,
    this.vitaminCMgPer100g,
    this.folateMcgPer100g,
  });

  /// Default piece/serving weight in grams for count-based household units.
  double get defaultPieceWeightGrams {
    final lower = dishName.toLowerCase();
    if (lower.contains('chapati') || lower.contains('roti') || lower.contains('phulka')) {
      return 48.0; // ~97 kcal at 202.31 kcal/100g
    }
    if (lower.contains('parantha') || lower.contains('paratha') || lower.contains('naan')) {
      return 65.0;
    }
    if (lower.contains('poori') || lower.contains('bhatura')) return 35.0;
    if (lower.contains('idli')) return 45.0;
    if (lower.contains('dosa') || lower.contains('uttapam') || lower.contains('cheela') || lower.contains('chilla')) {
      return 90.0;
    }
    if (lower.contains('egg') || lower.contains('omelette') || lower.contains('omlet')) {
      return 50.0;
    }
    if (lower.contains('sandwich') || lower.contains('burger') || lower.contains('roll')) {
      return 110.0;
    }
    if (lower.contains('samosa') || lower.contains('cutlet') || lower.contains('vada') || lower.contains('bonda')) {
      return 60.0;
    }
    if (lower.contains('biscuit') || lower.contains('cookies')) return 15.0;
    if (lower.contains('ladoo') || lower.contains('burfi') || lower.contains('gulab jamun') || lower.contains('rasgulla')) {
      return 35.0;
    }
    return 100.0;
  }

  /// Computes scaled grams for a quantity + measurement unit + size multiplier.
  double gramsFor({
    required double quantity,
    required String unit,
    double sizeFactor = 1.0,
  }) {
    final norm = FoodMeasurementUnits.normalize(unit);
    final isExactMassOrVol = norm == FoodMeasurementUnits.g ||
        norm == FoodMeasurementUnits.kg ||
        norm == FoodMeasurementUnits.ml ||
        norm == FoodMeasurementUnits.l;
    final effectiveSize = isExactMassOrVol ? 1.0 : sizeFactor;

    double baseGramsPerUnit;
    switch (norm) {
      case FoodMeasurementUnits.g:
      case FoodMeasurementUnits.ml:
        baseGramsPerUnit = 1.0;
        break;
      case FoodMeasurementUnits.kg:
      case FoodMeasurementUnits.l:
        baseGramsPerUnit = 1000.0;
        break;
      case FoodMeasurementUnits.teaspoons:
        baseGramsPerUnit = 5.0;
        break;
      case FoodMeasurementUnits.tablespoons:
        baseGramsPerUnit = 15.0;
        break;
      case FoodMeasurementUnits.katori:
        baseGramsPerUnit = 150.0;
        break;
      case FoodMeasurementUnits.cups:
      case FoodMeasurementUnits.glass:
        baseGramsPerUnit = 200.0;
        break;
      case FoodMeasurementUnits.bowl:
        baseGramsPerUnit = 250.0;
        break;
      case FoodMeasurementUnits.pieces:
        baseGramsPerUnit = defaultPieceWeightGrams;
        break;
      case FoodMeasurementUnits.slices:
        baseGramsPerUnit = 30.0;
        break;
      case FoodMeasurementUnits.servings:
      default:
        baseGramsPerUnit = 100.0;
        break;
    }
    return quantity * baseGramsPerUnit * effectiveSize;
  }

  /// Auto-calculates macros & micronutrients for the requested portion.
  ({
    int calories,
    double carbs,
    double protein,
    double fats,
    double fiber,
    double freeSugar,
    double sodiumMg,
    double calciumMg,
    double ironMg,
    double? vitaminCMg,
    double? folateMcg,
  }) calculateFor({
    required double quantity,
    required String unit,
    double sizeFactor = 1.0,
  }) {
    final grams = gramsFor(quantity: quantity, unit: unit, sizeFactor: sizeFactor);
    final factor = grams / 100.0;
    double r1(double v) => ((v * factor) * 10).round() / 10.0;
    return (
      calories: (caloriesPer100g * factor).round(),
      carbs: r1(carbsPer100g),
      protein: r1(proteinPer100g),
      fats: r1(fatsPer100g),
      fiber: r1(fibrePer100g),
      freeSugar: r1(freeSugarPer100g),
      sodiumMg: r1(sodiumMgPer100g),
      calciumMg: r1(calciumMgPer100g),
      ironMg: r1(ironMgPer100g),
      vitaminCMg: vitaminCMgPer100g == null ? null : r1(vitaminCMgPer100g!),
      folateMcg: folateMcgPer100g == null ? null : r1(folateMcgPer100g!),
    );
  }
}

class IndianFoodCompositionData {
  static IndianFoodCompositionEntry _e(
    String name,
    double cal,
    double c,
    double p,
    double f,
    double sug,
    double fib,
    double na,
    double ca,
    double fe, [
    double? vitC,
    double? folate,
  ]) =>
      IndianFoodCompositionEntry(
        dishName: name,
        caloriesPer100g: cal,
        carbsPer100g: c,
        proteinPer100g: p,
        fatsPer100g: f,
        freeSugarPer100g: sug,
        fibrePer100g: fib,
        sodiumMgPer100g: na,
        calciumMgPer100g: ca,
        ironMgPer100g: fe,
        vitaminCMgPer100g: vitC,
        folateMcgPer100g: folate,
      );

  static final List<IndianFoodCompositionEntry> entries = [
    _e('Hot tea (Garam Chai)', 16.14, 2.58, 0.39, 0.53, 2.58, 0.0, 3.12, 14.2, 0.02, 0.5, 1.8),
    _e('Instant coffee', 23.16, 3.65, 0.64, 0.75, 3.62, 0.0, 4.92, 20.87, 0.06, 1.51, 5.6),
    _e('Espreso coffee', 51.54, 6.62, 1.75, 2.14, 6.53, 0.0, 13.98, 58.1, 0.15, 1.51, 5.53),
    _e('Iced tea', 10.34, 2.7, 0.03, 0.01, 2.7, 0.0, 0.23, 1.18, 0.02, 5.95, 1.28),
    _e('Raw mango drink (Aam panna)', 35.92, 9.05, 0.16, 0.03, 7.49, 0.61, 79.82, 7.08, 0.14, 45.3, 14.05),
    _e('Fruit Punch (with fresh juices)', 36.12, 9.38, 0.14, 0.03, 9.25, 0.06, 2.63, 5.07, 0.1, 41.44, 24.57),
    _e('Fruit Punch (with squashes)', 23.13, 5.99, 0.07, 0.02, 5.88, 0.17, 2.26, 3.3, 0.06, 15.08, 9.13),
    _e('Lemonade', 20.8, 5.48, 0.03, 0.01, 5.47, 0.02, 28.52, 1.84, 0.05, 5.27, 2.11),
    _e('Lem-o-gin', 21.52, 5.55, 0.08, 0.03, 5.38, 0.13, 28.13, 2.2, 0.09, 5.68, 2.92),
    _e('Cumin infused water (Jeere/Zeere ka pani)', 9.09, 1.86, 0.17, 0.11, 1.46, 0.46, 189.6, 10.84, 0.32, 3.61, 3.14),
    _e('Coco pine cooler', 32.75, 5.72, 0.56, 1.0, 5.52, 0.26, 23.2, 17.81, 0.13, 10.67, 12.64),
    _e('Summer cooler', 22.43, 5.43, 0.37, 0.04, 5.21, 0.2, 1.57, 8.13, 0.28, 103.5, 63.89),
    _e('Hot cocoa', 90.1, 9.23, 3.36, 4.56, 9.01, 0.0, 24.2, 113.66, 0.31, 3.62, 13.79),
    _e('Cold coffee with ice cream', 67.85, 11.24, 1.57, 2.11, 11.18, 0.01, 13.84, 53.29, 0.12, 2.53, 9.49),
    _e('Banana milkshake (Kele milkshake)', 65.31, 9.15, 1.84, 2.37, 7.96, 0.26, 13.61, 62.64, 0.13, 6.84, 19.83),
    _e('Mango milkshake (Aam milkshake)', 56.9, 7.23, 1.73, 2.35, 7.15, 0.26, 13.27, 62.33, 0.15, 20.1, 53.68),
    _e('Pineapple milkshake (Ananas milkshake)', 55.72, 7.62, 1.66, 2.23, 7.6, 0.0, 14.05, 59.92, 0.11, 10.22, 17.45),
    _e('Orange milkshake (Narangi milkshake)', 57.42, 7.11, 1.86, 2.52, 7.08, 0.0, 14.63, 67.42, 0.11, 10.82, 16.85),
    _e('Egg nog', 97.14, 8.15, 4.78, 5.11, 8.06, 0.02, 40.65, 102.13, 0.43, 4.82, 41.91),
    _e('Sweet Lassi (Meethi lassi)', 35.66, 6.51, 1.29, 0.68, 6.51, 0.0, 18.31, 45.65, 0.03, 1.0, 18.0),
    _e('Lassi (salted)', 18.84, 1.86, 1.35, 0.72, 1.84, 0.02, 65.4, 47.78, 0.04, 1.02, 18.07),
    _e('Cheese and chilli sandwich', 218.11, 27.4, 6.8, 9.78, 2.38, 2.08, 437.5, 113.79, 0.99, 12.3, 16.14),
    _e('Egg sandwich (Ande ka sandwich)', 285.96, 29.16, 8.69, 15.8, 1.86, 1.88, 461.67, 110.13, 1.44, 0.0, 14.92),
    _e('Cucumber sandwich (Kheere ka sandwich)', 188.6, 25.77, 4.8, 8.0, 1.64, 2.45, 362.64, 87.84, 1.02, 1.53, 12.96),
    _e('Cheese and pineapple sandwich', 257.71, 29.1, 8.2, 12.8, 4.1, 2.33, 571.96, 199.73, 1.04, 3.64, 12.08),
    _e('Cheese and tomato sandwich', 243.32, 26.92, 7.92, 12.27, 2.85, 1.97, 549.71, 191.2, 1.0, 3.16, 12.18),
    _e('Chicken sandwich', 253.27, 25.38, 13.12, 11.75, 1.6, 1.64, 389.67, 89.56, 1.19, 0.0, 11.1),
    _e('Peanut and tomato sandwich', 291.43, 28.54, 9.53, 16.14, 2.82, 4.03, 364.99, 94.03, 1.58, 3.16, 22.04),
    _e('Cracked wheat porridge (Meetha daliya)', 81.57, 8.87, 2.64, 4.08, 5.12, 0.62, 15.89, 75.88, 0.32, 5.03, 17.58),
    _e('Semolina porridge (Suji/Rava daliya)', 100.89, 12.39, 3.75, 4.08, 7.54, 0.7, 23.21, 108.52, 0.36, 5.03, 22.71),
    _e('Oatmeal Porridge', 72.85, 8.77, 2.6, 3.22, 5.2, 0.39, 16.14, 76.83, 0.28, 5.03, 23.98),
    _e('Cornflakes with milk', 117.33, 14.95, 3.59, 5.12, 9.97, 0.78, 26.55, 106.47, 0.42, 4.82, 43.87),
    _e('Rice flakes (Chiwda/Aval)', 112.44, 15.57, 3.62, 3.99, 7.28, 0.37, 22.4, 103.15, 0.62, 4.82, 19.41),
    _e('Wheat flakes', 112.44, 15.57, 3.62, 3.99, 7.28, 0.37, 22.4, 103.15, 0.62, 4.82, 19.41),
    _e('Murmura (Puffed rice)', 113.32, 15.67, 3.62, 4.04, 7.31, 0.28, 22.52, 103.79, 0.63, 4.82, 16.87),
    _e('Boiled egg (Ubla anda)', 45.35, 0.12, 4.43, 3.04, 0.0, 0.11, 170.94, 17.75, 0.64, 0.0, 24.77),
    _e('Fried Egg', 223.67, 0.31, 11.59, 19.62, 0.0, 0.29, 446.96, 46.4, 1.69, 0.0, 24.77),
    _e('Poached egg', 123.87, 0.37, 11.98, 8.19, 0.05, 0.3, 1163.07, 48.24, 1.75, 0.0, 24.77),
    _e('Scrambled egg (Ande ki bhurji)', 155.97, 1.35, 10.29, 12.21, 1.08, 0.24, 374.66, 64.59, 1.42, 0.3, 25.82),
    _e('Plain omelette/omlet', 272.41, 0.64, 9.66, 25.74, 0.51, 0.12, 226.18, 48.4, 1.35, 0.3, 50.48),
    _e('Stuffed egg omelette/omlet', 203.51, 2.3, 8.6, 17.77, 1.57, 0.75, 267.19, 89.91, 0.91, 8.29, 70.23),
    _e('Clear tomato soup (Tamatar ka soup)', 80.07, 3.45, 4.79, 12.22, 1.44, 1.96, 5135.74, 29.05, 1.14, 53.16, 43.91),
    _e('Lentil soup', 31.17, 3.94, 9.65, 11.68, 1.06, 2.57, 10418.84, 40.57, 2.26, 17.9, 34.92),
    _e('Cream of spinach soup', 100.54, 3.45, 5.21, 13.31, 1.13, 1.74, 4429.81, 70.77, 2.1, 63.34, 298.06),
    _e('Hot and sour soup', 31.51, 1.78, 3.12, 1.31, 0.66, 0.6, 163.26, 10.68, 0.43, 24.59, 39.83),
    _e('Chapati/Roti', 202.31, 35.65, 5.88, 3.56, 1.0, 6.31, 1.16, 17.22, 2.28, 0.0, 5.84),
    _e('Plain parantha/paratha', 298.3, 30.69, 5.06, 16.86, 0.86, 5.43, 62.07, 14.81, 1.98, 0.0, 7.79),
    _e('Potato parantha/paratha (Aloo ka parantha/paratha)', 205.04, 23.92, 3.7, 10.22, 1.15, 4.18, 127.2, 17.38, 1.52, 7.98, 14.96),
    _e('Dal parantha/paratha', 268.24, 30.03, 6.78, 13.05, 1.43, 6.46, 156.13, 23.89, 2.45, 1.8, 29.02),
    _e('Paneer parantha/paratha', 262.97, 24.33, 7.98, 14.62, 3.77, 4.0, 142.52, 127.65, 1.7, 1.69, 29.0),
    _e('Methi parantha/paratha', 148.36, 22.19, 4.27, 4.34, 2.44, 5.09, 48.36, 65.85, 2.42, 12.63, 28.46),
    _e('Poori', 737.63, 8.22, 1.35, 77.61, 0.23, 1.46, 31.73, 3.98, 0.6, 0.0, 4.68),
    _e('Tandoori parantha/paratha', 295.37, 30.74, 5.08, 16.51, 0.86, 5.44, 1.14, 14.98, 1.96, 0.0, 7.79),
    _e('Boiled rice (Uble chawal)', 117.19, 25.72, 2.6, 0.18, 0.22, 1.25, 1.05, 2.7, 0.24, 0.0, 9.75),
    _e('Plain pulao', 140.21, 21.82, 2.34, 4.62, 1.15, 1.69, 193.76, 12.76, 0.41, 3.42, 22.63),
    _e('Mixed vegetable pulao', 113.05, 17.49, 2.72, 3.33, 1.35, 2.67, 187.92, 19.61, 0.6, 26.15, 80.63),
    _e('Cumin pulao (Jeera/Zeera pulao)', 135.24, 23.61, 2.47, 3.2, 0.64, 1.4, 219.73, 7.25, 0.33, 1.42, 13.85),
    _e('Mutton biryani/biriyani', 190.76, 22.5, 7.38, 7.72, 2.39, 2.42, 262.64, 68.58, 1.29, 10.28, 30.07),
    _e('Vegetable biryani/biriyani', 174.61, 18.56, 3.16, 9.51, 2.14, 3.31, 183.79, 33.52, 0.86, 39.35, 77.54),
    _e('Lemon rice (Pulihora, Elumichai sadam, Chitranna)', 176.3, 21.62, 4.26, 7.88, 0.78, 2.52, 187.11, 12.7, 0.77, 10.2, 38.01),
    _e('Curd rice (Dahi bhaat/Thayir saadam)', 195.74, 32.93, 5.75, 4.32, 3.91, 2.13, 213.29, 101.52, 0.59, 5.1, 28.24),
    _e('Tamarind rice (Puliyodharai/Puli sadam)', 373.04, 65.08, 7.45, 8.53, 11.65, 5.12, 162.41, 50.94, 2.89, 0.84, 23.02),
    _e('Plain khitchdi (Plain khichri/khichdi)', 57.03, 10.04, 1.72, 1.01, 0.12, 0.85, 37.14, 5.05, 0.31, 0.83, 26.18),
    _e('Vegetable khichdi/khichri', 143.17, 19.57, 5.61, 4.53, 3.71, 2.45, 193.55, 100.54, 1.09),
    _e('Quinoa khichdi/khichri', 64.01, 8.83, 3.18, 1.59, 0.69, 2.58, 69.64, 24.59, 1.12, 9.13, 82.57),
    _e('Naan', 286.45, 51.75, 8.05, 4.99, 5.59, 1.91, 326.11, 88.01, 1.29, 0.23, 7.56),
    _e('Idli', 137.54, 28.18, 4.64, 0.33, 0.28, 2.31, 100.83, 8.0, 0.68, 0.0, 2.95),
    _e('Semolina idli (Suji/Rava idli)', 206.39, 33.67, 9.34, 3.47, 3.42, 5.85, 185.02, 100.85, 2.34, 1.61, 17.37),
    _e('Plain dosa', 380.91, 64.08, 10.34, 8.43, 0.7, 5.23, 142.98, 19.35, 1.5, 0.0, 9.16),
    _e('Masala dosa', 164.58, 19.57, 3.29, 7.84, 1.33, 2.52, 191.28, 15.58, 0.79, 14.14, 35.76),
    _e('Semolina dosa (Suji/Rava dosa)', 227.05, 32.84, 7.3, 7.12, 4.37, 4.04, 202.36, 116.04, 1.39, 2.28, 15.86),
    _e('Moong bean dosa (Pesarattu)', 285.96, 31.91, 12.32, 11.67, 2.9, 6.04, 61.36, 36.44, 3.38, 1.48, 14.32),
    _e('Jowar dosa', 294.35, 40.53, 8.5, 10.28, 0.59, 5.56, 97.25, 19.46, 2.03, 0.0, 9.63),
    _e('Uttapam', 255.95, 36.28, 6.18, 9.03, 1.5, 4.4, 228.69, 40.86, 1.23, 6.15, 19.02),
    _e('Appam', 267.7, 13.28, 3.12, 22.63, 4.16, 6.19, 26.59, 6.36, 0.83, 2.57, 27.59),
    _e('Rice puttu (Ari puttu)', 81.98, 11.82, 1.26, 3.13, 0.33, 0.76, 48.28, 4.96, 0.42, 0.0, 4.85),
    _e('Poha', 294.53, 35.05, 6.09, 14.14, 0.87, 3.72, 377.1, 37.67, 3.01, 6.62, 11.96),
    _e('Vegetable poha', 180.52, 21.52, 4.89, 8.07, 1.4, 3.76, 418.02, 28.01, 1.92, 7.21, 21.79),
    _e('Semolina upma (Suji/Rava upma)', 147.89, 16.31, 3.3, 7.49, 1.31, 3.24, 101.59, 21.57, 1.1, 4.64, 15.13),
    _e('Vegetable upma', 146.47, 16.46, 4.73, 6.63, 1.39, 4.19, 347.02, 26.68, 1.35, 14.42, 50.48),
    _e('Moong dal stuffed cheela/chilla', 154.89, 19.42, 6.97, 5.11, 1.11, 4.25, 267.23, 39.34, 2.22, 34.81, 79.95),
    _e('Gram flour chilla/cheela (Besan chilla/cheela)', 135.93, 21.03, 7.8, 2.85, 1.87, 4.25, 135.57, 28.38, 2.19, 1.73, 34.69),
    _e('Dhokla', 216.49, 30.68, 13.45, 5.28, 4.78, 4.95, 376.02, 123.21, 1.39, 0.68, 39.92),
    _e('Khaman (dhokla)', 54.73, 5.36, 1.92, 2.8, 1.36, 1.49, 124.1, 5.31, 0.58, 2.6, 19.33),
    _e('Khakhra', 178.5, 27.66, 4.78, 5.32, 0.88, 5.43, 184.16, 21.27, 2.14, 0.56, 10.5),
    _e('Methi thepla', 346.16, 41.34, 8.98, 15.95, 2.98, 7.56, 543.27, 73.51, 4.52, 1.06, 15.26),
    _e('Makki ki roti', 263.97, 24.19, 3.49, 16.85, 0.7, 5.19, 236.22, 14.76, 1.11, 1.99, 10.72),
    _e('Washed moong dal (Dhuli moong ki dal)', 50.0, 5.91, 2.68, 1.68, 0.12, 1.17, 150.64, 8.48, 0.64, 0.04, 27.98),
    _e('Dal moong', 43.69, 4.92, 2.2, 1.62, 0.13, 1.08, 117.74, 7.69, 0.52),
    _e('Whole moong (Moong ki dal)', 53.7, 5.22, 2.25, 2.56, 0.59, 2.02, 123.86, 13.58, 0.68, 11.04, 55.37),
    _e('Whole masoor (Masoor ki dal)', 54.05, 5.37, 2.28, 2.52, 0.67, 1.98, 123.72, 12.2, 0.95, 11.04, 48.17),
    _e('Mixed dal', 61.93, 5.79, 2.51, 3.1, 0.34, 1.62, 141.36, 11.0, 0.78, 1.1, 40.35),
    _e('Split bengal gram dal (Channa dal)', 99.67, 9.99, 4.15, 4.62, 0.98, 3.72, 46.4, 21.99, 1.92, 13.38, 103.45),
    _e('Dal makhani', 74.04, 7.96, 3.32, 3.06, 0.8, 2.27, 41.85, 20.62, 1.23, 9.19, 75.16),
    _e('Dalma', 118.93, 15.04, 4.91, 4.58, 3.1, 2.16, 49.35, 54.28, 2.1, 36.63, 137.41),
    _e('Sambar', 96.92, 10.57, 3.35, 4.38, 3.31, 3.52, 159.54, 30.24, 1.24, 20.35, 68.19),
    _e('Rasam with tamarind (Puli rasam)', 26.74, 3.37, 1.13, 0.88, 0.83, 1.6, 104.11, 16.56, 0.59, 17.27, 28.68),
    _e('Rasam with lemon', 24.41, 2.85, 1.11, 0.87, 0.44, 1.54, 102.77, 15.56, 0.52, 19.71, 28.91),
    _e('Black channa curry (Kale chane ki curry)', 140.68, 14.11, 5.67, 6.61, 2.36, 7.99, 358.63, 53.87, 2.43, 15.13, 87.38),
    _e('Chickpeas curry (Safed channa curry)', 163.43, 19.98, 6.1, 6.84, 4.78, 4.73, 357.99, 30.61, 1.82, 16.33, 184.58),
    _e('Kidney bean curry (Rajmah curry)', 143.73, 16.38, 5.95, 5.77, 2.49, 5.83, 354.6, 47.87, 2.27, 16.33, 112.28),
    _e('Soyabean curry', 163.28, 6.76, 10.43, 10.19, 2.66, 7.34, 352.69, 65.13, 2.79, 15.13, 103.88),
    _e('Sprouted moong dal chat', 32.47, 6.01, 1.35, 0.32, 1.57, 1.35, 87.07, 16.54, 0.88, 38.78, 43.12),
    _e('Sprouted moong salad', 37.81, 5.48, 2.29, 0.74, 2.13, 0.95, 116.38, 54.56, 1.45, 27.84, 49.76),
    _e('Mixed pulse and vegetable salad', 83.12, 13.96, 4.74, 0.84, 1.36, 2.96, 127.78, 51.63, 2.13, 23.82, 105.59),
    _e('Tossed green salad', 49.88, 3.82, 1.33, 3.24, 1.9, 1.33, 65.09, 33.71, 1.27, 58.24, 75.97),
    _e('Mixed vegetable salad with curd sauce', 60.28, 7.03, 4.23, 1.5, 2.16, 3.79, 116.66, 65.51, 1.35, 37.73, 86.34),
    _e('Fruit salad (Phalon ka salaad)', 78.14, 15.96, 0.91, 1.22, 9.78, 1.58, 7.11, 25.93, 0.81, 52.45, 45.4),
    _e('Cucumber raita (Kheere ka raita)', 59.13, 6.35, 4.04, 2.08, 5.22, 0.86, 189.96, 138.58, 0.29, 5.65, 26.92),
    _e('Tomato onion raita', 59.0, 7.08, 3.74, 1.84, 5.98, 0.97, 165.21, 120.62, 0.26, 15.04, 34.77),
    _e('Boondi raita', 687.72, 3.96, 2.19, 73.83, 1.88, 0.46, 99.18, 49.0, 0.24, 0.77, 37.83),
    _e('Spinach paneer (Palak paneer)', 77.68, 4.43, 4.03, 4.76, 2.55, 1.91, 166.87, 113.25, 1.85, 60.21, 267.05),
    _e('Kadhai Paneer', 107.99, 7.34, 4.33, 6.81, 5.54, 2.07, 144.33, 91.53, 0.65, 85.83, 117.12),
    _e('Shahi paneer', 156.5, 6.64, 5.06, 12.34, 5.01, 1.4, 215.35, 125.38, 0.62, 30.83, 78.58),
    _e('Pea paneer curry (Matar paneer)', 134.83, 9.29, 6.61, 7.75, 3.89, 3.3, 157.34, 105.2, 1.08, 58.44, 127.01),
    _e('Sarson ka saag', 87.84, 5.33, 3.0, 5.86, 0.75, 3.69, 165.45, 134.41, 2.43, 59.58, 128.42),
    _e('Avial', 124.56, 8.47, 2.46, 8.94, 3.83, 5.44, 81.5, 31.9, 1.01, 94.64, 108.12),
    _e('Potato cauliflower (Aloo gobhi)', 106.18, 5.99, 1.9, 8.13, 0.44, 3.02, 254.76, 22.87, 1.07, 61.11, 55.94),
    _e('Okra/Lady\'s fingers fry (Bhindi sabzi)', 110.81, 4.5, 1.83, 9.27, 1.42, 3.57, 92.78, 67.88, 0.88, 29.07, 85.27),
    _e('Brinjal bhartha (Baingan ka bhartha)', 65.12, 4.4, 1.38, 4.48, 1.82, 3.27, 132.15, 17.85, 0.48, 24.05, 92.42),
    _e('Chicken curry', 129.22, 3.38, 11.79, 7.57, 1.79, 1.41, 108.0, 27.29, 0.87, 16.79, 38.7),
    _e('Tandoori chicken', 145.2, 2.34, 16.26, 7.93, 1.58, 0.5, 158.0, 44.33, 0.9, 39.53, 182.73),
    _e('Butter chicken', 137.0, 3.74, 10.92, 8.7, 2.37, 1.32, 26.21, 25.28, 0.92, 32.65, 40.85),
    _e('Roast chicken', 199.9, 0.1, 20.49, 13.06, 0.05, 0.03, 71.71, 13.61, 0.79, 0.3, 13.16),
    _e('Fish curry (Machli curry)', 111.13, 3.77, 8.76, 6.69, 2.02, 1.89, 184.71, 52.06, 1.09, 22.48, 40.45),
    _e('Fish tikka', 117.33, 3.91, 16.0, 4.15, 1.18, 1.18, 503.44, 31.98, 1.41, 0.9, 4.62),
    _e('Tandoori fish', 95.98, 2.37, 11.19, 4.64, 1.6, 0.58, 123.94, 37.27, 0.46, 19.66, 27.55),
    _e('Egg curry (Anda curry)', 117.52, 4.03, 5.38, 8.81, 1.9, 2.09, 142.12, 41.59, 1.52, 19.03, 44.73),
    _e('Coconut chutney (Nariyal ki chutney)', 265.92, 8.29, 3.59, 25.0, 3.79, 6.73, 428.28, 15.7, 1.25, 4.13, 4.74),
    _e('Mint and coriander chutney', 102.6, 21.18, 2.81, 0.51, 15.88, 4.33, 391.66, 107.45, 4.76, 3.62, 10.89),
    _e('Peanut chutney (Mungfali ki chutney)', 258.37, 9.87, 11.8, 19.06, 2.76, 5.73, 475.34, 34.79, 1.99, 4.2, 10.14),
    _e('Green chutney', 79.42, 10.01, 5.42, 1.6, 0.92, 5.84, 262.81, 112.74, 4.58, 7.35, 15.53),
    _e('Rice kheer (Chawal ki kheer)', 75.03, 10.05, 2.3, 2.97, 8.02, 0.17, 16.24, 75.57, 0.17, 5.06, 19.54),
    _e('Carrot halwa (Gajar ka halwa)', 172.64, 18.53, 3.11, 9.73, 16.85, 2.65, 39.96, 106.94, 0.76, 6.53, 44.8),
    _e('Plain urad dal vada (Medu vada)', 745.5, 9.7, 4.39, 76.32, 0.16, 2.27, 65.87, 10.6, 0.96, 0.0, 13.31),
    _e('Pav bhaji', 96.53, 11.99, 2.66, 4.32, 2.06, 1.98, 163.89, 24.86, 0.97, 76.48, 170.49),
    _e('Bhel puri', 509.89, 16.47, 3.52, 47.91, 3.41, 2.24, 93.98, 24.22, 1.29, 31.61, 157.03),
    _e('Potato samosa (Aloo ka samosa)', 577.39, 9.21, 1.71, 59.19, 0.29, 1.19, 77.1, 7.63, 0.5, 11.27, 12.8),
    _e('Sweetened yogurt (Shrikhand)', 107.18, 16.02, 5.27, 2.89, 15.81, 0.08, 73.61, 183.02, 0.17, 2.79, 50.44),
  ];

  /// Finds the best matching dish from [entries] using exact, prefix, and token overlap.
  static IndianFoodCompositionEntry? resolve(String rawName) {
    final q = rawName.trim().toLowerCase().replaceAll('briyani', 'biryani');
    if (q.isEmpty) return null;

    for (final e in entries) {
      if (e.dishName.toLowerCase() == q) return e;
    }

    IndianFoodCompositionEntry? best;
    int bestScore = 0;
    final tokens = q
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 2)
        .toList();

    for (final e in entries) {
      final lower = e.dishName.toLowerCase();
      int score = 0;
      if (lower.startsWith(q)) {
        score = 90;
      } else if (lower.contains(q)) {
        score = 70;
      } else if (tokens.isNotEmpty) {
        final hits = tokens.where((t) => lower.contains(t)).length;
        if (hits == tokens.length) {
          score = 60;
        } else if (hits > 0 && tokens.length == 1 && lower.contains(tokens.first)) {
          score = 50;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = e;
      }
    }
    return bestScore >= 50 ? best : null;
  }

  /// Searches matching dishes for autocomplete suggestions.
  static List<IndianFoodCompositionEntry> search(String query, {int limit = 12}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return entries.take(limit).toList();
    final starts = <IndianFoodCompositionEntry>[];
    final contains = <IndianFoodCompositionEntry>[];
    for (final e in entries) {
      final lower = e.dishName.toLowerCase();
      if (lower.startsWith(q)) {
        starts.add(e);
      } else if (lower.contains(q)) {
        contains.add(e);
      }
    }
    return [...starts, ...contains].take(limit).toList();
  }
}
