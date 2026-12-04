import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../controllers/food_tracking_carousel_controller.dart';
import '../../models/food_combination_model.dart';
import '../../../diet_plans/data/clinical_recipes_data.dart';
import '../../../diet_plans/models/clinical_recipe_model.dart';
import '../../../diet_plans/presentation/widgets/clinical_recipe_details_sheet.dart';

/// Highly-aesthetic, interactive modal for adding items to a meal combination.
/// Supports 1-tap addition from the 46 clinical recipes or customized food logging.
class AddComboItemModal extends ConsumerStatefulWidget {
  final FoodCombinationModel combo;

  const AddComboItemModal({
    super.key,
    required this.combo,
  });

  static Future<void> show(
    BuildContext context, {
    required FoodCombinationModel combo,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddComboItemModal(combo: combo),
    );
  }

  @override
  ConsumerState<AddComboItemModal> createState() => _AddComboItemModalState();
}

class _AddComboItemModalState extends ConsumerState<AddComboItemModal> {
  // Navigation: 0 = Clinical Recipes (46), 1 = Custom Food
  int _activeTab = 0;

  // Search & Recipe Filters
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';
  String _dietFilter = 'All'; // 'All', 'Veg', 'High Protein'
  List<ClinicalRecipeModel> _filteredRecipes = [];

  // Custom Item Form Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController(text: '1');
  final TextEditingController _caloriesController =
      TextEditingController(text: '75');
  final TextEditingController _proteinController =
      TextEditingController(text: '3.0');

  String _selectedUnit = 'piece';
  String _selectedSize = 'Medium';
  String _selectedType = 'chutney'; // 'chutney', 'side', 'protein', 'salad', 'drink', 'tiffin'

  final List<String> _categories = [
    'All',
    'Chutneys & Sides',
    'Tiffin Items',
    'Infused & Smoothies',
    'Salads',
    'Rice & Pasta',
    'Snacks',
  ];

