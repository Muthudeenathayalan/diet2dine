import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../diet_plans/data/clinical_recipes_data.dart';
import '../../../diet_plans/models/clinical_recipe_model.dart';
import '../../../diet_plans/repositories/recipe_repository.dart';
import '../../../diet_plans/presentation/widgets/clinical_recipe_details_sheet.dart';
import '../../../diet_plans/presentation/widgets/no_fire_booklets_sheet.dart';

class RecipesScreen extends ConsumerStatefulWidget {
  const RecipesScreen({super.key});

  @override
  ConsumerState<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends ConsumerState<RecipesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';
  String _dietFilter = 'All'; // 'All', 'Veg', 'High Protein'

  final List<String> _categories = [
    'All',
    'Chutneys & Sides',
    'Tiffin Items',
    'Infused & Smoothies',
    'Snacks & Savouries',
    'Rice & Pasta',
    'Salads',
    'Custom Clinical Formulations',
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

  List<ClinicalRecipeModel> _filterRecipes(List<ClinicalRecipeModel> source) {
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
        if (_selectedCategory == 'Chutneys & Sides' && !cat.contains('side')) {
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
        if (_selectedCategory == 'Custom Clinical Formulations' &&
            !cat.contains('custom')) {
          return false;
        }
      }

      if (_dietFilter == 'Veg' && r.dietType != 'Veg') return false;
      if (_dietFilter == 'High Protein' && r.protein < 10) return false;

      return true;
    }).toList();
  }

  void _applyFilter() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final sourceRecipes =
        ref.watch(clinicalRecipesProvider).value ?? ClinicalRecipesData.recipes;
    final displayedRecipes = _filterRecipes(sourceRecipes);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor = isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final primaryColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Clinical Recipes & Kitchen',
          style: AppTypography.serifHeading(fontSize: 20, color: textColor),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: () => NoFireBookletsSheet.show(context),
            icon: const Icon(Icons.picture_as_pdf_rounded, size: 16, color: Color(0xFFEF4444)),
            label: Text(
              'No-Fire (3)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Search input
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search 46 clinical recipes, ingredients, calories...',
                    hintStyle: TextStyle(fontSize: 13, color: secondaryTextColor),
                    prefixIcon: Icon(Icons.search_rounded, color: primaryColor),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: surfaceColor,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: borderColor),
                    ),
                  ),
                ),
              ),

              // Categories Horizontal List
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _categories.length,
                  separatorBuilder: (_, index) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final isSel = _selectedCategory == cat;

                    return ChoiceChip(
                      label: Text(cat),
                      selected: isSel,
                      selectedColor: primaryColor,
                      backgroundColor: surfaceColor,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                        color: isSel ? Colors.white : textColor,
                      ),
                      side: BorderSide(color: isSel ? primaryColor : borderColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      onSelected: (val) {
                        setState(() {
                          _selectedCategory = cat;
                          _applyFilter();
                        });
                      },
                    );
                  },
                ),
              ),

              const SizedBox(height: 8),

              // Dietary filters + Count
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _buildDietFilter('All', primaryColor),
                    const SizedBox(width: 6),
                    _buildDietFilter('Veg', const Color(0xFF10B981)),
                    const SizedBox(width: 6),
                    _buildDietFilter('High Protein', Colors.amber[800]!),
                    const Spacer(),
                    Text(
                      '${displayedRecipes.length} recipes',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Recipes list
              Expanded(
                child: displayedRecipes.isEmpty
                    ? Center(
                        child: Text(
                          'No recipes found matching your filter.',
                          style: TextStyle(color: secondaryTextColor),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        physics: const BouncingScrollPhysics(),
                        itemCount: displayedRecipes.length,
                        separatorBuilder: (_, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final recipe = displayedRecipes[index];
                          return _buildRecipeListItem(
                            context: context,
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
        ),
      ),
    );
  }

  Widget _buildDietFilter(String name, Color color) {
    final isSelected = _dietFilter == name;
    return InkWell(
      onTap: () {
        setState(() {
          _dietFilter = name;
          _applyFilter();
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
          name,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? color : Colors.grey[600],
          ),
        ),
      ),
    );
  }

  Widget _buildRecipeListItem({
    required BuildContext context,
    required ClinicalRecipeModel recipe,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            ClinicalRecipeDetailsSheet.show(context, recipe: recipe);
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: recipe.dietColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: recipe.resolvedImage.startsWith('http')
                            ? Image.network(
                                recipe.resolvedImage,
                                width: 54,
                                height: 54,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Icon(
                                  recipe.dietIcon,
                                  color: recipe.dietColor,
                                  size: 24,
                                ),
                              )
                            : Image.asset(
                                recipe.resolvedImage,
                                width: 54,
                                height: 54,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Icon(
                                  recipe.dietIcon,
                                  color: recipe.dietColor,
                                  size: 24,
                                ),
                              ),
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
                                  recipe.name,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  recipe.category,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Portion: ${recipe.portion}',
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryTextColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        color: secondaryTextColor.withValues(alpha: 0.6), size: 20),
                  ],
                ),
                const SizedBox(height: 12),

                // Macros row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.local_fire_department_rounded,
                              size: 13, color: Colors.amber[800]),
                          const SizedBox(width: 3),
                          Text(
                            '${recipe.calories} kcal',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.amber[900],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.fitness_center_rounded,
                              size: 12, color: primaryColor),
                          const SizedBox(width: 3),
                          Text(
                            '${recipe.protein}g P',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${recipe.ingredients.length} measured ingredients',
                      style: TextStyle(
                        fontSize: 11,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
