import '../models/clinical_meal_swap_model.dart';
import '../../questionnaires/models/clinical_intake_profile.dart';

/// Clinical Meal Swaps Repository
/// Contains curated, dietitian-calibrated food alternatives matching exact
/// macronutrient envelopes, glycemic loads, and clinical conditions.
class ClinicalMealSwapsData {
  static const List<ClinicalMealSwapModel> allSwaps = [
    // ==================== BREAKFAST ALTERNATIVES ====================
    ClinicalMealSwapModel(
      id: 'swap_b_oats_upma',
      slotCategory: 'breakfast',
      dishName: 'Oats Vegetable Upma with Mint Chutney',
      portion: '1 medium bowl (250g) + 2 tbsp mint chutney',
      calories: 310,
      proteinGrams: 10.5,
      carbsGrams: 44.0,
      fatsGrams: 7.0,
      fiberGrams: 6.5,
      prepTimeMinutes: 10,
      prepComplexity: 'Quick Pantry Prep',
      clinicalRationale:
          'Loaded with beta-glucan soluble fiber that binds excess morning bile acids and stabilizes postprandial glucose. Ideal for thyroid metabolic regulation.',
      clinicalTags: ['Low Glycemic', 'Goitrogen Safe', 'Thyroid Friendly', 'High Fiber'],
      suitableConditions: ['Hypothyroidism', 'Diabetes', 'Hypertension', 'Caloric Deficit'],
      dietaryType: 'Vegetarian',
      imageAsset: 'assets/images/idli.jpg',
      ingredients: [
        'Rolled Oats (50g)',
        'Finely chopped carrots & green peas (50g)',
        'Mustard seeds & curry leaves',
        'Cold-pressed sesame oil (1 tsp)',
        'Fresh mint & coriander chutney (30g)',
      ],
      instructions:
          'Dry roast oats for 2 minutes. Sauté mustard seeds, curry leaves, and veggies in 1 tsp oil, add 1.5 cups water, boil, and stir in oats until soft.',
    ),
    ClinicalMealSwapModel(
      id: 'swap_b_moong_chilla',
      slotCategory: 'breakfast',
      dishName: 'Moong Dal Chilla with Flaxseed Chutney',
      portion: '2 medium chillas + 2 tbsp tomato flax chutney',
      calories: 325,
      proteinGrams: 14.5,
      carbsGrams: 41.0,
      fatsGrams: 8.0,
      fiberGrams: 7.2,
      prepTimeMinutes: 12,
      prepComplexity: '12-min Fresh Cook',
      clinicalRationale:
          'Sprouted and soaked yellow moong dal provides easily digestible plant protein with zero flatulence, enriched with plant-based ALA omega-3 from flaxseed.',
      clinicalTags: ['High Protein', 'Gluten-Free', 'Low Sodium', 'Heart Healthy'],
      suitableConditions: ['Diabetes', 'Hypothyroidism', 'Hypertension', 'Weight Loss'],
      dietaryType: 'Vegetarian',
      imageAsset: 'assets/images/chapati.jpg',
      ingredients: [
        'Soaked Yellow Moong Dal (60g)',
        'Grated ginger, green chili, and hing',
        'Ground roasted flaxseed (1 tsp)',
        'Tomato garlic relish without sugar',
      ],
      instructions:
          'Blend soaked moong with ginger and hing into a smooth batter. Pour onto non-stick pan with minimal cold-pressed oil; cook until golden brown on both sides.',
    ),
    ClinicalMealSwapModel(
      id: 'swap_b_apple_porridge',
      slotCategory: 'breakfast',
      dishName: 'Warm Apple Cinnamon Rolled Oats',
      portion: '1 bowl porridge + 4 crushed walnuts',
      calories: 315,
      proteinGrams: 8.5,
      carbsGrams: 48.0,
      fatsGrams: 7.5,
      fiberGrams: 6.8,
      prepTimeMinutes: 6,
      prepComplexity: 'Quick 6-min Prep',
      clinicalRationale:
          'Ceylon cinnamon improves insulin receptor sensitivity while stewed apple pectin coats gut lining. Zero added sugars or inflammatory dairy.',
      clinicalTags: ['Anti-Inflammatory', 'Gut Soothing', 'Quick Prep', 'No Refined Sugar'],
      suitableConditions: ['Hypertension', 'Thyroid Care', 'General Wellness'],
      dietaryType: 'Vegan',
      imageAsset: 'assets/images/idli.jpg',
      ingredients: [
        'Rolled Oats (45g)',
        'Half diced red apple with skin',
        'Ceylon cinnamon powder (1/2 tsp)',
        'Crushed California walnuts (15g)',
        'Warm water or unsweetened almond milk',
      ],
      instructions:
          'Simmer rolled oats in water for 4 minutes. Stir in diced apple and cinnamon; top with crushed walnuts before serving warm.',
    ),
    ClinicalMealSwapModel(
      id: 'swap_b_egg_spinach_toast',
      slotCategory: 'breakfast',
      dishName: 'Sourdough Toast with 2 Boiled Eggs & Baby Spinach',
      portion: '1 slice multigrain sourdough + 2 eggs + 1 cup wilted spinach',
      calories: 340,
      proteinGrams: 18.0,
      carbsGrams: 28.0,
      fatsGrams: 11.0,
      fiberGrams: 4.5,
      prepTimeMinutes: 8,
      prepComplexity: 'Quick 8-min Prep',
      clinicalRationale:
          'High bioavailable egg albumin gives optimal morning muscle protein synthesis, paired with folate-rich spinach and slow-digesting naturally fermented sourdough.',
      clinicalTags: ['High Protein', 'Keto / Low Carb', 'Satiety Booster', 'Bioavailable Zinc'],
      suitableConditions: ['Caloric Deficit', 'Muscle Maintenance', 'Diabetes'],
      dietaryType: 'Eggetarian',
      imageAsset: 'assets/images/chapati.jpg',
      ingredients: [
        'Farm fresh boiled eggs (2 eggs)',
        'Multigrain sourdough bread (1 slice)',
        'Baby spinach wilted in olive oil (50g)',
        'Coarse cracked black pepper and rock salt',
      ],
      instructions:
          'Soft-boil eggs for 6 minutes. Lightly toast sourdough and sauté spinach for 60 seconds with black pepper. Slice eggs onto toast.',
    ),

    // ==================== LUNCH ALTERNATIVES ====================
    ClinicalMealSwapModel(
      id: 'swap_l_quinoa_khichdi',
      slotCategory: 'lunch',
      dishName: 'Quinoa Vegetable Khichdi with Roasted Cumin Curd',
      portion: '1 bowl khichdi (250g) + 1 small cup probiotic curd',
      calories: 380,
      proteinGrams: 15.5,
      carbsGrams: 52.0,
      fatsGrams: 8.5,
      fiberGrams: 9.0,
      prepTimeMinutes: 15,
      prepComplexity: '15-min One-Pot Cook',
      clinicalRationale:
          'Complete plant protein featuring all 9 essential amino acids from quinoa and moong dal. Probiotic curd repopulates lactobacillus flora.',
      clinicalTags: ['Complete Protein', 'Gluten-Free', 'Gut Flora Rebuilder', 'High Potassium'],
      suitableConditions: ['Hypothyroidism', 'Hypertension', 'Diabetes', 'IBS / Gut Care'],
      dietaryType: 'Vegetarian',
      imageAsset: 'assets/images/rice_dal.jpg',
      ingredients: [
        'Washed Quinoa (40g)',
        'Split Yellow Moong Dal (30g)',
        'Chopped French beans, carrots & bottle gourd (80g)',
        'Probiotic low-fat cow curd (100g) with roasted jeera',
      ],
      instructions:
          'Pressure cook quinoa, moong dal, and vegetables with turmeric and pinch of pink salt for 3 whistles. Whisk curd with roasted cumin powder.',
    ),
    ClinicalMealSwapModel(
      id: 'swap_l_phulka_paneer_bhurji',
      slotCategory: 'lunch',
      dishName: '2 Soft Phulkas with Paneer Bhurji & Cucumber Salad',
      portion: '2 phulkas (no oil) + 100g paneer bhurji + cucumber bowl',
      calories: 410,
      proteinGrams: 20.0,
      carbsGrams: 42.0,
      fatsGrams: 12.0,
      fiberGrams: 7.5,
      prepTimeMinutes: 15,
      prepComplexity: '15-min Fresh Cook',
      clinicalRationale:
          'Slow-digesting complex carbs from whole wheat combined with fresh low-fat cottage cheese delivers continuous afternoon energy without a 2 PM slump.',
      clinicalTags: ['High Protein', 'Calcium Rich', 'Zero Sugar', 'Satiety Focused'],
      suitableConditions: ['Caloric Deficit', 'Bone Density Support', 'Thyroid Care'],
      dietaryType: 'Vegetarian',
      imageAsset: 'assets/images/chapati.jpg',
      ingredients: [
        'Whole wheat flour dough (40g dry flour)',
        'Fresh low-fat paneer crumbled (100g)',
        'Tomatoes, onions, bell peppers & turmeric',
        'Sliced Persian cucumbers with lemon wedge',
      ],
      instructions:
          'Toss crumbled paneer with sautéed onion, tomato, bell pepper, and turmeric. Roast 2 oil-free phulkas on open flame until puffed.',
    ),
    ClinicalMealSwapModel(
      id: 'swap_l_brown_rice_soya',
      slotCategory: 'lunch',
      dishName: 'Brown Rice with Soya Chunk Curry & Steamed Beans',
      portion: '1/2 cup brown rice + 1 cup soya curry + steamed beans',
      calories: 395,
      proteinGrams: 22.0,
      carbsGrams: 48.0,
      fatsGrams: 7.0,
      fiberGrams: 8.5,
      prepTimeMinutes: 18,
      prepComplexity: 'Pantry Protein Cook',
      clinicalRationale:
          'Highest biological value plant protein option. Enriched with unrefined whole grain fiber to maintain circadian thyroid signaling.',
      clinicalTags: ['Ultra High Protein', 'Low Glycemic', 'Iron & Zinc Rich'],
      suitableConditions: ['Caloric Deficit', 'Type 2 Diabetes', 'General Wellness'],
      dietaryType: 'Vegetarian',
      imageAsset: 'assets/images/rice_dal.jpg',
      ingredients: [
        'Cooked soft brown rice (100g)',
        'Defatted soya chunks soaked and boiled (40g dry)',
        'Tomato, onion, and garam masala base',
        'Steamed French beans with sea salt',
      ],
      instructions:
          'Boil soya chunks in salted water, squeeze excess water, and simmer in light tomato-onion masala for 10 mins. Serve with soft brown rice.',
    ),

    // ==================== DINNER ALTERNATIVES ====================
    ClinicalMealSwapModel(
      id: 'swap_d_lauki_soup_tofu',
      slotCategory: 'dinner',
      dishName: 'Warm Bottle Gourd & Lentil Soup with Sautéed Tofu',
      portion: '1 big bowl soup (300ml) + 80g pan-seared tofu cubes',
      calories: 310,
      proteinGrams: 17.5,
      carbsGrams: 28.0,
      fatsGrams: 8.0,
      fiberGrams: 7.0,
      prepTimeMinutes: 12,
      prepComplexity: 'Quick 12-min Soup',
      clinicalRationale:
          'Extremely light on nocturnal digestion. Bottle gourd acts as a natural water-balancer, preventing early morning facial edema and reflux.',
      clinicalTags: ['Light Dinner', 'Digestion Ease', 'Low Sodium', 'Thyroid Safe'],
      suitableConditions: ['Hypothyroidism', 'Hypertension', 'Caloric Deficit', 'Acid Reflux'],
      dietaryType: 'Vegan',
      imageAsset: 'assets/images/rice_dal.jpg',
      ingredients: [
        'Diced bottle gourd / Lauki (150g)',
        'Yellow Moong dal (25g)',
        'Firm organic tofu cubes (80g)',
        'Cracked cumin, ginger, and pink Himalayan salt',
      ],
      instructions:
          'Boil lauki and moong dal with ginger, blend into velvety soup. Lightly sear tofu cubes on dry pan with black pepper and drop into soup.',
    ),
    ClinicalMealSwapModel(
      id: 'swap_d_dalia_vegetable',
      slotCategory: 'dinner',
      dishName: 'Broken Wheat (Dalia) Vegetable Bowl with Low-Fat Curd',
      portion: '1 bowl vegetable dalia (250g) + 1 small katori curd',
      calories: 345,
      proteinGrams: 13.0,
      carbsGrams: 51.0,
      fatsGrams: 6.5,
      fiberGrams: 9.5,
      prepTimeMinutes: 15,
      prepComplexity: '15-min Warm Bowl',
      clinicalRationale:
          'High dietary insoluble fiber keeps gut transit smooth overnight while maintaining steady blood sugar through fasting sleep hours.',
      clinicalTags: ['High Fiber', 'Satiety Booster', 'Low Glycemic Index'],
      suitableConditions: ['Diabetes', 'Thyroid Care', 'Hypertension'],
      dietaryType: 'Vegetarian',
      imageAsset: 'assets/images/chapati.jpg',
      ingredients: [
        'Roasted Broken Wheat / Dalia (50g)',
        'Carrots, green beans, and bottle gourd (70g)',
        'Mustard seeds, green chili, and hing',
        'Low-fat curd (70g)',
      ],
      instructions:
          'Roast dalia until nutty. Sauté spices and vegetables in half teaspoon oil, add dalia and water, pressure cook for 2 whistles.',
    ),
    ClinicalMealSwapModel(
      id: 'swap_d_phulka_mixed_veg',
      slotCategory: 'dinner',
      dishName: '2 Soft Phulkas with Turmeric Mixed Veg & Sprout Salad',
      portion: '2 phulkas + 1 cup seasonal mixed veg + 2 tbsp sprouts',
      calories: 355,
      proteinGrams: 12.5,
      carbsGrams: 54.0,
      fatsGrams: 6.0,
      fiberGrams: 8.5,
      prepTimeMinutes: 15,
      prepComplexity: 'Standard 15-min Cook',
      clinicalRationale:
          'Balanced comfort food with antioxidant curcumin to soothe day-long inflammation before circadian melatonin release.',
      clinicalTags: ['Comfort Food', 'Circadian Friendly', 'Anti-Inflammatory'],
      suitableConditions: ['General Wellness', 'Thyroid Care', 'Hypertension'],
      dietaryType: 'Vegetarian',
      imageAsset: 'assets/images/chapati.jpg',
      ingredients: [
        'Whole wheat flour (40g dry flour)',
        'Mixed beans, carrots, and pumpkin (120g)',
        'Cold-pressed groundnut oil (1 tsp)',
        'Sprouted moong beans with lime juice (30g)',
      ],
      instructions:
          'Steam seasonal vegetables and temper with cumin, turmeric, and coriander powder. Prepare 2 soft phulkas on flame.',
    ),

    // ==================== PRE-WORKOUT / SNACK ALTERNATIVES ====================
    ClinicalMealSwapModel(
      id: 'swap_snack_makhana',
      slotCategory: 'pre_workout',
      dishName: 'Roasted Foxnuts (Makhana) with Green Tea & 4 Almonds',
      portion: '1 bowl roasted makhana (25g) + 4 soaked almonds + green tea',
      calories: 145,
      proteinGrams: 4.8,
      carbsGrams: 19.0,
      fatsGrams: 4.5,
      fiberGrams: 3.5,
      prepTimeMinutes: 4,
      prepComplexity: '4-min Quick Snack',
      clinicalRationale:
          'Rich in magnesium and flavonoids without spiking blood sugar. Soaked almonds provide healthy fats and Vitamin E for thyroid cell membranes.',
      clinicalTags: ['Low Calorie', 'Magnesium Rich', 'Zero Sugar', 'Thyroid Friendly'],
      suitableConditions: ['Hypothyroidism', 'Caloric Deficit', 'Hypertension', 'Diabetes'],
      dietaryType: 'Vegan',
      imageAsset: 'assets/images/rice_dal.jpg',
      ingredients: [
        'Popped lotus seeds / Makhana (25g)',
        'Overnight soaked and peeled almonds (4 pieces)',
        'Pinch of turmeric and pink Himalayan salt',
        'Warm freshly brewed green tea (1 cup)',
      ],
      instructions:
          'Dry roast makhana on low flame with a pinch of turmeric and salt until crunchy (3 mins). Enjoy with warm green tea.',
    ),
    ClinicalMealSwapModel(
      id: 'swap_snack_sprout_chaat',
      slotCategory: 'pre_workout',
      dishName: 'Steamed Corn & Sprouted Moong Chaat with Lime',
      portion: '1 medium cup chaat (120g)',
      calories: 160,
      proteinGrams: 7.5,
      carbsGrams: 26.0,
      fatsGrams: 1.5,
      fiberGrams: 5.2,
      prepTimeMinutes: 5,
      prepComplexity: '5-min No-Cook Chaat',
      clinicalRationale:
          'Enzyme-active sprouted moong provides rapid sustained glycogen replenishment for workouts or evening energy without digestive load.',
      clinicalTags: ['High Fiber', 'Natural Enzymes', 'No Oil', 'Energizing'],
      suitableConditions: ['Diabetes', 'Caloric Deficit', 'General Wellness'],
      dietaryType: 'Vegan',
      imageAsset: 'assets/images/rice_dal.jpg',
      ingredients: [
        'Steamed sprouted moong (60g)',
        'Boiled sweet corn kernels (30g)',
        'Diced cucumber, tomato, and fresh coriander',
        'Fresh lime juice and chaat masala',
      ],
      instructions:
          'Combine steamed sprouts, corn, diced cucumber, and tomatoes. Squeeze lime juice and toss with chaat masala.',
    ),

    // ==================== BEDTIME ALTERNATIVES ====================
    ClinicalMealSwapModel(
      id: 'swap_bedtime_haldi_milk',
      slotCategory: 'bed_time',
      dishName: 'Warm Golden Turmeric Milk with Black Pepper',
      portion: '1 small cup (150ml) warm milk with raw haldi',
      calories: 110,
      proteinGrams: 5.2,
      carbsGrams: 7.5,
      fatsGrams: 4.2,
      fiberGrams: 0.5,
      prepTimeMinutes: 3,
      prepComplexity: '3-min Warm Sip',
      clinicalRationale:
          'Piperine in black pepper enhances curcumin absorption by 2000%. Induces muscle relaxation and restorative non-REM stage 3 sleep.',
      clinicalTags: ['Deep Sleep Inducer', 'Joint & Muscle Relief', 'Anti-Inflammatory'],
      suitableConditions: ['Hypothyroidism', 'Hypertension', 'Joint Pain', 'General Wellness'],
      dietaryType: 'Vegetarian',
      imageAsset: 'assets/images/rice_dal.jpg',
      ingredients: [
        'Skimmed or toned cow milk / almond milk (150ml)',
        'Organic turmeric powder (1/4 tsp)',
        'Freshly cracked black pepper (pinch)',
        'Crushed green cardamom pod',
      ],
      instructions:
          'Warm milk gently on stove with turmeric, cardamom, and black pepper for 2 minutes. Sip warm 30 minutes before sleep.',
    ),
    ClinicalMealSwapModel(
      id: 'swap_bedtime_chia_infusion',
      slotCategory: 'bed_time',
      dishName: 'Soaked Basil & Chia Seed Infusion with Mint',
      portion: '1 glass warm infused water (200ml)',
      calories: 38,
      proteinGrams: 1.5,
      carbsGrams: 3.0,
      fatsGrams: 2.2,
      fiberGrams: 2.5,
      prepTimeMinutes: 2,
      prepComplexity: '2-min Zero Effort',
      clinicalRationale:
          'Hydrating mucilage gently lines gut wall overnight, neutralizing acidity and guaranteeing gentle, effortless morning bowel motility.',
      clinicalTags: ['Zero Calorie Impact', 'Gut Motility Support', 'Acid Relief'],
      suitableConditions: ['Acid Reflux', 'Caloric Deficit', 'IBS / Gut Care', 'Diabetes'],
      dietaryType: 'Vegan',
      imageAsset: 'assets/images/idli.jpg',
      ingredients: [
        'Overnight soaked basil / sabja or chia seeds (1 tsp)',
        'Lukewarm filtered water (200ml)',
        'Fresh mint leaves bruised',
      ],
      instructions:
          'Stir soaked gelled seeds into lukewarm water with bruised mint leaves. Drink 20 minutes before bedtime.',
    ),
  ];

