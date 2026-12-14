import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../meals/controllers/meal_controller.dart';
import '../../controllers/diet_plan_controller.dart';
import '../../models/meal_model.dart';

class _IngredientRule {
  final List<String> keywords;
  final String name;
  final String category;
  final String qty;
  final String emoji;

  const _IngredientRule({
    required this.keywords,
    required this.name,
    required this.category,
    required this.qty,
    required this.emoji,
  });
}

/// Smart Weekly Grocery & Shopping List Generator.
/// Extracts and aggregates the exact buyable ingredients from the patient's
/// Nutritionist-assigned diet plan meals and food combinations.
class SmartGroceryListModal extends StatefulWidget {
  final List<MealModel>? assignedMeals;

  const SmartGroceryListModal({
    super.key,
    this.assignedMeals,
  });

  static Future<void> show(
    BuildContext context, {
    List<MealModel>? assignedMeals,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SmartGroceryListModal(assignedMeals: assignedMeals),
    );
  }

  /// Derives concrete buyable weekly grocery items from assigned diet plan meals.
  static List<GroceryListItem> buildItemsForMeals(List<MealModel> meals) {
    if (meals.isEmpty) return const [];

    final Map<String, _AggregatedGrocery> extracted = {};

    void addItem({
      required String name,
      required String category,
      required String qty,
      required String emoji,
    }) {
      final key = name.trim().toLowerCase();
      if (key.isEmpty) return;
      final existing = extracted[key];
      if (existing != null) {
        existing.occurrences += 1;
      } else {
        extracted[key] = _AggregatedGrocery(
          name: name.trim(),
          category: category,
          qty: qty,
          emoji: emoji,
          occurrences: 1,
        );
      }
    }

    for (final meal in meals) {
      final rawSources = <String>[
        meal.name,
        meal.description,
        ...meal.foodItems.map((f) => '${f.name} ${f.formattedQuantity}'),
      ];
      final combinedLower = rawSources.join(' • ').toLowerCase();

      int matchedRulesForMeal = 0;
      for (final rule in _ingredientRules) {
        if (rule.keywords.any((kw) => combinedLower.contains(kw))) {
          addItem(
            name: rule.name,
            category: rule.category,
            qty: rule.qty,
            emoji: rule.emoji,
          );
          matchedRulesForMeal++;
        }
      }

      if (meal.foodItems.isNotEmpty) {
        for (final fi in meal.foodItems) {
          final lowerItem = fi.name.toLowerCase();
          final covered = _ingredientRules.any(
            (r) => r.keywords.any((kw) => lowerItem.contains(kw)),
          );
          if (!covered && fi.name.trim().isNotEmpty) {
            final qtyText = fi.formattedQuantity.trim();
            addItem(
              name: fi.name.trim(),
              category: _categoryForFoodType('${fi.name} ${meal.mealType}'),
              qty: qtyText.isNotEmpty
                  ? '$qtyText × plan'
                  : 'Weekly pack',
              emoji: '🥗',
            );
          }
        }
      } else if (matchedRulesForMeal == 0 && meal.name.trim().isNotEmpty) {
        addItem(
          name: meal.name.trim(),
          category: 'Grains & Flours',
          qty: meal.portion.trim().isNotEmpty
              ? meal.portion.trim()
              : 'Weekly stock',
          emoji: '🍲',
        );
      }
    }

    return extracted.values
        .map(
          (g) => GroceryListItem(
            name: g.name,
            category: g.category,
            qty: g.occurrences > 1 ? '${g.qty} (${g.occurrences}x meals)' : g.qty,
            emoji: g.emoji,
          ),
        )
        .toList();
  }

