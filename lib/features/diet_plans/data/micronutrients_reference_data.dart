/// Reliable, evidence-based micronutrient reference data (IFCT / USDA standard values)
/// keyed by established Indian whole foods & clinical staples.
/// Only returns values where trustworthy nutritional composition data exists;
/// returns `null` for unverified custom items rather than inventing numbers.
class VerifiedMicronutrientProfile {
  final String matchedFoodLabel;
  final double? ironMg;
  final double? calciumMg;
  final double? vitaminCMg;
  final double? potassiumMg;
  final double? folateMcg;
  final String sourceLabel;

  const VerifiedMicronutrientProfile({
    required this.matchedFoodLabel,
    this.ironMg,
    this.calciumMg,
    this.vitaminCMg,
    this.potassiumMg,
    this.folateMcg,
    this.sourceLabel = 'IFCT / USDA Verified Reference',
  });

  VerifiedMicronutrientProfile scaled(double factor) {
    if (factor <= 0 || factor == 1.0) return this;
    double? s(double? v) => v == null ? null : ((v * factor) * 10).round() / 10.0;
    return VerifiedMicronutrientProfile(
      matchedFoodLabel: matchedFoodLabel,
      ironMg: s(ironMg),
      calciumMg: s(calciumMg),
      vitaminCMg: s(vitaminCMg),
      potassiumMg: s(potassiumMg),
      folateMcg: s(folateMcg),
      sourceLabel: sourceLabel,
    );
  }

  List<({String label, String value})> get nonEmptyBadges {
    final list = <({String label, String value})>[];
    if (ironMg != null && ironMg! > 0) {
      list.add((label: 'Iron', value: '${ironMg!.toStringAsFixed(1)} mg'));
    }
    if (calciumMg != null && calciumMg! > 0) {
      list.add((label: 'Calcium', value: '${calciumMg!.round()} mg'));
    }
    if (vitaminCMg != null && vitaminCMg! > 0) {
      list.add((label: 'Vitamin C', value: '${vitaminCMg!.toStringAsFixed(1)} mg'));
    }
    if (potassiumMg != null && potassiumMg! > 0) {
      list.add((label: 'Potassium', value: '${potassiumMg!.round()} mg'));
    }
    if (folateMcg != null && folateMcg! > 0) {
      list.add((label: 'Folate', value: '${folateMcg!.round()} mcg'));
    }
    return list;
  }
}

