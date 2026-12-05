import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nourish/core/theme/admin_colors.dart';
import 'package:nourish/core/theme/app_typography.dart';
import 'package:nourish/core/widgets/nourish_button.dart';
import 'package:nourish/core/widgets/nourish_card.dart';
import 'package:nourish/core/widgets/nourish_text_field.dart';
import 'package:nourish/features/auth/controllers/auth_controller.dart';
import 'package:nourish/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:nourish/features/diet_plans/models/diet_plan_model.dart';
import 'package:nourish/features/diet_plans/models/meal_model.dart';
import 'package:nourish/features/diet_plans/models/recipe_library_model.dart';
import 'package:nourish/features/diet_plans/models/clinical_recipe_model.dart';
import 'package:nourish/features/diet_plans/repositories/recipe_repository.dart';
import 'package:nourish/features/diet_plans/controllers/patient_schedule_controller.dart';
import 'package:nourish/features/diet_plans/presentation/widgets/admin_document_upload_sheet.dart';
import 'package:nourish/features/diet_plans/services/clinical_document_parser_service.dart';
import 'package:nourish/features/meals/presentation/widgets/meal_card.dart';

class AdminDietPlanEditorScreen extends ConsumerStatefulWidget {
  final String targetUserId;
  final String targetUserName;
  final String? existingPlanId;
  final ParsedClinicalPlan? initialParsedPlan;

  const AdminDietPlanEditorScreen({
    super.key,
    required this.targetUserId,
    required this.targetUserName,
    this.existingPlanId,
    this.initialParsedPlan,
  });

  @override
  ConsumerState<AdminDietPlanEditorScreen> createState() =>
      _AdminDietPlanEditorScreenState();
}