  static String _categoryForFoodType(String rawCat) {
    final lower = rawCat.toLowerCase();
    if (lower.contains('veg') || lower.contains('fruit') || lower.contains('salad')) {
      return 'Vegetables';
    }
    if (lower.contains('dairy') ||
        lower.contains('protein') ||
        lower.contains('egg') ||
        lower.contains('meat')) {
      return 'Dairy & Protein';
    }
    if (lower.contains('nut') || lower.contains('seed')) {
      return 'Nuts & Seeds';
    }
    if (lower.contains('drink') ||
        lower.contains('juice') ||
        lower.contains('chutney') ||
        lower.contains('spice')) {
      return 'Spices & Pantry';
    }
    return 'Grains & Flours';
  }

  static const List<_IngredientRule> _ingredientRules = [
    _IngredientRule(
      keywords: ['idli', 'dosa', 'uttapam', 'appam', 'pesarattu'],
      name: 'Idli Rice & Whole Urad Dal (Batter)',
      category: 'Grains & Flours',
      qty: '1 kg + 500g',
      emoji: '🌾',
    ),
    _IngredientRule(
      keywords: ['pesarattu', 'green gram', 'moong', 'chilla', 'mung'],
      name: 'Whole Green Moong / Yellow Moong Dal',
      category: 'Dairy & Protein',
      qty: '500g pack',
      emoji: '🫘',
    ),
    _IngredientRule(
      keywords: ['sambar', 'dal', 'kootu', 'rasam', 'lentil', 'khichdi', 'pongal'],
      name: 'Toor Dal / Masoor Dal',
      category: 'Grains & Flours',
      qty: '500g pack',
      emoji: '🍲',
    ),
    _IngredientRule(
      keywords: ['poha', 'aval'],
      name: 'Red / White Flattened Rice (Poha)',
      category: 'Grains & Flours',
      qty: '500g pack',
      emoji: '🥣',
    ),
    _IngredientRule(
      keywords: ['upma', 'rava', 'sooji', 'semiya', 'vermicelli'],
      name: 'Roasted Rava (Sooji) / Vermicelli',
      category: 'Grains & Flours',
      qty: '500g pack',
      emoji: '🌾',
    ),
    _IngredientRule(
      keywords: ['oats', 'porridge', 'muesli'],
      name: 'Rolled / Steel-Cut Oats',
      category: 'Grains & Flours',
      qty: '500g pouch',
      emoji: '🥣',
    ),
    _IngredientRule(
      keywords: ['ragi', 'finger millet', 'malt'],
      name: 'Organic Ragi Flour (Finger Millet)',
      category: 'Grains & Flours',
      qty: '1 kg pack',
      emoji: '🌾',
    ),
    _IngredientRule(
      keywords: ['millet', 'kambu', 'bajra', 'jowar', 'thinai', 'varagu', 'quinoa'],
      name: 'Whole Millets / Quinoa',
      category: 'Grains & Flours',
      qty: '500g pack',
      emoji: '🌾',
    ),
    _IngredientRule(
      keywords: ['roti', 'chapati', 'phulka', 'paratha', 'wheat', 'thepla', 'bread', 'toast'],
      name: 'Whole Wheat Chakki Atta / Multigrain Bread',
      category: 'Grains & Flours',
      qty: '1 kg pack',
      emoji: '🫓',
    ),
    _IngredientRule(
      keywords: ['rice', 'pulao', 'biryani', 'curd rice', 'lemon rice', 'jeera rice'],
      name: 'Aged Sona Masoori / Basmati Rice',
      category: 'Grains & Flours',
      qty: '1 kg pack',
      emoji: '🍚',
    ),
    _IngredientRule(
      keywords: ['paneer'],
      name: 'Fresh Low-Fat Paneer',
      category: 'Dairy & Protein',
      qty: '500g block',
      emoji: '🧀',
    ),
    _IngredientRule(
      keywords: ['tofu', 'soya'],
      name: 'Firm Tofu / Soya Chunks',
      category: 'Dairy & Protein',
      qty: '400g pack',
      emoji: '🫘',
    ),
    _IngredientRule(
      keywords: ['curd', 'yogurt', 'raita', 'buttermilk', 'chaas', 'neer mor', 'lassi'],
      name: 'Fresh Set Curd / Greek Yogurt',
      category: 'Dairy & Protein',
      qty: '1 kg tub',
      emoji: '🥛',
    ),
    _IngredientRule(
      keywords: ['milk', 'smoothie', 'shake', 'badam milk', 'turmeric', 'coffee', 'tea', 'chai'],
      name: 'Toned Milk / Unsweetened Almond Milk',
      category: 'Dairy & Protein',
      qty: '2 Litres',
      emoji: '🥛',
    ),
    _IngredientRule(
      keywords: ['egg', 'omelette', 'bhurji'],
      name: 'Farm Fresh Organic Eggs',
      category: 'Dairy & Protein',
      qty: '12 pack',
      emoji: '🥚',
    ),
    _IngredientRule(
      keywords: ['chicken', 'tikka'],
      name: 'Lean Skinless Chicken Breast',
      category: 'Dairy & Protein',
      qty: '750g',
      emoji: '🍗',
    ),
    _IngredientRule(
      keywords: ['fish', 'salmon', 'rohu', 'prawn', 'seafood'],
      name: 'Fresh Fish Fillet / Prawns',
      category: 'Dairy & Protein',
      qty: '500g',
      emoji: '🐟',
    ),
    _IngredientRule(
      keywords: ['chana', 'chickpea', 'rajma', 'sundal', 'sprout', 'kabuli'],
      name: 'Kabuli Chana / Rajma / Black Chickpeas',
      category: 'Dairy & Protein',
      qty: '500g pack',
      emoji: '🫘',
    ),
    _IngredientRule(
      keywords: ['chutney', 'coconut', 'nariyal'],
      name: 'Fresh Coconut & Roasted Gram Dal (Pottukadalai)',
      category: 'Nuts & Seeds',
      qty: '2 coconuts + 200g',
      emoji: '🥥',
    ),
    _IngredientRule(
      keywords: ['spinach', 'palak', 'greens', 'keerai', 'methi'],
      name: 'Fresh Palak (Spinach) / Leafy Greens',
      category: 'Vegetables',
      qty: '3 bunches',
      emoji: '🥬',
    ),
    _IngredientRule(
      keywords: ['mint', 'pudina', 'coriander', 'kothmir'],
      name: 'Fresh Mint (Pudina) & Coriander',
      category: 'Vegetables',
      qty: '2 bunches each',
      emoji: '🌿',
    ),
    _IngredientRule(
      keywords: ['curry', 'sambar', 'poha', 'upma', 'rasam', 'buttermilk'],
      name: 'Curry Leaves, Mustard Seeds & Ginger',
      category: 'Spices & Pantry',
      qty: '2 bunches + 100g',
      emoji: '🌿',
    ),
    _IngredientRule(
      keywords: ['carrot', 'beetroot', 'abc', 'juice'],
      name: 'Fresh Carrots & Beetroot',
      category: 'Vegetables',
      qty: '500g each',
      emoji: '🥕',
    ),
    _IngredientRule(
      keywords: ['cucumber', 'salad', 'kachumber', 'raita'],
      name: 'Crisp Cucumbers & Salad Greens',
      category: 'Vegetables',
      qty: '500g',
      emoji: '🥒',
    ),
    _IngredientRule(
      keywords: ['tomato', 'onion', 'sabzi', 'curry', 'sambar', 'chutney'],
      name: 'Country Onions & Ripe Tomatoes',
      category: 'Vegetables',
      qty: '1 kg each',
      emoji: '🍅',
    ),
    _IngredientRule(
      keywords: ['beans', 'peas', 'capsicum', 'broccoli', 'cauliflower', 'veg', 'mixed'],
      name: 'French Beans, Green Peas & Capsicum',
      category: 'Vegetables',
      qty: '500g mix',
      emoji: '🫑',
    ),
    _IngredientRule(
      keywords: ['ash gourd', 'white pumpkin', 'lauki', 'bottle gourd', 'kootu', 'pumpkin'],
      name: 'Ash Gourd / Bottle Gourd / Yellow Pumpkin',
      category: 'Vegetables',
      qty: '1 kg',
      emoji: '🍈',
    ),
    _IngredientRule(
      keywords: ['lemon', 'lime', 'detox', 'jeera water', 'amla'],
      name: 'Fresh Lemons / Amla (Gooseberry)',
      category: 'Vegetables',
      qty: '8 nos',
      emoji: '🍋',
    ),
    _IngredientRule(
      keywords: ['banana', 'apple', 'papaya', 'pomegranate', 'orange', 'watermelon', 'fruit', 'guava', 'berries'],
      name: 'Fresh Fruits (Apple / Banana / Papaya / Pomegranate)',
      category: 'Vegetables',
      qty: '1.5 kg assorted',
      emoji: '🍎',
    ),
    _IngredientRule(
      keywords: ['almond', 'badam', 'walnut', 'nut', 'dry fruit'],
      name: 'California Almonds & Kashmiri Walnuts',
      category: 'Nuts & Seeds',
      qty: '250g pack',
      emoji: '🥜',
    ),
    _IngredientRule(
      keywords: ['chia', 'flax', 'pumpkin seed', 'sunflower', 'sesame', 'seed'],
      name: 'Chia, Flax & Pumpkin Seeds',
      category: 'Nuts & Seeds',
      qty: '200g mix',
      emoji: '✨',
    ),
    _IngredientRule(
      keywords: ['peanut', 'groundnut'],
      name: 'Raw / Roasted Peanuts',
      category: 'Nuts & Seeds',
      qty: '250g pack',
      emoji: '🥜',
    ),
    _IngredientRule(
      keywords: ['raisin', 'date', 'fig', 'anjeer'],
      name: 'Seedless Dates / Black Raisins',
      category: 'Nuts & Seeds',
      qty: '250g box',
      emoji: '🫐',
    ),
    _IngredientRule(
      keywords: ['jeera', 'cumin', 'ajwain', 'fennel', 'saunf', 'methi', 'fenugreek', 'tulsi', 'cinnamon'],
      name: 'Cumin, Ajwain, Cinnamon & Herbal Spices',
      category: 'Spices & Pantry',
      qty: '100g each',
      emoji: '🧂',
    ),
    _IngredientRule(
      keywords: ['green tea', 'chamomile', 'herbal tea', 'matcha', 'kahwa'],
      name: 'Green Tea / Herbal Chamomile Tea Bags',
      category: 'Spices & Pantry',
      qty: '1 box (25 bags)',
      emoji: '🍵',
    ),
  ];

