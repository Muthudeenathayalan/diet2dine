import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/meal_plan_editor.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../meals/controllers/meal_controller.dart';
import '../../../meals/models/meal_log_model.dart';
import '../../../health_trackers/controllers/health_tracker_controllers.dart';
import '../../controllers/diet_plan_controller.dart';
import '../../models/clinical_recipe_model.dart';
import '../../models/diet_plan_model.dart';
import '../../models/meal_combo_models.dart';
import '../../models/meal_combo_template_model.dart';
import '../../models/meal_model.dart';
import '../../models/meal_timing_sync_policy.dart';
import '../../repositories/meal_combo_template_repository.dart';
import '../../repositories/recipe_repository.dart';
import '../widgets/combo_library_table_editor.dart';
import '../widgets/custom_meal_combo_builder.dart';
import '../widgets/patient_combo_assignment_builder.dart';
import 'admin_diet_plan_editor_screen.dart';
import 'admin_food_library_screen.dart';

enum _PlanBuilderMode { assignPlan, comboLibrary }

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
  int _durationDays = 14;
  bool _isSaving = false;
  int _editorSeed = 0;
  _PlanBuilderMode _workspaceMode = _PlanBuilderMode.assignPlan;
  bool _showCustomComboBuilder = true;
  MealModel? _editingCombo;
  String? _editingComboDocId;

  final _titleController = TextEditingController(
    text: 'Personalized Clinical Nutrition Plan',
  );
  final _notesController = TextEditingController(
    text: 'Follow circadian timings and warm hydration before main meals.',
  );

  List<PlanSlotDraft>? _loadedTemplateSlots;
  String? _slotsOwnerUserId;
  String? _seededFromPlanId;
  String? _editingDraftId;
  String? _autoSeededStep3DatesKey;

  @override
  void initState() {
    super.initState();
    _selectedUserId = widget.initialUserId ?? '';
    _selectedStartDate = DateTime.now();
  }

  @override
  void didUpdateWidget(covariant AdminMealPlanBuilderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialUserId != null &&
        widget.initialUserId!.isNotEmpty &&
        widget.initialUserId != oldWidget.initialUserId) {
      setState(() {
        _selectedUserId = widget.initialUserId!;
        _loadedTemplateSlots = null;
        _editingDraftId = null;
        _editorSeed++;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  List<PlanSlotDraft> _buildSlots({
    required String ownerUserId,
    required Set<String> completedSlotIds,
    DietPlanModel? seedPlan,
  }) {
    if (_slotsOwnerUserId != ownerUserId) {
      _slotsOwnerUserId = ownerUserId;
      _loadedTemplateSlots = null;
      _seededFromPlanId = null;
    }

    if (_loadedTemplateSlots != null) {
      // Only upgrade default slots if an active published plan arrived asynchronously after initial build
      if (_seededFromPlanId == null && seedPlan != null && seedPlan.meals.isNotEmpty) {
        _seededFromPlanId = seedPlan.planId;
      } else {
        return _loadedTemplateSlots!.map((s) {
          s.isCompletedAndProtected =
              completedSlotIds.contains(s.slotId.toLowerCase());
          return s;
        }).toList();
      }
    }

    if (seedPlan != null && seedPlan.meals.isNotEmpty) {
      _seededFromPlanId = seedPlan.planId;
      _loadedTemplateSlots = seedPlan.meals.map((m) {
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
      return _loadedTemplateSlots!;
    }

    _loadedTemplateSlots = [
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
    return _loadedTemplateSlots!;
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

    try {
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
                        color: AdminColors.primary,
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
                        if (picked != null && ctx.mounted) {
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
                  backgroundColor: AdminColors.primary,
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
    } finally {
      customLabelCtrl.dispose();
      nameCtrl.dispose();
      portionCtrl.dispose();
      noteCtrl.dispose();
    }
  }

  Future<void> _handleSavePlan(
    String targetUserId,
    String targetUserName,
    List<PlanSlotDraft> slots,
    bool isPublish,
  ) async {
    setState(() => _isSaving = true);

    try {
      final adminUid = ref.read(authStateProvider).value?.uid ??
          ref.read(currentUserModelProvider).value?.uid ??
          '';
      if (adminUid.isEmpty) {
        throw Exception('Clinician sign-in session not found.');
      }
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
        durationDays: _durationDays,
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
          final controllerErr = ref.read(dietPlanControllerProvider).error;
          throw Exception(controllerErr ?? 'Failed to publish diet plan.');
        }
        _editingDraftId = null;
        _loadedTemplateSlots = slots;
        _seededFromPlanId = publishedId;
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
            backgroundColor: AdminColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving plan: $e'),
            backgroundColor: AdminColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _handleComboAssignmentSaveOrPublish({
    required String targetUserId,
    required String targetUserName,
    required String title,
    required String notes,
    MealComboTemplateModel? breakfast,
    MealComboTemplateModel? lunch,
    MealComboTemplateModel? dinner,
    required Map<String, String> prescribedTimes,
    List<CustomMealSlotAssignment> customMeals = const [],
    required bool isPublish,
    String? existingDraftId,
    DietPlanModel? activePublished,
  }) async {
    setState(() => _isSaving = true);
    try {
      final adminUid = ref.read(authStateProvider).value?.uid ??
          ref.read(currentUserModelProvider).value?.uid ??
          '';
      if (adminUid.isEmpty) {
        throw Exception('Clinician sign-in session not found.');
      }
      final nextVersion = (activePublished?.version ?? 0) + 1;
      final status = isPublish ? 'published' : 'draft';
      final startStr = DateFormat('yyyy-MM-dd').format(_selectedStartDate);
      final endDate = _selectedStartDate.add(Duration(days: _durationDays - 1));
      final endStr = DateFormat('yyyy-MM-dd').format(endDate);

      final bfTime = prescribedTimes[MealCategories.breakfast] ??
          MealTimingSyncPolicy.defaultMealTimes[MealCategories.breakfast]!;
      final lnTime = prescribedTimes[MealCategories.lunch] ??
          MealTimingSyncPolicy.defaultMealTimes[MealCategories.lunch]!;
      final dnTime = prescribedTimes[MealCategories.dinner] ??
          MealTimingSyncPolicy.defaultMealTimes[MealCategories.dinner]!;

      // Immutable meal snapshots captured at assignment time so later edits to
      // reusable templates do not alter already-assigned plans.
      final meals = <MealModel>[
        if (breakfast != null)
          breakfast.toMealModelSnapshot(
            mealId: 'breakfast',
            time: bfTime,
            order: 0,
            status: status,
            version: nextVersion,
          ),
        if (lunch != null)
          lunch.toMealModelSnapshot(
            mealId: 'lunch',
            time: lnTime,
            order: 1,
            status: status,
            version: nextVersion,
          ),
        if (dinner != null)
          dinner.toMealModelSnapshot(
            mealId: 'dinner',
            time: dnTime,
            order: 2,
            status: status,
            version: nextVersion,
          ),
        for (int i = 0; i < customMeals.length; i++)
          () {
            final c = customMeals[i];
            final snap = c.template.toMealModelSnapshot(
              mealId: 'custom_${i + 1}_${c.slotKey}',
              time: c.targetTime,
              order: 3 + i,
              status: status,
              version: nextVersion,
            );
            final customSlotName = c.slotLabel.trim();
            final templateName = snap.name.trim();
            final effectiveName = customSlotName.isNotEmpty
                ? (templateName.isEmpty ||
                        templateName.toLowerCase().startsWith('custom ') ||
                        templateName.toLowerCase() == customSlotName.toLowerCase()
                    ? customSlotName
                    : templateName)
                : templateName;
            return snap.copyWith(
              mealType: c.categoryKey,
              name: effectiveName,
              customSlotName: customSlotName.isNotEmpty ? customSlotName : null,
            );
          }(),
      ];
      if (meals.isEmpty) {
        throw Exception('Please add at least one meal before saving or publishing.');
      }

      // Chronologically sort meals by time (earliest AM to latest PM)
      int minutesOfDay(String raw) {
        final tod = MealTimingSyncPolicy.parseOrFallback(
          raw,
          const TimeOfDay(hour: 12, minute: 0),
        );
        return tod.hour * 60 + tod.minute;
      }

      meals.sort((a, b) => minutesOfDay(a.time).compareTo(minutesOfDay(b.time)));
      for (int i = 0; i < meals.length; i++) {
        meals[i] = meals[i].copyWith(order: i);
      }

      final selectedComboIds = <String, String>{
        if (breakfast != null) 'breakfast': breakfast.templateId,
        if (lunch != null) 'lunch': lunch.templateId,
        if (dinner != null) 'dinner': dinner.templateId,
        for (int i = 0; i < customMeals.length; i++)
          'custom_${i + 1}': customMeals[i].template.templateId,
      };

      final plan = DietPlanModel(
        planId: existingDraftId ??
            'draft_${targetUserId}_${DateTime.now().millisecondsSinceEpoch}',
        userId: targetUserId,
        title: title.isNotEmpty
            ? title
            : '$_durationDays-Day Personalized Nutrition Plan',
        notes: notes,
        effectiveStartDate: startStr,
        effectiveEndDate: endStr,
        durationDays: _durationDays,
        selectedComboIds: selectedComboIds,
        meals: meals,
        status: status,
        version: nextVersion,
        publishedBy: adminUid,
      );

      if (isPublish) {
        final publishedId = await ref
            .read(dietPlanControllerProvider.notifier)
            .publish(plan: plan, adminId: adminUid);
        if (publishedId == null) {
          final err = ref.read(dietPlanControllerProvider).error;
          throw Exception(err ?? 'Failed to publish assigned combo plan.');
        }
        // Sync active prescribed timings to patients/{uid}.circadianSchedule + users/{uid}.clinicalIntake
        // so Admin's updated times immediately sync live to the patient's mobile app!
        try {
          final circadianMap = <String, String>{
            'breakfast': bfTime,
            'lunch': lnTime,
            'dinner': dnTime,
            for (final c in customMeals)
              if (c.targetTime.trim().isNotEmpty) c.categoryKey: c.targetTime.trim(),
          };
          await FirebaseConfig.firestore
              .collection('patients')
              .doc(targetUserId)
              .set({
            'circadianSchedule': circadianMap,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          final customOthersTime = customMeals
              .where((c) => c.categoryKey == MealCategories.others)
              .map((c) => c.targetTime.trim())
              .firstOrNull;
          final bedMealTime = customMeals
              .where((c) => c.categoryKey == MealCategories.bedtime)
              .map((c) => c.targetTime.trim())
              .firstOrNull;
          await FirebaseConfig.firestore
              .collection('users')
              .doc(targetUserId)
              .set({
            'clinicalIntake': {
              'breakfastTime': bfTime,
              'lunchTime': lnTime,
              'dinnerTime': dnTime,
              if (bedMealTime != null && bedMealTime.isNotEmpty)
                'bedTime': bedMealTime,
              if (customOthersTime != null && customOthersTime.isNotEmpty)
                'customScheduleSlotTime': customOthersTime,
            },
          }, SetOptions(merge: true));
        } catch (_) {}
      } else {
        final saved = await ref
            .read(dietPlanControllerProvider.notifier)
            .saveDraft(plan);
        if (!saved) {
          throw Exception('Failed to save combo assignment draft.');
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isPublish
                  ? 'Published $_durationDays-day plan ($startStr to $endStr) for $targetUserName and synced to mobile app!'
                  : 'Saved $_durationDays-day combo draft for $targetUserName.',
            ),
            backgroundColor: AdminColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving combo assignment: $e'),
            backgroundColor: AdminColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
        backgroundColor: AdminColors.primary,
      ),
    );
  }

  Future<void> _handleComboDraft(
    String targetUserId,
    String targetUserName,
    MealModel combo,
    String scheduledDate,
  ) async {
    setState(() => _isSaving = true);
    try {
      final adminUid = ref.read(authStateProvider).value?.uid ?? 'admin';
      final savedComboId = await ref
          .read(dietPlanRepositoryProvider)
          .saveMealComboRecord(
            userId: targetUserId,
            combo: combo.copyWith(status: 'draft'),
            status: 'draft',
            adminId: adminUid,
            comboId: _editingComboDocId,
            scheduledDate: scheduledDate,
          );
      if (!mounted) return;
      setState(() {
        _editingCombo = combo.copyWith(status: 'draft');
        _editingComboDocId = savedComboId;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved custom ${MealCategories.label(combo.mealType)} combo draft for $targetUserName.',
          ),
          backgroundColor: AdminColors.primary,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving combo draft: $e'),
            backgroundColor: AdminColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleComboPublish(
    String targetUserId,
    String targetUserName,
    MealModel combo,
    String scheduledDate,
    DietPlanModel? activePublished,
  ) async {
    if (!combo.hasVerifiedNutrition) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please verify nutrition & unit conversions for all items before publishing.',
            ),
            backgroundColor: AdminColors.error,
          ),
        );
      }
      return;
    }

    setState(() => _isSaving = true);
    try {
      final adminUid = ref.read(authStateProvider).value?.uid ?? 'admin';
      final nextVersion = (activePublished?.version ?? 0) + 1;
      final existingMeals = List<MealModel>.from(activePublished?.meals ?? const []);
      final normalizedCat = MealCategories.normalize(combo.mealType);
      final targetMealId = normalizedCat == 'others'
          ? (combo.mealId.isNotEmpty && combo.mealId.toLowerCase() != 'others'
              ? combo.mealId
              : 'custom_${DateTime.now().millisecondsSinceEpoch}')
          : normalizedCat;

      final updatedMeal = combo.copyWith(
        mealId: targetMealId,
        mealType: normalizedCat,
        status: nextVersion > 1 ? 'updated' : 'published',
        version: nextVersion,
        order: existingMeals.length,
      );

      final idx = normalizedCat == 'others'
          ? existingMeals.indexWhere((m) => m.mealId == targetMealId)
          : existingMeals.indexWhere(
              (m) =>
                  MealCategories.normalize(m.mealType) == normalizedCat ||
                  m.mealId.toLowerCase() == normalizedCat,
            );
      if (idx >= 0) {
        existingMeals[idx] = updatedMeal.copyWith(order: idx);
      } else {
        existingMeals.add(updatedMeal);
      }

      final startStr = scheduledDate.isNotEmpty
          ? scheduledDate
          : DateFormat('yyyy-MM-dd').format(_selectedStartDate);
      final endDate = (DateTime.tryParse(startStr) ?? DateTime.now())
          .add(Duration(days: _durationDays - 1));
      final endStr = DateFormat('yyyy-MM-dd').format(endDate);

      final plan = DietPlanModel(
        planId: 'plan_${targetUserId}_v$nextVersion',
        userId: targetUserId,
        title: _titleController.text.trim().isNotEmpty
            ? _titleController.text.trim()
            : 'Personalized $_durationDays-Day Nutrition Plan',
        notes: _notesController.text.trim(),
        effectiveStartDate: startStr,
        effectiveEndDate: endStr,
        meals: existingMeals,
        status: 'published',
        version: nextVersion,
        publishedBy: adminUid,
      );

      final publishedId = await ref
          .read(dietPlanControllerProvider.notifier)
          .publish(plan: plan, adminId: adminUid);
      if (publishedId == null) {
        final err = ref.read(dietPlanControllerProvider).error;
        throw Exception(err ?? 'Failed to publish meal combo.');
      }

      await ref.read(dietPlanRepositoryProvider).saveMealComboRecord(
            userId: targetUserId,
            combo: updatedMeal,
            status: 'published',
            adminId: adminUid,
            comboId: _editingComboDocId,
            scheduledDate: startStr,
          );

      if (!mounted) return;
      setState(() {
        _editingCombo = updatedMeal;
        _editingComboDocId = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Published "${updatedMeal.name}" (${updatedMeal.effectiveCalories} kcal) to $targetUserName (v$nextVersion) & synced to mobile app!',
          ),
          backgroundColor: AdminColors.primary,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error publishing combo: $e'),
            backgroundColor: AdminColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = AdminColors.surfaceLight;
    final borderColor = AdminColors.borderLight;
    final textColor = AdminColors.textLight;

    final allPatientsAsync = ref.watch(allPatientsProvider);
    final patientModels = allPatientsAsync.value ?? [];

    if (allPatientsAsync.isLoading && patientModels.isEmpty) {
      return const Scaffold(
        backgroundColor: AdminColors.backgroundLight,
        body: Center(
          child: CircularProgressIndicator(color: AdminColors.primary),
        ),
      );
    }

    if (patientModels.isEmpty) {
      return Scaffold(
        backgroundColor: AdminColors.backgroundLight,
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
                Icon(Icons.people_outline_rounded, size: 48, color: AdminColors.textSecondary),
                SizedBox(height: 12),
                Text(
                  'No patients assigned to your care yet.',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6),
                Text(
                  'Once a patient is assigned by the Super Admin, you can compose, save drafts, and publish plans here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AdminColors.textSecondary),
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
    final rawUserPlans = userPlansAsync.value ?? [];
    final hasVersionedDocs = rawUserPlans.any(
      (p) => p.planId.startsWith('plan_${effectiveSelectedId}_v') ||
          (p.version > 0 && p.planId != 'plan_$effectiveSelectedId'),
    );
    final seenPlanVersions = <int>{};
    final allUserPlans = rawUserPlans.where((p) {
      if (hasVersionedDocs && p.planId == 'plan_$effectiveSelectedId') {
        return false; // Avoid showing both active pointer doc and vN snapshot
      }
      if (!p.isDraft &&
          p.version > 0 &&
          !seenPlanVersions.add(p.version)) {
        return false;
      }
      return true;
    }).toList();
    final publishedPlans = allUserPlans.where((p) => p.isPublished).toList();
    final activePublished = publishedPlans.isNotEmpty ? publishedPlans.first : null;
    final draftPlans = allUserPlans.where((p) => p.isDraft).toList();
    final latestDraft = draftPlans.isNotEmpty ? draftPlans.first : null;
    final comboTemplates =
        ref.watch(mealComboTemplatesProvider).value ??
        const <MealComboTemplateModel>[];
    final foodsList =
        ref.watch(cloudCustomRecipesProvider).value ??
        const <ClinicalRecipeModel>[];

    final todayLogsStream = isToday
        ? ref.watch(_patientDateMealsProvider('${effectiveSelectedId}_$todayStr'))
        : const AsyncValue<Map<String, MealLogModel>>.data({});
    final completedSlotIds = <String>{
      for (final m
          in (todayLogsStream.value ?? const <String, MealLogModel>{}).values)
        if (m.completed) m.mealId.toLowerCase(),
    };

    final slots = _buildSlots(
      ownerUserId: effectiveSelectedId,
      completedSlotIds: completedSlotIds,
      seedPlan: _loadedTemplateSlots == null || _seededFromPlanId == null
          ? activePublished
          : null,
    );

    return Scaffold(
      backgroundColor: AdminColors.backgroundLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Workspace Mode Switcher
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderColor, width: 1.2),
                    ),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset(
                                'assets/images/admin_plan_studio.jpg',
                                width: 58,
                                height: 48,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Daily Diet Plan Studio',
                                    style: AppTypography.serifHeading(
                                      fontSize: 20,
                                      color: textColor,
                                    ),
                                  ),
                                  Text(
                                    'Compose bespoke patient meals or reuse Breakfast, Lunch & Dinner combos in one split-screen view.',
                                    style: AppTypography.caption(
                                      fontSize: 12,
                                      color: AdminColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SegmentedButton<_PlanBuilderMode>(
                          segments: const [
                            ButtonSegment<_PlanBuilderMode>(
                              value: _PlanBuilderMode.assignPlan,
                              icon: Icon(Icons.assignment_turned_in_outlined,
                                  size: 17),
                              label: Text('Patient Studio'),
                            ),
                            ButtonSegment<_PlanBuilderMode>(
                              value: _PlanBuilderMode.comboLibrary,
                              icon: Icon(Icons.restaurant_menu_rounded,
                                  size: 17),
                              label: Text('Combo Library'),
                            ),
                          ],
                          selected: {_workspaceMode},
                          onSelectionChanged: (sel) {
                            setState(() => _workspaceMode = sel.first);
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  if (_workspaceMode == _PlanBuilderMode.assignPlan) ...[
                    Builder(
                      builder: (context) {
                        final intakeMap = ref
                            .watch(patientIntakeMapProvider(effectiveSelectedId))
                            .value;
                        final step3Schedule =
                            MealTimingSyncPolicy.extractStep3Schedule(intakeMap);
                        final preferredTimes =
                            step3Schedule.toPreferredMealMap();
                        final step3DatesKey =
                            '$effectiveSelectedId:${step3Schedule.programStartDate ?? ""}:${step3Schedule.programEndDate ?? ""}';
                        if (activePublished == null &&
                            latestDraft == null &&
                            _autoSeededStep3DatesKey != step3DatesKey &&
                            (step3Schedule.parsedStartDate != null ||
                                step3Schedule.resolvedDurationDays != null)) {
                          _autoSeededStep3DatesKey = step3DatesKey;
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted) return;
                            setState(() {
                              if (step3Schedule.parsedStartDate != null) {
                                _selectedStartDate =
                                    step3Schedule.parsedStartDate!;
                              }
                              if (step3Schedule.resolvedDurationDays != null) {
                                _durationDays =
                                    step3Schedule.resolvedDurationDays!;
                              }
                            });
                          });
                        }
                        return PatientComboAssignmentBuilder(
                          key: ValueKey('combo_assign_$effectiveSelectedId'),
                          patients: patients,
                          selectedUserId: effectiveSelectedId,
                          onPatientChanged: (val) {
                            setState(() {
                              _selectedUserId = val;
                              _loadedTemplateSlots = null;
                              _editingDraftId = null;
                              _autoSeededStep3DatesKey = null;
                              _editorSeed++;
                            });
                          },
                          templates: comboTemplates,
                          foods: foodsList,
                          patientPreferredTimes: preferredTimes,
                          patientStep3Schedule: step3Schedule,
                          onApplyStep3Dates: (start, duration) {
                            setState(() {
                              _selectedStartDate = start;
                              _durationDays = duration;
                            });
                          },
                          onUpdateCircadianTimes: (updatedSchedule) async {
                            try {
                              await FirebaseConfig.firestore
                                  .collection('patients')
                                  .doc(effectiveSelectedId)
                                  .set({
                                'circadianSchedule': updatedSchedule,
                                'updatedAt': FieldValue.serverTimestamp(),
                              }, SetOptions(merge: true));
                              final intakeUpdates = <String, dynamic>{
                                if (updatedSchedule['wake_up'] != null)
                                  'wakeUpTime': updatedSchedule['wake_up'],
                                if (updatedSchedule['breakfast'] != null)
                                  'breakfastTime': updatedSchedule['breakfast'],
                                if (updatedSchedule['lunch'] != null)
                                  'lunchTime': updatedSchedule['lunch'],
                                if (updatedSchedule['dinner'] != null)
                                  'dinnerTime': updatedSchedule['dinner'],
                                if (updatedSchedule['bed_time'] != null)
                                  'bedTime': updatedSchedule['bed_time'],
                                if (updatedSchedule['others'] != null)
                                  'customScheduleSlotTime':
                                      updatedSchedule['others'],
                              };
                              if (intakeUpdates.isNotEmpty) {
                                await FirebaseConfig.firestore
                                    .collection('users')
                                    .doc(effectiveSelectedId)
                                    .set(
                                      {'clinicalIntake': intakeUpdates},
                                      SetOptions(merge: true),
                                    );
                              }
                            } catch (e) {
                              debugPrint(
                                '[AdminPlanBuilder] circadian time sync note: $e',
                              );
                            }
                          },
                          activePublishedPlan: activePublished,
                          latestDraftPlan: latestDraft,
                          startDate: _selectedStartDate,
                          durationDays: _durationDays,
                          onStartDateChanged: (picked) {
                            setState(() {
                              _selectedStartDate = picked;
                              _editorSeed++;
                            });
                          },
                          onDurationChanged: (days) {
                            setState(() => _durationDays = days);
                          },
                          isSaving: _isSaving,
                          onOpenComboLibrary: () {
                            setState(() {
                              _workspaceMode = _PlanBuilderMode.comboLibrary;
                            });
                          },
                          onCreateScratchCombo: (newTpl) async {
                            final messenger = ScaffoldMessenger.of(context);
                            final uid = ref.read(authStateProvider).value?.uid;
                            final scopedTpl = newTpl.targetUserId == effectiveSelectedId
                                ? newTpl
                                : newTpl.copyWith(
                                    targetUserId: effectiveSelectedId,
                                    targetUserName: effectiveSelectedName,
                                  );
                            await ref
                                .read(mealComboTemplateRepositoryProvider)
                                .saveTemplate(scopedTpl, updatedBy: uid);
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Saved custom ${MealCategories.label(scopedTpl.category)} "${scopedTpl.name}" for $effectiveSelectedName.',
                                  ),
                                  backgroundColor: AdminColors.primary,
                                ),
                              );
                            }
                          },
                          onCreateCustomFood: (newFood) async {
                            final uid = ref.read(authStateProvider).value?.uid;
                            await ref
                                .read(recipeRepositoryProvider)
                                .saveRecipe(newFood, updatedBy: uid);
                          },
                          onDeleteComboTemplate: (tplId) async {
                            final messenger = ScaffoldMessenger.of(context);
                            await ref
                                .read(mealComboTemplateRepositoryProvider)
                                .deleteTemplate(tplId);
                            if (mounted) {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Removed combo template.'),
                                ),
                              );
                            }
                          },
                          onSaveOrPublish: ({
                            required String title,
                            required String notes,
                            required MealComboTemplateModel breakfast,
                            required MealComboTemplateModel lunch,
                            required MealComboTemplateModel dinner,
                            required Map<String, String> prescribedTimes,
                            required bool isPublish,
                            String? existingDraftId,
                          }) =>
                              _handleComboAssignmentSaveOrPublish(
                            targetUserId: effectiveSelectedId,
                            targetUserName: effectiveSelectedName,
                            title: title,
                            notes: notes,
                            breakfast: breakfast,
                            lunch: lunch,
                            dinner: dinner,
                            prescribedTimes: prescribedTimes,
                            isPublish: isPublish,
                            existingDraftId: existingDraftId,
                            activePublished: activePublished,
                          ),
                          onSaveOrPublishWithCustom: ({
                            required String title,
                            required String notes,
                            MealComboTemplateModel? breakfast,
                            MealComboTemplateModel? lunch,
                            MealComboTemplateModel? dinner,
                            required Map<String, String> prescribedTimes,
                            required List<CustomMealSlotAssignment> customMeals,
                            required bool isPublish,
                            String? existingDraftId,
                          }) =>
                              _handleComboAssignmentSaveOrPublish(
                            targetUserId: effectiveSelectedId,
                            targetUserName: effectiveSelectedName,
                            title: title,
                            notes: notes,
                            breakfast: breakfast,
                            lunch: lunch,
                            dinner: dinner,
                            prescribedTimes: prescribedTimes,
                            customMeals: customMeals,
                            isPublish: isPublish,
                            existingDraftId: existingDraftId,
                            activePublished: activePublished,
                          ),
                        );
                      },
                    ),
                  ] else if (_workspaceMode == _PlanBuilderMode.comboLibrary) ...[
                    ComboLibraryTableEditor(
                      templates: comboTemplates
                          .where((t) => !t.isPatientSpecific)
                          .toList(),
                      foods: foodsList,
                      onSaveTemplate: (tpl) async {
                        final messenger = ScaffoldMessenger.of(context);
                        final uid = ref.read(authStateProvider).value?.uid;
                        await ref
                            .read(mealComboTemplateRepositoryProvider)
                            .saveTemplate(tpl, updatedBy: uid);
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Saved reusable combo "${tpl.name}".'),
                              backgroundColor: AdminColors.primary,
                            ),
                          );
                        }
                      },
                      onDuplicateTemplate: (tpl) async {
                        final messenger = ScaffoldMessenger.of(context);
                        final uid = ref.read(authStateProvider).value?.uid;
                        final copy = await ref
                            .read(mealComboTemplateRepositoryProvider)
                            .duplicateTemplate(tpl, updatedBy: uid);
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Duplicated "${copy.name}".'),
                              backgroundColor: AdminColors.primary,
                            ),
                          );
                        }
                      },
                      onDeleteTemplate: (templateId) async {
                        final messenger = ScaffoldMessenger.of(context);
                        await ref
                            .read(mealComboTemplateRepositoryProvider)
                            .deleteTemplate(templateId);
                        if (mounted) {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Deleted template from library.'),
                            ),
                          );
                        }
                      },
                      onCreateCustomFood: (newFood) async {
                        final uid = ref.read(authStateProvider).value?.uid;
                        await ref
                            .read(recipeRepositoryProvider)
                            .saveRecipe(newFood, updatedBy: uid);
                      },
                      onUseInAssignment: (_) {
                        setState(() {
                          _workspaceMode = _PlanBuilderMode.assignPlan;
                        });
                      },
                    ),
                  ] else ...[
                  // Patient, Duration & Schedule Controls
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AdminColors.cardShadow,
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
                                  if (picked != null && mounted) {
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
                                'Open Multi-Meal Clinical Editor',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Builder Mode Switcher
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment<bool>(
                        value: true,
                        icon: Icon(Icons.restaurant_menu_rounded, size: 18),
                        label: Text('Custom Meal Combo Builder'),
                      ),
                      ButtonSegment<bool>(
                        value: false,
                        icon: Icon(Icons.view_agenda_outlined, size: 18),
                        label: Text('Multi-Meal Plan Slots'),
                      ),
                    ],
                    selected: {_showCustomComboBuilder},
                    onSelectionChanged: (sel) {
                      setState(() => _showCustomComboBuilder = sel.first);
                    },
                  ),

                  const SizedBox(height: 18),

                  if (_showCustomComboBuilder) ...[
                    CustomMealComboBuilder(
                      key: ValueKey(
                        'combo_${effectiveSelectedId}_${_editingCombo?.mealId ?? 'new'}_${_editingCombo?.version ?? 0}',
                      ),
                      patientId: effectiveSelectedId,
                      patientName: effectiveSelectedName,
                      recipes: ref.watch(cloudCustomRecipesProvider).value ??
                          const <ClinicalRecipeModel>[],
                      initialMeal: _editingCombo,
                      initialScheduledDate: startDateStr,
                      isSaving: _isSaving,
                      onOpenFoodLibrary: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AdminFoodLibraryScreen(),
                          ),
                        );
                      },
                      onSaveDraft: (combo, schedDate) => _handleComboDraft(
                        effectiveSelectedId,
                        effectiveSelectedName,
                        combo,
                        schedDate,
                      ),
                      onPublish: (combo, schedDate) => _handleComboPublish(
                        effectiveSelectedId,
                        effectiveSelectedName,
                        combo,
                        schedDate,
                        activePublished,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _SavedCombosPanel(
                      userId: effectiveSelectedId,
                      onEditCombo: (comboId, meal) {
                        setState(() {
                          _editingComboDocId = comboId;
                          _editingCombo = meal;
                        });
                      },
                    ),
                  ] else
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
                  ],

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
                            const Icon(Icons.history_rounded, color: AdminColors.primary),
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
                            color: AdminColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (allUserPlans.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'No saved drafts or published plans yet for this patient.',
                              style: TextStyle(color: AdminColors.textSecondary),
                            ),
                          )
                        else
                          ...allUserPlans.map((p) {
                            final isDraft = p.isDraft;
                            final isCurrentLive =
                                !isDraft &&
                                !p.isArchived &&
                                p.planId == activePublished?.planId;
                            final badgeText = isDraft
                                ? 'DRAFT'
                                : (p.isArchived
                                      ? 'v${p.version} ARCHIVED'
                                      : (isCurrentLive
                                            ? 'v${p.version} LIVE'
                                            : 'v${p.version} PAST'));
                            final badgeColor = isDraft
                                ? const Color(0xFFB45309)
                                : (isCurrentLive
                                      ? const Color(0xFF047857)
                                      : AdminColors.textSecondary);
                            final badgeBg = isDraft
                                ? AdminColors.amber.withValues(alpha: 0.14)
                                : (isCurrentLive
                                      ? const Color(0xFF10B981)
                                          .withValues(alpha: 0.15)
                                      : AdminColors.border.withValues(alpha: 0.45));
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AdminColors.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AdminColors.border),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeBg,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      badgeText,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: badgeColor,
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
                                          '${p.effectiveStartDate}${p.effectiveEndDate != null ? ' to ${p.effectiveEndDate}' : ''} • ${p.meals.length} meals',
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
                                  if (p.status.toLowerCase() != 'archived')
                                    IconButton(
                                      tooltip: 'Archive plan revision',
                                      icon: const Icon(
                                        Icons.archive_outlined,
                                        size: 18,
                                        color: AdminColors.textSecondary,
                                      ),
                                      onPressed: () async {
                                        final messenger =
                                            ScaffoldMessenger.of(context);
                                        final uid = ref
                                            .read(authStateProvider)
                                            .value
                                            ?.uid;
                                        await ref
                                            .read(dietPlanRepositoryProvider)
                                            .archivePlan(p.planId, adminId: uid);
                                        if (mounted) {
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Archived plan "${p.title}" (meal logs preserved).',
                                              ),
                                            ),
                                          );
                                        }
                                      },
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

