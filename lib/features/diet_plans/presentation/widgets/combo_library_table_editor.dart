import 'package:flutter/material.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/food_image_avatar.dart';
import '../../data/food_image_catalog.dart';
import '../../models/clinical_recipe_model.dart';
import '../../models/meal_combo_models.dart';
import '../../models/meal_combo_template_model.dart';

/// Compact Admin Meal Combo Library & Editable Food Table workspace.
/// Maintains independent reusable Breakfast, Lunch, and Dinner combo libraries
/// with instant macro recalculation and verified unit conversion checks.
class ComboLibraryTableEditor extends StatefulWidget {
  final List<MealComboTemplateModel> templates;
  final List<ClinicalRecipeModel> foods;
  final Future<void> Function(MealComboTemplateModel template) onSaveTemplate;
  final Future<void> Function(MealComboTemplateModel template)
      onDuplicateTemplate;
  final Future<void> Function(String templateId) onDeleteTemplate;
  final Future<void> Function(ClinicalRecipeModel newFood) onCreateCustomFood;
  final void Function(MealComboTemplateModel selected)? onUseInAssignment;

  const ComboLibraryTableEditor({
    super.key,
    required this.templates,
    required this.foods,
    required this.onSaveTemplate,
    required this.onDuplicateTemplate,
    required this.onDeleteTemplate,
    required this.onCreateCustomFood,
    this.onUseInAssignment,
  });

  @override
  State<ComboLibraryTableEditor> createState() =>
      _ComboLibraryTableEditorState();
}

class _ComboLibraryTableEditorState extends State<ComboLibraryTableEditor> {
  String _activeCategory = MealCategories.breakfast;
  MealComboTemplateModel? _editing;

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _foodSearchCtrl = TextEditingController();
  final Map<String, TextEditingController> _qtyCtrls = {};

