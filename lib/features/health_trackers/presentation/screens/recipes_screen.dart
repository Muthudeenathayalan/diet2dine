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
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildDietFilter('All', primaryColor),
                            const SizedBox(width: 6),
                            _buildDietFilter('Veg', const Color(0xFF10B981)),
                            const SizedBox(width: 6),
                            _buildDietFilter('High Protein', Colors.amber[800]!),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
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

              // Responsive Recipes Grid View
              Expanded(
                child: displayedRecipes.isEmpty
                    ? Center(
                        child: Text(
                          'No recipes found matching your filter.',
                          style: TextStyle(color: secondaryTextColor),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final crossAxisCount = width >= 960
                              ? 4
                              : (width >= 600 ? 3 : 2);
                          final aspectRatio = width >= 960
                              ? 0.78
                              : (width >= 600 ? 0.72 : 0.60);
                          return GridView.builder(
                            padding: const EdgeInsets.all(16),
                            physics: const BouncingScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: aspectRatio,
                            ),
                            itemCount: displayedRecipes.length,
                            itemBuilder: (context, index) {
                              final recipe = displayedRecipes[index];
                              return _buildRecipeGridCard(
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

  Widget _buildRecipeGridCard({
    required BuildContext context,
    required ClinicalRecipeModel recipe,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    final shortDescription = recipe.subCategory.trim().isNotEmpty
        ? recipe.subCategory.trim()
        : (recipe.tags.isNotEmpty
              ? recipe.tags.take(2).join(' • ')
              : recipe.portion);
    final prepSummary = recipe.preparationSteps.isNotEmpty
        ? '${recipe.preparationSteps.length} prep steps • ${recipe.portion}'
        : recipe.portion;

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            ClinicalRecipeDetailsSheet.show(context, recipe: recipe);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Card Image / Clean Placeholder
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(17),
                ),
                child: SizedBox(
                  height: 112,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        color: recipe.dietColor.withValues(alpha: 0.12),
                        child: recipe.resolvedImage.startsWith('http')
                            ? Image.network(
                                recipe.resolvedImage,
                                fit: BoxFit.cover,
                                cacheWidth: 420,
                                errorBuilder: (context, error, stackTrace) =>
                                    Center(
                                  child: Icon(
                                    recipe.dietIcon,
                                    color: recipe.dietColor,
                                    size: 32,
                                  ),
                                ),
                              )
                            : Image.asset(
                                recipe.resolvedImage,
                                fit: BoxFit.cover,
                                cacheWidth: 420,
                                errorBuilder: (context, error, stackTrace) =>
                                    Center(
                                  child: Icon(
                                    recipe.dietIcon,
                                    color: recipe.dietColor,
                                    size: 32,
                                  ),
                                ),
                              ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.62),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            recipe.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: surfaceColor.withValues(alpha: 0.92),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            recipe.dietIcon,
                            size: 13,
                            color: recipe.dietColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.cleanTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          height: 1.25,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        shortDescription,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: secondaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        prepSummary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: primaryColor,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${recipe.calories} kcal',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.amber[900],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${recipe.protein}g P',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
