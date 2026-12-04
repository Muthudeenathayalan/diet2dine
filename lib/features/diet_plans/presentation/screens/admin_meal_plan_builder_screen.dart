import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/meal_plan_editor.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../meals/controllers/meal_controller.dart';
import '../../../meals/models/meal_log_model.dart';
import '../../controllers/diet_plan_controller.dart';
import '../../models/diet_plan_model.dart';
import '../../models/meal_model.dart';
import 'admin_diet_plan_editor_screen.dart';
import '../widgets/admin_document_upload_sheet.dart';

class AdminMealPlanBuilderScreen extends ConsumerStatefulWidget {
  final String? initialUserId;
  final String? initialUserName;

  const AdminMealPlanBuilderScreen({
    super.key,
    this.initialUserId,
    this.initialUserName,
  });

  @override
  ConsumerState<AdminMealPlanBuilderScreen> createState() =>
      _AdminMealPlanBuilderScreenState();
}

class _AdminMealPlanBuilderScreenState
    extends ConsumerState<AdminMealPlanBuilderScreen> {
  String _selectedUserId = '';
  late DateTime _selectedStartDate;
  int _durationDays = 7;
  bool _isSaving = false;
  int _editorSeed = 0;

  final _titleController = TextEditingController(
    text: 'Personalized Clinical Nutrition Plan',
  );
  final _notesController = TextEditingController(
    text: 'Follow circadian timings and warm hydration before main meals.',
  );

  List<PlanSlotDraft>? _loadedTemplateSlots;
  String? _editingDraftId;

  @override
  void initState() {
    super.initState();
    _selectedUserId = widget.initialUserId ?? '';
    _selectedStartDate = DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  List<PlanSlotDraft> _buildSlots({
    required Set<String> completedSlotIds,
    DietPlanModel? seedPlan,
  }) {
    if (_loadedTemplateSlots != null) {
      return _loadedTemplateSlots!.map((s) {
        s.isCompletedAndProtected =
            completedSlotIds.contains(s.slotId.toLowerCase());
        return s;
      }).toList();
    }

    if (seedPlan != null && seedPlan.meals.isNotEmpty) {
      return seedPlan.meals.map((m) {
        final slotKey = m.mealId.isNotEmpty ? m.mealId : m.mealType;
        return PlanSlotDraft(
          slotId: slotKey,
          label: _prettyLabel(m.mealType, m.name),
          foodId: m.mealId,
          name: m.name,
          portion: m.portion,
          time: m.time,
          dietitianNote: m.instructions,
          imageUrl: m.imageUrl,
          videoUrl: m.videoUrl,
          calories: m.calories,
          proteinGrams: m.proteinGrams,
          carbsGrams: m.carbsGrams,
          fatsGrams: m.fatsGrams,
          isCompletedAndProtected:
              completedSlotIds.contains(slotKey.toLowerCase()) ||
              completedSlotIds.contains(m.mealType.toLowerCase()),
        );
      }).toList();
    }

    return [
      PlanSlotDraft(
        slotId: 'breakfast',
        label: 'Breakfast',
        foodId: standardFoodLibrary[0].id,
        name: standardFoodLibrary[0].name,
        portion: standardFoodLibrary[0].defaultPortion,
        time: standardFoodLibrary[0].defaultTime,
        dietitianNote: standardFoodLibrary[0].note,
        imageUrl: standardFoodLibrary[0].imageUrl,
        calories: 320,
        proteinGrams: 11,
        carbsGrams: 54,
        fatsGrams: 6,
        isCompletedAndProtected: completedSlotIds.contains('breakfast'),
      ),
      PlanSlotDraft(
        slotId: 'lunch',
        label: 'Lunch',
        foodId: standardFoodLibrary[1].id,
        name: standardFoodLibrary[1].name,
        portion: standardFoodLibrary[1].defaultPortion,
        time: standardFoodLibrary[1].defaultTime,
        dietitianNote: standardFoodLibrary[1].note,
        imageUrl: standardFoodLibrary[1].imageUrl,
        calories: 460,
        proteinGrams: 16,
        carbsGrams: 72,
        fatsGrams: 10,
        isCompletedAndProtected: completedSlotIds.contains('lunch'),
      ),
      PlanSlotDraft(
        slotId: 'evening_snack',
        label: 'Evening Snack',
        foodId: 'food_makhana_tea',
        name: 'Roasted Foxnuts (Makhana) with Tulsi Green Tea',
        portion: '1 bowl (30g roasted makhana) + 1 cup warm herbal infusion',
        time: '04:45 PM',
        dietitianNote:
            'Light polyphenol-rich afternoon snack to curb cravings cleanly.',
        imageUrl: 'assets/images/idli.jpg',
        calories: 140,
        proteinGrams: 4,
        carbsGrams: 22,
        fatsGrams: 3,
        isCompletedAndProtected:
            completedSlotIds.contains('evening_snack') ||
            completedSlotIds.contains('snack'),
      ),
      PlanSlotDraft(
        slotId: 'dinner',
        label: 'Dinner',
        foodId: standardFoodLibrary[2].id,
        name: standardFoodLibrary[2].name,
        portion: standardFoodLibrary[2].defaultPortion,
        time: standardFoodLibrary[2].defaultTime,
        dietitianNote: standardFoodLibrary[2].note,
        imageUrl: standardFoodLibrary[2].imageUrl,
        calories: 380,
        proteinGrams: 12,
        carbsGrams: 58,
        fatsGrams: 9,
        isCompletedAndProtected: completedSlotIds.contains('dinner'),
      ),
    ];
  }

  String _prettyLabel(String mealType, String fallback) {
    final lower = mealType.toLowerCase();
    if (lower.startsWith('breakfast')) return 'Breakfast';
    if (lower.startsWith('lunch')) return 'Lunch';
    if (lower.contains('evening') || lower.contains('snack')) return 'Snack';
    if (lower.startsWith('dinner')) return 'Dinner';
    if (lower.contains('morning') || lower.contains('wake')) return 'Early';
    return mealType.isNotEmpty && !lower.startsWith('custom_')
        ? mealType
        : fallback.split(' ').first;
  }

  String _normalizedMealType(String slotId, String label) {
    final lower = slotId.toLowerCase();
    if (lower.startsWith('breakfast')) return 'breakfast';
    if (lower.startsWith('lunch')) return 'lunch';
    if (lower.startsWith('dinner')) return 'dinner';
    if (lower.contains('snack')) return 'snack';
    return label.trim().isNotEmpty ? label.trim().toLowerCase() : 'custom';
  }

  Future<void> _showAddComboOrCustomDialog(
    BuildContext context,
    List<PlanSlotDraft> currentSlots, {
    required String presetCategory,
  }) async {
    String selectedCategory = presetCategory;
    final customLabelCtrl = TextEditingController(text: 'Mid-Morning');
    final nameCtrl = TextEditingController();
    final portionCtrl = TextEditingController(text: '1 serving');
    final noteCtrl = TextEditingController();
    TimeOfDay selectedTime = switch (presetCategory) {
      'breakfast' => const TimeOfDay(hour: 8, minute: 30),
      'lunch' => const TimeOfDay(hour: 13, minute: 0),
      'dinner' => const TimeOfDay(hour: 20, minute: 0),
      'snack' => const TimeOfDay(hour: 16, minute: 45),
      _ => const TimeOfDay(hour: 10, minute: 30),
    };

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final dt = DateTime(2026, 1, 1, selectedTime.hour, selectedTime.minute);
          final formattedTime = DateFormat('hh:mm a').format(dt);
          return AlertDialog(
            title: Text(
              presetCategory == 'custom'
                  ? 'Add Custom Meal & Eating Time'
                  : 'Add ${presetCategory[0].toUpperCase()}${presetCategory.substring(1)} Combo',
              style: AppTypography.serifHeading(fontSize: 20),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Meal Slot',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'breakfast', child: Text('Breakfast Combo')),
                      DropdownMenuItem(value: 'lunch', child: Text('Lunch Combo')),
                      DropdownMenuItem(value: 'snack', child: Text('Evening Snack Combo')),
                      DropdownMenuItem(value: 'dinner', child: Text('Dinner Combo')),
                      DropdownMenuItem(value: 'custom', child: Text('Custom Meal Slot')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => selectedCategory = v);
                    },
                  ),
                  if (selectedCategory == 'custom') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: customLabelCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Custom Meal Name / Slot (e.g. Pre-Workout, Bedtime)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Food / Combo Items *',
                      hintText: 'e.g. Paneer Bhurji + 2 Multigrain Rotis',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: portionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Portion / Quantity',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Scheduled Time to Eat'),
                    subtitle: Text(
                      formattedTime,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    trailing: OutlinedButton.icon(
                      icon: const Icon(Icons.access_time_rounded, size: 16),
                      label: const Text('Pick Time'),
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: selectedTime,
                        );
                        if (picked != null) {
                          setDialogState(() => selectedTime = picked);
                        }
                      },
                    ),
                  ),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Instructions / Notes (Optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  final existingCount = currentSlots
                      .where((s) => s.slotId.toLowerCase().startsWith(selectedCategory))
                      .length;
                  final nextNum = existingCount + 1;
                  final displayLabel = selectedCategory == 'custom'
                      ? (customLabelCtrl.text.trim().isNotEmpty
                          ? customLabelCtrl.text.trim()
                          : 'Custom #$nextNum')
                      : '${selectedCategory[0].toUpperCase()}${selectedCategory.substring(1)} #$nextNum';
                  final newSlotId =
                      '${selectedCategory}_combo_${DateTime.now().millisecondsSinceEpoch}';
                  final foodName = nameCtrl.text.trim().isNotEmpty
                      ? nameCtrl.text.trim()
                      : '$displayLabel Meal Option';

                  setState(() {
                    _loadedTemplateSlots = [
                      ...currentSlots,
                      PlanSlotDraft(
                        slotId: newSlotId,
                        label: displayLabel,
                        foodId: newSlotId,
                        name: foodName,
                        portion: portionCtrl.text.trim().isNotEmpty
                            ? portionCtrl.text.trim()
                            : '1 serving',
                        time: formattedTime,
                        dietitianNote: noteCtrl.text.trim().isNotEmpty
                            ? noteCtrl.text.trim()
                            : 'Assigned by dietitian.',
                      ),
                    ];
                    _editorSeed++;
                  });
                  Navigator.of(ctx).pop();
                },
                child: const Text('Add to Plan'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _handleSavePlan(
    String targetUserId,
    String targetUserName,
    List<PlanSlotDraft> slots,
    bool isPublish,
  ) async {
    setState(() => _isSaving = true);

    try {
      final adminUid = ref.read(authStateProvider).value?.uid ?? '';
      final startStr = DateFormat('yyyy-MM-dd').format(_selectedStartDate);
      final endDate = _selectedStartDate.add(Duration(days: _durationDays - 1));
      final endStr = DateFormat('yyyy-MM-dd').format(endDate);

      final meals = slots.asMap().entries.map((entry) {
        final idx = entry.key;
        final s = entry.value;
        return MealModel(
          mealId: s.slotId,
          name: s.name,
          mealType: _normalizedMealType(s.slotId, s.label),
          time: s.time,
          portion: s.portion,
          description: s.dietitianNote,
          instructions: s.dietitianNote,
          imageUrl: s.imageUrl,
          videoUrl: s.videoUrl,
          order: idx,
          calories: s.calories,
          proteinGrams: s.proteinGrams,
          carbsGrams: s.carbsGrams,
          fatsGrams: s.fatsGrams,
        );
      }).toList();

      final plan = DietPlanModel(
        planId: _editingDraftId ?? 'draft_${targetUserId}_${DateTime.now().millisecondsSinceEpoch}',
        userId: targetUserId,
        title: _titleController.text.trim().isNotEmpty
            ? _titleController.text.trim()
            : 'Personalized $_durationDays-Day Nutrition Plan',
        notes: _notesController.text.trim(),
        effectiveStartDate: startStr,
        effectiveEndDate: endStr,
        meals: meals,
        status: isPublish ? 'published' : 'draft',
        version: 1,
        publishedBy: adminUid,
      );

      if (isPublish) {
        final publishedId = await ref
            .read(dietPlanControllerProvider.notifier)
            .publish(plan: plan, adminId: adminUid);
        if (publishedId == null) {
          throw Exception('Failed to publish diet plan.');
        }
        _editingDraftId = null;
      } else {
        final saved = await ref
            .read(dietPlanControllerProvider.notifier)
            .saveDraft(plan);
        if (!saved) {
          throw Exception('Failed to save diet plan draft.');
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isPublish
                  ? 'New immutable plan version published for $targetUserName ($startStr to $endStr)!'
                  : 'Draft saved for $targetUserName without altering active mobile plan.',
            ),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving plan: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _loadPlanIntoBuilder(DietPlanModel plan, {required bool asFutureClone}) {
    setState(() {
      _titleController.text = asFutureClone
          ? '${plan.title.replaceAll(' (Revised)', '')} (Next Phase)'
          : plan.title;
      _notesController.text = plan.notes;
      _editingDraftId = (!asFutureClone && plan.isDraft) ? plan.planId : null;
      _selectedStartDate = asFutureClone
          ? DateTime.now().add(const Duration(days: 1))
          : (DateTime.tryParse(plan.effectiveStartDate) ?? DateTime.now());
      _loadedTemplateSlots = plan.meals
          .map(
            (m) => PlanSlotDraft(
              slotId: m.mealId.isNotEmpty ? m.mealId : m.mealType,
              label: _prettyLabel(m.mealType, m.name),
              foodId: m.mealId,
              name: m.name,
              portion: m.portion,
              time: m.time,
              dietitianNote: m.instructions,
              imageUrl: m.imageUrl,
              videoUrl: m.videoUrl,
              calories: m.calories,
              proteinGrams: m.proteinGrams,
              carbsGrams: m.carbsGrams,
              fatsGrams: m.fatsGrams,
            ),
          )
          .toList();
      _editorSeed++;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          asFutureClone
              ? 'Cloned v${plan.version} into future schedule starting tomorrow (${DateFormat('yyyy-MM-dd').format(_selectedStartDate)}).'
              : 'Loaded ${plan.isDraft ? "Draft" : "v${plan.version}"} into builder.',
        ),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = AppColors.surfaceLight;
    final borderColor = AppColors.borderLight;
    final textColor = AppColors.textLight;

    final allPatientsAsync = ref.watch(allPatientsProvider);
    final patientModels = allPatientsAsync.value ?? [];

    if (allPatientsAsync.isLoading && patientModels.isEmpty) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (patientModels.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(
          title: Text(
            'Meal Plan Builder',
            style: AppTypography.serifHeading(fontSize: 22, color: textColor),
          ),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.people_outline_rounded, size: 48, color: AppColors.textSecondary),
                SizedBox(height: 12),
                Text(
                  'No patients assigned to your care yet.',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6),
                Text(
                  'Once a patient is assigned by the Super Admin, you can compose, save drafts, and publish plans here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final patients = patientModels.map((p) {
      return {
        'id': p.uid,
        'name': '${p.displayName}${(p.age ?? 0) > 0 ? " (${p.age}y)" : ""}',
      };
    }).toList();

    final effectiveSelectedId = patients.any((p) => p['id'] == _selectedUserId)
        ? _selectedUserId
        : patients.first['id']!;
    final effectiveSelectedName = patients.firstWhere(
      (p) => p['id'] == effectiveSelectedId,
      orElse: () => patients.first,
    )['name']!;

    final startDateStr = DateFormat('yyyy-MM-dd').format(_selectedStartDate);
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final isToday = startDateStr == todayStr;

    final userPlansAsync = ref.watch(userAllPlansProvider(effectiveSelectedId));
    final allUserPlans = userPlansAsync.value ?? [];
    final publishedPlans = allUserPlans.where((p) => p.isPublished).toList();
    final activePublished = publishedPlans.isNotEmpty ? publishedPlans.first : null;

    final todayLogsStream = isToday
        ? ref.watch(_patientDateMealsProvider('${effectiveSelectedId}_$todayStr'))
        : const AsyncValue<Map<String, MealLogModel>>.data({});
    final completedSlotIds = <String>{
      for (final m
          in (todayLogsStream.value ?? const <String, MealLogModel>{}).values)
        if (m.completed) m.mealId.toLowerCase(),
    };

    final slots = _buildSlots(
      completedSlotIds: completedSlotIds,
      seedPlan: _loadedTemplateSlots == null ? activePublished : null,
    );

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Meal Plan Builder',
          style: AppTypography.serifHeading(fontSize: 22, color: textColor),
        ),
        actions: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.peachSurface,
              foregroundColor: AppColors.primary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            icon: const Icon(Icons.upload_file_rounded, size: 16),
            label: const Text('Auto-Plan from File'),
            onPressed: () {
              AdminDocumentUploadSheet.show(
                context,
                onPlanParsedAndApproved: (parsed) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AdminDietPlanEditorScreen(
                        targetUserId: effectiveSelectedId,
                        targetUserName: effectiveSelectedName,
                        initialParsedPlan: parsed,
                      ),
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Patient, Duration & Schedule Controls
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Patient, Plan Duration & Versioning',
                          style: AppTypography.title(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SizedBox(
                              width: 320,
                              child: DropdownButtonFormField<String>(
                                initialValue: effectiveSelectedId,
                                decoration: InputDecoration(
                                  labelText: 'Assigned Patient',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                ),
                                items: patients.map((p) {
                                  return DropdownMenuItem(
                                    value: p['id'],
                                    child: Text(
                                      p['name']!,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      _selectedUserId = val;
                                      _loadedTemplateSlots = null;
                                      _editingDraftId = null;
                                      _editorSeed++;
                                    });
                                  }
                                },
                              ),
                            ),
                            SizedBox(
                              width: 170,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(double.infinity, 50),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: _selectedStartDate,
                                    firstDate: DateTime.now().subtract(
                                      const Duration(days: 1),
                                    ),
                                    lastDate: DateTime.now().add(
                                      const Duration(days: 60),
                                    ),
                                  );
                                  if (picked != null) {
                                    setState(() {
                                      _selectedStartDate = picked;
                                      _editorSeed++;
                                    });
                                  }
                                },
                                icon: const Icon(Icons.event_rounded, size: 18),
                                label: Text(
                                  'Start: ${DateFormat('d MMM').format(_selectedStartDate)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 170,
                              child: DropdownButtonFormField<int>(
                                initialValue: _durationDays,
                                decoration: InputDecoration(
                                  labelText: 'Plan Duration',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 1, child: Text('1 Day')),
                                  DropdownMenuItem(value: 7, child: Text('7 Days (1 Wk)')),
                                  DropdownMenuItem(value: 14, child: Text('14 Days (2 Wk)')),
                                  DropdownMenuItem(value: 30, child: Text('30 Days (1 Mo)')),
                                ],
                                onChanged: (val) {
                                  if (val != null) setState(() => _durationDays = val);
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
                                controller: _titleController,
                                decoration: InputDecoration(
                                  labelText: 'Plan Title',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _notesController,
                                decoration: InputDecoration(
                                  labelText: 'Clinical Instructions',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _showAddComboOrCustomDialog(
                                    context,
                                    slots,
                                    presetCategory: 'breakfast',
                                  ),
                                  icon: const Icon(Icons.add, size: 15),
                                  label: const Text('+ Breakfast Combo'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _showAddComboOrCustomDialog(
                                    context,
                                    slots,
                                    presetCategory: 'lunch',
                                  ),
                                  icon: const Icon(Icons.add, size: 15),
                                  label: const Text('+ Lunch Combo'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _showAddComboOrCustomDialog(
                                    context,
                                    slots,
                                    presetCategory: 'dinner',
                                  ),
                                  icon: const Icon(Icons.add, size: 15),
                                  label: const Text('+ Dinner Combo'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _showAddComboOrCustomDialog(
                                    context,
                                    slots,
                                    presetCategory: 'custom',
                                  ),
                                  icon: const Icon(Icons.access_time_rounded, size: 15),
                                  label: const Text('+ Custom Meal & Time'),
                                ),
                              ],
                            ),
                            TextButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => AdminDietPlanEditorScreen(
                                      targetUserId: effectiveSelectedId,
                                      targetUserName: effectiveSelectedName,
                                      existingPlanId: activePublished?.planId,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.tune_rounded, size: 16),
                              label: const Text(
                                'Open Multi-Meal Clinical Editor →',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // MealPlanEditor
                  MealPlanEditor(
                    key: ValueKey('${effectiveSelectedId}_${startDateStr}_$_editorSeed'),
                    dateString: '$startDateStr (${_durationDays}d)',
                    patientName: effectiveSelectedName,
                    slots: slots,
                    reviewedIntakeRevision:
                        activePublished != null ? activePublished.version + 1 : 1,
                    isSaving: _isSaving,
                    onSave: (draftSlots, isPublish) => _handleSavePlan(
                      effectiveSelectedId,
                      effectiveSelectedName,
                      draftSlots,
                      isPublish,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Historical Plan Versions & Saved Drafts
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor, width: 1.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.history_rounded, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Text(
                              'Plan History & Drafts (${allUserPlans.length})',
                              style: AppTypography.title(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Published plan versions are immutable for historical audit consistency. Clone a past version to publish future updates.',
                          style: AppTypography.caption(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (allUserPlans.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'No saved drafts or published plans yet for this patient.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        else
                          ...allUserPlans.map((p) {
                            final isDraft = p.isDraft;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDraft
                                          ? AppColors.amber.withValues(alpha: 0.14)
                                          : const Color(0xFF10B981)
                                              .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      isDraft ? 'DRAFT' : 'v${p.version} LIVE',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: isDraft
                                            ? const Color(0xFFB45309)
                                            : const Color(0xFF047857),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          '${p.effectiveStartDate}${p.effectiveEndDate != null ? ' → ${p.effectiveEndDate}' : ''} • ${p.meals.length} meals',
                                          style: AppTypography.caption(fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _loadPlanIntoBuilder(
                                      p,
                                      asFutureClone: !isDraft,
                                    ),
                                    icon: Icon(
                                      isDraft
                                          ? Icons.edit_note_rounded
                                          : Icons.copy_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      isDraft ? 'Resume Draft' : 'Future Version',
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final _patientDateMealsProvider =
    StreamProvider.family<Map<String, MealLogModel>, String>(
  (ref, compoundKey) {
    final idx = compoundKey.lastIndexOf('_');
    final uid = compoundKey.substring(0, idx);
    final date = compoundKey.substring(idx + 1);
    return ref.watch(mealRepositoryProvider).getMealLogsForDateStream(uid, date);
  },
);