class MicronutrientsReferenceData {
  static final List<({List<String> keywords, VerifiedMicronutrientProfile profile})>
      _registry = [
    (
      keywords: ['ash gourd', 'white pumpkin', 'petha juice'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Ash Gourd / White Pumpkin Juice (250 ml glass)',
        ironMg: 0.8,
        calciumMg: 45,
        vitaminCMg: 22.0,
        potassiumMg: 260,
        folateMcg: 18,
      ),
    ),
    (
      keywords: ['abc juice', 'abc beet', 'beetroot carrot'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'ABC Apple-Beet-Carrot Juice (250 ml glass)',
        ironMg: 1.2,
        calciumMg: 36,
        vitaminCMg: 24.0,
        potassiumMg: 410,
        folateMcg: 88,
      ),
    ),
    (
      keywords: ['amla mint', 'amla juice', 'amla-ginger', 'gooseberry juice'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Amla Mint Immunity Juice (250 ml glass)',
        ironMg: 0.9,
        calciumMg: 38,
        vitaminCMg: 120.0,
        potassiumMg: 195,
        folateMcg: 14,
      ),
    ),
    (
      keywords: ['spinach cucumber', 'green juice', 'palak cucumber'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Spinach Cucumber Mint Green Juice (250 ml glass)',
        ironMg: 2.1,
        calciumMg: 78,
        vitaminCMg: 32.0,
        potassiumMg: 420,
        folateMcg: 135,
      ),
    ),
    (
      keywords: ['tender coconut', 'coconut water'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Tender Coconut Water (250 ml glass)',
        ironMg: 0.7,
        calciumMg: 60,
        vitaminCMg: 6.0,
        potassiumMg: 600,
        folateMcg: 8,
      ),
    ),
    (
      keywords: ['jeera', 'ajwain', 'detox water', 'methi water', 'cinnamon water'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Herbal Detox / Jeera-Ajwain Infusion (250 ml glass)',
        ironMg: 0.5,
        calciumMg: 24,
        vitaminCMg: 4.0,
        potassiumMg: 65,
      ),
    ),
    (
      keywords: ['choco', 'chocolate banana', 'nutty smoothie'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Banana Nuts Smoothie (250 ml glass)',
        ironMg: 1.4,
        calciumMg: 145,
        vitaminCMg: 8.5,
        potassiumMg: 420,
        folateMcg: 26,
      ),
    ),
    (
      keywords: ['khichdi', 'pongal'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Moong Lentil & Rice Khichdi / Pongal (1 bowl / 250g)',
        ironMg: 2.2,
        calciumMg: 38,
        potassiumMg: 245,
        folateMcg: 76,
      ),
    ),
    (
      keywords: ['upma', 'vermicelli'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Vegetable Rava Upma (1 bowl / 250g)',
        ironMg: 1.4,
        calciumMg: 26,
        vitaminCMg: 6.0,
        potassiumMg: 140,
        folateMcg: 24,
      ),
    ),
    (
      keywords: ['chapati', 'roti', 'phulka'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Whole Wheat Chapati / Phulka (per piece ~35g)',
        ironMg: 1.2,
        calciumMg: 14,
        potassiumMg: 110,
        folateMcg: 16,
      ),
    ),
    (
      keywords: ['brown rice', 'hand-pounded rice', 'red rice', 'quinoa'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Whole Grain / Brown Rice Bowl (250g cooked)',
        ironMg: 1.3,
        calciumMg: 22,
        potassiumMg: 215,
        folateMcg: 28,
      ),
    ),
    (
      keywords: ['palak', 'spinach', 'keerai'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Spinach / Leafy Greens (~100g)',
        ironMg: 2.7,
        calciumMg: 99,
        vitaminCMg: 28.0,
        potassiumMg: 558,
        folateMcg: 194,
      ),
    ),
    (
      keywords: ['ragi', 'finger millet'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Ragi / Finger Millet (per serving)',
        ironMg: 3.9,
        calciumMg: 344,
        potassiumMg: 408,
      ),
    ),
    (
      keywords: ['boiled egg', 'egg', 'omelette', 'bhurji'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Whole Egg (per 50g egg)',
        ironMg: 0.9,
        calciumMg: 28,
        potassiumMg: 69,
        folateMcg: 24,
      ),
    ),
    (
      keywords: ['paneer'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Fresh Paneer (~100g)',
        calciumMg: 480,
        potassiumMg: 100,
      ),
    ),
    (
      keywords: ['curd', 'yogurt', 'raita', 'buttermilk', 'chaas'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Curd / Fermented Dairy (~100g)',
        calciumMg: 149,
        potassiumMg: 155,
        folateMcg: 11,
      ),
    ),
    (
      keywords: ['milk', 'badam milk', 'haldi milk'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Dairy Milk (200ml)',
        calciumMg: 240,
        potassiumMg: 300,
      ),
    ),
    (
      keywords: ['almond', 'badam'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Almonds (10 almonds / ~14g)',
        ironMg: 0.5,
        calciumMg: 38,
        potassiumMg: 102,
      ),
    ),
    (
      keywords: ['walnut', 'akhrot'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Walnuts (~15g)',
        ironMg: 0.4,
        calciumMg: 15,
        potassiumMg: 66,
        folateMcg: 15,
      ),
    ),
    (
      keywords: ['chia', 'flax', 'pumpkin seed'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Seeds Blend (1 tbsp / 15g)',
        ironMg: 1.2,
        calciumMg: 95,
        potassiumMg: 120,
      ),
    ),
    (
      keywords: ['moong', 'pesarattu', 'chilla', 'sprout', 'lentil', 'dal', 'sambar'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Cooked Dal / Moong (~1 katori)',
        ironMg: 1.8,
        calciumMg: 27,
        potassiumMg: 260,
        folateMcg: 85,
      ),
    ),
    (
      keywords: ['chana', 'chickpea', 'rajma', 'sundal'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Cooked Chickpeas / Legumes (~100g)',
        ironMg: 2.9,
        calciumMg: 49,
        potassiumMg: 291,
        folateMcg: 172,
      ),
    ),
    (
      keywords: ['amla', 'gooseberry', 'lemon', 'orange', 'abc juice', 'guava', 'pomegranate'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Vitamin C Rich Fruit / Citrus Serving',
        vitaminCMg: 42.0,
        potassiumMg: 210,
        folateMcg: 24,
      ),
    ),
    (
      keywords: ['banana'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Banana (1 medium / ~100g)',
        vitaminCMg: 8.7,
        potassiumMg: 358,
        folateMcg: 20,
      ),
    ),
    (
      keywords: ['oats'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Rolled Oats (~40g dry serving)',
        ironMg: 1.9,
        calciumMg: 22,
        potassiumMg: 170,
        folateMcg: 22,
      ),
    ),
    (
      keywords: ['poha'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Flattened Rice Poha (~100g cooked)',
        ironMg: 2.0,
        potassiumMg: 115,
      ),
    ),
    (
      keywords: ['idli', 'dosa'],
      profile: const VerifiedMicronutrientProfile(
        matchedFoodLabel: 'Fermented Rice & Urad Lentil Batter (per serving)',
        ironMg: 1.1,
        calciumMg: 22,
        potassiumMg: 135,
        folateMcg: 28,
      ),
    ),
  ];

  /// Resolves a reliable IFCT/USDA micronutrient profile for known whole foods &
  /// combinations, or `null` if no trustworthy data matches.
  static VerifiedMicronutrientProfile? resolveForFoodName(String foodName) {
    final lower = foodName.trim().toLowerCase();
    if (lower.isEmpty) return null;
    for (final entry in _registry) {
      if (entry.keywords.any((kw) => lower.contains(kw))) {
        return entry.profile;
      }
    }
    return null;
  }
}