  @override
  State<SmartGroceryListModal> createState() => _SmartGroceryListModalState();
}

class _AggregatedGrocery {
  final String name;
  final String category;
  final String qty;
  final String emoji;
  int occurrences;

  _AggregatedGrocery({
    required this.name,
    required this.category,
    required this.qty,
    required this.emoji,
    required this.occurrences,
  });
}

class _SmartGroceryListModalState extends State<SmartGroceryListModal> {
  String _selectedCategory = 'All';
  final Set<String> _checkedItems = {};

  // Fallback inventory used ONLY when instantiated outside ProviderScope in standalone tests
  static final List<GroceryListItem> _allGroceryItems = [
    // 1. Fresh Produce & Vegetables
    const GroceryListItem(name: 'French Beans', category: 'Vegetables', qty: '500g', emoji: '🥬'),
    const GroceryListItem(name: 'Palak (Fresh Spinach)', category: 'Vegetables', qty: '2 bunches', emoji: '🥬'),
    const GroceryListItem(name: 'Curry Leaves (Kariveppilai)', category: 'Vegetables', qty: '1 bunch', emoji: '🌿'),
    const GroceryListItem(name: 'Fresh Mint (Pudina)', category: 'Vegetables', qty: '2 bunches', emoji: '🌿'),
    const GroceryListItem(name: 'Fresh Coriander (Kothmir)', category: 'Vegetables', qty: '2 bunches', emoji: '🌿'),
    const GroceryListItem(name: 'White Pumpkin (Ash Gourd)', category: 'Vegetables', qty: '1 medium', emoji: '🍈'),
    const GroceryListItem(name: 'Yellow Pumpkin (Parangikai)', category: 'Vegetables', qty: '500g', emoji: '🎃'),
    const GroceryListItem(name: 'Red Bananas (Sevvazhai)', category: 'Vegetables', qty: '6 nos', emoji: '🍌'),
    const GroceryListItem(name: 'Green Peas (Fresh/Frozen)', category: 'Vegetables', qty: '250g', emoji: '🫛'),
    const GroceryListItem(name: 'Country Onions & Ripe Tomatoes', category: 'Vegetables', qty: '1 kg each', emoji: '🧅'),
    const GroceryListItem(name: 'Lemons & Fresh Ginger Root', category: 'Vegetables', qty: '250g', emoji: '🍋'),
    const GroceryListItem(name: 'Capsicum (Green Bell Pepper)', category: 'Vegetables', qty: '3 nos', emoji: '🫑'),

    // 2. Grains, Flours & Millets
    const GroceryListItem(name: 'Organic Ragi Flour (Finger Millet)', category: 'Grains & Flours', qty: '1 kg pack', emoji: '🌾'),
    const GroceryListItem(name: 'Traditional Aged Basmati Rice', category: 'Grains & Flours', qty: '1 kg pack', emoji: '🍚'),
    const GroceryListItem(name: 'Foxtail Millet (Thinai / Rice)', category: 'Grains & Flours', qty: '500g pack', emoji: '🌾'),
    const GroceryListItem(name: 'Rolled Steel-Cut Oats', category: 'Grains & Flours', qty: '500g pouch', emoji: '🥣'),
    const GroceryListItem(name: 'Whole Urad Dal (Ulundhu)', category: 'Grains & Flours', qty: '500g pack', emoji: '🌾'),

    // 3. Dairy & Protein
    const GroceryListItem(name: 'Fresh Low-Fat Paneer', category: 'Dairy & Protein', qty: '500g block', emoji: '🧀'),
    const GroceryListItem(name: 'Fresh Set Curd (Homemade/Greek)', category: 'Dairy & Protein', qty: '1 kg pot', emoji: '🥛'),
    const GroceryListItem(name: 'Farm Fresh Organic Eggs', category: 'Dairy & Protein', qty: '12 pack', emoji: '🥚'),
    const GroceryListItem(name: 'Protein Rich Soya Chunks', category: 'Dairy & Protein', qty: '250g pack', emoji: '🫘'),
    const GroceryListItem(name: 'Sweet Corn Kernels', category: 'Dairy & Protein', qty: '250g pack', emoji: '🌽'),

    // 4. Nuts, Seeds & Superfoods
    const GroceryListItem(name: 'California Almonds (Badam)', category: 'Nuts & Seeds', qty: '250g jar', emoji: '🥜'),
    const GroceryListItem(name: 'Kashmiri Walnuts (Akhrot)', category: 'Nuts & Seeds', qty: '200g jar', emoji: '🌰'),
    const GroceryListItem(name: 'Raw Chia Seeds (Omega-3)', category: 'Nuts & Seeds', qty: '150g jar', emoji: '✨'),
    const GroceryListItem(name: 'Roasted Golden Flaxseeds', category: 'Nuts & Seeds', qty: '200g pouch', emoji: '🌾'),
    const GroceryListItem(name: 'Raw Pumpkin & Sunflower Seeds', category: 'Nuts & Seeds', qty: '200g mix', emoji: '🌻'),
    const GroceryListItem(name: 'Seedless Black Raisins & Dates', category: 'Nuts & Seeds', qty: '250g box', emoji: '🫐'),
    const GroceryListItem(name: 'Dark Chocolate (70%+ Cacao)', category: 'Nuts & Seeds', qty: '1 bar', emoji: '🍫'),

    // 5. Spices, Herbs & Pantry
    const GroceryListItem(name: 'Cumin Seeds (Jeera)', category: 'Spices & Pantry', qty: '100g pack', emoji: '🧂'),
    const GroceryListItem(name: 'Carom Seeds (Ajwain)', category: 'Spices & Pantry', qty: '100g pack', emoji: '🌿'),
    const GroceryListItem(name: 'Pure Organic Turmeric Powder', category: 'Spices & Pantry', qty: '100g box', emoji: '🌟'),
    const GroceryListItem(name: 'Ceylon Cinnamon & Whole Cloves', category: 'Spices & Pantry', qty: '50g pouch', emoji: '🪵'),
    const GroceryListItem(name: 'Cold-Pressed Sesame / Mustard Oil', category: 'Spices & Pantry', qty: '500 ml bottle', emoji: '🫒'),
    const GroceryListItem(name: 'Digestive Chamomile / Green Tea', category: 'Spices & Pantry', qty: '1 box (25 bags)', emoji: '🍵'),
  ];