final _patientMealCombosProvider =
    StreamProvider.family<List<Map<String, dynamic>>, String>(
  (ref, uid) => ref.watch(dietPlanRepositoryProvider).streamPatientMealCombos(uid),
);

class _SavedCombosPanel extends ConsumerWidget {
  final String userId;
  final void Function(String comboId, MealModel meal) onEditCombo;

  const _SavedCombosPanel({
    required this.userId,
    required this.onEditCombo,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final combos = ref.watch(_patientMealCombosProvider(userId)).value ?? const [];
    if (combos.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bookmarks_outlined, color: AdminColors.primary, size: 18),
              SizedBox(width: 8),
              Text(
                'Saved Custom Meal Combos & Drafts',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...combos.map((map) {
            final meal = MealModel.fromMap(map);
            final comboId = map['comboId']?.toString() ?? meal.mealId;
            final status = map['status']?.toString() ?? meal.status;
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${meal.name} (${MealCategories.label(meal.mealType)})',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              subtitle: Text(
                '${status.toUpperCase()} • ${meal.effectiveCalories ?? 0} kcal • P ${(meal.effectiveProtein ?? 0).toStringAsFixed(1)}g C ${(meal.effectiveCarbs ?? 0).toStringAsFixed(1)}g F ${(meal.effectiveFats ?? 0).toStringAsFixed(1)}g • ${meal.foodItems.length} item(s)',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: Wrap(
                spacing: 6,
                children: [
                  TextButton.icon(
                    onPressed: () => onEditCombo(comboId, meal),
                    icon: const Icon(Icons.edit_rounded, size: 16),
                    label: const Text('Load'),
                  ),
                ],
              ),
            );
          }),
        ],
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
