import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/clinical_recipe_model.dart';
import '../../repositories/recipe_repository.dart';
import 'clinical_recipe_details_sheet.dart';

/// Interactive Sheet allowing users to browse and search Admin-created clinical
/// recipes & formulations and add them directly into their meal combination.
class ClinicalRecipeSearchSheet extends ConsumerStatefulWidget {
  final ValueChanged<ClinicalRecipeModel> onRecipeSelected;
  final String? initialMealSlot;

  const ClinicalRecipeSearchSheet({
    super.key,
    required this.onRecipeSelected,
    this.initialMealSlot,
  });

  static Future<ClinicalRecipeModel?> show(
    BuildContext context, {
    required ValueChanged<ClinicalRecipeModel> onRecipeSelected,
    String? initialMealSlot,
  }) {
    return showModalBottomSheet<ClinicalRecipeModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ClinicalRecipeSearchSheet(
        onRecipeSelected: onRecipeSelected,
        initialMealSlot: initialMealSlot,
      ),
    );
  }

  @override
  ConsumerState<ClinicalRecipeSearchSheet> createState() =>
      _ClinicalRecipeSearchSheetState();
}

class _ClinicalRecipeSearchSheetState
    extends ConsumerState<ClinicalRecipeSearchSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';
  String _dietFilter = 'All'; // 'All', 'Veg', 'High Protein'

  final List<String> _categories = [
    'All',
    'Food Combinations',
    'Juices & Infusions',
    'Chutneys & Sides',
    'Tiffin Items',
    'Infused & Smoothies',
    'Snacks & Savouries',
    'Rice & Pasta',
    'Salads',
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    if (mounted) setState(() {});
  }

  List<ClinicalRecipeModel> _filterList(List<ClinicalRecipeModel> source) {
    final query = _searchController.text.trim().toLowerCase();
    return source.where((r) {
      if (query.isNotEmpty) {
        final matchesName = r.name.toLowerCase().contains(query);
        final matchesCat = r.category.toLowerCase().contains(query);
        final matchesSub = r.subCategory.toLowerCase().contains(query);
        final matchesTag = r.tags.any((t) => t.toLowerCase().contains(query));
        final matchesIng =
            r.ingredients.any((i) => i.toLowerCase().contains(query));
        if (!matchesName &&
            !matchesCat &&
            !matchesSub &&
            !matchesTag &&
            !matchesIng) {
          return false;
        }
      }

      if (_selectedCategory != 'All') {
        final cat = r.category.toLowerCase();
        final sub = r.subCategory.toLowerCase();
        if (_selectedCategory == 'Food Combinations' &&
            !cat.contains('combination')) {
          return false;
        }
        if (_selectedCategory == 'Juices & Infusions' &&
            !cat.contains('juice') &&
            !cat.contains('infusion')) {
          return false;
        }
        if (_selectedCategory == 'Chutneys & Sides' &&
            !cat.contains('side')) {
          return false;
        }
        if (_selectedCategory == 'Tiffin Items' && !cat.contains('tiffin')) {
          return false;
        }
        if (_selectedCategory == 'Infused & Smoothies' &&
            !cat.contains('infused') &&
            !cat.contains('detox')) {
          return false;
        }
        if (_selectedCategory == 'Snacks & Savouries' &&
            !cat.contains('snack')) {
          return false;
        }
        if (_selectedCategory == 'Rice & Pasta' &&
            !cat.contains('rice') &&
            !cat.contains('pasta')) {
          return false;
        }
        if (_selectedCategory == 'Salads' &&
            !cat.contains('salad') &&
            !sub.contains('salad')) {
          return false;
        }
      }

      if (_dietFilter == 'Veg' && r.dietType != 'Veg') return false;
      if (_dietFilter == 'High Protein' && r.protein < 10) return false;

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final allRecipes =
        ref.watch(cloudCustomRecipesProvider).value ??
            const <ClinicalRecipeModel>[];
    final filteredRecipes = _filterList(allRecipes);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : Colors.white;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor = isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final primaryColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 20,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.restaurant_menu_rounded,
                              size: 18, color: primaryColor),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Diet2Dine Recipe Directory',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Select from ${allRecipes.length} clinic food formulations',
                        style: TextStyle(
                          fontSize: 12,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  color: secondaryTextColor,
                ),
              ],
            ),
          ),

          // Search Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search chutney, ragi, sambar, salad, calories...',
                hintStyle: TextStyle(fontSize: 13, color: secondaryTextColor),
                prefixIcon: Icon(Icons.search_rounded, color: primaryColor),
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
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Category Chips
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final isSelected = _selectedCategory == cat;

                return ChoiceChip(
                  label: Text(cat),
                  selected: isSelected,
                  selectedColor: primaryColor,
                  backgroundColor: surfaceColor,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? Colors.white : textColor,
                  ),
                  side: BorderSide(
                    color: isSelected ? primaryColor : borderColor,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  onSelected: (val) {
                    setState(() {
                      _selectedCategory = cat;
                      _applyFilters();
                    });
                  },
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          // Diet Filter Pills (All / Veg / High Protein)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildDietFilterPill('All', primaryColor),
                const SizedBox(width: 6),
                _buildDietFilterPill('Veg', const Color(0xFF10B981)),
                const SizedBox(width: 6),
                _buildDietFilterPill('High Protein', Colors.amber[800]!),
                const Spacer(),
                Text(
                  '${filteredRecipes.length} recipes',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),
          const Divider(height: 1),

          // Recipes List
          Expanded(
            child: filteredRecipes.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off_rounded,
                            size: 48, color: secondaryTextColor),
                        const SizedBox(height: 10),
                        Text(
                          'No custom recipes found.',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    physics: const BouncingScrollPhysics(),
                    itemCount: filteredRecipes.length,
                    separatorBuilder: (_, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final recipe = filteredRecipes[index];
                      return _buildRecipeCard(
                        recipe: recipe,
                        primaryColor: primaryColor,
                        surfaceColor: surfaceColor,
                        borderColor: borderColor,
                        textColor: textColor,
                        secondaryTextColor: secondaryTextColor,
                        isDark: isDark,
                      );
                    },
                  ),
          ),
        ],
      ),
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
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey.withValues(alpha: 0.3),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          filterName,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? color : Colors.grey[600],
          ),
        ),
      ),
    );
  }

  Widget _buildRecipeCard({
    required ClinicalRecipeModel recipe,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Icon avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: recipe.dietColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(recipe.dietIcon, color: recipe.dietColor, size: 22),
          ),
          const SizedBox(width: 12),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        recipe.name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${recipe.portion} • ${recipe.category}',
                  style: TextStyle(
                    fontSize: 11,
                    color: secondaryTextColor,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.local_fire_department_rounded,
                              size: 11, color: Colors.amber[800]),
                          const SizedBox(width: 2),
                          Text(
                            '${recipe.calories} kcal',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber[900],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.fitness_center_rounded,
                              size: 10, color: primaryColor),
                          const SizedBox(width: 2),
                          Text(
                            '${recipe.protein}g P',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Actions
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Info button (view full recipe steps)
              IconButton(
                onPressed: () {
                  ClinicalRecipeDetailsSheet.show(
                    context,
                    recipe: recipe,
                    onAddToMeal: () {
                      widget.onRecipeSelected(recipe);
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                  );
                },
                icon: const Icon(Icons.info_outline_rounded, size: 20),
                color: secondaryTextColor,
                tooltip: 'View Recipe Steps',
              ),

              // Add to plate button
              ElevatedButton(
                onPressed: () {
                  widget.onRecipeSelected(recipe);
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                  minimumSize: const Size(50, 34),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 16),
                    SizedBox(width: 2),
                    Text(
                      'Add',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