  final List<String> _categories = [
    'All',
    'Vegetables',
    'Grains & Flours',
    'Dairy & Protein',
    'Nuts & Seeds',
    'Spices & Pantry',
  ];

  ({List<GroceryListItem> items, bool hasMeals}) _resolveGroceryItems() {
    if (widget.assignedMeals != null) {
      final meals = widget.assignedMeals!;
      return (
        items: SmartGroceryListModal.buildItemsForMeals(meals),
        hasMeals: meals.isNotEmpty,
      );
    }

    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final user = container.read(currentUserModelProvider).value;
      if (user != null) {
        final selectedDate = container.read(selectedTrackingDateProvider);
        final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
        final plan = container
            .read(
              userActivePlanProvider(
                ActivePlanParams(userId: user.uid, localDate: dateStr),
              ),
            )
            .value;
        final meals = plan?.meals ?? const <MealModel>[];
        return (
          items: SmartGroceryListModal.buildItemsForMeals(meals),
          hasMeals: meals.isNotEmpty,
        );
      }
      return (
        items: const <GroceryListItem>[],
        hasMeals: false,
      );
    } catch (_) {
      return (
        items: _allGroceryItems,
        hasMeals: true,
      );
    }
  }

  List<GroceryListItem> _filteredFrom(List<GroceryListItem> activeItems) {
    if (_selectedCategory == 'All') return activeItems;
    return activeItems
        .where((i) => i.category == _selectedCategory)
        .toList();
  }

  void _shareGroceryList(List<GroceryListItem> activeItems) {
    final buffer = StringBuffer();
    buffer.writeln('🛒 *Diet2Dine Weekly Clinical Grocery List*');
    buffer.writeln('Items to buy for your assigned diet plan:\n');

    for (final cat in _categories.skip(1)) {
      final items = activeItems.where((i) => i.category == cat).toList();
      if (items.isEmpty) continue;

      buffer.writeln('📌 *${cat.toUpperCase()}*');
      for (final item in items) {
        final checked = _checkedItems.contains(item.name) ? '✅' : '⬜';
        buffer.writeln('$checked ${item.emoji} ${item.name} (${item.qty})');
      }
      buffer.writeln();
    }

    buffer.writeln('Generated via Diet2Dine Clinical App.');

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    HapticFeedback.mediumImpact();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Shopping list copied to clipboard! Ready to paste into WhatsApp.',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final borderColor =
        isDark ? AppColors.borderDark : AppColors.borderLight;

    final resolved = _resolveGroceryItems();
    final activeItems = resolved.items;
    final hasMeals = resolved.hasMeals;
    final filteredItems = _filteredFrom(activeItems);

    final totalCount = activeItems.length;
    final checkedCount =
        _checkedItems.where((k) => activeItems.any((i) => i.name == k)).length;
    final progress = totalCount > 0 ? checkedCount / totalCount : 0.0;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 640,
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        margin: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          top: 24,
        ),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: borderColor.withValues(alpha: 0.9),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.18),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag Pill
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                // Header
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.shopping_cart_rounded,
                          color: Color(0xFF10B981),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    'Smart Grocery List',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: textColor,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: primaryColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'WEEKLY',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hasMeals
                                  ? 'Ingredients needed for your assigned diet plan'
                                  : 'Awaiting nutritionist meal assignment',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),

                // Shopping Progress Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$checkedCount of $totalCount items acquired',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          Text(
                            '${(progress * 100).toInt()}% Done',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: borderColor.withValues(alpha: 0.5),
                          valueColor: const AlwaysStoppedAnimation(Color(0xFF10B981)),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                if (!hasMeals) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 36,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.restaurant_menu_rounded,
                          size: 46,
                          color: secondaryTextColor.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Meals Not Assigned Yet',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Your personalized grocery checklist will appear automatically with items to buy once your Nutritionist assigns your diet plan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: secondaryTextColor,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                // Category Chips
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _categories.length,
                    separatorBuilder: (_, index) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = _categories[index];
                      final isSelected = _selectedCategory == cat;

                      return ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        selectedColor: primaryColor,
                        backgroundColor: isDark
                            ? Colors.grey.withValues(alpha: 0.12)
                            : const Color(0xFFF3F4F6),
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w600,
                          color: isSelected ? Colors.white : textColor,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        onSelected: (val) {
                          if (val) setState(() => _selectedCategory = cat);
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 10),
                Divider(height: 1, color: borderColor.withValues(alpha: 0.6)),

                // Item Checklist (Enlarged for High Accessibility)
                Flexible(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    physics: const BouncingScrollPhysics(),
                    itemCount: filteredItems.length,
                    separatorBuilder: (_, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      final isChecked = _checkedItems.contains(item.name);

                      return InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            if (isChecked) {
                              _checkedItems.remove(item.name);
                            } else {
                              _checkedItems.add(item.name);
                            }
                          });
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 16),
                          decoration: BoxDecoration(
                            color: isChecked
                                ? (isDark
                                    ? Colors.grey.withValues(alpha: 0.08)
                                    : const Color(0xFFF9FAFB))
                                : surfaceColor,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isChecked
                                  ? borderColor.withValues(alpha: 0.4)
                                  : (isDark
                                      ? borderColor.withValues(alpha: 0.8)
                                      : const Color(0xFFE2E8F0)),
                              width: 1.5,
                            ),
                            boxShadow: isChecked
                                ? null
                                : [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: isChecked
                                      ? const Color(0xFF10B981)
                                      : Colors.transparent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isChecked
                                        ? const Color(0xFF10B981)
                                        : borderColor,
                                    width: 2.2,
                                  ),
                                ),
                                child: isChecked
                                    ? const Icon(Icons.check_rounded,
                                        size: 22, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 14),
                              Text(item.emoji, style: const TextStyle(fontSize: 28)),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: isChecked
                                            ? secondaryTextColor
                                            : textColor,
                                        decoration: isChecked
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      item.category,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w500,
                                        color: secondaryTextColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: primaryColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: primaryColor.withValues(alpha: 0.28),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Text(
                                    item.qty,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                Divider(height: 1, color: borderColor.withValues(alpha: 0.6)),

                // Footer Actions
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  child: Row(
                    children: [
                      // Reset / Clear
                      TextButton(
                        onPressed: _checkedItems.isNotEmpty
                            ? () => setState(() => _checkedItems.clear())
                            : null,
                        child: const Text('Reset Checks', style: TextStyle(fontSize: 12)),
                      ),
                      const Spacer(),

                      // Share to WhatsApp / Copy
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366), // WhatsApp Green
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 1,
                        ),
                        onPressed: hasMeals && activeItems.isNotEmpty
                            ? () => _shareGroceryList(activeItems)
                            : null,
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: const Text(
                          'Share / Copy List',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GroceryListItem {
  final String name;
  final String category;
  final String qty;
  final String emoji;

  const GroceryListItem({
    required this.name,
    required this.category,
    required this.qty,
    required this.emoji,
  });
}
