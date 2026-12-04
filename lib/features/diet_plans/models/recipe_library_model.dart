class FoodRecipeItem {
  final String id;
  final String name;
  final String mealType; // 'breakfast', 'lunch', 'dinner', 'snack'
  final String imageUrl;
  final String defaultPortion;
  final String portionUnit;
  final List<String> ingredients;
  final String preparationNotes;
  final String dietitianNotes;
  final int calories;
  final List<String> tags;

  const FoodRecipeItem({
    required this.id,
    required this.name,
    required this.mealType,
    required this.imageUrl,
    required this.defaultPortion,
    required this.portionUnit,
    required this.ingredients,
    required this.preparationNotes,
    required this.dietitianNotes,
    this.calories = 250,
    this.tags = const [],
  });
}

class FoodRecipeLibrary {
  static const List<FoodRecipeItem> items = [
    FoodRecipeItem(
      id: 'idli_sambar',
      name: 'Idli with sambar',
      mealType: 'breakfast',
      imageUrl:
          'https://images.unsplash.com/photo-1589301760014-d929f3979dbc?auto=format&fit=crop&w=800&q=80',
      defaultPortion: '2 steamed idlis with 1 cup sambar & 1 tbsp mint chutney',
      portionUnit: 'plate',
      ingredients: [
        '2 naturally fermented steamed rice & urad dal idlis',
        '1 cup warm toor dal sambar with drumsticks, pumpkin, & carrots',
        '1 tbsp fresh mint-coriander chutney (no green chili)',
        'Tempering: Mustard seeds, curry leaves, pinch of hing',
      ],
      preparationNotes:
          'Steam idlis until light and fluffy. Serve with warm, freshly boiled sambar. Chew slowly and take sips of warm water before eating.',
      dietitianNotes:
          'Easily digestible fermented meal rich in plant proteins and complex carbs. Gentle on the stomach, promotes healthy gut flora, and prevents morning glucose spikes.',
      calories: 280,
      tags: ['Fermented', 'Gut Friendly', 'Low GI', 'Vegetarian'],
    ),
    FoodRecipeItem(
      id: 'oat_porridge_berries',
      name: 'Warm Whole Grain Porridge with Fresh Berries',
      mealType: 'breakfast',
      imageUrl:
          'https://images.unsplash.com/photo-1517673132405-a56a62b18caf?auto=format&fit=crop&w=800&q=80',
      defaultPortion: '1 warm bowl (250g)',
      portionUnit: 'bowl',
      ingredients: [
        '1/2 cup rolled oats cooked in unsweetened almond milk',
        '1/4 cup fresh blueberries & sliced strawberries',
        '1 tsp chia seeds & Ceylon cinnamon',
        '1 tsp raw clover honey (optional)',
      ],
      preparationNotes:
          'Simmer oats gently for 7-8 minutes. Fold in cinnamon and seeds. Garnish with berries just before serving warm.',
      dietitianNotes:
          'Beta-glucan soluble fiber helps lower LDL cholesterol and maintains steady arterial pressure. Excellent sustained energy for seniors.',
      calories: 260,
      tags: ['High Fiber', 'Heart Healthy', 'Antioxidants'],
    ),
    FoodRecipeItem(
      id: 'moong_dal_greens',
      name: 'Simmered Yellow Moong Dal with Wilted Greens',
      mealType: 'lunch',
      imageUrl:
          'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=800&q=80',
      defaultPortion: '1 cup dal + 1/2 cup soft brown rice + cucumber salad',
      portionUnit: 'meal tray',
      ingredients: [
        '1 cup yellow moong dal cooked with turmeric & ginger',
        '1 cup tender baby spinach & methi leaves wilted in dal',
        '1/2 cup well-cooked soft brown rice or 2 soft phulkas',
        'Tempering: Ghee (1/2 tsp), cumin seeds, crushed garlic',
      ],
      preparationNotes:
          'Cook dal till completely soft and creamy. Stir in greens in the last 3 minutes so nutrients remain intact. Rest 15 minutes after eating.',
      dietitianNotes:
          'Yellow moong is the gentlest legume on aging digestion. Iron-rich spinach paired with cumin helps prevent bloating and supports vitality.',
      calories: 340,
      tags: ['Easy Digestion', 'Plant Protein', 'Iron Rich'],
    ),
    FoodRecipeItem(
      id: 'vegetable_khichdi',
      name: 'Steamed Vegetable Khichdi with Low-Fat Curd',
      mealType: 'lunch',
      imageUrl:
          'https://images.unsplash.com/photo-1631452180519-c014fe946bc7?auto=format&fit=crop&w=800&q=80',
      defaultPortion: '1 medium bowl (300g) with 1/2 cup fresh curd',
      portionUnit: 'bowl',
      ingredients: [
        'Rice and yellow lentils cooked soft in 4:1 water ratio',
        'Finely diced carrots, French beans, and bottle gourd (lauki)',
        'A pinch of roasted jeera powder and rock salt',
        '1/2 cup homemade set curd (probiotic)',
      ],
      preparationNotes:
          'Pressure cook until comforting and creamy. Stir in a dash of cow ghee for joint lubrication. Serve with fresh curd.',
      dietitianNotes:
          'A complete amino acid profile that offers therapeutic digestive rest. Ideal for blood sugar balance and sensitive gut.',
      calories: 310,
      tags: ['Therapeutic', 'Comfort Food', 'Joint Health'],
    ),
    FoodRecipeItem(
      id: 'greek_yogurt_walnuts',
      name: 'Probiotic Greek Yogurt with Crushed Walnuts',
      mealType: 'snack',
      imageUrl:
          'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=800&q=80',
      defaultPortion: '1 cup (180g) with 4 walnut halves',
      portionUnit: 'cup',
      ingredients: [
        '180g plain unsweetened Greek yogurt (live cultures)',
        '4 halves California walnuts, lightly crushed',
        '1/2 tsp roasted flaxseeds',
        'Pinch of organic cinnamon powder',
      ],
      preparationNotes:
          'Whisk yogurt until silky. Top with walnuts and seeds. Eat as an afternoon pick-me-up between 4:00 PM and 5:00 PM.',
      dietitianNotes:
          'High biological value protein with essential Omega-3 fatty acids to protect cognitive memory and reduce cardiovascular inflammation.',
      calories: 190,
      tags: ['Brain Health', 'Omega-3', 'Protein Snack'],
    ),
    FoodRecipeItem(
      id: 'roasted_makhana',
      name: 'Roasted Lotus Seeds (Makhana) & Almonds',
      mealType: 'snack',
      imageUrl:
          'https://images.unsplash.com/photo-1599785209707-a456fc1337bb?auto=format&fit=crop&w=800&q=80',
      defaultPortion: '1 small bowl (35g)',
      portionUnit: 'bowl',
      ingredients: [
        '1 cup fox nuts (phool makhana) dry roasted crisp',
        '6 unsalted roasted California almonds',
        'Pinch of black salt, black pepper, & dry mango powder (amchur)',
      ],
      preparationNotes:
          'Slow roast on low flame until crisp and airy. Store in an airtight container. Pair with warm herbal cumin tea.',
      dietitianNotes:
          'Low in sodium and glycemic index, rich in magnesium and calcium. Ideal for renal health and hypertension management.',
      calories: 140,
      tags: ['Low Sodium', 'Kidney Safe', 'Crunchy Snack'],
    ),
    FoodRecipeItem(
      id: 'methi_thepla_raita',
      name: 'Methi Thepla with Cucumber Mint Raita',
      mealType: 'dinner',
      imageUrl:
          'https://images.unsplash.com/photo-1626777552726-4a6b54c97e46?auto=format&fit=crop&w=800&q=80',
      defaultPortion: '2 soft thin theplas with 1/2 cup raita',
      portionUnit: 'plate',
      ingredients: [
        '2 multigrain flour theplas with fresh fenugreek leaves (methi)',
        'Pinch of ajwain (carom seeds) for digestive ease',
        '1/2 cup grated cucumber raita tempered with roasted cumin',
      ],
      preparationNotes:
          'Roll thin and roast gently on tawa with minimal oil so they remain pliable and soft for comfortable chewing.',
      dietitianNotes:
          'Fenugreek seeds and leaves improve insulin receptor sensitivity and keep evening post-prandial sugars stable overnight.',
      calories: 270,
      tags: ['Diabetic Care', 'Light Dinner', 'Fiber Rich'],
    ),
    FoodRecipeItem(
      id: 'papaya_pomegranate_bowl',
      name: 'Fresh Papaya & Pomegranate Bowl',
      mealType: 'snack',
      imageUrl:
          'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=800&q=80',
      defaultPortion: '1 medium fruit bowl (200g)',
      portionUnit: 'bowl',
      ingredients: [
        '1 cup ripe papaya cubes',
        '1/3 cup fresh pomegranate arils',
        'A squeeze of fresh lemon juice & rock salt',
      ],
      preparationNotes:
          'Cut into bite-sized soft cubes. Serve chilled or at room temperature in the mid-morning or late afternoon.',
      dietitianNotes:
          'Rich in papain enzyme which helps break down proteins effortlessly. Pomegranate polyphenols safeguard arterial endothelium.',
      calories: 120,
      tags: ['Enzyme Rich', 'Vitamins', 'Hydrating'],
    ),
  ];
}
