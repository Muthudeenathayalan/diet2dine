import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../data/clinical_recipes_data.dart';
import '../../models/clinical_recipe_model.dart';
import '../../repositories/recipe_repository.dart';
import '../widgets/clinical_recipe_details_sheet.dart';

class AdminFoodLibraryScreen extends ConsumerStatefulWidget {
  const AdminFoodLibraryScreen({super.key});

  @override
  ConsumerState<AdminFoodLibraryScreen> createState() =>
      _AdminFoodLibraryScreenState();
}

class _AdminFoodLibraryScreenState
    extends ConsumerState<AdminFoodLibraryScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedCategory = 'All';
  String _selectedDiet = 'All';

  final List<String> _categories = [
    'All',
    'Infused-Detox water- Smoothies',
    'Chutneys',
    'Idli Dosa Batters',
    'South Indian',
    'Snacks & Sides',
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

  List<ClinicalRecipeModel> _filterRecipes(List<ClinicalRecipeModel> all) {
    final query = _searchController.text.trim().toLowerCase();
    return all.where((r) {
      final matchesQuery = query.isEmpty ||
          r.name.toLowerCase().contains(query) ||
          r.category.toLowerCase().contains(query) ||
          r.ingredients.any((i) => i.toLowerCase().contains(query)) ||
          r.tags.any((t) => t.toLowerCase().contains(query));

      final matchesCategory = _selectedCategory == 'All' ||
          r.category.toLowerCase().contains(_selectedCategory.toLowerCase());

      final matchesDiet = _selectedDiet == 'All' ||
          r.dietType.toLowerCase() == _selectedDiet.toLowerCase();

      return matchesQuery && matchesCategory && matchesDiet;
    }).toList();
  }

  void _applyFilter() {
    if (mounted) setState(() {});
  }

  void _showAddFoodDialog() {
    final nameCtrl = TextEditingController();
    final portionCtrl = TextEditingController(text: '1 serving');
    final calCtrl = TextEditingController(text: '250');
    final proCtrl = TextEditingController(text: '10');
    final carbCtrl = TextEditingController(text: '35');
    final fatCtrl = TextEditingController(text: '6');
    final fiberCtrl = TextEditingController(text: '4');
    final ingCtrl = TextEditingController();
    String dietType = 'Veg';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            'Add Clinical Recipe to Library',
            style: AppTypography.serifHeading(fontSize: 20),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Recipe / Dish Name',
                    hintText: 'e.g. Sprouted Moong Dal Salad',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: portionCtrl,
                        decoration: const InputDecoration(labelText: 'Portion'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: dietType,
                        decoration: const InputDecoration(labelText: 'Diet Type'),
                        items: ['Veg', 'Non-Veg', 'Eggetarian']
                            .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => dietType = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: calCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Calories (kcal)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: proCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Protein (g)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: carbCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Carbs (g)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: fatCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Fat (g)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: fiberCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Fiber (g)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ingCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Ingredients (comma separated)',
                    hintText: 'Moong sprouts, cucumber, lemon, salt',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isNotEmpty) {
                  final newRecipe = ClinicalRecipeModel(
                    id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                    name: nameCtrl.text.trim(),
                    category: 'Custom Clinical Formulations',
                    subCategory: 'Dietitian Custom Addition',
                    dietType: dietType,
                    calories: int.tryParse(calCtrl.text.trim()) ?? 250,
                    protein: double.tryParse(proCtrl.text.trim()) ?? 10.0,
                    carbs: double.tryParse(carbCtrl.text.trim()) ?? 35.0,
                    fat: double.tryParse(fatCtrl.text.trim()) ?? 6.0,
                    fiber: double.tryParse(fiberCtrl.text.trim()) ?? 4.0,
                    portion: portionCtrl.text.trim(),
                    mealSlots: const ['breakfast', 'lunch', 'dinner', 'snacks'],
                    ingredients: ingCtrl.text
                        .split(',')
                        .map((s) => s.trim())
                        .where((s) => s.isNotEmpty)
                        .toList(),
                    preparationSteps: const ['Prepared per dietitian formulation protocol.'],
                    tags: [dietType, 'Clinical Recipe'],
                  );

                  final uid = ref.read(authStateProvider).value?.uid;
                  await ref
                      .read(recipeRepositoryProvider)
                      .saveRecipe(newRecipe, updatedBy: uid);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Saved "${newRecipe.name}" to Cloud Clinical Library.',
                        ),
                        backgroundColor: AppColors.primary,
                      ),
                    );
                  }
                }
              },
              child: const Text('Save to Library'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allRecipes =
        ref.watch(clinicalRecipesProvider).value ?? ClinicalRecipesData.recipes;
    final filteredRecipes = _filterRecipes(allRecipes);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Title & Add Button Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Clinical Recipe & Food Library',
                            style: AppTypography.serifHeading(
                              fontSize: 26,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Clinician-formulated recipes with authentic South Indian & clinical macro breakdowns.',
                            style: AppTypography.caption(
                              fontSize: 14,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _showAddFoodDialog,
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: const Text(
                          'Add Custom Recipe',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Search Bar
                  Container(
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                      boxShadow: AppColors.cardShadow,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText:
                            'Search recipes, ingredients, nutrients (e.g. Idli, Fenugreek, High Protein)...',
                        hintStyle: TextStyle(color: secondaryTextColor, fontSize: 14),
                        icon: const Icon(Icons.search_rounded, color: AppColors.primary),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  _applyFilter();
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Category Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ..._categories.map((cat) {
                          final isSelected = _selectedCategory == cat;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(cat),
                              selected: isSelected,
                              onSelected: (_) {
                                setState(() {
                                  _selectedCategory = cat;
                                  _applyFilter();
                                });
                              },
                              selectedColor:
                                  AppColors.primary.withValues(alpha: 0.15),
                              checkmarkColor: AppColors.primary,
                              labelStyle: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected ? AppColors.primary : textColor,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color: isSelected
                                      ? AppColors.primary
                                      : borderColor,
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(width: 8),
                        // Diet Type Filter
                        ...['All', 'Veg', 'Non-Veg'].map((diet) {
                          final isSelected = _selectedDiet == diet;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(diet == 'All' ? 'All Diets' : diet),
                              selected: isSelected,
                              onSelected: (_) {
                                setState(() {
                                  _selectedDiet = diet;
                                  _applyFilter();
                                });
                              },
                              selectedColor:
                                  const Color(0xFF10B981).withValues(alpha: 0.15),
                              checkmarkColor: const Color(0xFF10B981),
                              labelStyle: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? const Color(0xFF059669)
                                    : textColor,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color: isSelected
                                      ? const Color(0xFF10B981)
                                      : borderColor,
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Results Counter
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Showing ${filteredRecipes.length} of ${allRecipes.length} clinical formulations',
                        style: AppTypography.caption(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: secondaryTextColor,
                        ),
                      ),
                      Text(
                        'Tap any recipe to inspect full clinical protocol',
                        style: AppTypography.caption(
                          fontSize: 12,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Recipes Grid / List
                  if (filteredRecipes.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(40),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.search_off_rounded,
                              size: 48, color: secondaryTextColor),
                          const SizedBox(height: 12),
                          Text(
                            'No clinical recipes matched your criteria.',
                            style: AppTypography.title(fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Try clearing the filters or adding a custom formulation.',
                            style: AppTypography.caption(fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  else
                    ...filteredRecipes.map((recipe) {
                      final isVeg = recipe.dietType == 'Veg';
                      final dietColor = isVeg
                          ? const Color(0xFF10B981)
                          : const Color(0xFFDC2626);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor, width: 1.1),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                  alpha: isDark ? 0.2 : 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              ClinicalRecipeDetailsSheet.show(
                                context,
                                recipe: recipe,
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Leading Dish Photography Thumbnail
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      width: 64,
                                      height: 64,
                                      decoration: BoxDecoration(
                                        color: dietColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: dietColor.withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: recipe.resolvedImage.startsWith('http')
                                          ? Image.network(
                                              recipe.resolvedImage,
                                              width: 64,
                                              height: 64,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) => Center(
                                                child: Icon(
                                                  Icons.restaurant_rounded,
                                                  color: dietColor,
                                                  size: 28,
                                                ),
                                              ),
                                            )
                                          : Image.asset(
                                              recipe.resolvedImage,
                                              width: 64,
                                              height: 64,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) => Center(
                                                child: Icon(
                                                  Icons.restaurant_rounded,
                                                  color: dietColor,
                                                  size: 28,
                                                ),
                                              ),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),

                                  // Center Recipe Details
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                recipe.cleanTitle,
                                                style: AppTypography.title(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: textColor,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: dietColor.withValues(
                                                    alpha: 0.1),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                recipe.dietType,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: dietColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Category: ${recipe.category} • Portion: ${recipe.portion}',
                                          style: AppTypography.caption(
                                            fontSize: 12,
                                            color: secondaryTextColor,
                                          ),
                                        ),
                                        const SizedBox(height: 10),

                                        // Macro Nutritional Badges
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            _buildMacroPill(
                                              '${recipe.calories} kcal',
                                              const Color(0xFFEA580C),
                                              isDark,
                                            ),
                                            _buildMacroPill(
                                              '${recipe.protein}g Protein',
                                              const Color(0xFF2563EB),
                                              isDark,
                                            ),
                                            _buildMacroPill(
                                              '${recipe.carbs}g Carbs',
                                              const Color(0xFFD97706),
                                              isDark,
                                            ),
                                            _buildMacroPill(
                                              '${recipe.fiber}g Fiber',
                                              const Color(0xFF059669),
                                              isDark,
                                            ),
                                            _buildMacroPill(
                                              '${recipe.fat}g Fat',
                                              const Color(0xFF7C3AED),
                                              isDark,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),

                                  // Trailing Actions
                                  if (recipe.id.startsWith('custom_'))
                                    IconButton(
                                      tooltip: 'Delete custom recipe',
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppColors.error,
                                        size: 20,
                                      ),
                                      onPressed: () async {
                                        await ref
                                            .read(recipeRepositoryProvider)
                                            .deleteRecipe(recipe.id);
                                      },
                                    ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: secondaryTextColor,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMacroPill(String label, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isDark ? color.withValues(alpha: 0.9) : color,
        ),
      ),
    );
  }
}