  /// Filters swaps based on slot category and clinical profile suitability
  static List<ClinicalMealSwapModel> getSwapsForCategory(
    String category, {
    ClinicalIntakeProfile? profile,
  }) {
    final cat = category.toLowerCase().trim();
    String normalizedCat = 'lunch';
    if (cat.contains('breakfast')) {
      normalizedCat = 'breakfast';
    } else if (cat.contains('dinner')) {
      normalizedCat = 'dinner';
    } else if (cat.contains('snack') || cat.contains('workout') || cat.contains('tea')) {
      normalizedCat = 'pre_workout';
    } else if (cat.contains('bed') || cat.contains('night')) {
      normalizedCat = 'bed_time';
    } else {
      normalizedCat = 'lunch';
    }

    final rawList = allSwaps.where((s) => s.slotCategory == normalizedCat).toList();

    if (profile == null) return rawList;

    // Filter out non-veg if user is Vegetarian
    final isVegOnly = profile.dietPreference.toLowerCase().contains('veg') &&
        !profile.dietPreference.toLowerCase().contains('non');

    final filtered = rawList.where((swap) {
      if (isVegOnly && (swap.dietaryType == 'Non-Vegetarian' || swap.dietaryType == 'Eggetarian')) {
        return false;
      }
      return true;
    }).toList();

    // Prioritize swaps matching the user's primary goal or medical conditions
    filtered.sort((a, b) {
      int scoreA = 0;
      int scoreB = 0;

      for (final condition in profile.medicalConditions) {
        if (a.suitableConditions.any((c) => c.toLowerCase().contains(condition.toLowerCase()))) {
          scoreA += 2;
        }
        if (b.suitableConditions.any((c) => c.toLowerCase().contains(condition.toLowerCase()))) {
          scoreB += 2;
        }
      }

      for (final tag in a.clinicalTags) {
        if (profile.primaryGoal.toLowerCase().contains(tag.toLowerCase())) {
          scoreA += 1;
        }
      }
      for (final tag in b.clinicalTags) {
        if (profile.primaryGoal.toLowerCase().contains(tag.toLowerCase())) {
          scoreB += 1;
        }
      }

      return scoreB.compareTo(scoreA); // Highest score first
    });

    return filtered;
  }
}