  late List<MealComboFoodItem> _items;
  bool _isSaving = false;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    _selectFirstInCategory();
    _foodSearchCtrl.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant ComboLibraryTableEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_editing == null) {
      _selectFirstInCategory();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _foodSearchCtrl.dispose();
    for (final c in _qtyCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<MealComboTemplateModel> _templatesForCategory(String category) {
    final norm = MealCategories.normalize(category);
    return widget.templates
        .where((t) => MealCategories.normalize(t.category) == norm)
        .toList();
  }

  void _selectFirstInCategory() {
    final list = _templatesForCategory(_activeCategory);
    if (list.isNotEmpty) {
      _loadTemplate(list.first);
    } else {
      _startNewCombo(_activeCategory);
    }
  }

  void _loadTemplate(MealComboTemplateModel tpl) {
    for (final c in _qtyCtrls.values) {
      c.dispose();
    }
    _qtyCtrls.clear();
    _editing = tpl;
    _activeCategory = MealCategories.normalize(tpl.category);
    _nameCtrl.text = tpl.name;
    _descCtrl.text = tpl.description;
    _items = List<MealComboFoodItem>.from(tpl.foodItems);
    for (final item in _items) {
      _qtyCtrls[item.itemId] =
          TextEditingController(text: _fmtNum(item.quantity));
    }
    _statusMsg = null;
  }

  void _startNewCombo(String category) {
    for (final c in _qtyCtrls.values) {
      c.dispose();
    }
    _qtyCtrls.clear();
    final existingCount = _templatesForCategory(category).length + 1;
    final catLabel = MealCategories.label(category);
    _editing = MealComboTemplateModel(
      templateId: '${category}_template_${DateTime.now().millisecondsSinceEpoch}',
      category: category,
      name: '$catLabel Combo $existingCount',
      description: '',
      foodItems: const [],
    );
    _nameCtrl.text = _editing!.name;
    _descCtrl.text = '';
    _items = [];
    _statusMsg = null;
  }

  String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  void _addFoodToTable(ClinicalRecipeModel food) {
    final refQty = food.effectiveReferenceQuantity;
    final refUnit = food.effectiveReferenceUnit;
    final id =
        '${food.id}_${DateTime.now().microsecondsSinceEpoch}_${_items.length}';

    final calc = FoodNutritionCalculator.calculate(
      selectedQuantity: refQty,
      selectedUnit: refUnit,
      referenceQuantity: refQty,
      referenceUnit: refUnit,
      caloriesPerRef: food.calories.toDouble(),
      proteinPerRef: food.protein,
      carbsPerRef: food.carbs,
      fatsPerRef: food.fat,
      hasVerifiedNutrition: food.hasVerifiedNutrition,
      unitConversions: food.unitConversions,
    );

    final item = MealComboFoodItem(
      itemId: id,
      foodId: food.id,
      name: food.name,
      quantity: refQty,
      unit: refUnit,
      calories: calc.calories,
      proteinGrams: calc.proteinGrams,
      carbsGrams: calc.carbsGrams,
      fatsGrams: calc.fatsGrams,
      hasVerifiedNutrition: calc.isVerified,
      referenceQuantity: refQty,
      referenceUnit: refUnit,
      caloriesPerRef: food.calories.toDouble(),
      proteinPerRef: food.protein,
      carbsPerRef: food.carbs,
      fatsPerRef: food.fat,
      unitConversions: Map<String, double>.from(food.unitConversions),
      imageUrl: FoodImageCatalog.resolve(
        foodId: food.id,
        explicitImageUrl: food.imageUrl,
        foodName: food.name,
        category: food.category,
      ),
    );
    _qtyCtrls[id] = TextEditingController(text: _fmtNum(refQty));
    setState(() {
      _items.add(item);
      _statusMsg = null;
    });
  }

  void _onQtyChanged(int index, String raw) {
    final parsed = double.tryParse(raw.trim());
    final item = _items[index];
    if (parsed == null || parsed <= 0) {
      setState(() {
        _items[index] = item.copyWith(
          quantity: 0,
          calories: 0,
          proteinGrams: 0,
          carbsGrams: 0,
          fatsGrams: 0,
          hasVerifiedNutrition: false,
        );
      });
      return;
    }
    setState(() {
      _items[index] = item.recalculate(parsed, item.unit);
      _statusMsg = null;
    });
  }

  Future<void> _onUnitChanged(int index, String unit) async {
    final item = _items[index];
    final normUnit = FoodMeasurementUnits.normalize(unit);
    final check = FoodNutritionCalculator.calculate(
      selectedQuantity: item.quantity > 0 ? item.quantity : 1,
      selectedUnit: normUnit,
      referenceQuantity: item.referenceQuantity,
      referenceUnit: item.referenceUnit,
      caloriesPerRef: item.caloriesPerRef,
      proteinPerRef: item.proteinPerRef,
      carbsPerRef: item.carbsPerRef,
      fatsPerRef: item.fatsPerRef,
      unitConversions: item.unitConversions,
    );

    if (check.needsReferenceConversion) {
      setState(() {
        _items[index] = item.recalculate(item.quantity, normUnit);
        _statusMsg = check.missingReason;
      });
      await _promptConversion(index, normUnit);
      return;
    }

    setState(() {
      _items[index] = item.recalculate(item.quantity, normUnit);
      _statusMsg = null;
    });
  }

  Future<void> _promptConversion(int index, String unit) async {
    final item = _items[index];
    final convCtrl = TextEditingController();
    final refShort = FoodMeasurementUnits.shortLabel(item.referenceUnit);
    final unitShort = FoodMeasurementUnits.shortLabel(unit);

    final val = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verified Conversion Needed'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'No verified conversion between "$unitShort" and "$refShort" for "${item.name}".',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: convCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: InputDecoration(
                labelText: '1 $unitShort equals how many $refShort?',
                hintText: 'e.g. 0.01 (if 100g = 1 serving) or 2',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final v = double.tryParse(convCtrl.text.trim());
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    convCtrl.dispose();
    if (val != null && mounted && index < _items.length) {
      final curr = _items[index];
      final map = Map<String, double>.from(curr.unitConversions);
      map[unit] = val;
      setState(() {
        _items[index] =
            curr.copyWith(unitConversions: map).recalculate(curr.quantity, unit);
        _statusMsg = null;
      });
    }
  }

  Future<void> _showAddCustomFoodModal() async {
    final nameCtrl = TextEditingController();
    final refQtyCtrl = TextEditingController(text: '100');
    String refUnit = FoodMeasurementUnits.g;
    final calCtrl = TextEditingController(text: '150');
    final proCtrl = TextEditingController(text: '6');
    final carbCtrl = TextEditingController(text: '20');
    final fatCtrl = TextEditingController(text: '4');
    String selectedImageUrl = FoodImageCatalog.libraryOptions.first.assetPath;

    final created = await showDialog<ClinicalRecipeModel>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Add Verified Custom Food'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Food Name',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: refQtyCtrl,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Ref Qty',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: refUnit,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Ref Unit',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: FoodMeasurementUnits.all
                              .map((u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(FoodMeasurementUnits.displayLabel(u)),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setD(() => refUnit = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: calCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Calories (kcal)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: proCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Protein (g)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: carbCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Carbs (g)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: fatCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Fats (g)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Select Food Image',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 64,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: FoodImageCatalog.libraryOptions.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (_, idx) {
                        final opt = FoodImageCatalog.libraryOptions[idx];
                        final isSel = selectedImageUrl == opt.assetPath;
                        return InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => setD(() => selectedImageUrl = opt.assetPath),
                          child: Container(
                            width: 60,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: isSel
                                  ? AdminColors.secondarySoft
                                  : AdminColors.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSel
                                    ? AdminColors.primary
                                    : AdminColors.border,
                                width: isSel ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                FoodImageAvatar(
                                  imageUrl: opt.assetPath,
                                  foodName: opt.label,
                                  size: 36,
                                  borderRadius: 6,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  opt.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 8.5),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                final cal = int.tryParse(calCtrl.text.trim()) ?? -1;
                final refQ = double.tryParse(refQtyCtrl.text.trim()) ?? 0;
                if (name.isEmpty || cal < 0 || refQ <= 0) return;
                Navigator.pop(
                  ctx,
                  ClinicalRecipeModel(
                    id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    category: 'Custom Clinical Formulations',
                    subCategory: 'Admin Verified Food',
                    dietType: 'Veg',
                    calories: cal,
                    protein: double.tryParse(proCtrl.text.trim()) ?? 0,
                    carbs: double.tryParse(carbCtrl.text.trim()) ?? 0,
                    fat: double.tryParse(fatCtrl.text.trim()) ?? 0,
                    fiber: 2.0,
                    portion: '${_fmtNum(refQ)} ${FoodMeasurementUnits.shortLabel(refUnit)}',
                    mealSlots: const ['breakfast', 'lunch', 'dinner'],
                    ingredients: [name],
                    preparationSteps: const ['Verified custom food item'],
                    tags: const ['Custom', 'Verified'],
                    referenceQuantity: refQ,
                    referenceUnit: refUnit,
                    imageUrl: selectedImageUrl,
                    isNutritionVerified: true,
                  ),
                );
              },
              child: const Text('Save & Add to Combo'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    refQtyCtrl.dispose();
    calCtrl.dispose();
    proCtrl.dispose();
    carbCtrl.dispose();
    fatCtrl.dispose();

    if (created != null) {
      await widget.onCreateCustomFood(created);
      if (mounted) {
        _addFoodToTable(created);
      }
    }
  }

  Future<void> _saveCurrentCombo() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _statusMsg = 'Please enter a combo name.');
      return;
    }
    if (_items.isEmpty) {
      setState(() => _statusMsg = 'Add at least one food item to save combo.');
      return;
    }
    setState(() {
      _isSaving = true;
      _statusMsg = null;
    });
    try {
      final tpl = (_editing ??
              MealComboTemplateModel(
                templateId:
                    '${_activeCategory}_template_${DateTime.now().millisecondsSinceEpoch}',
                category: _activeCategory,
                name: name,
              ))
          .copyWith(
        category: _activeCategory,
        name: name,
        description: _descCtrl.text.trim(),
        foodItems: List<MealComboFoodItem>.from(_items),
      );
      await widget.onSaveTemplate(tpl);
      if (mounted) {
        setState(() {
          _editing = tpl;
          _isSaving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved reusable combo "${tpl.name}"!'),
            backgroundColor: AdminColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _statusMsg = 'Save failed: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final catTemplates = _templatesForCategory(_activeCategory);
    final totals = MealComboNutritionTotals.fromItems(_items);
    final q = _foodSearchCtrl.text.trim().toLowerCase();
    final filteredFoods = q.isEmpty
        ? widget.foods.take(25).toList()
        : widget.foods.where((f) {
            return f.name.toLowerCase().contains(q) ||
                f.category.toLowerCase().contains(q) ||
                f.ingredients.any((i) => i.toLowerCase().contains(q)) ||
                f.tags.any((t) => t.toLowerCase().contains(q));
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Category Library Tabs (Breakfast | Lunch | Dinner) + New Combo
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AdminColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AdminColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: MealCategories.all.map((cat) {
                      final count = _templatesForCategory(cat).length;
                      final sel = _activeCategory == cat;
                      return ChoiceChip(
                        label: Text('${MealCategories.label(cat)} ($count)'),
                        selected: sel,
                        selectedColor: AdminColors.secondarySoft,
                        labelStyle: TextStyle(
                          fontWeight: sel ? FontWeight.bold : FontWeight.w600,
                          color: sel ? AdminColors.primaryDeep : AdminColors.text,
                        ),
                        onSelected: (_) {
                          setState(() {
                            _activeCategory = cat;
                            _selectFirstInCategory();
                          });
                        },
                      );
                    }).toList(),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () =>
                        setState(() => _startNewCombo(_activeCategory)),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      'New ${MealCategories.label(_activeCategory)} Combo',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Selectable Combo Template Chips in Category
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: catTemplates.map((tpl) {
                  final isCurrent = _editing?.templateId == tpl.templateId;
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? AdminColors.secondarySoft
                          : AdminColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isCurrent
                            ? AdminColors.primary
                            : AdminColors.border,
                        width: isCurrent ? 1.6 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (tpl.foodItems.isNotEmpty) ...[
                          FoodImageAvatar(
                            imageUrl: FoodImageCatalog.resolve(
                              foodId: tpl.foodItems.first.foodId,
                              explicitImageUrl: tpl.foodItems.first.imageUrl,
                              foodName: tpl.foodItems.first.name,
                            ),
                            foodName: tpl.foodItems.first.name,
                            size: 28,
                            borderRadius: 7,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: InkWell(
                            onTap: () => setState(() => _loadTemplate(tpl)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tpl.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${tpl.totalCalories} kcal • P ${tpl.totalProtein.toStringAsFixed(0)}g C ${tpl.totalCarbs.toStringAsFixed(0)}g F ${tpl.totalFats.toStringAsFixed(0)}g',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AdminColors.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Duplicate combo',
                          icon: const Icon(Icons.copy_rounded, size: 15),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () async {
                            await widget.onDuplicateTemplate(tpl);
                          },
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Delete combo',
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 16, color: AdminColors.error),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () async {
                            await widget.onDeleteTemplate(tpl.templateId);
                            if (mounted) {
                              setState(() {
                                final remaining = _templatesForCategory(
                                  _activeCategory,
                                ).where((t) => t.templateId != tpl.templateId).toList();
                                if (remaining.isNotEmpty) {
                                  _loadTemplate(remaining.first);
                                } else {
                                  _selectFirstInCategory();
                                }
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 2. Compact Combo Food Editor Table
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AdminColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AdminColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Combo Editor — ${MealCategories.label(_activeCategory)}',
                style: AppTypography.serifHeading(fontSize: 20),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, bounds) {
                  if (bounds.maxWidth >= 640) {
                    return Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Combo Name',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 6,
                          child: TextField(
                            controller: _descCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Description (optional)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Combo Name',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _descCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Description (optional)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),

              LayoutBuilder(
                builder: (context, bounds) {
                  final wide = bounds.maxWidth >= 940;

                  final searchPanel = Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AdminColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AdminColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _foodSearchCtrl,
                                decoration: const InputDecoration(
                                  hintText: 'Search verified foods to add...',
                                  prefixIcon: Icon(Icons.search_rounded),
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: _showAddCustomFoodModal,
                              icon: const Icon(
                                Icons.add_circle_outline_rounded,
                                size: 17,
                              ),
                              label: const Text('Add Custom Food'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          constraints: BoxConstraints(
                            maxHeight: wide ? 340 : 180,
                          ),
                          decoration: BoxDecoration(
                            color: AdminColors.card,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AdminColors.border),
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: filteredFoods.length,
                            separatorBuilder: (_, _) => const Divider(
                                height: 1, color: AdminColors.border),
                            itemBuilder: (_, i) {
                              final f = filteredFoods[i];
                              return ListTile(
                                dense: true,
                                leading: FoodImageAvatar(
                                  imageUrl: FoodImageCatalog.resolve(
                                    foodId: f.id,
                                    explicitImageUrl: f.imageUrl,
                                    foodName: f.name,
                                    category: f.category,
                                  ),
                                  foodName: f.name,
                                  size: 34,
                                  borderRadius: 8,
                                ),
                                title: Text(
                                  f.name,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  'Ref: ${_fmtNum(f.effectiveReferenceQuantity)} ${FoodMeasurementUnits.shortLabel(f.effectiveReferenceUnit)} • ${f.calories} kcal • P ${f.protein}g C ${f.carbs}g F ${f.fat}g',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                trailing: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AdminColors.primary,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(0, 30),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12),
                                  ),
                                  onPressed: () => _addFoodToTable(f),
                                  child: const Text('+ Add'),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  );

                  final tablePanel = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_items.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 32),
                          decoration: BoxDecoration(
                            color: AdminColors.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AdminColors.border),
                          ),
                          child: const Center(
                            child: Text(
                              'Empty combo — add foods from the left panel or create a custom food.',
                              style: TextStyle(
                                color: AdminColors.secondaryText,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            color: AdminColors.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AdminColors.border),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(
                                  AdminColors.secondarySoft),
                              columnSpacing: 14,
                              columns: const [
                                DataColumn(label: Text('Food Name')),
                                DataColumn(label: Text('Quantity')),
                                DataColumn(label: Text('Measurement')),
                                DataColumn(label: Text('Calories')),
                                DataColumn(label: Text('Protein')),
                                DataColumn(label: Text('Carbs')),
                                DataColumn(label: Text('Fats')),
                                DataColumn(label: Text('Actions')),
                              ],
                              rows: List.generate(_items.length, (idx) {
                                final item = _items[idx];
                                final qtyCtrl = _qtyCtrls.putIfAbsent(
                                  item.itemId,
                                  () => TextEditingController(
                                      text: _fmtNum(item.quantity)),
                                );
                                final verifiedUnits =
                                    FoodNutritionCalculator.availableUnitsFor(
                                  referenceUnit: item.referenceUnit,
                                  unitConversions: item.unitConversions,
                                );
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      ConstrainedBox(
                                        constraints:
                                            const BoxConstraints(maxWidth: 200),
                                        child: Row(
                                          children: [
                                            FoodImageAvatar(
                                              imageUrl:
                                                  FoodImageCatalog.resolve(
                                                foodId: item.foodId,
                                                explicitImageUrl: item.imageUrl,
                                                foodName: item.name,
                                              ),
                                              foodName: item.name,
                                              size: 30,
                                              borderRadius: 7,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                item.name,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 72,
                                        child: TextField(
                                          controller: qtyCtrl,
                                          keyboardType: const TextInputType
                                              .numberWithOptions(decimal: true),
                                          decoration: const InputDecoration(
                                            isDense: true,
                                            border: OutlineInputBorder(),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    horizontal: 8, vertical: 6),
                                          ),
                                          onChanged: (v) =>
                                              _onQtyChanged(idx, v),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 140,
                                        child: DropdownButtonFormField<String>(
                                          initialValue: item.unit,
                                          isExpanded: true,
                                          decoration: const InputDecoration(
                                            isDense: true,
                                            border: OutlineInputBorder(),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    horizontal: 8, vertical: 4),
                                          ),
                                          items:
                                              FoodMeasurementUnits.all.map((u) {
                                            final ok =
                                                verifiedUnits.contains(u);
                                            return DropdownMenuItem(
                                              value: u,
                                              child: Text(
                                                ok
                                                    ? FoodMeasurementUnits
                                                        .displayLabel(u)
                                                    : '${FoodMeasurementUnits.shortLabel(u)} (conv)',
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: ok
                                                      ? AdminColors.text
                                                      : AdminColors.amber,
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                          onChanged: (v) {
                                            if (v != null) {
                                              _onUnitChanged(idx, v);
                                            }
                                          },
                                        ),
                                      ),
                                    ),
                                    DataCell(Text(item.hasVerifiedNutrition
                                        ? '${item.calories} kcal'
                                        : 'Unverified')),
                                    DataCell(Text(
                                        '${item.proteinGrams.toStringAsFixed(1)} g')),
                                    DataCell(Text(
                                        '${item.carbsGrams.toStringAsFixed(1)} g')),
                                    DataCell(Text(
                                        '${item.fatsGrams.toStringAsFixed(1)} g')),
                                    DataCell(
                                      IconButton(
                                        tooltip: 'Remove item',
                                        icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: AdminColors.error,
                                            size: 18),
                                        onPressed: () {
                                          setState(() {
                                            _qtyCtrls
                                                .remove(item.itemId)
                                                ?.dispose();
                                            _items.removeAt(idx);
                                          });
                                        },
                                      ),
                                    ),
                                  ],
                                );
                              }),
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),

                      // Live Totals Footer
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: totals.allItemsVerified
                              ? AdminColors.secondarySoft
                              : const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: totals.allItemsVerified
                                ? AdminColors.primary
                                : AdminColors.amber,
                          ),
                        ),
                        child: Wrap(
                          spacing: 18,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Combo Total: ${totals.totalCalories} kcal  •  Protein: ${totals.totalProtein.toStringAsFixed(1)} g  •  Carbs: ${totals.totalCarbs.toStringAsFixed(1)} g  •  Fats: ${totals.totalFats.toStringAsFixed(1)} g',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                              ),
                            ),
                            Wrap(
                              spacing: 8,
                              children: [
                                if (widget.onUseInAssignment != null &&
                                    _editing != null)
                                  OutlinedButton.icon(
                                    onPressed: () => widget.onUseInAssignment!(
                                      _editing!.copyWith(
                                        name: _nameCtrl.text.trim(),
                                        description: _descCtrl.text.trim(),
                                        foodItems: _items,
                                      ),
                                    ),
                                    icon: const Icon(
                                        Icons.assignment_turned_in_outlined,
                                        size: 17),
                                    label: const Text('Assign to Patient'),
                                  ),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AdminColors.primary,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed:
                                      _isSaving ? null : _saveCurrentCombo,
                                  icon:
                                      const Icon(Icons.save_rounded, size: 17),
                                  label: Text(
                                      _isSaving ? 'Saving...' : 'Save Combo'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  );

                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 4, child: searchPanel),
                        const SizedBox(width: 14),
                        Expanded(flex: 6, child: tablePanel),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      searchPanel,
                      const SizedBox(height: 12),
                      tablePanel,
                    ],
                  );
                },
              ),
              if (_statusMsg != null) ...[
                const SizedBox(height: 8),
                Text(
                  _statusMsg!,
                  style: const TextStyle(
                      color: AdminColors.error,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