class _AdminDietPlanEditorScreenState
    extends ConsumerState<AdminDietPlanEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();

  List<MealModel> _meals = [];
  bool _isLoading = true;
  bool _isPreviewMode = false;
  int _planVersion = 1;

  @override
  void initState() {
    super.initState();
    _loadExistingOrDefaults();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingOrDefaults() async {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    _startDateController.text = todayStr;

    if (widget.initialParsedPlan != null) {
      final parsed = widget.initialParsedPlan!;
      _titleController.text = parsed.planTitle;
      _notesController.text = parsed.clinicalGuidelines;
      if (parsed.dateRange != null && parsed.dateRange!.isNotEmpty) {
        final parts = parsed.dateRange!.split('-');
        if (parts.isNotEmpty) _startDateController.text = parts[0].trim();
        if (parts.length > 1) _endDateController.text = parts[1].trim();
      }
      _meals = List.from(parsed.meals);
      for (final slot in parsed.circadianSlots) {
        ref.read(patientScheduleProvider.notifier).updateSlotTime(
              slot.slotId,
              slot.toTimeOfDay(),
            );
      }
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }

    if (widget.existingPlanId != null) {
      final repo = ref.read(dietPlanRepositoryProvider);
      final existing = await repo.getPlanById(widget.existingPlanId!);
      if (existing != null && mounted) {
        setState(() {
          _titleController.text = '${existing.title} (Revised)';
          _notesController.text = existing.notes;
          _startDateController.text = existing.effectiveStartDate;
          _endDateController.text = existing.effectiveEndDate ?? '';
          _planVersion = existing.version + 1;
          _meals = List.from(existing.meals);
          _isLoading = false;
        });
        return;
      }
    }

    // Default template with breakfast, lunch, snack, and dinner with photos
    _titleController.text = 'Personalized Nutrition & Metabolic Care Plan';
    _notesController.text =
        'Take gentle sips of warm water before eating. Keep sodium light and eat in a restful posture.';

    _meals = [
      const MealModel(
        mealId: 'breakfast',
        name: 'Idli with sambar',
        mealType: 'breakfast',
        time: '08:30 AM',
        portion: '2 steamed idlis with 1 cup sambar & 1 tbsp mint chutney',
        description:
            'Fermented steamed rice & lentil cakes with drumstick and pumpkin sambar.',
        instructions:
            'Serve warm. Take gentle sips of warm water before eating.',
        imageUrl:
            'https://images.unsplash.com/photo-1589301760014-d929f3979dbc?auto=format&fit=crop&w=800&q=80',
        order: 0,
      ),
      const MealModel(
        mealId: 'lunch',
        name: 'Simmered Yellow Moong Dal with Wilted Greens',
        mealType: 'lunch',
        time: '12:45 PM',
        portion: '1 cup dal (250g) + 1/2 cup soft brown rice + cucumber salad',
        description:
            'Gentle yellow lentils cooked with ginger, cumin, and tender spinach leaves.',
        instructions:
            'Eat in a peaceful environment. Rest upright for 15 minutes after.',
        imageUrl:
            'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=800&q=80',
        order: 1,
      ),
      const MealModel(
        mealId: 'snack',
        name: 'Probiotic Greek Yogurt with Crushed Walnuts',
        mealType: 'snack',
        time: '04:30 PM',
        portion: '1 cup (180g) with 4 walnut halves & roasted flaxseeds',
        description:
            'Protein-rich creamy Greek yogurt topped with crunchy California walnuts and flaxseeds.',
        instructions:
            'Mid-afternoon snack to maintain cognitive stamina and digestive gut flora.',
        imageUrl:
            'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=800&q=80',
        order: 2,
      ),
      const MealModel(
        mealId: 'dinner',
        name: 'Methi Thepla with Cucumber Mint Raita',
        mealType: 'dinner',
        time: '07:30 PM',
        portion: '2 soft multigrain theplas + 1/2 cup fresh raita',
        description:
            'Whole wheat flatbread infused with fresh fenugreek (methi) and ajwain, paired with raita.',
        instructions:
            'Light and soothing before bedtime. Enjoy at least 2 hours before sleep.',
        imageUrl:
            'https://images.unsplash.com/photo-1626777552726-4a6b54c97e46?auto=format&fit=crop&w=800&q=80',
        order: 3,
      ),
    ];

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _openRecipeLibraryDialog() {
    final cloudRecipes =
        ref.read(clinicalRecipesProvider).value ?? const <ClinicalRecipeModel>[];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.88,
        child: Container(
          decoration: const BoxDecoration(
            color: AdminColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.menu_book,
                          color: AdminColors.primary,
                          size: 24,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Food & Recipe Library (${FoodRecipeLibrary.items.length + cloudRecipes.length})',
                          style: AppTypography.serifHeading(fontSize: 22),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: FoodRecipeLibrary.items.length + cloudRecipes.length,
                  itemBuilder: (context, index) {
                    if (index < FoodRecipeLibrary.items.length) {
                      final item = FoodRecipeLibrary.items[index];
                      return _buildLibraryItemCard(
                        ctx: ctx,
                        title: item.name,
                        mealType: item.mealType,
                        calories: item.calories,
                        portion: item.defaultPortion,
                        imageUrl: item.imageUrl,
                        onAdd: () {
                          _addMealFromRecipe(item);
                          Navigator.of(ctx).pop();
                        },
                      );
                    }
                    final recipe =
                        cloudRecipes[index - FoodRecipeLibrary.items.length];
                    return _buildLibraryItemCard(
                      ctx: ctx,
                      title: recipe.cleanTitle,
                      mealType: recipe.mealSlots.isNotEmpty
                          ? recipe.mealSlots.first
                          : 'custom',
                      calories: recipe.calories,
                      portion: recipe.portion,
                      imageUrl: recipe.resolvedImage,
                      onAdd: () {
                        _addMealFromClinicalRecipe(recipe);
                        Navigator.of(ctx).pop();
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

  Widget _buildLibraryItemCard({
    required BuildContext ctx,
    required String title,
    required String mealType,
    required int calories,
    required String portion,
    required String imageUrl,
    required VoidCallback onAdd,
  }) {
    return NourishCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: imageUrl.startsWith('http')
                ? Image.network(
                    imageUrl,
                    width: 84,
                    height: 84,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 84,
                      height: 84,
                      color: AdminColors.peachSurface,
                      child: const Icon(Icons.restaurant, color: AdminColors.primary),
                    ),
                  )
                : Image.asset(
                    imageUrl,
                    width: 84,
                    height: 84,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 84,
                      height: 84,
                      color: AdminColors.peachSurface,
                      child: const Icon(Icons.restaurant, color: AdminColors.primary),
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AdminColors.peachSurface,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        mealType.toUpperCase(),
                        style: AppTypography.caption(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AdminColors.primary,
                        ),
                      ),
                    ),
                    Text(
                      '$calories kcal',
                      style: AppTypography.caption(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(title, style: AppTypography.title(fontSize: 16)),
                const SizedBox(height: 4),
                Text(
                  'Standard Portion: $portion',
                  style: AppTypography.caption(
                    fontSize: 13,
                    color: AdminColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                    ),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add to Plan', style: TextStyle(fontSize: 13)),
                    onPressed: onAdd,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _addMealFromClinicalRecipe(ClinicalRecipeModel recipe) {
    final slotType = recipe.mealSlots.isNotEmpty ? recipe.mealSlots.first : 'custom';
    String suggestedTime = '12:00 PM';
    if (slotType.contains('breakfast')) suggestedTime = '08:30 AM';
    if (slotType.contains('lunch')) suggestedTime = '12:45 PM';
    if (slotType.contains('snack')) suggestedTime = '04:30 PM';
    if (slotType.contains('dinner')) suggestedTime = '07:30 PM';

    setState(() {
      _meals.add(
        MealModel(
          mealId: 'meal_${recipe.id}_${DateTime.now().millisecondsSinceEpoch}',
          name: recipe.cleanTitle,
          mealType: slotType,
          time: suggestedTime,
          portion: recipe.portion,
          description: recipe.ingredients.join(', '),
          instructions: recipe.preparationSteps.isNotEmpty
              ? recipe.preparationSteps.join(' ')
              : 'Prepare fresh per clinical protocol.',
          imageUrl: recipe.resolvedImage,
          order: _meals.length,
          calories: recipe.calories,
          proteinGrams: recipe.protein,
          carbsGrams: recipe.carbs,
          fatsGrams: recipe.fat,
        ),
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added "${recipe.cleanTitle}" with macro nutrition.'),
        backgroundColor: AdminColors.primary,
      ),
    );
  }

  void _addMealFromRecipe(FoodRecipeItem recipe) {
    setState(() {
      final nextOrder = _meals.length;
      String suggestedTime = '12:00 PM';
      if (recipe.mealType == 'breakfast') suggestedTime = '08:30 AM';
      if (recipe.mealType == 'lunch') suggestedTime = '12:45 PM';
      if (recipe.mealType == 'snack') suggestedTime = '04:30 PM';
      if (recipe.mealType == 'dinner') suggestedTime = '07:30 PM';

      _meals.add(
        MealModel(
          mealId: 'meal_${recipe.id}_${DateTime.now().millisecondsSinceEpoch}',
          name: recipe.name,
          mealType: recipe.mealType,
          time: suggestedTime,
          portion: recipe.defaultPortion,
          description: recipe.ingredients.join(', '),
          instructions: '${recipe.preparationNotes} ${recipe.dietitianNotes}',
          imageUrl: recipe.imageUrl,
          order: nextOrder,
          calories: recipe.calories,
        ),
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added "${recipe.name}" from library with photo and recipe details.',
        ),
        backgroundColor: AdminColors.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _addBlankMeal() {
    setState(() {
      final nextOrder = _meals.length;
      _meals.add(
        MealModel(
          mealId: 'meal_${DateTime.now().millisecondsSinceEpoch}',
          name: 'Custom Nourishing Meal',
          mealType: 'custom',
          time: '04:00 PM',
          portion: '1 serving',
          description:
              'Nutritious balanced meal tailored to patient health profile.',
          instructions: 'Serve warm and chew mindfully.',
          order: nextOrder,
        ),
      );
    });
  }

  void _removeMeal(int index) {
    if (_meals.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A diet plan must contain at least one meal.'),
          backgroundColor: AdminColors.error,
        ),
      );
      return;
    }
    setState(() {
      _meals.removeAt(index);
    });
  }

  void _applyDrKayalSchedulePreset() {
    ref.read(patientScheduleProvider.notifier).loadDrKayalPreset();
    setState(() {
      for (int i = 0; i < _meals.length; i++) {
        final slotType = _meals[i].mealType.toLowerCase();
        if (slotType.contains('breakfast')) {
          _meals[i] = _meals[i].copyWith(time: '11:00 AM');
        } else if (slotType.contains('lunch')) {
          _meals[i] = _meals[i].copyWith(time: '03:00 PM');
        } else if (slotType.contains('snack') || slotType.contains('tea') || slotType.contains('coffee')) {
          _meals[i] = _meals[i].copyWith(time: '05:00 PM');
        } else if (slotType.contains('dinner')) {
          _meals[i] = _meals[i].copyWith(time: '07:45 PM');
        }
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Applied Rumetha Rhythm (11:00 AM Breakfast • 3:00 PM Lunch • 7:45 PM Dinner)'),
        backgroundColor: AdminColors.primary,
      ),
    );
  }

  void _applyStandardSchedulePreset() {
    ref.read(patientScheduleProvider.notifier).loadStandardPreset();
    setState(() {
      for (int i = 0; i < _meals.length; i++) {
        final slotType = _meals[i].mealType.toLowerCase();
        if (slotType.contains('breakfast')) {
          _meals[i] = _meals[i].copyWith(time: '08:30 AM');
        } else if (slotType.contains('lunch')) {
          _meals[i] = _meals[i].copyWith(time: '01:00 PM');
        } else if (slotType.contains('snack') || slotType.contains('tea')) {
          _meals[i] = _meals[i].copyWith(time: '04:30 PM');
        } else if (slotType.contains('dinner')) {
          _meals[i] = _meals[i].copyWith(time: '08:00 PM');
        }
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Applied Standard Schedule (8:30 AM Breakfast • 1:00 PM Lunch • 8:00 PM Dinner)'),
        backgroundColor: AdminColors.primary,
      ),
    );
  }

  void _loadPcosTemplate() {
    setState(() {
      _titleController.text = 'PCOS Hormone Balance & Low-GI Protocol';
      _notesController.text =
          'Anti-inflammatory nutrition. Seed cycling with breakfast (flax/pumpkin). Low glycemic load and cinnamon infused herbal drinks.';
      _meals = [
        const MealModel(
          mealId: 'breakfast',
          name: 'Steel-Cut Oats with Berries & Seed Matrix',
          mealType: 'breakfast',
          time: '08:30 AM',
          portion: '1 bowl oats (180g) + 1 tbsp chia & pumpkin seeds',
          description: 'Complex prebiotic oats simmered with almond milk and Ceylon cinnamon.',
          instructions: 'Eat in peaceful awareness. Drink 250ml warm water 20 mins before.',
          imageUrl: 'https://images.unsplash.com/photo-1517673132405-a56a62b18caf?auto=format&fit=crop&w=800&q=80',
          order: 0,
        ),
        const MealModel(
          mealId: 'lunch',
          name: 'Sprouted Moong Salad & Herbed Quinoa Bowl',
          mealType: 'lunch',
          time: '01:00 PM',
          portion: '1 cup sprouted moong + 1/2 cup cooked quinoa + lemon drizzle',
          description: 'High-fiber, mineral-dense bowl with diced bell peppers and steamed greens.',
          instructions: 'Chew slowly to assist digestive absorption.',
          imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=800&q=80',
          order: 1,
        ),
        const MealModel(
          mealId: 'snack',
          name: 'Roasted Spiced Chickpeas & Herbal Chamomile Tea',
          mealType: 'snack',
          time: '04:30 PM',
          portion: '1 small katori (50g) + 1 warm cup herbal tea',
          description: 'Crunchy dry-roasted chickpeas spiced with cumin and rock salt.',
          instructions: 'Stabilizes afternoon blood glucose and prevents sugar cravings.',
          imageUrl: 'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=800&q=80',
          order: 2,
        ),
        const MealModel(
          mealId: 'dinner',
          name: 'Tofu & Vegetable Stir-Fry with Clear Moong Soup',
          mealType: 'dinner',
          time: '07:45 PM',
          portion: '120g sautéed organic tofu + 1 bowl clear vegetable broth',
          description: 'Light, plant-protein dinner supporting insulin sensitivity overnight.',
          instructions: 'Finish min 2.5 hours prior to bedtime.',
          imageUrl: 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=800&q=80',
          order: 3,
        ),
      ];
    });
    _applyStandardSchedulePreset();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Loaded PCOS Hormone Balance & Low-GI Clinical Template!'),
        backgroundColor: AdminColors.primary,
      ),
    );
  }

  void _loadThyroidTemplate() {
    setState(() {
      _titleController.text = 'Thyroid Care & Metabolic Caloric Deficit Plan';
      _notesController.text =
          'Selenium & zinc optimized. Brassicas always cooked (no raw cabbage/kale). Controlled 1,400 kcal deficit.';
      _meals = [
        const MealModel(
          mealId: 'breakfast',
          name: 'Vegetable Upma with Sautéed Paneer Cubes',
          mealType: 'breakfast',
          time: '08:30 AM',
          portion: '1 cup semolina upma + 60g grilled low-fat paneer',
          description: 'Warm, satisfying breakfast providing sustained energy and selenium.',
          instructions: 'Take prescribed thyroid medication on an empty stomach with plain water at least 45 mins before this meal.',
          imageUrl: 'https://images.unsplash.com/photo-1589301760014-d929f3979dbc?auto=format&fit=crop&w=800&q=80',
          order: 0,
        ),
        const MealModel(
          mealId: 'lunch',
          name: 'Yellow Dal Tadka with 2 Phulkas & Cooked Bottle Gourd',
          mealType: 'lunch',
          time: '01:00 PM',
          portion: '1 katori dal + 2 small soft rotis + 1 katori cooked lauki',
          description: 'Easy-to-digest legumes and non-goitrogenic gourd curry.',
          instructions: 'Avoid icy drinks; prefer lukewarm water.',
          imageUrl: 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=800&q=80',
          order: 1,
        ),
        const MealModel(
          mealId: 'snack',
          name: 'Walnut & Brazil Nut Fuel with Lemon Infusion',
          mealType: 'snack',
          time: '04:30 PM',
          portion: '2 Brazil nuts (natural selenium) + 3 walnut halves',
          description: 'Rich in healthy fatty acids and essential trace minerals.',
          instructions: 'Chew thoroughly.',
          imageUrl: 'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=800&q=80',
          order: 2,
        ),
        const MealModel(
          mealId: 'dinner',
          name: 'Steamed Methi Khichdi with Roasted Papad',
          mealType: 'dinner',
          time: '07:30 PM',
          portion: '1 medium bowl (220g) khichdi + 1 dry roasted papad',
          description: 'Soothing Ayurvedic combination of rice, moong dal, and fenugreek.',
          instructions: 'Warm and comforting. Complete at least 2 hours before bed.',
          imageUrl: 'https://images.unsplash.com/photo-1626777552726-4a6b54c97e46?auto=format&fit=crop&w=800&q=80',
          order: 3,
        ),
      ];
    });
    _applyStandardSchedulePreset();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Loaded Thyroid & Metabolic Caloric Deficit Template!'),
        backgroundColor: AdminColors.primary,
      ),
    );
  }

  void _loadHighProteinTemplate() {
    setState(() {
      _titleController.text = 'High-Protein Vegetarian Vitality Plan (75g+ Protein)';
      _notesController.text =
          'Complete plant protein pairing. Soya, paneer, sprouts, and lentils distribute 18-22g protein per meal.';
      _meals = [
        const MealModel(
          mealId: 'breakfast',
          name: 'Spiced Paneer Bhurji with 2 Ragi Rotis',
          mealType: 'breakfast',
          time: '08:30 AM',
          portion: '100g fresh paneer bhurji with 2 ragi flatbreads',
          description: 'High calcium and protein start with low-GI finger millet.',
          instructions: 'Drink warm water with pinch of jeera beforehand.',
          imageUrl: 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=800&q=80',
          order: 0,
        ),
        const MealModel(
          mealId: 'lunch',
          name: 'Soya Chunks Pulao with Mixed Dal & Cucumber Salad',
          mealType: 'lunch',
          time: '01:00 PM',
          portion: '1 bowl soya pulao (50g soya chunks) + 1 katori dal',
          description: 'Dense vegetarian protein source providing complete amino acid profile.',
          instructions: 'Rest seated for 10 minutes post meal.',
          imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=800&q=80',
          order: 1,
        ),
        const MealModel(
          mealId: 'snack',
          name: 'Sprouted Chana & Peanut Chaat with Lime',
          mealType: 'snack',
          time: '05:00 PM',
          portion: '1 bowl (120g) sprouted black chana + roasted peanuts',
          description: 'Fiber and protein packed afternoon snack with vitamin C boost.',
          instructions: 'Lightly seasoned with black salt and lemon.',
          imageUrl: 'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=800&q=80',
          order: 2,
        ),
        const MealModel(
          mealId: 'dinner',
          name: 'Grilled Tofu Steak with Palak Dal & Warm Soup',
          mealType: 'dinner',
          time: '08:00 PM',
          portion: '120g seasoned tofu + 1 cup spinach dal',
          description: 'Clean lean dinner providing 22g protein for overnight muscle repair.',
          instructions: 'Eat mindfully without distraction.',
          imageUrl: 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=800&q=80',
          order: 3,
        ),
      ];
    });
    _applyStandardSchedulePreset();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Loaded High-Protein Vegetarian Vitality Template!'),
        backgroundColor: AdminColors.primary,
      ),
    );
  }

  void _openDocumentUploadSheet() {
    AdminDocumentUploadSheet.show(
      context,
      onPlanParsedAndApproved: (plan) {
        setState(() {
          _titleController.text = plan.planTitle;
          _notesController.text = plan.clinicalGuidelines;
          if (plan.dateRange != null && plan.dateRange!.isNotEmpty) {
            final parts = plan.dateRange!.split('-');
            if (parts.isNotEmpty) _startDateController.text = parts[0].trim();
            if (parts.length > 1) _endDateController.text = parts[1].trim();
          }
          _meals = List.from(plan.meals);
        });

        // Synchronize Circadian Schedule slots
        for (final slot in plan.circadianSlots) {
          ref.read(patientScheduleProvider.notifier).updateSlotTime(
                slot.slotId,
                slot.toTimeOfDay(),
              );
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '🎉 Auto-assigned ${plan.meals.length} meals from "${plan.fileName}" for ${plan.patientName}! Review each meal and publish.',
            ),
            backgroundColor: AdminColors.primary,
            duration: const Duration(seconds: 4),
          ),
        );
      },
    );
  }

  TimeOfDay _parseTimeOfDay(String timeStr) {
    try {
      final clean = timeStr.trim().toUpperCase();
      final dt = DateFormat('hh:mm a').parse(clean);
      return TimeOfDay(hour: dt.hour, minute: dt.minute);
    } catch (_) {
      try {
        final dt = DateFormat('h:mm a').parse(timeStr.trim().toUpperCase());
        return TimeOfDay(hour: dt.hour, minute: dt.minute);
      } catch (_) {
        return const TimeOfDay(hour: 12, minute: 0);
      }
    }
  }

  Future<void> _saveDraft() async {
    if (!_formKey.currentState!.validate()) return;
    final adminUid = ref.read(authStateProvider).value?.uid ?? '';
    final draftPlan = DietPlanModel(
      planId: 'draft_${widget.targetUserId}_${DateTime.now().millisecondsSinceEpoch}',
      userId: widget.targetUserId,
      title: _titleController.text.trim(),
      notes: _notesController.text.trim(),
      version: _planVersion,
      effectiveStartDate: _startDateController.text.trim(),
      effectiveEndDate: _endDateController.text.trim().isEmpty
          ? null
          : _endDateController.text.trim(),
      status: 'draft',
      meals: _meals,
      publishedBy: adminUid,
    );

    final ok = await ref
        .read(dietPlanControllerProvider.notifier)
        .saveDraft(draftPlan);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Draft saved safely for ${widget.targetUserName}.'
                : 'Could not save draft. Check permissions.',
          ),
          backgroundColor: ok ? AdminColors.primary : AdminColors.error,
        ),
      );
    }
  }

  Future<void> _publishPlan() async {
    if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
      return;
    }
    if (_meals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one meal before publishing this plan.'),
          backgroundColor: AdminColors.error,
        ),
      );
      return;
    }
    final adminUid = ref.read(authStateProvider).value?.uid ??
        ref.read(currentUserModelProvider).value?.uid;
    if (adminUid == null || adminUid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to verify clinician session. Please sign in again.'),
          backgroundColor: AdminColors.error,
        ),
      );
      return;
    }

    final planId = 'plan_${widget.targetUserId}_v$_planVersion';
    final plan = DietPlanModel(
      planId: planId,
      userId: widget.targetUserId,
      title: _titleController.text.trim().isNotEmpty
          ? _titleController.text.trim()
          : 'Personalized Clinical Nutrition Plan',
      notes: _notesController.text.trim(),
      version: _planVersion,
      effectiveStartDate: _startDateController.text.trim(),
      effectiveEndDate: _endDateController.text.trim().isEmpty
          ? null
          : _endDateController.text.trim(),
      status: 'published',
      meals: _meals,
      publishedAt: DateTime.now(),
      publishedBy: adminUid,
    );

    final res = await ref
        .read(dietPlanControllerProvider.notifier)
        .publish(plan: plan, adminId: adminUid);

    if (!mounted) return;
    if (res != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Diet plan published for ${widget.targetUserName}!',
          ),
          backgroundColor: AdminColors.primary,
        ),
      );
      context.pop();
    } else {
      final err = ref.read(dietPlanControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to publish diet plan: ${err ?? "Please verify connection and permissions."}',
          ),
          backgroundColor: AdminColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AdminColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AdminColors.primary),
        ),
      );
    }

    final isControllerLoading = ref.watch(dietPlanControllerProvider).isLoading;

    return Scaffold(
      backgroundColor: AdminColors.background,
      appBar: AppBar(
        title: Text('Diet Plan Builder • ${widget.targetUserName}'),
        actions: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.peachSurface,
              foregroundColor: AdminColors.primary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            icon: const Icon(Icons.upload_file_rounded, size: 18),
            label: const Text('Upload File'),
            onPressed: _openDocumentUploadSheet,
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: AdminColors.primary),
            icon: Icon(
              _isPreviewMode ? Icons.edit_note : Icons.visibility_outlined,
            ),
            label: Text(_isPreviewMode ? 'Edit Plan' : 'Patient Preview'),
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              setState(() => _isPreviewMode = !_isPreviewMode);
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: _isPreviewMode
                  ? _buildPreview()
                  : _buildEditor(isControllerLoading),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEditor(bool isControllerLoading) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ⚡ Clinical Document Intake & Auto-Assign Card
          NourishCard(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AdminColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.upload_file_rounded,
                    color: AdminColors.primary,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Upload Clinical Document / File',
                            style: AppTypography.title(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'AUTO-ASSIGN',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF10B981),
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Upload doctor notes, DOCX diet charts, or assessment files. Automatically fills patient details, meal timings, and combos.',
                        style: AppTypography.caption(
                          fontSize: 12,
                          color: AdminColors.secondaryTextLight,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _openDocumentUploadSheet,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                      label: const Text(
                        'Upload File',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        final sample =
                            ClinicalDocumentParserService.getDrKayalClinicalSample();
                        setState(() {
                          _titleController.text = sample.planTitle;
                          _notesController.text = sample.clinicalGuidelines;
                          _meals = List.from(sample.meals);
                        });
                        for (final slot in sample.circadianSlots) {
                          ref
                              .read(patientScheduleProvider.notifier)
                              .updateSlotTime(
                                slot.slotId,
                                slot.toTimeOfDay(),
                              );
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Loaded & auto-assigned Rumetha clinical diet plan (8 meals)!',
                            ),
                            backgroundColor: AdminColors.primary,
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AdminColors.primary,
                        side: const BorderSide(color: AdminColors.borderLight),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Rumetha Demo',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 1-Click Clinical Presets Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFFD97706).withValues(alpha: 0.35),
                width: 1.2,
              ),
              boxShadow: AdminColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD97706).withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: Color(0xFFD97706),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '1-Click Clinical Plan Presets',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Instantly populate recipes, portion guidelines & circadian timings.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AdminColors.secondaryTextLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        final sample =
                            ClinicalDocumentParserService.getDrKayalClinicalSample();
                        setState(() {
                          _titleController.text = sample.planTitle;
                          _notesController.text = sample.clinicalGuidelines;
                          _meals = List.from(sample.meals);
                        });
                        _applyDrKayalSchedulePreset();
                      },
                      icon: const Icon(Icons.wb_sunny_rounded, size: 16),
                      label: const Text('Rumetha 11 AM Preset'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFD97706),
                        side: BorderSide(
                          color: const Color(0xFFD97706).withValues(alpha: 0.5),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _loadPcosTemplate,
                      icon: const Icon(Icons.spa_rounded, size: 16),
                      label: const Text('PCOS / Low-GI Protocol'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF8B5CF6),
                        side: BorderSide(
                          color: const Color(0xFF8B5CF6).withValues(alpha: 0.5),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _loadThyroidTemplate,
                      icon: const Icon(Icons.favorite_rounded, size: 16),
                      label: const Text('Thyroid & Caloric Deficit'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0284C7),
                        side: BorderSide(
                          color: const Color(0xFF0284C7).withValues(alpha: 0.5),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _loadHighProteinTemplate,
                      icon: const Icon(Icons.fitness_center_rounded, size: 16),
                      label: const Text('High Protein Veg (75g+)'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF16A34A),
                        side: BorderSide(
                          color: const Color(0xFF16A34A).withValues(alpha: 0.5),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Plan Metadata Card
          NourishCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Diet Plan Parameters',
                      style: AppTypography.serifHeading(fontSize: 22),
                    ),
                    Chip(
                      label: Text(
                        'Version $_planVersion',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      backgroundColor: AdminColors.peachSurface,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                NourishTextField(
                  label: 'Plan Title',
                  controller: _titleController,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Enter a title' : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: NourishTextField(
                        label: 'Effective Start Date (YYYY-MM-DD)',
                        controller: _startDateController,
                        hint: '2026-10-14',
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Required start date'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: NourishTextField(
                        label: 'Effective End Date (Optional)',
                        controller: _endDateController,
                        hint: 'Open ended if blank',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                NourishTextField(
                  label: 'Dietitian Clinical Instructions for Patient',
                  controller: _notesController,
                  minLines: 2,
                  maxLines: 4,
                  hint:
                      'Special clinical notes regarding hydration, medications, chewing posture, or salt restriction.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Circadian Lifestyle Rhythm Presets (Doctor & Patient Real-Time Synchronization)
          NourishCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AdminColors.primary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.access_time_filled_rounded,
                        color: AdminColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Circadian Lifestyle Rhythm Mapping',
                            style: AppTypography.serifHeading(fontSize: 18),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Quickly adapt meal timings to patient work schedules (e.g., night shift, late risers)',
                            style: AppTypography.caption(
                              fontSize: 12,
                              color: AdminColors.secondaryTextLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.medical_services_rounded, size: 16, color: AdminColors.primary),
                      label: const Text(
                        'Rumetha Rhythm (11 AM Breakfast)',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      backgroundColor: AdminColors.peachSurface,
                      side: BorderSide(color: AdminColors.primary.withValues(alpha: 0.4)),
                      onPressed: _applyDrKayalSchedulePreset,
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.wb_sunny_rounded, size: 16, color: AdminColors.primary),
                      label: const Text(
                        'Standard Schedule (8:30 AM)',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      backgroundColor: AdminColors.peachSurface,
                      side: BorderSide(color: AdminColors.borderLight),
                      onPressed: _applyStandardSchedulePreset,
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.fast_forward_rounded, size: 16, color: AdminColors.primary),
                      label: const Text(
                        'Shift All (+30 min)',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      backgroundColor: AdminColors.peachSurface.withValues(alpha: 0.5),
                      side: BorderSide(color: AdminColors.borderLight),
                      onPressed: () {
                        ref.read(patientScheduleProvider.notifier).shiftAllSlots(30);
                        setState(() {
                          for (int i = 0; i < _meals.length; i++) {
                            final tod = _parseTimeOfDay(_meals[i].time);
                            final totalMins = (tod.hour * 60 + tod.minute + 30) % 1440;
                            final newHour = (totalMins ~/ 60) % 24;
                            final newMin = totalMins % 60;
                            final dt = DateTime(2026, 1, 1, newHour, newMin);
                            final formatted = DateFormat('hh:mm a').format(dt);
                            _meals[i] = _meals[i].copyWith(time: formatted);
                          }
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Shifted all meal timings by +30 minutes'),
                            backgroundColor: AdminColors.primary,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Assigned Meals Section with Multi-Combo & Custom Timed Meal Controls
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Assigned Meals & Combos (${_meals.length})',
                style: AppTypography.serifHeading(fontSize: 22),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.peachSurface,
                      foregroundColor: AdminColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.menu_book, size: 18),
                    label: const Text(
                      'Add from Library',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: _openRecipeLibraryDialog,
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('+ Breakfast Combo'),
                    onPressed: () => setState(() {
                      _meals.add(
                        MealModel(
                          mealId: 'breakfast_combo_${DateTime.now().millisecondsSinceEpoch}',
                          name: 'Breakfast Combo Option',
                          mealType: 'breakfast',
                          time: '09:00 AM',
                          portion: '1 serving',
                          description: 'Balanced morning combo.',
                          instructions: 'Serve fresh.',
                          order: _meals.length,
                        ),
                      );
                    }),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('+ Lunch Combo'),
                    onPressed: () => setState(() {
                      _meals.add(
                        MealModel(
                          mealId: 'lunch_combo_${DateTime.now().millisecondsSinceEpoch}',
                          name: 'Lunch Combo Option',
                          mealType: 'lunch',
                          time: '01:15 PM',
                          portion: '1 plate',
                          description: 'Balanced midday combo.',
                          instructions: 'Eat unhurried.',
                          order: _meals.length,
                        ),
                      );
                    }),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('+ Dinner Combo'),
                    onPressed: () => setState(() {
                      _meals.add(
                        MealModel(
                          mealId: 'dinner_combo_${DateTime.now().millisecondsSinceEpoch}',
                          name: 'Dinner Combo Option',
                          mealType: 'dinner',
                          time: '08:00 PM',
                          portion: '1 serving',
                          description: 'Light nourishing evening combo.',
                          instructions: 'Finish 2 hours before bed.',
                          order: _meals.length,
                        ),
                      );
                    }),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.access_time_rounded, size: 16),
                    label: const Text('+ Custom Meal & Time'),
                    onPressed: _addBlankMeal,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          ..._meals.asMap().entries.map((entry) {
            final idx = entry.key;
            final meal = entry.value;
            return _buildMealItemEditor(idx, meal);
          }),

          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: isControllerLoading ? null : _saveDraft,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text(
                      'Save Draft',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 2,
                child: NourishButton(
                  text: 'Preview & Publish Plan (v$_planVersion)',
                  onPressed: () {
                    if (!_formKey.currentState!.validate()) return;
                    setState(() => _isPreviewMode = true);
                  },
                  isLoading: isControllerLoading,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildMealItemEditor(int index, MealModel meal) {
    final slotKey = meal.mealType.toLowerCase();
    final sameTypeMeals = _meals
        .where((m) => m.mealType.toLowerCase() == slotKey)
        .toList();
    final comboIndex = sameTypeMeals.indexWhere((m) => m.mealId == meal.mealId) + 1;
    final hasMultipleCombos = sameTypeMeals.length > 1;
    const presetTypes = [
      'breakfast',
      'lunch',
      'snack',
      'dinner',
      'pre-workout',
      'mid-morning',
      'bedtime',
      'custom',
    ];
    final dropdownVal = presetTypes.contains(slotKey) ? slotKey : 'custom';

    return NourishCard(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    backgroundColor: AdminColors.peachSurface,
                    foregroundColor: AdminColors.primary,
                    radius: 16,
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 10),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: dropdownVal,
                      isDense: true,
                      style: AppTypography.caption(
                        color: AdminColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      items: presetTypes
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t.toUpperCase()),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _meals[index] = _meals[index].copyWith(mealType: val);
                          });
                        }
                      },
                    ),
                  ),
                  if (hasMultipleCombos) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AdminColors.peachSurface,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Combo $comboIndex',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AdminColors.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _meals.insert(
                          index + 1,
                          meal.copyWith(
                            mealId:
                                '${slotKey}_combo_${DateTime.now().millisecondsSinceEpoch}',
                            name: '${meal.name} (Combo ${sameTypeMeals.length + 1})',
                            order: index + 1,
                          ),
                        );
                      });
                    },
                    icon: const Icon(Icons.copy_all_rounded, size: 16),
                    label: const Text('+ Combo'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AdminColors.error),
                    tooltip: 'Remove meal',
                    onPressed: () => _removeMeal(index),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Meal Name and Scheduled Time
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: meal.name,
                  decoration: const InputDecoration(labelText: 'Meal Name'),
                  style: AppTypography.bodyText(fontSize: 16),
                  onChanged: (val) {
                    _meals[index] = _meals[index].copyWith(name: val);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 1,
                child: InkWell(
                  onTap: () async {
                    final initial = _parseTimeOfDay(meal.time);
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: initial,
                      builder: (context, child) {
                        return Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: AdminColors.primary,
                              onPrimary: Colors.white,
                              surface: Colors.white,
                              onSurface: AdminColors.textLight,
                            ),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (picked != null) {
                      final now = DateTime.now();
                      final dt = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
                      final formatted = DateFormat('hh:mm a').format(dt);
                      setState(() {
                        _meals[index] = _meals[index].copyWith(time: formatted);
                      });
                      final slotType = meal.mealType.toLowerCase();
                      if (slotType.contains('breakfast')) {
                        ref.read(patientScheduleProvider.notifier).updateSlotTime('breakfast', picked);
                      } else if (slotType.contains('lunch')) {
                        ref.read(patientScheduleProvider.notifier).updateSlotTime('lunch', picked);
                      } else if (slotType.contains('dinner')) {
                        ref.read(patientScheduleProvider.notifier).updateSlotTime('dinner', picked);
                      } else if (slotType.contains('snack') || slotType.contains('tea')) {
                        ref.read(patientScheduleProvider.notifier).updateSlotTime('pre_workout', picked);
                      }
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: AdminColors.borderLight),
                      borderRadius: BorderRadius.circular(12),
                      color: AdminColors.peachSurface.withValues(alpha: 0.35),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Scheduled Time',
                              style: AppTypography.caption(
                                color: AdminColors.secondaryTextLight,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              meal.time.isNotEmpty ? meal.time : 'Pick Time',
                              style: AppTypography.bodyText(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AdminColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const Icon(
                          Icons.access_time_rounded,
                          size: 20,
                          color: AdminColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Written Portion (Crucial for patient instruction)
          TextFormField(
            initialValue: meal.portion,
            decoration: const InputDecoration(
              labelText: 'Assigned Portion (e.g. 2 idlis with 1 cup sambar)',
              prefixIcon: Icon(Icons.pie_chart_outline, size: 18),
            ),
            style: AppTypography.bodyText(fontSize: 16),
            onChanged: (val) {
              _meals[index] = _meals[index].copyWith(portion: val);
            },
          ),
          const SizedBox(height: 14),

          // Photo URL
          TextFormField(
            initialValue: meal.imageUrl ?? '',
            decoration: const InputDecoration(
              labelText: 'Food Photograph URL',
              prefixIcon: Icon(Icons.image_outlined, size: 18),
              hintText: 'https://images.unsplash.com/...',
            ),
            style: AppTypography.caption(fontSize: 13),
            onChanged: (val) {
              _meals[index] = _meals[index].copyWith(imageUrl: val);
            },
          ),
          const SizedBox(height: 14),

          // Description & Ingredients
          TextFormField(
            initialValue: meal.description,
            decoration: const InputDecoration(
              labelText: 'Description / Ingredients',
            ),
            maxLines: 2,
            style: AppTypography.bodyText(fontSize: 15),
            onChanged: (val) {
              _meals[index] = _meals[index].copyWith(description: val);
            },
          ),
          const SizedBox(height: 14),

          // Preparation Instructions
          TextFormField(
            initialValue: meal.instructions,
            decoration: const InputDecoration(
              labelText: 'Preparation & Mindful Eating Instructions',
            ),
            maxLines: 2,
            style: AppTypography.bodyText(fontSize: 15),
            onChanged: (val) {
              _meals[index] = _meals[index].copyWith(instructions: val);
            },
          ),
          const SizedBox(height: 14),

          // Nutrition Breakdown (Optional)
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: meal.calories?.toString() ?? '',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Calories (kcal)'),
                  onChanged: (val) {
                    _meals[index] =
                        _meals[index].copyWith(calories: int.tryParse(val.trim()));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: meal.proteinGrams?.toString() ?? '',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Protein (g)'),
                  onChanged: (val) {
                    _meals[index] = _meals[index]
                        .copyWith(proteinGrams: double.tryParse(val.trim()));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: meal.carbsGrams?.toString() ?? '',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Carbs (g)'),
                  onChanged: (val) {
                    _meals[index] = _meals[index]
                        .copyWith(carbsGrams: double.tryParse(val.trim()));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: meal.fatsGrams?.toString() ?? '',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Fats (g)'),
                  onChanged: (val) {
                    _meals[index] = _meals[index]
                        .copyWith(fatsGrams: double.tryParse(val.trim()));
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Live Patient Dashboard Preview
  Widget _buildPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AdminColors.peachSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AdminColors.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.remove_red_eye_outlined,
                color: AdminColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Patient Dashboard Preview — Exactly how ${_titleController.text} will render for ${widget.targetUserName}.',
                  style: AppTypography.caption(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AdminColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        if (_meals.isNotEmpty) ...[
          // Hero Next Meal Card
          Text(
            'Patient Next Meal Hero Card:',
            style: AppTypography.title(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          MealCard(
            meal: _meals.first,
            isCompleted: false,
            isPending: false,
            isHero: true,
            onToggle: () {},
            onNeedChange: () {},
          ),
          const SizedBox(height: 18),

          // Other Meals
          if (_meals.length > 1) ...[
            Text(
              'Today\'s Other Meals in Plan:',
              style: AppTypography.title(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            ..._meals
                .sublist(1)
                .map(
                  (m) => MealCard(
                    meal: m,
                    isCompleted: false,
                    isPending: false,
                    isHero: false,
                    onToggle: () {},
                    onNeedChange: () {},
                  ),
                ),
          ],
        ],

        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  side: const BorderSide(color: AdminColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => setState(() => _isPreviewMode = false),
                child: const Text('Back to Editor'),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: NourishButton(
                text: 'Confirm & Publish Plan',
                icon: Icons.check,
                height: 52,
                type: NourishButtonType.primary,
                isLoading: ref.watch(dietPlanControllerProvider).isLoading,
                onPressed: ref.watch(dietPlanControllerProvider).isLoading
                    ? null
                    : _publishPlan,
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