  // Quick Preset Add-ons
  static const List<_QuickPreset> _quickPresets = [
    _QuickPreset(
      label: 'Boiled Egg',
      emoji: '🥚',
      unit: 'piece',
      qty: '1',
      type: 'protein',
      calories: 78,
      protein: 6.3,
    ),
    _QuickPreset(
      label: 'Coconut Chutney',
      emoji: '🥥',
      unit: 'katori',
      qty: '1',
      type: 'chutney',
      calories: 65,
      protein: 1.5,
    ),
    _QuickPreset(
      label: 'Sambar / Dal',
      emoji: '🥣',
      unit: 'bowl',
      qty: '1',
      type: 'side',
      calories: 95,
      protein: 4.5,
    ),
    _QuickPreset(
      label: 'Curd / Raita',
      emoji: '🥛',
      unit: 'katori',
      qty: '1',
      type: 'side',
      calories: 60,
      protein: 3.2,
    ),
    _QuickPreset(
      label: 'Green Salad',
      emoji: '🥗',
      unit: 'bowl',
      qty: '1',
      type: 'salad',
      calories: 35,
      protein: 1.8,
    ),
    _QuickPreset(
      label: 'Roasted Papad',
      emoji: '🫓',
      unit: 'piece',
      qty: '1',
      type: 'side',
      calories: 45,
      protein: 2.0,
    ),
    _QuickPreset(
      label: 'Fruit Bowl',
      emoji: '🍎',
      unit: 'bowl',
      qty: '1',
      type: 'salad',
      calories: 75,
      protein: 1.0,
    ),
    _QuickPreset(
      label: 'Detox Tea',
      emoji: '🍵',
      unit: 'cup',
      qty: '1',
      type: 'drink',
      calories: 8,
      protein: 0.2,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _filteredRecipes = ClinicalRecipesData.recipes;
    _searchController.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _qtyController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    final query = _searchController.text.trim().toLowerCase();

    setState(() {
      _filteredRecipes = ClinicalRecipesData.recipes.where((recipe) {
        // Text Search
        final matchesQuery = query.isEmpty ||
            recipe.cleanTitle.toLowerCase().contains(query) ||
            recipe.category.toLowerCase().contains(query) ||
            recipe.ingredients.any((i) => i.toLowerCase().contains(query));

        // Category Filter
        bool matchesCategory = true;
        if (_selectedCategory == 'Chutneys & Sides') {
          matchesCategory = recipe.category.toLowerCase().contains('side');
        } else if (_selectedCategory == 'Tiffin Items') {
          matchesCategory = recipe.category.toLowerCase().contains('tiffin');
        } else if (_selectedCategory == 'Infused & Smoothies') {
          matchesCategory = recipe.category.toLowerCase().contains('infused') ||
              recipe.category.toLowerCase().contains('smoothie');
        } else if (_selectedCategory == 'Salads') {
          matchesCategory = recipe.category.toLowerCase().contains('salad');
        } else if (_selectedCategory == 'Rice & Pasta') {
          matchesCategory = recipe.category.toLowerCase().contains('rice') ||
              recipe.category.toLowerCase().contains('pasta');
        } else if (_selectedCategory == 'Snacks') {
          matchesCategory = recipe.category.toLowerCase().contains('snack');
        }

        // Diet Filter
        bool matchesDiet = true;
        if (_dietFilter == 'Veg') {
          matchesDiet = recipe.isVeg;
        } else if (_dietFilter == 'High Protein') {
          matchesDiet = recipe.protein >= 10.0;
        }

        return matchesQuery && matchesCategory && matchesDiet;
      }).toList();
    });
  }

  void _applyQuickPreset(_QuickPreset preset) {
    HapticFeedback.selectionClick();
    setState(() {
      _nameController.text = preset.label;
      _qtyController.text = preset.qty;
      _selectedUnit = preset.unit;
      _selectedType = preset.type;
      _caloriesController.text = preset.calories.toString();
      _proteinController.text = preset.protein.toStringAsFixed(1);
    });
  }

  void _addClinicalRecipe(ClinicalRecipeModel recipe) {
    HapticFeedback.mediumImpact();

    final newItem = ComboFoodItem(
      id: 'd2d_${recipe.id}_${DateTime.now().millisecondsSinceEpoch}',
      name: recipe.cleanTitle,
      quantity: '1',
      unit: recipe.portion,
      size: 'Medium',
      foodType: recipe.category.toLowerCase().contains('side')
          ? 'chutney'
          : (recipe.category.toLowerCase().contains('rice')
              ? 'rice'
              : (recipe.category.toLowerCase().contains('salad')
                  ? 'salad'
                  : 'tiffin')),
      calories: recipe.calories,
      proteinGrams: recipe.protein,
      isAddOn: true,
      isChecked: true,
    );

    ref
        .read(foodTrackingCarouselProvider.notifier)
        .addCustomItem(widget.combo.id, newItem);

    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Color(0xFF10B981), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Added "${recipe.cleanTitle}" (+${recipe.calories} kcal) to combo!',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _addCustomItem() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    HapticFeedback.mediumImpact();

    final calories = int.tryParse(_caloriesController.text.trim()) ?? 80;
    final protein = double.tryParse(_proteinController.text.trim()) ?? 3.0;

    final newItem = ComboFoodItem(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      quantity: _qtyController.text.trim().isEmpty
          ? '1'
          : _qtyController.text.trim(),
      unit: _selectedUnit,
      size: _selectedSize,
      foodType: _selectedType,
      calories: calories,
      proteinGrams: protein,
      isAddOn: true,
      isChecked: true,
    );

    ref
        .read(foodTrackingCarouselProvider.notifier)
        .addCustomItem(widget.combo.id, newItem);

    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Color(0xFF10B981), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Added "$name" (+$calories kcal) to combo!',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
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

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: MediaQuery.of(context).size.height * 0.88,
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

                // Top Header
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      // Target Combo Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 3.5),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.restaurant_menu_rounded,
                                      size: 13, color: primaryColor),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      widget.combo.title,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: primaryColor,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Add Item to Meal Combo',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Close Button
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.close_rounded,
                              size: 19, color: secondaryTextColor),
                        ),
                      ),
                    ],
                  ),
                ),

                // Segmented Switcher (Clinical Recipes vs Custom)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.grey.withValues(alpha: 0.14)
                          : const Color(0xFFF1F3F5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: borderColor.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildSegmentButton(
                            index: 0,
                            label: 'Clinical Recipes (46)',
                            icon: Icons.auto_awesome_rounded,
                            primaryColor: primaryColor,
                            textColor: textColor,
                          ),
                        ),
                        Expanded(
                          child: _buildSegmentButton(
                            index: 1,
                            label: 'Custom Food Item',
                            icon: Icons.edit_note_rounded,
                            primaryColor: primaryColor,
                            textColor: textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 6),
                Divider(height: 1, color: borderColor.withValues(alpha: 0.6)),

                // Tab Content
                Flexible(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _activeTab == 0
                        ? _buildClinicalRecipesTab(
                            primaryColor: primaryColor,
                            surfaceColor: surfaceColor,
                            textColor: textColor,
                            secondaryTextColor: secondaryTextColor,
                            borderColor: borderColor,
                            isDark: isDark,
                          )
                        : _buildCustomFoodTab(
                            primaryColor: primaryColor,
                            surfaceColor: surfaceColor,
                            textColor: textColor,
                            secondaryTextColor: secondaryTextColor,
                            borderColor: borderColor,
                            isDark: isDark,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // SEGMENT BUTTON WIDGET
  // -------------------------------------------------------------
  Widget _buildSegmentButton({
    required int index,
    required String label,
    required IconData icon,
    required Color primaryColor,
    required Color textColor,
  }) {
    final isSelected = _activeTab == index;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _activeTab = index);
      },
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: primaryColor.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : textColor.withValues(alpha: 0.75),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : textColor.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 1: CLINICAL RECIPES (46)
  // -------------------------------------------------------------
  Widget _buildClinicalRecipesTab({
    required Color primaryColor,
    required Color surfaceColor,
    required Color textColor,
    required Color secondaryTextColor,
    required Color borderColor,
    required bool isDark,
  }) {
    return Column(
      key: const ValueKey('clinical_recipes_tab'),
      children: [
        // Search & Category Header
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search chutney, sambar, ragi idli, salads, macros...',
              hintStyle: TextStyle(fontSize: 13, color: secondaryTextColor),
              prefixIcon: Icon(Icons.search_rounded, color: primaryColor, size: 21),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () => _searchController.clear(),
                    )
                  : null,
              filled: true,
              fillColor: isDark
                  ? Colors.grey.withValues(alpha: 0.12)
                  : const Color(0xFFF3F4F6),
              contentPadding: const EdgeInsets.symmetric(vertical: 11),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),

        // Category Chips Row
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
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
                side: BorderSide(
                  color: isSelected
                      ? primaryColor
                      : borderColor.withValues(alpha: 0.4),
                ),
                labelStyle: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : textColor,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onSelected: (val) {
                  if (val) {
                    setState(() {
                      _selectedCategory = cat;
                      _applyFilters();
                    });
                  }
                },
              );
            },
          ),
        ),

        const SizedBox(height: 8),

        // Diet Filter Pills Row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            children: [
              Text(
                'Diet filter:',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: secondaryTextColor,
                ),
              ),
              const SizedBox(width: 8),
              _buildDietFilterPill('All', primaryColor),
              const SizedBox(width: 6),
              _buildDietFilterPill('Veg', const Color(0xFF10B981)),
              const SizedBox(width: 6),
              _buildDietFilterPill('High Protein', Colors.amber[800]!),
              const Spacer(),
              Text(
                '${_filteredRecipes.length} recipes',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),
        Divider(height: 1, color: borderColor.withValues(alpha: 0.5)),

        // Recipe List
        Expanded(
          child: _filteredRecipes.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.search_off_rounded,
                          size: 44, color: secondaryTextColor),
                      const SizedBox(height: 8),
                      Text(
                        'No matching clinical recipes found.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  physics: const BouncingScrollPhysics(),
                  itemCount: _filteredRecipes.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final recipe = _filteredRecipes[index];
                    return _buildRecipeListItem(
                      recipe: recipe,
                      primaryColor: primaryColor,
                      surfaceColor: surfaceColor,
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                      borderColor: borderColor,
                      isDark: isDark,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDietFilterPill(String filterName, Color color) {
    final isSelected = _dietFilter == filterName;

    return InkWell(
      onTap: () {
        setState(() {
          _dietFilter = filterName;
          _applyFilters();
        });
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color:
              isSelected ? color.withValues(alpha: 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : Colors.grey.withValues(alpha: 0.35),
            width: isSelected ? 1.4 : 0.9,
          ),
        ),
        child: Text(
          filterName,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? color : Colors.grey[600],
          ),
        ),
      ),
    );
  }

  Widget _buildRecipeListItem({
    required ClinicalRecipeModel recipe,
    required Color primaryColor,
    required Color surfaceColor,
    required Color textColor,
    required Color secondaryTextColor,
    required Color borderColor,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon Avatar
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: recipe.dietColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(recipe.dietIcon, color: recipe.dietColor, size: 20),
          ),
          const SizedBox(width: 11),

          // Title & Macros
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.cleanTitle,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Text(
                      recipe.portion,
                      style: TextStyle(
                        fontSize: 11,
                        color: secondaryTextColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text('•',
                        style: TextStyle(
                            fontSize: 10, color: secondaryTextColor)),
                    const SizedBox(width: 6),
                    // Calorie Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '${recipe.calories} kcal',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber[800],
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    // Protein Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '${recipe.protein}g P',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Info Button (Preparation view)
          IconButton(
            icon: Icon(Icons.info_outline_rounded,
                size: 20, color: secondaryTextColor),
            tooltip: 'View Recipe',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            onPressed: () {
              ClinicalRecipeDetailsSheet.show(context, recipe: recipe);
            },
          ),
          const SizedBox(width: 4),

          // Add Button
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              minimumSize: const Size(60, 32),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            onPressed: () => _addClinicalRecipe(recipe),
            child: const Text(
              '+ Add',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 2: CUSTOM FOOD ITEM
  // -------------------------------------------------------------
  Widget _buildCustomFoodTab({
    required Color primaryColor,
    required Color surfaceColor,
    required Color textColor,
    required Color secondaryTextColor,
    required Color borderColor,
    required bool isDark,
  }) {
    return SingleChildScrollView(
      key: const ValueKey('custom_food_tab'),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Quick Popular Add-on Presets
          Row(
            children: [
              Icon(Icons.bolt_rounded, size: 16, color: primaryColor),
              const SizedBox(width: 6),
              Text(
                'Quick Presets (1-Tap Autofill)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: primaryColor,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _quickPresets.map((preset) {
              final isMatch = _nameController.text.trim() == preset.label;
              return InkWell(
                onTap: () => _applyQuickPreset(preset),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: isMatch
                        ? primaryColor.withValues(alpha: 0.16)
                        : (isDark
                            ? Colors.grey.withValues(alpha: 0.12)
                            : const Color(0xFFF3F4F6)),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isMatch
                          ? primaryColor
                          : borderColor.withValues(alpha: 0.4),
                      width: isMatch ? 1.3 : 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(preset.emoji, style: const TextStyle(fontSize: 13)),
                      const SizedBox(width: 5),
                      Text(
                        preset.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isMatch ? FontWeight.bold : FontWeight.w500,
                          color: isMatch ? primaryColor : textColor,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '(${preset.calories}k)',
                        style: TextStyle(
                          fontSize: 9.5,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 16),

          // Food Name Field
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Food Item Name',
              hintText: 'e.g., Boiled Egg, Coconut Chutney, Raita',
              prefixIcon: Icon(Icons.restaurant_rounded,
                  color: primaryColor, size: 20),
              suffixIcon: _nameController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _nameController.clear();
                        setState(() {});
                      },
                    )
                  : null,
              filled: true,
              fillColor: isDark
                  ? Colors.grey.withValues(alpha: 0.08)
                  : const Color(0xFFFAFAFA),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: primaryColor, width: 1.8),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Quantity & Unit Row
          Row(
            children: [
              // Quantity
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _qtyController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Quantity',
                    prefixIcon: Icon(Icons.numbers_rounded,
                        color: secondaryTextColor, size: 19),
                    filled: true,
                    fillColor: isDark
                        ? Colors.grey.withValues(alpha: 0.08)
                        : const Color(0xFFFAFAFA),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: borderColor),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Unit
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedUnit,
                  decoration: InputDecoration(
                    labelText: 'Measuring Unit',
                    filled: true,
                    fillColor: isDark
                        ? Colors.grey.withValues(alpha: 0.08)
                        : const Color(0xFFFAFAFA),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: borderColor),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'piece', child: Text('Piece(s)')),
                    DropdownMenuItem(value: 'grams', child: Text('Grams (g)')),
                    DropdownMenuItem(
                        value: 'katori', child: Text('Katori (50g)')),
                    DropdownMenuItem(
                        value: 'small bowl', child: Text('Small Bowl (100g)')),
                    DropdownMenuItem(
                        value: 'bowl', child: Text('Bowl (200g)')),
                    DropdownMenuItem(value: 'cup', child: Text('Cup (240ml)')),
                    DropdownMenuItem(value: 'tbsp', child: Text('Tbsp (15g)')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedUnit = val);
                    }
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Portion Size & Category
          Row(
            children: [
              // Size Selector
              Text(
                'Size:',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(width: 10),
              ...['Small', 'Medium', 'Large'].map((s) {
                final isSel = _selectedSize == s;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: () => setState(() => _selectedSize = s),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSel
                            ? primaryColor
                            : (isDark
                                ? Colors.grey.withValues(alpha: 0.12)
                                : const Color(0xFFF3F4F6)),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSel
                              ? primaryColor
                              : borderColor.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        s,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight:
                              isSel ? FontWeight.bold : FontWeight.w500,
                          color: isSel ? Colors.white : textColor,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),

          const SizedBox(height: 14),

          // Estimated Calorie & Protein Cards
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: primaryColor.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _caloriesController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Calories (kcal)',
                      prefixIcon: const Icon(Icons.local_fire_department_rounded,
                          color: Colors.amber, size: 20),
                      filled: true,
                      fillColor: surfaceColor,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: borderColor),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _proteinController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Protein (g)',
                      prefixIcon: Icon(Icons.fitness_center_rounded,
                          color: primaryColor, size: 20),
                      filled: true,
                      fillColor: surfaceColor,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: borderColor),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Submit Button
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              disabledBackgroundColor: Colors.grey.withValues(alpha: 0.3),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 2,
            ),
            onPressed:
                _nameController.text.trim().isNotEmpty ? _addCustomItem : null,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add_task_rounded, size: 18),
                const SizedBox(width: 8),
                Text(
                  _nameController.text.trim().isNotEmpty
                      ? 'Add "${_nameController.text.trim()}" to Combo'
                      : 'Add to Combo Checklist',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickPreset {
  final String label;
  final String emoji;
  final String unit;
  final String qty;
  final String type;
  final int calories;
  final double protein;

  const _QuickPreset({
    required this.label,
    required this.emoji,
    required this.unit,
    required this.qty,
    required this.type,
    required this.calories,
    required this.protein,
  });
}
