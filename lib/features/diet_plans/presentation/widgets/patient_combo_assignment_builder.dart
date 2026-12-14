import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/food_image_avatar.dart';
import '../../data/food_image_catalog.dart';
import '../../models/clinical_recipe_model.dart';
import '../../models/diet_plan_model.dart';
import '../../models/meal_combo_models.dart';
import '../../models/meal_combo_template_model.dart';
import '../../models/meal_timing_sync_policy.dart';
import '../../services/diet_plan_download_helper.dart';

/// Interactive Admin workspace to assign 1 reusable Breakfast, 1 Lunch, and 1
/// Dinner combo to a patient for a fixed daily regimen (defaulting to 14 days).
class PatientComboAssignmentBuilder extends StatefulWidget {
  final List<Map<String, String>> patients;
  final String selectedUserId;
  final ValueChanged<String> onPatientChanged;
  final List<MealComboTemplateModel> templates;
  final List<ClinicalRecipeModel> foods;
  final Map<String, String> patientPreferredTimes;
  final PatientStep3Schedule patientStep3Schedule;
  final void Function(DateTime startDate, int durationDays)? onApplyStep3Dates;
  final Future<void> Function(Map<String, String> updatedSchedule)?
      onUpdateCircadianTimes;
  final DietPlanModel? activePublishedPlan;
  final DietPlanModel? latestDraftPlan;
  final DateTime startDate;
  final int durationDays;
  final ValueChanged<DateTime> onStartDateChanged;
  final ValueChanged<int> onDurationChanged;
  final bool isSaving;
  final VoidCallback? onOpenComboLibrary;
  final Future<void> Function(MealComboTemplateModel template)?
      onCreateScratchCombo;
  final Future<void> Function(String templateId)? onDeleteComboTemplate;
  final Future<void> Function(ClinicalRecipeModel newFood)? onCreateCustomFood;
  final Future<void> Function({
    required String title,
    required String notes,
    required MealComboTemplateModel breakfast,
    required MealComboTemplateModel lunch,
    required MealComboTemplateModel dinner,
    required Map<String, String> prescribedTimes,
    required bool isPublish,
    String? existingDraftId,
  }) onSaveOrPublish;
  final Future<void> Function({
    required String title,
    required String notes,
    MealComboTemplateModel? breakfast,
    MealComboTemplateModel? lunch,
    MealComboTemplateModel? dinner,
    required Map<String, String> prescribedTimes,
    required List<CustomMealSlotAssignment> customMeals,
    required bool isPublish,
    String? existingDraftId,
  })? onSaveOrPublishWithCustom;

  const PatientComboAssignmentBuilder({
    super.key,
    required this.patients,
    required this.selectedUserId,
    required this.onPatientChanged,
    required this.templates,
    this.foods = const [],
    this.patientPreferredTimes = const {},
    this.patientStep3Schedule = const PatientStep3Schedule(),
    this.onApplyStep3Dates,
    this.onUpdateCircadianTimes,
    required this.activePublishedPlan,
    required this.latestDraftPlan,
    required this.startDate,
    this.durationDays = 14,
    required this.onStartDateChanged,
    required this.onDurationChanged,
    required this.isSaving,
    this.onOpenComboLibrary,
    this.onCreateScratchCombo,
    this.onDeleteComboTemplate,
    this.onCreateCustomFood,
    required this.onSaveOrPublish,
    this.onSaveOrPublishWithCustom,
  });

  @override
  State<PatientComboAssignmentBuilder> createState() =>
      _PatientComboAssignmentBuilderState();
}

class _CustomSlotTabDef {
  final String tabId;
  String slotLabel;
  String categoryKey;
  String targetTime;

  _CustomSlotTabDef({
    required this.tabId,
    required this.slotLabel,
    required this.categoryKey,
    required this.targetTime,
  });
}

class _PatientComboAssignmentBuilderState
    extends State<PatientComboAssignmentBuilder> {
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _patientSearchCtrl = TextEditingController();

  String _patientQuery = '';
  String _activeSlotCategory = MealCategories.breakfast;
  final Map<String, List<String>> _selectedComboIdsByCategory = {};
  String? _syncedPatientId;
  String? _editingDraftId;
  final Map<String, MealComboTemplateModel> _localScratchCombos = {};
  final List<_CustomSlotTabDef> _customSlotDefs = [];
  List<CustomMealSlotAssignment> _customSlots = [];
  String? _editedWakeUpTime;
  String? _editedBedTime;
  Map<String, String> _prescribedTimes = Map<String, String>.from(
    MealTimingSyncPolicy.defaultMealTimes,
  );

  @override
  void initState() {
    super.initState();
    _syncFromProps(force: true);
  }

  @override
  void didUpdateWidget(covariant PatientComboAssignmentBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedUserId != widget.selectedUserId ||
        oldWidget.activePublishedPlan?.planId !=
            widget.activePublishedPlan?.planId ||
        oldWidget.activePublishedPlan?.userId !=
            widget.activePublishedPlan?.userId ||
        oldWidget.latestDraftPlan?.planId != widget.latestDraftPlan?.planId ||
        oldWidget.latestDraftPlan?.userId != widget.latestDraftPlan?.userId ||
        oldWidget.patientStep3Schedule.signature() !=
            widget.patientStep3Schedule.signature() ||
        (oldWidget.templates.isEmpty && widget.templates.isNotEmpty)) {
      _syncFromProps(
        force: oldWidget.selectedUserId != widget.selectedUserId ||
            oldWidget.activePublishedPlan?.planId !=
                widget.activePublishedPlan?.planId ||
            oldWidget.latestDraftPlan?.planId != widget.latestDraftPlan?.planId,
      );
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    _patientSearchCtrl.dispose();
    super.dispose();
  }

  String _slugify(String raw) {
    final cleaned = raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? 'slot' : cleaned;
  }

  String _customTabIdForLabel(String label) => 'custom_tab_${_slugify(label)}';

  String _inferCategoryFromLabel(String label) {
    final lower = label.trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    if (lower.contains('early') && lower.contains('morning')) {
      return MealCategories.earlyMorning;
    }
    if (lower.contains('pre') && lower.contains('workout')) {
      return MealCategories.preWorkout;
    }
    if (lower.contains('bed') && lower.contains('time')) {
      return MealCategories.bedtime;
    }
    if (lower == 'bedtime') return MealCategories.bedtime;
    if (lower.startsWith('breakfast')) return MealCategories.breakfast;
    if (lower.startsWith('lunch')) return MealCategories.lunch;
    if (lower.startsWith('dinner')) return MealCategories.dinner;
    return MealCategories.others;
  }

  int _minutesOfDay(String rawTime) {
    final tod = MealTimingSyncPolicy.parseOrFallback(
      rawTime,
      const TimeOfDay(hour: 12, minute: 0),
    );
    return tod.hour * 60 + tod.minute;
  }

  bool _isRealCombo(CustomMealSlotAssignment c) {
    if (c.template.foodItems.isNotEmpty) return true;
    return c.template.description !=
        'Patient Step 3 circadian slot — add food items when building plan.';
  }

  _CustomSlotTabDef _ensureCustomTabDef({
    required String slotLabel,
    required String categoryKey,
    required String targetTime,
    String? preferredTabId,
  }) {
    final cleanLabel = slotLabel.trim().isNotEmpty
        ? slotLabel.trim()
        : MealCategories.label(categoryKey);
    final normLabel = cleanLabel.toLowerCase();
    final existingIdx = _customSlotDefs.indexWhere(
      (d) =>
          (preferredTabId != null && d.tabId == preferredTabId) ||
          d.slotLabel.toLowerCase() == normLabel,
    );
    if (existingIdx >= 0) {
      return _customSlotDefs[existingIdx];
    }
    final baseId = preferredTabId ?? _customTabIdForLabel(cleanLabel);
    var uniqueId = baseId;
    var suffix = 2;
    while (_customSlotDefs.any((d) => d.tabId == uniqueId)) {
      uniqueId = '${baseId}_$suffix';
      suffix++;
    }
    final created = _CustomSlotTabDef(
      tabId: uniqueId,
      slotLabel: cleanLabel,
      categoryKey: MealCategories.normalize(categoryKey),
      targetTime: targetTime.trim().isNotEmpty
          ? targetTime.trim()
          : MealCategories.defaultTime(categoryKey),
    );
    _customSlotDefs.add(created);
    return created;
  }

  List<CustomMealSlotAssignment> _assignmentsForCustomTab(_CustomSlotTabDef tab) {
    return _customSlots
        .where(
          (c) =>
              _isRealCombo(c) &&
              (c.slotKey == tab.tabId ||
                  c.slotLabel.trim().toLowerCase() ==
                      tab.slotLabel.trim().toLowerCase()),
        )
        .toList();
  }

  void _syncFromProps({bool force = false}) {
    final rawSeed = widget.latestDraftPlan ?? widget.activePublishedPlan;
    final seedPlan =
        rawSeed != null && rawSeed.userId == widget.selectedUserId
            ? rawSeed
            : null;
    final patientChanged = _syncedPatientId != widget.selectedUserId;
    final patientName = widget.patients
            .firstWhere(
              (p) => p['id'] == widget.selectedUserId,
              orElse: () => {'name': 'Patient'},
            )['name'] ??
        'Patient';

    if (force || patientChanged) {
      _syncedPatientId = widget.selectedUserId;
      _localScratchCombos.removeWhere(
        (_, tpl) => !tpl.isVisibleForPatient(
          widget.selectedUserId,
          patientName: patientName,
        ),
      );
      _editingDraftId = seedPlan != null && seedPlan.isDraft
          ? seedPlan.planId
          : null;
      _titleCtrl.text = (seedPlan?.title.isNotEmpty ?? false)
          ? seedPlan!.title
          : '${widget.durationDays}-Day Nutrition Plan — $patientName';
      _notesCtrl.text = (seedPlan?.notes.isNotEmpty ?? false)
          ? seedPlan!.notes
          : 'Follow the prescribed meal combos daily for the full plan period.';
      _selectedComboIdsByCategory.clear();
      _customSlotDefs.clear();
      _prescribedTimes = MealTimingSyncPolicy.resolveBuilderPrescribedTimes(
        seedPlan: seedPlan,
        patientPreferredTimes: widget.patientPreferredTimes,
      );
      _editedWakeUpTime = widget.patientStep3Schedule.wakeUpTime;
      _editedBedTime = widget.patientStep3Schedule.bedTime;
      _customSlots = [];

      if (seedPlan != null) {
        for (final m in seedPlan.meals) {
          final norm = MealCategories.normalize(m.mealType);
          final rawCustomName = m.customSlotName?.trim() ?? '';
          final isStandardMainCat = norm == MealCategories.breakfast ||
              norm == MealCategories.lunch ||
              norm == MealCategories.dinner;
          final isStandardSlotLabel = rawCustomName.isEmpty ||
              rawCustomName.toLowerCase() ==
                  MealCategories.label(norm).toLowerCase();

          if (isStandardMainCat && isStandardSlotLabel) {
            final catTemplates = _templatesFor(norm);
            final mappedId = (!m.mealId.startsWith('custom_'))
                ? seedPlan.selectedComboIds[norm]
                : null;
            MealComboTemplateModel? matched;
            if (mappedId != null) {
              matched = catTemplates
                  .where((t) => t.templateId == mappedId)
                  .firstOrNull;
            }
            matched ??= catTemplates
                .where((t) => t.name.toLowerCase() == m.name.toLowerCase())
                .firstOrNull;
            if (matched == null) {
              matched = MealComboTemplateModel(
                templateId: 'seed_${m.mealId}',
                category: norm,
                name: m.name,
                description: m.description,
                foodItems: m.foodItems,
                targetUserId: widget.selectedUserId,
                targetUserName: patientName,
              );
              _localScratchCombos[matched.templateId] = matched;
            }
            final list = _selectedComboIdsByCategory.putIfAbsent(norm, () => []);
            if (!list.contains(matched.templateId)) {
              list.add(matched.templateId);
            }
            continue;
          }

          final effectiveLabel = rawCustomName.isNotEmpty
              ? rawCustomName
              : MealCategories.label(norm);
          final tab = _ensureCustomTabDef(
            slotLabel: effectiveLabel,
            categoryKey: norm,
            targetTime: m.time,
          );
          final tpl = MealComboTemplateModel(
            templateId: 'seed_${m.mealId}',
            category: norm,
            name: m.name,
            description: m.description,
            foodItems: m.foodItems,
            targetUserId: widget.selectedUserId,
            targetUserName: patientName,
          );
          _customSlots.add(
            CustomMealSlotAssignment(
              slotKey: tab.tabId,
              slotLabel: tab.slotLabel,
              categoryKey: norm,
              targetTime: m.time,
              template: tpl,
            ),
          );
        }
      } else {
        // Seed any custom timing from patient Step 3 intake as a named slot tab
        // (without adding an empty/unset combo into the summary or published plan).
        final step3CustomName =
            widget.patientStep3Schedule.customSlotName?.trim() ?? '';
        final step3CustomTime =
            widget.patientStep3Schedule.customSlotTime?.trim() ?? '';
        if (step3CustomName.isNotEmpty || step3CustomTime.isNotEmpty) {
          final slotLabel =
              step3CustomName.isNotEmpty ? step3CustomName : 'Afternoon Slot';
          final slotTime =
              step3CustomTime.isNotEmpty ? step3CustomTime : '04:30 PM';
          final inferredCat = _inferCategoryFromLabel(slotLabel);
          _ensureCustomTabDef(
            slotLabel: slotLabel,
            categoryKey: inferredCat,
            targetTime: slotTime,
            preferredTabId: 'step3_custom',
          );
        }
      }
    }

    if (seedPlan == null) {
      // Keep unsaved new-plan timings aligned with latest Step 3 circadian schedule
      for (final entry in widget.patientPreferredTimes.entries) {
        if (entry.value.trim().isNotEmpty) {
          _prescribedTimes[entry.key] = entry.value.trim();
        }
      }
      if ((widget.patientStep3Schedule.wakeUpTime ?? '').trim().isNotEmpty) {
        _editedWakeUpTime = widget.patientStep3Schedule.wakeUpTime!.trim();
      }
      if ((widget.patientStep3Schedule.bedTime ?? '').trim().isNotEmpty) {
        _editedBedTime = widget.patientStep3Schedule.bedTime!.trim();
      }
    }
  }

  String get _currentPatientName =>
      widget.patients
          .firstWhere(
            (p) => p['id'] == widget.selectedUserId,
            orElse: () => {'name': 'Patient'},
          )['name'] ??
      'Patient';

  List<MealComboTemplateModel> _templatesFor(String category) {
    final norm = MealCategories.normalize(category);
    final patientName = _currentPatientName;
    final byId = <String, MealComboTemplateModel>{};
    for (final t in widget.templates) {
      if (MealCategories.normalize(t.category) == norm &&
          t.isVisibleForPatient(widget.selectedUserId, patientName: patientName)) {
        byId[t.templateId] = t;
      }
    }
    for (final t in _localScratchCombos.values) {
      if (MealCategories.normalize(t.category) == norm &&
          t.isVisibleForPatient(widget.selectedUserId, patientName: patientName)) {
        byId[t.templateId] = t;
      }
    }
    final list = byId.values.toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  List<MealComboTemplateModel> _selectedCombosFor(String category) {
    final norm = MealCategories.normalize(category);
    final list = _templatesFor(norm);
    if (list.isEmpty) return const [];
    final targetIds = _selectedComboIdsByCategory[norm] ?? const <String>[];
    if (targetIds.isEmpty) return const [];
    final result = <MealComboTemplateModel>[];
    for (final id in targetIds) {
      final found = list.where((t) => t.templateId == id).firstOrNull;
      if (found != null) result.add(found);
    }
    return result;
  }

  MealComboTemplateModel? _selectedFor(String category) =>
      _selectedCombosFor(category).firstOrNull;

  void _toggleSelectedCombo(String category, String templateId) {
    final norm = MealCategories.normalize(category);
    setState(() {
      final current =
          List<String>.from(_selectedComboIdsByCategory[norm] ?? const []);
      if (current.contains(templateId)) {
        current.remove(templateId);
      } else {
        current.add(templateId);
      }
      _selectedComboIdsByCategory[norm] = current;
    });
  }

  void _addSelectedCombo(String category, String templateId) {
    final norm = MealCategories.normalize(category);
    setState(() {
      final current =
          List<String>.from(_selectedComboIdsByCategory[norm] ?? const []);
      if (!current.contains(templateId)) {
        current.add(templateId);
      }
      _selectedComboIdsByCategory[norm] = current;
    });
  }

  @override
  Widget build(BuildContext context) {
    final endDate = widget.startDate.add(Duration(days: widget.durationDays - 1));
    final startFmt = DateFormat('dd MMM yyyy').format(widget.startDate);
    final endFmt = DateFormat('dd MMM yyyy').format(endDate);

    final breakfastList = _selectedCombosFor(MealCategories.breakfast);
    final lunchList = _selectedCombosFor(MealCategories.lunch);
    final dinnerList = _selectedCombosFor(MealCategories.dinner);
    final breakfast = breakfastList.firstOrNull;
    final lunch = lunchList.firstOrNull;
    final dinner = dinnerList.firstOrNull;

    final selectedCombos = [
      ...breakfastList,
      ...lunchList,
      ...dinnerList,
      ..._customSlots.where(_isRealCombo).map((c) => c.template),
    ];
    final dailyCalories =
        selectedCombos.fold<int>(0, (sum, c) => sum + c.totalCalories);
    final dailyProtein =
        selectedCombos.fold<double>(0, (sum, c) => sum + c.totalProtein);
    final dailyCarbs =
        selectedCombos.fold<double>(0, (sum, c) => sum + c.totalCarbs);
    final dailyFats =
        selectedCombos.fold<double>(0, (sum, c) => sum + c.totalFats);
    final allVerified =
        selectedCombos.every((c) => c.hasVerifiedNutrition);

    final statusLabel = widget.latestDraftPlan != null
        ? 'Draft Saved'
        : widget.activePublishedPlan != null
            ? 'Published v${widget.activePublishedPlan!.version}'
            : 'New Assignment';
    final statusColor = widget.latestDraftPlan != null
        ? AdminColors.amber
        : widget.activePublishedPlan != null
            ? AdminColors.success
            : AdminColors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Assignment Bar
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AdminColors.surfaceLight,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AdminColors.borderLight),
            boxShadow: AdminColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.calendar_month_rounded,
                    color: AdminColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Assign Fixed Daily Meal Combos (${widget.durationDays}-Day Plan)',
                      style: AppTypography.title(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 190,
                    child: TextField(
                      controller: _patientSearchCtrl,
                      decoration: InputDecoration(
                        labelText: 'Search Patient',
                        hintText: 'Name...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 17),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        isDense: true,
                      ),
                      onChanged: (v) =>
                          setState(() => _patientQuery = v.trim().toLowerCase()),
                    ),
                  ),
                  SizedBox(
                    width: 260,
                    child: Builder(
                      builder: (context) {
                        final filtered = _patientQuery.isEmpty
                            ? widget.patients
                            : widget.patients
                                .where(
                                  (p) => (p['name'] ?? '')
                                      .toLowerCase()
                                      .contains(_patientQuery),
                                )
                                .toList();
                        final itemsList = filtered.isNotEmpty
                            ? filtered
                            : widget.patients;
                        final effectiveVal = itemsList
                                .any((p) => p['id'] == widget.selectedUserId)
                            ? widget.selectedUserId
                            : (itemsList.isNotEmpty
                                ? itemsList.first['id']
                                : null);
                        return DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: effectiveVal,
                          decoration: InputDecoration(
                            labelText: 'Patient',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            isDense: true,
                          ),
                          items: itemsList
                              .map(
                                (p) => DropdownMenuItem<String>(
                                  value: p['id'],
                                  child: Text(
                                    p['name'] ?? '',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) widget.onPatientChanged(val);
                          },
                        );
                      },
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: widget.startDate,
                          firstDate: DateTime.now()
                              .subtract(const Duration(days: 1)),
                          lastDate:
                              DateTime.now().add(const Duration(days: 90)),
                        );
                        if (picked != null) {
                          widget.onStartDateChanged(picked);
                        }
                      },
                      icon: const Icon(Icons.event_rounded, size: 17),
                      label: Text('Start: $startFmt'),
                    ),
                  ),
                  SizedBox(
                    width: 185,
                    child: DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: [7, 14, 21, 30].contains(widget.durationDays)
                          ? widget.durationDays
                          : 14,
                      decoration: InputDecoration(
                        labelText: 'Duration',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 7, child: Text('7 Days')),
                        DropdownMenuItem(
                            value: 14, child: Text('14 Days (Default)')),
                        DropdownMenuItem(value: 21, child: Text('21 Days')),
                        DropdownMenuItem(value: 30, child: Text('30 Days')),
                      ],
                      onChanged: (v) {
                        if (v != null) widget.onDurationChanged(v);
                      },
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AdminColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AdminColors.borderLight),
                    ),
                    child: Text(
                      'End Date: $endFmt',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: AdminColors.textLight,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _titleCtrl,
                      decoration: InputDecoration(
                        labelText: 'Plan Name',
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
                      controller: _notesCtrl,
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
            ],
          ),
        ),

        const SizedBox(height: 16),

        if (widget.patientStep3Schedule.hasAnyData)
          _buildStep3IntakeScheduleCard(context),

        if (widget.activePublishedPlan == null &&
            widget.latestDraftPlan == null)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AdminColors.secondarySoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AdminColors.primary.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: AdminColors.primary,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'New Patient Plan: Pick saved combos below or tap "+ Create From Scratch" in any meal slot to build a bespoke combo.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AdminColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Two-Column Clinical Diet Studio Workspace:
        // Left: Focused Single-Meal Composer (Breakfast | Lunch | Dinner)
        // Right: Always-Visible Daily Diet Summary Card & Publish Controls
        LayoutBuilder(
          builder: (context, bounds) {
            final isWide = bounds.maxWidth >= 940;
            final leftWorkspace = _buildActiveSlotStudio(
              context: context,
              breakfast: breakfast,
              lunch: lunch,
              dinner: dinner,
            );
            final rightSummary = _buildDailySummaryPanel(
              context: context,
              breakfast: breakfast,
              lunch: lunch,
              dinner: dinner,
              selectedCombos: selectedCombos,
              dailyCalories: dailyCalories,
              dailyProtein: dailyProtein,
              dailyCarbs: dailyCarbs,
              dailyFats: dailyFats,
              allVerified: allVerified,
              startFmt: startFmt,
              endFmt: endFmt,
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: leftWorkspace),
                  const SizedBox(width: 14),
                  Expanded(flex: 5, child: rightSummary),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                leftWorkspace,
                const SizedBox(height: 14),
                rightSummary,
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _editPrescribedTime(String category) async {
    final norm = MealCategories.normalize(category);
    final currentStr =
        _prescribedTimes[norm] ?? MealTimingSyncPolicy.defaultMealTimes[norm]!;
    final fallbackTod = switch (norm) {
      MealCategories.breakfast => const TimeOfDay(hour: 8, minute: 30),
      MealCategories.lunch => const TimeOfDay(hour: 13, minute: 0),
      _ => const TimeOfDay(hour: 20, minute: 0),
    };
    final initial = MealTimingSyncPolicy.parseOrFallback(currentStr, fallbackTod);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null && mounted) {
      final formatted = MealTimingSyncPolicy.formatTod(picked);
      setState(() {
        _prescribedTimes[norm] = formatted;
      });
      await _notifyCircadianScheduleUpdated();
    }
  }

  Future<void> _notifyCircadianScheduleUpdated() async {
    final cb = widget.onUpdateCircadianTimes;
    if (cb == null) return;
    final map = <String, String>{
      if ((_editedWakeUpTime ?? '').trim().isNotEmpty)
        'wake_up': _editedWakeUpTime!.trim(),
      'breakfast':
          _prescribedTimes[MealCategories.breakfast] ?? '08:30 AM',
      'lunch': _prescribedTimes[MealCategories.lunch] ?? '01:00 PM',
      'dinner': _prescribedTimes[MealCategories.dinner] ?? '08:00 PM',
      if ((_editedBedTime ?? '').trim().isNotEmpty)
        'bed_time': _editedBedTime!.trim(),
      for (final tab in _customSlotDefs)
        if (tab.targetTime.trim().isNotEmpty) tab.categoryKey: tab.targetTime.trim(),
    };
    await cb(map);
  }

  Future<void> _pickStep3ChipTime({
    required String label,
    required String currentTime,
    required ValueChanged<String> onPicked,
  }) async {
    final initial = MealTimingSyncPolicy.parseOrFallback(
      currentTime,
      const TimeOfDay(hour: 8, minute: 30),
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: 'Edit $label Time',
    );
    if (picked == null || !mounted) return;
    final fmt = MealTimingSyncPolicy.formatTod(picked);
    onPicked(fmt);
    await _notifyCircadianScheduleUpdated();
  }

  Widget _buildActiveSlotStudio({
    required BuildContext context,
    required MealComboTemplateModel? breakfast,
    required MealComboTemplateModel? lunch,
    required MealComboTemplateModel? dinner,
  }) {
    final bfTime = _prescribedTimes[MealCategories.breakfast] ?? '08:30 AM';
    final lnTime = _prescribedTimes[MealCategories.lunch] ?? '01:00 PM';
    final dnTime = _prescribedTimes[MealCategories.dinner] ?? '08:00 PM';

    final tabs = <({
      String key,
      String label,
      String time,
      int minutes,
      List<MealComboTemplateModel> combos,
      _CustomSlotTabDef? customTab,
    })>[
      (
        key: MealCategories.breakfast,
        label: 'Breakfast',
        time: bfTime,
        minutes: _minutesOfDay(bfTime),
        combos: _selectedCombosFor(MealCategories.breakfast),
        customTab: null,
      ),
      (
        key: MealCategories.lunch,
        label: 'Lunch',
        time: lnTime,
        minutes: _minutesOfDay(lnTime),
        combos: _selectedCombosFor(MealCategories.lunch),
        customTab: null,
      ),
      (
        key: MealCategories.dinner,
        label: 'Dinner',
        time: dnTime,
        minutes: _minutesOfDay(dnTime),
        combos: _selectedCombosFor(MealCategories.dinner),
        customTab: null,
      ),
      for (final tab in _customSlotDefs)
        (
          key: tab.tabId,
          label: tab.slotLabel,
          time: tab.targetTime,
          minutes: _minutesOfDay(tab.targetTime),
          combos: _assignmentsForCustomTab(tab).map((c) => c.template).toList(),
          customTab: tab,
        ),
    ]..sort((a, b) => a.minutes.compareTo(b.minutes));

    final activeEntry = tabs.firstWhere(
      (s) => s.key == _activeSlotCategory,
      orElse: () => tabs.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Chronological Slot Tabs (Breakfast, Lunch, Dinner & Named Slots) + '+' Button
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AdminColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AdminColors.borderLight),
          ),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: tabs.map((slot) {
                      final isCurrent = slot.key == activeEntry.key;
                      final hasCombos = slot.combos.isNotEmpty;
                      final totalKcal = slot.combos.fold<int>(
                        0,
                        (sum, c) => sum + c.totalCalories,
                      );
                      final subText = hasCombos
                          ? '${slot.time} • ${slot.combos.length} combo${slot.combos.length == 1 ? '' : 's'} ($totalKcal kcal)'
                          : slot.time;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 132,
                            maxWidth: 210,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () =>
                                setState(() => _activeSlotCategory = slot.key),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? AdminColors.primary
                                    : (hasCombos
                                        ? AdminColors.secondarySoft
                                        : AdminColors.background),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isCurrent
                                      ? AdminColors.primary
                                      : AdminColors.borderLight,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    hasCombos
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    size: 16,
                                    color: isCurrent
                                        ? Colors.white
                                        : (hasCombos
                                            ? AdminColors.primary
                                            : AdminColors.secondaryText),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          slot.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: isCurrent
                                                ? Colors.white
                                                : AdminColors.text,
                                          ),
                                        ),
                                        Text(
                                          subText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: isCurrent
                                                ? Colors.white
                                                    .withValues(alpha: 0.88)
                                                : AdminColors.secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: 'Add new custom meal slot & food combos',
                child: InkWell(
                  key: const ValueKey('add_custom_slot_plus_btn'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _openAddNamedSlotDialog(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AdminColors.secondarySoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AdminColors.primary.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 20,
                      color: AdminColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (activeEntry.customTab != null)
          _buildNamedCustomSlotSection(context, activeEntry.customTab!)
        else
          _buildCategorySection(
            context: context,
            category: activeEntry.key,
            heading: activeEntry.label.toUpperCase(),
            timeHint: '${activeEntry.time} Daily',
            selectedList: activeEntry.combos,
            showCreateButton: true,
          ),
      ],
    );
  }

  Widget _buildDailySummaryPanel({
    required BuildContext context,
    required MealComboTemplateModel? breakfast,
    required MealComboTemplateModel? lunch,
    required MealComboTemplateModel? dinner,
    required List<MealComboTemplateModel> selectedCombos,
    required int dailyCalories,
    required double dailyProtein,
    required double dailyCarbs,
    required double dailyFats,
    required bool allVerified,
    required String startFmt,
    required String endFmt,
  }) {
    final bfTime = _prescribedTimes[MealCategories.breakfast] ?? '08:30 AM';
    final lnTime = _prescribedTimes[MealCategories.lunch] ?? '01:00 PM';
    final dnTime = _prescribedTimes[MealCategories.dinner] ?? '08:00 PM';

    final bfCombos = _selectedCombosFor(MealCategories.breakfast);
    final lnCombos = _selectedCombosFor(MealCategories.lunch);
    final dnCombos = _selectedCombosFor(MealCategories.dinner);

    final activeSummarySlots = <({
      String slotKey,
      String heading,
      String time,
      int minutes,
      String? intakePreferred,
      List<MealComboTemplateModel> combos,
      _CustomSlotTabDef? customTab,
    })>[
      if (bfCombos.isNotEmpty)
        (
          slotKey: MealCategories.breakfast,
          heading: 'BREAKFAST',
          time: bfTime,
          minutes: _minutesOfDay(bfTime),
          intakePreferred: widget.patientPreferredTimes[MealCategories.breakfast],
          combos: bfCombos,
          customTab: null,
        ),
      if (lnCombos.isNotEmpty)
        (
          slotKey: MealCategories.lunch,
          heading: 'LUNCH',
          time: lnTime,
          minutes: _minutesOfDay(lnTime),
          intakePreferred: widget.patientPreferredTimes[MealCategories.lunch],
          combos: lnCombos,
          customTab: null,
        ),
      if (dnCombos.isNotEmpty)
        (
          slotKey: MealCategories.dinner,
          heading: 'DINNER',
          time: dnTime,
          minutes: _minutesOfDay(dnTime),
          intakePreferred: widget.patientPreferredTimes[MealCategories.dinner],
          combos: dnCombos,
          customTab: null,
        ),
      for (final tab in _customSlotDefs)
        if (_assignmentsForCustomTab(tab).isNotEmpty)
          (
            slotKey: tab.tabId,
            heading: tab.slotLabel.toUpperCase(),
            time: tab.targetTime,
            minutes: _minutesOfDay(tab.targetTime),
            intakePreferred: widget.patientPreferredTimes[tab.categoryKey],
            combos: _assignmentsForCustomTab(tab).map((c) => c.template).toList(),
            customTab: tab,
          ),
    ]..sort((a, b) => a.minutes.compareTo(b.minutes));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: allVerified
              ? AdminColors.primary.withValues(alpha: 0.35)
              : AdminColors.amber.withValues(alpha: 0.6),
          width: 1.4,
        ),
        boxShadow: AdminColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  'assets/images/admin_plan_studio.jpg',
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.analytics_outlined,
                    color: AdminColors.primary,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Prescription Summary',
                      style: AppTypography.title(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '$startFmt • End Date: $endFmt',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AdminColors.secondaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (selectedCombos.isNotEmpty) ...[
                IconButton(
                  tooltip: 'Preview Daily Plan',
                  onPressed: () => _showFullPlanPreview(
                    context,
                    combos: selectedCombos,
                    startFmt: startFmt,
                    endFmt: endFmt,
                    totalKcal: dailyCalories,
                    totalP: dailyProtein,
                    totalC: dailyCarbs,
                    totalF: dailyFats,
                  ),
                  icon: const Icon(Icons.visibility_outlined,
                      color: AdminColors.primary, size: 19),
                ),
                TextButton.icon(
                  onPressed: () => _handleDownloadPlan(
                    context,
                    combos: selectedCombos,
                    startFmt: startFmt,
                    endFmt: endFmt,
                    totalKcal: dailyCalories,
                    totalP: dailyProtein,
                    totalC: dailyCarbs,
                    totalF: dailyFats,
                  ),
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: const Text('Download Plan'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Chronological Meal Slots (Only Admin-Set Combos Shown)
          if (activeSummarySlots.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AdminColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminColors.borderLight),
              ),
              child: const Text(
                'No combos selected yet — pick combos on the left or click "+" to create a custom meal slot.',
                style: TextStyle(
                  fontSize: 12,
                  color: AdminColors.secondaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            for (final slot in activeSummarySlots) ...[
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _activeSlotCategory = slot.slotKey),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _activeSlotCategory == slot.slotKey
                        ? AdminColors.secondarySoft
                        : AdminColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _activeSlotCategory == slot.slotKey
                          ? AdminColors.primary
                          : AdminColors.borderLight,
                      width: _activeSlotCategory == slot.slotKey ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AdminColors.primary
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    slot.heading,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AdminColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: InkWell(
                                    onTap: () => slot.customTab != null
                                        ? _editCustomSlotTabTime(slot.customTab!)
                                        : _editPrescribedTime(slot.slotKey),
                                    borderRadius: BorderRadius.circular(6),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 2,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.schedule_rounded,
                                            size: 12,
                                            color: AdminColors.primary,
                                          ),
                                          const SizedBox(width: 3),
                                          Flexible(
                                            child: Text(
                                              slot.intakePreferred != null &&
                                                      slot.intakePreferred !=
                                                          slot.time
                                                  ? '${slot.time} (Intake: ${slot.intakePreferred})'
                                                  : slot.time,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: AdminColors.primaryDeep,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 28),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 3),
                              backgroundColor: AdminColors.card,
                            ),
                            onPressed: () {
                              setState(() => _activeSlotCategory = slot.slotKey);
                              if (slot.customTab != null) {
                                _createComboForNamedSlot(
                                  context,
                                  tab: slot.customTab!,
                                );
                              } else {
                                _showScratchComboDialog(
                                  context,
                                  category: slot.slotKey,
                                );
                              }
                            },
                            icon: const Icon(Icons.add_rounded, size: 14),
                            label: const Text(
                              '+ Add Combo',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (int ci = 0; ci < slot.combos.length; ci++) ...[
                        if (ci > 0)
                          const Divider(height: 10, color: AdminColors.borderLight),
                        Row(
                          children: [
                            if (slot.combos[ci].foodItems.isNotEmpty) ...[
                              FoodImageAvatar(
                                imageUrl: FoodImageCatalog.resolve(
                                  foodId: slot.combos[ci].foodItems.first.foodId,
                                  explicitImageUrl:
                                      slot.combos[ci].foodItems.first.imageUrl,
                                  foodName: slot.combos[ci].foodItems.first.name,
                                ),
                                foodName: slot.combos[ci].foodItems.first.name,
                                size: 32,
                                borderRadius: 7,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    slot.combos[ci].name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AdminColors.text,
                                    ),
                                  ),
                                  Text(
                                    slot.combos[ci].summaryPortion,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AdminColors.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${slot.combos[ci].totalCalories} kcal',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AdminColors.primaryDeep,
                              ),
                            ),
                            const SizedBox(width: 2),
                            IconButton(
                              tooltip: 'Remove combo from slot',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 24,
                                minHeight: 24,
                              ),
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: AdminColors.textSecondary,
                              ),
                              onPressed: () {
                                setState(() {
                                  if (slot.customTab != null) {
                                    final idx = _customSlots.indexWhere(
                                      (c) =>
                                          c.template.templateId ==
                                              slot.combos[ci].templateId &&
                                          (c.slotKey == slot.customTab!.tabId ||
                                              c.slotLabel.toLowerCase() ==
                                                  slot.customTab!.slotLabel
                                                      .toLowerCase()),
                                    );
                                    if (idx >= 0) _customSlots.removeAt(idx);
                                  } else {
                                    _selectedComboIdsByCategory[slot.slotKey]
                                        ?.remove(slot.combos[ci].templateId);
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: dailyCalories.toDouble()),
                duration: const Duration(milliseconds: 220),
                builder: (_, val, _) => _SummaryMetricCard(
                  label: 'Daily Calories',
                  value: '${val.round()} kcal',
                  color: AdminColors.primary,
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: dailyProtein),
                duration: const Duration(milliseconds: 220),
                builder: (_, val, _) => _SummaryMetricCard(
                  label: 'Protein',
                  value: '${val.toStringAsFixed(1)} g',
                  color: const Color(0xFF2D6A4F),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: dailyCarbs),
                duration: const Duration(milliseconds: 220),
                builder: (_, val, _) => _SummaryMetricCard(
                  label: 'Carbohydrates',
                  value: '${val.toStringAsFixed(1)} g',
                  color: const Color(0xFF6B5344),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: dailyFats),
                duration: const Duration(milliseconds: 220),
                builder: (_, val, _) => _SummaryMetricCard(
                  label: 'Fats',
                  value: '${val.toStringAsFixed(1)} g',
                  color: const Color(0xFF9E5A3C),
                ),
              ),
              _SummaryMetricCard(
                label: 'Selected Meals',
                value:
                    '${selectedCombos.length} (${widget.durationDays}d)',
                color: AdminColors.textLight,
              ),
            ],
          ),
          if (!allVerified) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AdminColors.amber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      size: 18, color: AdminColors.amber),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'One or more selected combos contain unverified unit conversions.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: widget.isSaving ||
                        (widget.onSaveOrPublishWithCustom != null
                            ? selectedCombos.isEmpty
                            : (breakfast == null ||
                                lunch == null ||
                                dinner == null))
                    ? null
                    : () => _submitPlanSaveOrPublish(
                          breakfast: breakfast,
                          lunch: lunch,
                          dinner: dinner,
                          isPublish: false,
                        ),
                icon: const Icon(Icons.save_outlined, size: 17),
                label: const Text('Save Draft'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                ),
                onPressed: widget.isSaving ||
                        (widget.onSaveOrPublishWithCustom != null
                            ? selectedCombos.isEmpty
                            : (breakfast == null ||
                                lunch == null ||
                                dinner == null ||
                                !allVerified))
                    ? null
                    : () => _confirmAndPublish(
                          context,
                          combos: selectedCombos,
                          breakfast: breakfast,
                          lunch: lunch,
                          dinner: dinner,
                          startFmt: startFmt,
                          endFmt: endFmt,
                          totalKcal: dailyCalories,
                          totalP: dailyProtein,
                          totalC: dailyCarbs,
                          totalF: dailyFats,
                        ),
                icon: widget.isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.publish_rounded, size: 18),
                label: Text(
                  widget.activePublishedPlan != null
                      ? 'Publish New Version (${widget.durationDays}-Day Sync)'
                      : 'Publish ${widget.durationDays}-Day Plan',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySection({
    required BuildContext context,
    required String category,
    required String heading,
    required String timeHint,
    required List<MealComboTemplateModel> selectedList,
    bool showCreateButton = true,
  }) {
    final items = _templatesFor(category);
    final selectedIds = selectedList.map((e) => e.templateId).toSet();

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
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AdminColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      heading,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        letterSpacing: 0.6,
                        color: AdminColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '$timeHint • Select 1 or more combos (${items.length} available • ${selectedList.length} selected)',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AdminColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AdminColors.secondarySoft,
                      foregroundColor: AdminColors.primaryDeep,
                      side: BorderSide(
                        color: AdminColors.primary.withValues(alpha: 0.4),
                      ),
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                    onPressed: () =>
                        _showScratchComboDialog(context, category: category),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(
                      'Create Food Combo ${selectedList.length + 1}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (widget.onOpenComboLibrary != null)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                      ),
                      onPressed: widget.onOpenComboLibrary,
                      icon: const Icon(Icons.edit_note_rounded, size: 16),
                      label: const Text('Edit in Library'),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AdminColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AdminColors.borderLight),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.restaurant_menu_rounded,
                    color: AdminColors.primary,
                    size: 22,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No combos added here yet. Click "Create Food Combo" below to build Food Combo 1, 2, 3, 4, 5+ for this patient.',
                      style: TextStyle(
                        color: AdminColors.text,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _buildCustomComboOptionCard(
              context,
              category: category,
              cardWidth: 320,
              nextComboNumber: selectedList.length + 1,
            ),
          ] else
            LayoutBuilder(
              builder: (context, bounds) {
                const spacing = 10.0;
                final cols = bounds.maxWidth >= 560 ? 2 : 1;
                final cardWidth =
                    (bounds.maxWidth - (spacing * (cols - 1))) / cols;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: <Widget>[
                    ...items.map((tpl) {
                      final isSelected = selectedIds.contains(tpl.templateId);
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () =>
                            _toggleSelectedCombo(category, tpl.templateId),
                        child: Container(
                          width: cardWidth,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AdminColors.secondarySoft
                                : AdminColors.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? AdminColors.primary
                                  : AdminColors.borderLight,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 1),
                                    child: Icon(
                                      isSelected
                                          ? Icons.check_box_rounded
                                          : Icons.check_box_outline_blank_rounded,
                                      size: 18,
                                      color: isSelected
                                          ? AdminColors.primary
                                          : AdminColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      tpl.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: isSelected
                                            ? AdminColors.primaryDeep
                                            : AdminColors.textLight,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Rename / Edit combo foods',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 26,
                                      minHeight: 26,
                                    ),
                                    icon: const Icon(Icons.edit_rounded,
                                        size: 16, color: AdminColors.primary),
                                    onPressed: () => _editComboTemplate(
                                      context,
                                      tpl,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Preview combo',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 26,
                                      minHeight: 26,
                                    ),
                                    icon: const Icon(Icons.visibility_outlined,
                                        size: 16),
                                    onPressed: () => _showSingleComboModal(
                                      context,
                                      tpl,
                                    ),
                                  ),
                                  if (widget.onDeleteComboTemplate != null)
                                    IconButton(
                                      tooltip: 'Delete combo from library',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 26,
                                        minHeight: 26,
                                      ),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 16,
                                        color: AdminColors.error,
                                      ),
                                      onPressed: () async {
                                        await widget.onDeleteComboTemplate!(
                                          tpl.templateId,
                                        );
                                      },
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tpl.summaryPortion,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AdminColors.textSecondary,
                                ),
                              ),
                              if (tpl.foodItems.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                SizedBox(
                                  height: 26,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: tpl.foodItems.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(width: 4),
                                    itemBuilder: (_, idx) {
                                      final fi = tpl.foodItems[idx];
                                      return Tooltip(
                                        message: fi.summaryLine,
                                        child: FoodImageAvatar(
                                          imageUrl: FoodImageCatalog.resolve(
                                            foodId: fi.foodId,
                                            explicitImageUrl: fi.imageUrl,
                                            foodName: fi.name,
                                          ),
                                          foodName: fi.name,
                                          size: 24,
                                          borderRadius: 6,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  _MacroChip('${tpl.totalCalories} kcal'),
                                  _MacroChip(
                                      'P ${tpl.totalProtein.toStringAsFixed(1)}g'),
                                  _MacroChip(
                                      'C ${tpl.totalCarbs.toStringAsFixed(1)}g'),
                                  _MacroChip(
                                      'F ${tpl.totalFats.toStringAsFixed(1)}g'),
                                  if (tpl.isPatientSpecific)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AdminColors.primary
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'Custom • $_currentPatientName',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AdminColors.primaryDeep,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    _buildCustomComboOptionCard(
                      context,
                      category: category,
                      cardWidth: cardWidth,
                      nextComboNumber: selectedList.length + 1,
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildNamedCustomSlotSection(
    BuildContext context,
    _CustomSlotTabDef tab,
  ) {
    final attached = _assignmentsForCustomTab(tab);
    final libraryCombos = _templatesFor(tab.categoryKey);
    final attachedIds = attached.map((a) => a.template.templateId).toSet();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AdminColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tab.slotLabel.toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        letterSpacing: 0.6,
                        color: AdminColors.primary,
                      ),
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.schedule_rounded,
                        size: 14, color: AdminColors.primary),
                    label: Text(tab.targetTime),
                    onPressed: () => _editCustomSlotTabTime(tab),
                  ),
                  IconButton(
                    tooltip: 'Rename slot',
                    icon: const Icon(Icons.edit_rounded,
                        size: 17, color: AdminColors.primary),
                    onPressed: () => _editCustomSlotTabMeta(tab),
                  ),
                  IconButton(
                    tooltip: 'Delete slot',
                    icon: const Icon(Icons.delete_outline_rounded,
                        size: 18, color: AdminColors.error),
                    onPressed: () => _deleteCustomSlotTab(tab),
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _createComboForNamedSlot(context, tab: tab),
                icon: const Icon(Icons.add_rounded, size: 17),
                label: Text('Create Food Combo ${attached.length + 1}'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (attached.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AdminColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AdminColors.borderLight),
              ),
              child: Text(
                'No food combos added for "${tab.slotLabel}" yet. Click "Create Food Combo 1" above or pick from saved ${MealCategories.label(tab.categoryKey)} combos below.',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AdminColors.textSecondary,
                ),
              ),
            )
          else ...[
            for (final item in attached)
              () {
                final rawIdx = _customSlots.indexOf(item);
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AdminColors.secondarySoft.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AdminColors.primary.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (item.template.foodItems.isNotEmpty) ...[
                            FoodImageAvatar(
                              imageUrl: FoodImageCatalog.resolve(
                                foodId: item.template.foodItems.first.foodId,
                                explicitImageUrl:
                                    item.template.foodItems.first.imageUrl,
                                foodName: item.template.foodItems.first.name,
                              ),
                              foodName: item.template.foodItems.first.name,
                              size: 32,
                              borderRadius: 7,
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.template.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  item.template.summaryPortion,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AdminColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (rawIdx >= 0) ...[
                            IconButton(
                              tooltip: 'Edit foods in combo',
                              icon: const Icon(Icons.restaurant_menu_rounded,
                                  color: AdminColors.primary, size: 19),
                              onPressed: () => _editCustomSlotFoods(rawIdx),
                            ),
                            IconButton(
                              tooltip: 'Remove combo from slot',
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: AdminColors.error, size: 19),
                              onPressed: () =>
                                  setState(() => _customSlots.removeAt(rawIdx)),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: [
                          _MacroChip('${item.template.totalCalories} kcal'),
                          _MacroChip(
                              'P ${item.template.totalProtein.toStringAsFixed(1)}g'),
                          _MacroChip(
                              'C ${item.template.totalCarbs.toStringAsFixed(1)}g'),
                          _MacroChip(
                              'F ${item.template.totalFats.toStringAsFixed(1)}g'),
                        ],
                      ),
                    ],
                  ),
                );
              }(),
          ],
          if (libraryCombos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Select Saved ${MealCategories.label(tab.categoryKey)} Library Combos (Add 1, 2, 3, 4, 5+):',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AdminColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: libraryCombos.map((tpl) {
                final isAdded = attachedIds.contains(tpl.templateId) ||
                    attached.any(
                      (a) =>
                          a.template.name.toLowerCase() ==
                          tpl.name.toLowerCase(),
                    );
                return FilterChip(
                  selected: isAdded,
                  selectedColor: AdminColors.secondarySoft,
                  label: Text('${tpl.name} (${tpl.totalCalories} kcal)'),
                  onSelected: (_) {
                    setState(() {
                      if (isAdded) {
                        _customSlots.removeWhere(
                          (c) =>
                              (c.slotKey == tab.tabId ||
                                  c.slotLabel.toLowerCase() ==
                                      tab.slotLabel.toLowerCase()) &&
                              (c.template.templateId == tpl.templateId ||
                                  c.template.name.toLowerCase() ==
                                      tpl.name.toLowerCase()),
                        );
                      } else {
                        _customSlots.add(
                          CustomMealSlotAssignment(
                            slotKey: tab.tabId,
                            slotLabel: tab.slotLabel,
                            categoryKey: tab.categoryKey,
                            targetTime: tab.targetTime,
                            template: tpl,
                          ),
                        );
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCustomComboOptionCard(
    BuildContext context, {
    required String category,
    required double cardWidth,
    int nextComboNumber = 1,
  }) {
    final label = MealCategories.label(category);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _showScratchComboDialog(context, category: category),
      child: Container(
        width: cardWidth,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AdminColors.secondarySoft.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AdminColors.primary.withValues(alpha: 0.45),
            width: 1.4,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.add_circle_outline_rounded,
                  size: 19,
                  color: AdminColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Create $label Combo $nextComboNumber',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: AdminColors.primaryDeep,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Build a custom $label food combo ($nextComboNumber+) from scratch and sync directly to $_currentPatientName.',
              style: const TextStyle(
                fontSize: 11.5,
                color: AdminColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSingleComboModal(
    BuildContext context,
    MealComboTemplateModel tpl,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${tpl.name} (${tpl.category.toUpperCase()})'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (tpl.description.isNotEmpty) ...[
                  Text(
                    tpl.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AdminColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                ...tpl.foodItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        FoodImageAvatar(
                          imageUrl: FoodImageCatalog.resolve(
                            foodId: item.foodId,
                            explicitImageUrl: item.imageUrl,
                            foodName: item.name,
                          ),
                          foodName: item.name,
                          size: 32,
                          borderRadius: 8,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.summaryLine,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          '${item.calories} kcal • P:${item.proteinGrams.toStringAsFixed(1)}g C:${item.carbsGrams.toStringAsFixed(1)}g F:${item.fatsGrams.toStringAsFixed(1)}g',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AdminColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                Text(
                  'Total: ${tpl.totalCalories} kcal | Protein: ${tpl.totalProtein.toStringAsFixed(1)}g | Carbs: ${tpl.totalCarbs.toStringAsFixed(1)}g | Fats: ${tpl.totalFats.toStringAsFixed(1)}g',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showFullPlanPreview(
    BuildContext context, {
    required List<MealComboTemplateModel> combos,
    required String startFmt,
    required String endFmt,
    required int totalKcal,
    required double totalP,
    required double totalC,
    required double totalF,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${_titleCtrl.text.trim()} ($startFmt - $endFmt)'),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Daily regimen repeats identically for ${widget.durationDays} days.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                for (final c in combos) ...[
                  Text(
                    '${c.category.toUpperCase()}: ${c.name} (${c.totalCalories} kcal)',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...c.foodItems.map(
                    (f) => Text(
                      '  • ${f.summaryLine} — ${f.calories} kcal (P ${f.proteinGrams.toStringAsFixed(1)}g, C ${f.carbsGrams.toStringAsFixed(1)}g, F ${f.fatsGrams.toStringAsFixed(1)}g)',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                const Divider(),
                Text(
                  'Combined Daily Total: $totalKcal kcal | Protein ${totalP.toStringAsFixed(1)}g | Carbs ${totalC.toStringAsFixed(1)}g | Fats ${totalF.toStringAsFixed(1)}g',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAndPublish(
    BuildContext context, {
    required List<MealComboTemplateModel> combos,
    MealComboTemplateModel? breakfast,
    MealComboTemplateModel? lunch,
    MealComboTemplateModel? dinner,
    required String startFmt,
    required String endFmt,
    required int totalKcal,
    required double totalP,
    required double totalC,
    required double totalF,
  }) async {
    final patientName = widget.patients
            .firstWhere(
              (p) => p['id'] == widget.selectedUserId,
              orElse: () => {'name': 'Patient'},
            )['name'] ??
        'Patient';
    final replacing = widget.activePublishedPlan != null;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          replacing
              ? 'Confirm Replacement Prescription ($startFmt)'
              : 'Confirm ${widget.durationDays}-Day Prescription Publish',
        ),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Patient: $patientName',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Effective Window: $startFmt to $endFmt (${widget.durationDays} days)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AdminColors.textSecondary,
                  ),
                ),
                if (replacing) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AdminColors.warningFill,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Supersedes active plan v${widget.activePublishedPlan!.version} with a new immutable version while preserving historical patient logs.',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                for (final c in combos)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• ${c.category.toUpperCase()}: ${c.name} (${c.totalCalories} kcal)',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                const Divider(),
                Text(
                  'Daily Total: $totalKcal kcal | P ${totalP.toStringAsFixed(1)}g | C ${totalC.toStringAsFixed(1)}g | F ${totalF.toStringAsFixed(1)}g',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.check_circle_outline, size: 17),
            label: const Text('Confirm & Publish'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _submitPlanSaveOrPublish(
        breakfast: breakfast,
        lunch: lunch,
        dinner: dinner,
        isPublish: true,
      );
    }
  }

  Future<void> _submitPlanSaveOrPublish({
    MealComboTemplateModel? breakfast,
    MealComboTemplateModel? lunch,
    MealComboTemplateModel? dinner,
    required bool isPublish,
  }) async {
    final bfTime = _prescribedTimes[MealCategories.breakfast] ?? '08:30 AM';
    final lnTime = _prescribedTimes[MealCategories.lunch] ?? '01:00 PM';
    final dnTime = _prescribedTimes[MealCategories.dinner] ?? '08:00 PM';

    final bfList = _selectedCombosFor(MealCategories.breakfast);
    final lnList = _selectedCombosFor(MealCategories.lunch);
    final dnList = _selectedCombosFor(MealCategories.dinner);

    final effectiveBf = breakfast ?? bfList.firstOrNull;
    final effectiveLn = lunch ?? lnList.firstOrNull;
    final effectiveDn = dinner ?? dnList.firstOrNull;

    final allCustomMeals = <CustomMealSlotAssignment>[
      for (int i = 1; i < bfList.length; i++)
        CustomMealSlotAssignment(
          slotKey: 'breakfast_extra_$i',
          slotLabel: 'Breakfast',
          categoryKey: MealCategories.breakfast,
          targetTime: bfTime,
          template: bfList[i],
        ),
      for (int i = 1; i < lnList.length; i++)
        CustomMealSlotAssignment(
          slotKey: 'lunch_extra_$i',
          slotLabel: 'Lunch',
          categoryKey: MealCategories.lunch,
          targetTime: lnTime,
          template: lnList[i],
        ),
      for (int i = 1; i < dnList.length; i++)
        CustomMealSlotAssignment(
          slotKey: 'dinner_extra_$i',
          slotLabel: 'Dinner',
          categoryKey: MealCategories.dinner,
          targetTime: dnTime,
          template: dnList[i],
        ),
      ..._customSlots.where(_isRealCombo),
    ];

    if (widget.onSaveOrPublishWithCustom != null) {
      await widget.onSaveOrPublishWithCustom!(
        title: _titleCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
        breakfast: effectiveBf,
        lunch: effectiveLn,
        dinner: effectiveDn,
        prescribedTimes: Map<String, String>.from(_prescribedTimes),
        customMeals: allCustomMeals,
        isPublish: isPublish,
        existingDraftId: _editingDraftId,
      );
    } else if (effectiveBf != null &&
        effectiveLn != null &&
        effectiveDn != null) {
      await widget.onSaveOrPublish(
        title: _titleCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
        breakfast: effectiveBf,
        lunch: effectiveLn,
        dinner: effectiveDn,
        prescribedTimes: Map<String, String>.from(_prescribedTimes),
        isPublish: isPublish,
        existingDraftId: _editingDraftId,
      );
    }
  }

  Future<void> _editCustomSlotFoods(int index) async {
    if (index < 0 || index >= _customSlots.length) return;
    final slot = _customSlots[index];
    final slotLabelCtrl = TextEditingController(text: slot.slotLabel);
    String selectedCat = slot.categoryKey;
    String selectedTime = slot.targetTime;

    final result = await showDialog<
        ({MealComboTemplateModel template, bool applyImmediately})>(
      context: context,
      builder: (_) => _ScratchComboDialog(
        category: selectedCat,
        targetUserId: widget.selectedUserId,
        patientName: _currentPatientName,
        foods: widget.foods,
        initialTemplate: slot.template,
        onSaveRemote: widget.onCreateScratchCombo,
        onCreateCustomFood: widget.onCreateCustomFood,
        customSlotLabelController: slotLabelCtrl,
        initialCustomSlotTime: selectedTime,
        onCustomSlotCategoryChanged: (v) => selectedCat = v,
        onCustomSlotTimeChanged: (t) => selectedTime = t,
      ),
    );
    final labelText = slotLabelCtrl.text.trim().isNotEmpty
        ? slotLabelCtrl.text.trim()
        : slot.slotLabel;
    slotLabelCtrl.dispose();

    if (result != null && mounted) {
      final created = result.template;
      setState(() {
        _localScratchCombos[created.templateId] = created;
        _customSlots[index] = slot.copyWith(
          slotLabel: labelText,
          categoryKey: MealCategories.normalize(selectedCat),
          targetTime: selectedTime,
          template: created,
        );
      });
      await _notifyCircadianScheduleUpdated();
    }
  }

  Future<void> _editComboTemplate(
    BuildContext context,
    MealComboTemplateModel tpl,
  ) async {
    final result = await showDialog<
        ({MealComboTemplateModel template, bool applyImmediately})>(
      context: context,
      builder: (_) => _ScratchComboDialog(
        category: tpl.category,
        targetUserId: widget.selectedUserId,
        patientName: _currentPatientName,
        foods: widget.foods,
        initialTemplate: tpl,
        onSaveRemote: widget.onCreateScratchCombo,
        onCreateCustomFood: widget.onCreateCustomFood,
      ),
    );
    if (result != null && mounted) {
      final updated = result.template;
      setState(() {
        _localScratchCombos[updated.templateId] = updated;
        for (int i = 0; i < _customSlots.length; i++) {
          if (_customSlots[i].template.templateId == tpl.templateId) {
            _customSlots[i] = _customSlots[i].copyWith(
              slotLabel: updated.name,
              template: updated,
            );
          }
        }
      });
    }
  }

  Future<void> _editCustomSlotTabTime(_CustomSlotTabDef tab) async {
    final initial = MealTimingSyncPolicy.parseOrFallback(
      tab.targetTime,
      const TimeOfDay(hour: 16, minute: 30),
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null && mounted) {
      final formatted = MealTimingSyncPolicy.formatTod(picked);
      setState(() {
        final oldLabelLower = tab.slotLabel.toLowerCase();
        tab.targetTime = formatted;
        for (int i = 0; i < _customSlots.length; i++) {
          final c = _customSlots[i];
          if (c.slotKey == tab.tabId ||
              c.slotLabel.toLowerCase() == oldLabelLower) {
            _customSlots[i] = c.copyWith(targetTime: formatted);
          }
        }
      });
      await _notifyCircadianScheduleUpdated();
    }
  }

  Future<void> _editCustomSlotTabMeta(_CustomSlotTabDef tab) async {
    final oldLabelLower = tab.slotLabel.toLowerCase();
    final updated = await showDialog<
        ({String slotLabel, String categoryKey, String targetTime, String action})>(
      context: context,
      builder: (_) => _SlotMetaDialog(
        title: 'Rename / Edit Meal Slot',
        initialName: tab.slotLabel,
        initialCategory: MealCategories.normalize(tab.categoryKey),
        initialTime: tab.targetTime,
        showPresets: false,
        showCategoryDropdown: true,
        inferCategoryFromName: _inferCategoryFromLabel,
      ),
    );

    if (updated != null && updated.slotLabel.isNotEmpty && mounted) {
      setState(() {
        tab.slotLabel = updated.slotLabel;
        tab.categoryKey = MealCategories.normalize(updated.categoryKey);
        tab.targetTime = updated.targetTime;
        for (int i = 0; i < _customSlots.length; i++) {
          final c = _customSlots[i];
          if (c.slotKey == tab.tabId ||
              c.slotLabel.toLowerCase() == oldLabelLower) {
            _customSlots[i] = c.copyWith(
              slotLabel: tab.slotLabel,
              categoryKey: tab.categoryKey,
              targetTime: tab.targetTime,
            );
          }
        }
      });
      await _notifyCircadianScheduleUpdated();
    }
  }

  void _deleteCustomSlotTab(_CustomSlotTabDef tab) {
    final labelLower = tab.slotLabel.toLowerCase();
    setState(() {
      _customSlots.removeWhere(
        (c) => c.slotKey == tab.tabId || c.slotLabel.toLowerCase() == labelLower,
      );
      _customSlotDefs.removeWhere((d) => d.tabId == tab.tabId);
      if (_activeSlotCategory == tab.tabId) {
        _activeSlotCategory = MealCategories.breakfast;
      }
    });
    _notifyCircadianScheduleUpdated();
  }

  Widget _buildStep3IntakeScheduleCard(BuildContext context) {
    final s = widget.patientStep3Schedule;
    final wakeVal = _editedWakeUpTime ?? s.wakeUpTime ?? '06:30 AM';
    final bfVal = _prescribedTimes[MealCategories.breakfast] ??
        s.breakfastTime ??
        '08:30 AM';
    final lnVal =
        _prescribedTimes[MealCategories.lunch] ?? s.lunchTime ?? '01:00 PM';
    final dnVal =
        _prescribedTimes[MealCategories.dinner] ?? s.dinnerTime ?? '08:00 PM';
    final bedVal = _editedBedTime ?? s.bedTime ?? '10:30 PM';

    final scheduleEntries = <({
      IconData icon,
      String label,
      String value,
      int minutes,
      VoidCallback onTap,
    })>[
      (
        icon: Icons.wb_twilight_rounded,
        label: 'Wake-Up',
        value: wakeVal,
        minutes: _minutesOfDay(wakeVal),
        onTap: () => _pickStep3ChipTime(
          label: 'Wake-Up',
          currentTime: wakeVal,
          onPicked: (t) => setState(() => _editedWakeUpTime = t),
        ),
      ),
      (
        icon: Icons.breakfast_dining_rounded,
        label: 'Breakfast',
        value: bfVal,
        minutes: _minutesOfDay(bfVal),
        onTap: () => _pickStep3ChipTime(
          label: 'Breakfast',
          currentTime: bfVal,
          onPicked: (t) =>
              setState(() => _prescribedTimes[MealCategories.breakfast] = t),
        ),
      ),
      (
        icon: Icons.lunch_dining_rounded,
        label: 'Lunch',
        value: lnVal,
        minutes: _minutesOfDay(lnVal),
        onTap: () => _pickStep3ChipTime(
          label: 'Lunch',
          currentTime: lnVal,
          onPicked: (t) =>
              setState(() => _prescribedTimes[MealCategories.lunch] = t),
        ),
      ),
      (
        icon: Icons.dinner_dining_rounded,
        label: 'Dinner',
        value: dnVal,
        minutes: _minutesOfDay(dnVal),
        onTap: () => _pickStep3ChipTime(
          label: 'Dinner',
          currentTime: dnVal,
          onPicked: (t) =>
              setState(() => _prescribedTimes[MealCategories.dinner] = t),
        ),
      ),
      for (final tab in _customSlotDefs)
        (
          icon: Icons.add_alarm_rounded,
          label: tab.slotLabel,
          value: tab.targetTime,
          minutes: _minutesOfDay(tab.targetTime),
          onTap: () => _editCustomSlotTabTime(tab),
        ),
      if (!_customSlotDefs.any(
        (tab) => tab.slotLabel.toLowerCase() == 'bedtime',
      ))
        (
          icon: Icons.bedtime_rounded,
          label: 'Bedtime',
          value: bedVal,
          minutes: _minutesOfDay(bedVal),
          onTap: () => _pickStep3ChipTime(
            label: 'Bedtime',
            currentTime: bedVal,
            onPicked: (t) => setState(() => _editedBedTime = t),
          ),
        ),
    ]..sort((a, b) => a.minutes.compareTo(b.minutes));

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AdminColors.primary.withValues(alpha: 0.35),
        ),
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.schedule_send_rounded,
                    size: 18,
                    color: AdminColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Patient Circadian Eating Schedule (Tap any time to edit)',
                      style: AppTypography.title(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: AdminColors.secondarySoft,
                  foregroundColor: AdminColors.primaryDeep,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                onPressed: () async {
                  setState(() {
                    _editedWakeUpTime = s.wakeUpTime;
                    _editedBedTime = s.bedTime;
                    if (s.breakfastTime != null) {
                      _prescribedTimes[MealCategories.breakfast] =
                          s.breakfastTime!;
                    }
                    if (s.lunchTime != null) {
                      _prescribedTimes[MealCategories.lunch] = s.lunchTime!;
                    }
                    if (s.dinnerTime != null) {
                      _prescribedTimes[MealCategories.dinner] = s.dinnerTime!;
                    }
                  });
                  if (s.parsedStartDate != null &&
                      s.resolvedDurationDays != null) {
                    widget.onApplyStep3Dates?.call(
                      s.parsedStartDate!,
                      s.resolvedDurationDays!,
                    );
                  }
                  await _notifyCircadianScheduleUpdated();
                },
                icon: const Icon(Icons.sync_rounded, size: 15),
                label: const Text(
                  'Apply Patient Times & Dates',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final chip in scheduleEntries)
                _step3Chip(
                  chip.icon,
                  chip.label,
                  chip.value,
                  onTap: chip.onTap,
                ),
              if (s.programStartDate != null || s.programEndDate != null)
                _step3Chip(
                  Icons.date_range_rounded,
                  'Program Window',
                  '${s.programStartDate ?? "?"} → ${s.programEndDate ?? "?"}',
                ),
            ],
          ),
          if (s.scheduleNote != null && s.scheduleNote!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Patient Schedule Note: ${s.scheduleNote}',
              style: const TextStyle(
                fontSize: 11.5,
                color: AdminColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _step3Chip(
    IconData icon,
    String label,
    String value, {
    VoidCallback? onTap,
  }) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: onTap != null
            ? AdminColors.secondarySoft.withValues(alpha: 0.55)
            : AdminColors.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: onTap != null
              ? AdminColors.primary.withValues(alpha: 0.45)
              : AdminColors.borderLight,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AdminColors.primary),
          const SizedBox(width: 5),
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AdminColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: AdminColors.text,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 4),
            const Icon(Icons.edit_rounded, size: 11, color: AdminColors.primary),
          ],
        ],
      ),
    );
    if (onTap == null) return pill;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: pill,
    );
  }

  Future<void> _openAddNamedSlotDialog(BuildContext context) async {
    final res = await showDialog<
        ({String slotLabel, String categoryKey, String targetTime, String action})>(
      context: context,
      builder: (_) => _SlotMetaDialog(
        title: 'Add Custom Meal Slot',
        initialName: '',
        initialCategory: MealCategories.earlyMorning,
        initialTime: '05:30 AM',
        showPresets: true,
        showCategoryDropdown: false,
        defaultBedtime: _editedBedTime ?? '10:30 PM',
        inferCategoryFromName: _inferCategoryFromLabel,
      ),
    );

    if (res == null || res.slotLabel.trim().isEmpty || !mounted) return;
    final tab = _ensureCustomTabDef(
      slotLabel: res.slotLabel.trim(),
      categoryKey: res.categoryKey,
      targetTime: res.targetTime,
    );
    setState(() {
      _activeSlotCategory = tab.tabId;
    });
    await _notifyCircadianScheduleUpdated();

    if (res.action == 'slot_and_combo' && context.mounted) {
      await _createComboForNamedSlot(context, tab: tab);
    }
  }

  Future<void> _createComboForNamedSlot(
    BuildContext context, {
    required _CustomSlotTabDef tab,
  }) async {
    final existingCount = _assignmentsForCustomTab(tab).length;
    final slotLabelCtrl = TextEditingController(text: tab.slotLabel);
    String selectedCat = tab.categoryKey;
    String selectedTime = tab.targetTime;

    final createdResult = await showDialog<
        ({MealComboTemplateModel template, bool applyImmediately})>(
      context: context,
      builder: (_) => _ScratchComboDialog(
        category: selectedCat,
        targetUserId: widget.selectedUserId,
        patientName: _currentPatientName,
        foods: widget.foods,
        suggestedComboName: '${tab.slotLabel} — Food Combo ${existingCount + 1}',
        onSaveRemote: widget.onCreateScratchCombo,
        onCreateCustomFood: widget.onCreateCustomFood,
        customSlotLabelController: slotLabelCtrl,
        initialCustomSlotTime: selectedTime,
        onCustomSlotCategoryChanged: (v) => selectedCat = v,
        onCustomSlotTimeChanged: (t) => selectedTime = t,
      ),
    );
    final labelText = slotLabelCtrl.text.trim().isNotEmpty
        ? slotLabelCtrl.text.trim()
        : tab.slotLabel;
    slotLabelCtrl.dispose();

    if (createdResult != null && mounted) {
      final created = createdResult.template;
      setState(() {
        tab.slotLabel = labelText;
        tab.categoryKey = MealCategories.normalize(selectedCat);
        tab.targetTime = selectedTime;
        _localScratchCombos[created.templateId] = created;
        _customSlots.add(
          CustomMealSlotAssignment(
            slotKey: tab.tabId,
            slotLabel: tab.slotLabel,
            categoryKey: tab.categoryKey,
            targetTime: tab.targetTime,
            template: created,
          ),
        );
      });
      await _notifyCircadianScheduleUpdated();

      if (createdResult.applyImmediately) {
        final breakfast = _selectedFor(MealCategories.breakfast);
        final lunch = _selectedFor(MealCategories.lunch);
        final dinner = _selectedFor(MealCategories.dinner);
        if (widget.onSaveOrPublishWithCustom != null ||
            (breakfast != null && lunch != null && dinner != null)) {
          await _submitPlanSaveOrPublish(
            breakfast: breakfast,
            lunch: lunch,
            dinner: dinner,
            isPublish: true,
          );
        }
      }
    }
  }

  Future<void> _handleDownloadPlan(
    BuildContext context, {
    required List<MealComboTemplateModel> combos,
    required String startFmt,
    required String endFmt,
    required int totalKcal,
    required double totalP,
    required double totalC,
    required double totalF,
  }) async {
    final patientName = widget.patients
            .firstWhere(
              (p) => p['id'] == widget.selectedUserId,
              orElse: () => {'name': 'Patient'},
            )['name'] ??
        'Patient';
    final planTitle = _titleCtrl.text.trim().isNotEmpty
        ? _titleCtrl.text.trim()
        : 'Diet2Dine_${widget.durationDays}Day_Plan';
    final safeFile =
        '${planTitle.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')}.html';

    final buffer = StringBuffer()
      ..writeln('<!DOCTYPE html><html><head><meta charset="utf-8">')
      ..writeln('<title>$planTitle - $patientName</title>')
      ..writeln(
        '<style>body{font-family:Segoe UI,Arial,sans-serif;max-width:800px;margin:24px auto;color:#44394E;line-height:1.5;}'
        'h1{color:#88739F;margin-bottom:4px;} .meta{color:#756B7D;font-size:13px;margin-bottom:16px;}'
        '.card{border:1px solid #E8E1EC;border-radius:10px;padding:14px;margin-bottom:12px;background:#FAF7FC;}'
        'table{width:100%;border-collapse:collapse;margin-top:8px;} th,td{border-bottom:1px solid #E8E1EC;padding:6px 8px;text-align:left;font-size:13px;}'
        '.total{background:#EEE6F4;padding:12px;border-radius:10px;font-weight:bold;}</style></head><body>',
      )
      ..writeln('<h1>$planTitle</h1>')
      ..writeln(
        '<div class="meta">Patient: <strong>$patientName</strong> &bull; Effective: $startFmt to $endFmt (${widget.durationDays} Days)<br/>Clinical Notes: ${_notesCtrl.text.trim()}</div>',
      );

    final plainBuffer = StringBuffer()
      ..writeln('$planTitle — $patientName')
      ..writeln('Effective: $startFmt to $endFmt (${widget.durationDays} Days)')
      ..writeln('Notes: ${_notesCtrl.text.trim()}\n');

    for (final c in combos) {
      buffer.writeln(
        '<div class="card"><h3>${c.category.toUpperCase()}: ${c.name} (${c.totalCalories} kcal)</h3>',
      );
      buffer.writeln(
        '<table><tr><th>Food</th><th>Qty</th><th>Unit</th><th>Calories</th><th>P / C / F</th></tr>',
      );
      plainBuffer.writeln('${c.category.toUpperCase()}: ${c.name}');
      for (final fi in c.foodItems) {
        final q = fi.quantity == fi.quantity.roundToDouble()
            ? fi.quantity.toInt().toString()
            : fi.quantity.toStringAsFixed(1);
        final u = FoodMeasurementUnits.shortLabel(fi.unit);
        buffer.writeln(
          '<tr><td>${fi.name}</td><td>$q</td><td>$u</td><td>${fi.calories} kcal</td><td>${fi.proteinGrams.toStringAsFixed(1)}g / ${fi.carbsGrams.toStringAsFixed(1)}g / ${fi.fatsGrams.toStringAsFixed(1)}g</td></tr>',
        );
        plainBuffer.writeln(
          '  - ${fi.name}: $q $u (${fi.calories} kcal, P ${fi.proteinGrams.toStringAsFixed(1)}g, C ${fi.carbsGrams.toStringAsFixed(1)}g, F ${fi.fatsGrams.toStringAsFixed(1)}g)',
        );
      }
      buffer.writeln('</table></div>');
      plainBuffer.writeln('');
    }

    buffer.writeln(
      '<div class="total">Combined Daily Target: $totalKcal kcal &bull; Protein: ${totalP.toStringAsFixed(1)}g &bull; Carbs: ${totalC.toStringAsFixed(1)}g &bull; Fats: ${totalF.toStringAsFixed(1)}g</div></body></html>',
    );
    plainBuffer.writeln(
      'Combined Daily Target: $totalKcal kcal | Protein ${totalP.toStringAsFixed(1)}g | Carbs ${totalC.toStringAsFixed(1)}g | Fats ${totalF.toStringAsFixed(1)}g',
    );

    final downloaded = await downloadDietPlanDocument(
      filename: safeFile,
      htmlContent: buffer.toString(),
    );

    if (!context.mounted) return;
    if (downloaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Downloaded $safeFile'),
          backgroundColor: AdminColors.primary,
        ),
      );
    } else {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Diet Plan Export Ready'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: SelectableText(
                plainBuffer.toString(),
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: plainBuffer.toString()),
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Copy Summary'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _showScratchComboDialog(
    BuildContext context, {
    required String category,
  }) async {
    final patientName = _currentPatientName;
    final existingCount = _selectedCombosFor(category).length;

    final createdResult = await showDialog<
        ({MealComboTemplateModel template, bool applyImmediately})>(
      context: context,
      builder: (_) => _ScratchComboDialog(
        category: category,
        targetUserId: widget.selectedUserId,
        patientName: patientName,
        foods: widget.foods,
        suggestedComboName:
            '${MealCategories.label(category)} — Food Combo ${existingCount + 1}',
        onSaveRemote: widget.onCreateScratchCombo,
        onCreateCustomFood: widget.onCreateCustomFood,
      ),
    );

    if (createdResult != null && mounted) {
      final created = createdResult.template;
      setState(() {
        _localScratchCombos[created.templateId] = created;
      });
      _addSelectedCombo(category, created.templateId);

      if (createdResult.applyImmediately) {
        final bf = _selectedFor(MealCategories.breakfast);
        final ln = _selectedFor(MealCategories.lunch);
        final dn = _selectedFor(MealCategories.dinner);
        if (widget.onSaveOrPublishWithCustom != null ||
            (bf != null && ln != null && dn != null)) {
          await _submitPlanSaveOrPublish(
            breakfast: bf,
            lunch: ln,
            dinner: dn,
            isPublish: true,
          );
        }
      }
    }
  }
}

class _SlotMetaDialog extends StatefulWidget {
  final String title;
  final String initialName;
  final String initialCategory;
  final String initialTime;
  final bool showPresets;
  final bool showCategoryDropdown;
  final String defaultBedtime;
  final String Function(String label) inferCategoryFromName;

  const _SlotMetaDialog({
    required this.title,
    required this.initialName,
    required this.initialCategory,
    required this.initialTime,
    required this.showPresets,
    required this.showCategoryDropdown,
    this.defaultBedtime = '10:30 PM',
    required this.inferCategoryFromName,
  });

  @override
  State<_SlotMetaDialog> createState() => _SlotMetaDialogState();
}

class _SlotMetaDialogState extends State<_SlotMetaDialog> {
  late final TextEditingController _nameCtrl;
  late String _selectedCat;
  late String _selectedTime;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _selectedCat = widget.initialCategory;
    _selectedTime = widget.initialTime;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quickPresets = <(String label, String time, String cat)>[
      ('Early Morning', '05:30 AM', MealCategories.earlyMorning),
      ('Mid-Morning Fruit', '11:00 AM', MealCategories.others),
      ('Evening Tea / Infusion', '04:30 PM', MealCategories.others),
      ('Pre-Workout', '05:30 PM', MealCategories.preWorkout),
      ('Post-Workout', '07:00 PM', MealCategories.others),
      ('Bedtime', widget.defaultBedtime, MealCategories.bedtime),
    ];

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.showPresets) ...[
                const Text(
                  'Quick-Pick Presets:',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AdminColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: quickPresets.map((p) {
                    return ActionChip(
                      avatar: const Icon(Icons.add_alarm_rounded,
                          size: 14, color: AdminColors.primary),
                      label: Text('${p.$1} (${p.$2})'),
                      onPressed: () {
                        setState(() {
                          _nameCtrl.text = p.$1;
                          _selectedTime = p.$2;
                          _selectedCat = p.$3;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _nameCtrl,
                autofocus: true,
                onChanged: (v) {
                  if (!widget.showCategoryDropdown && v.trim().isNotEmpty) {
                    setState(
                      () => _selectedCat = widget.inferCategoryFromName(v),
                    );
                  }
                },
                decoration: const InputDecoration(
                  labelText: 'Slot Name (displayed as tab & on patient app)',
                  hintText: 'e.g. Early Morning, Pre-Workout, Bedtime',
                  border: OutlineInputBorder(),
                ),
              ),
              if (widget.showCategoryDropdown) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: MealCategories.all.contains(_selectedCat)
                      ? _selectedCat
                      : MealCategories.others,
                  decoration: const InputDecoration(
                    labelText: 'Library Category',
                    border: OutlineInputBorder(),
                  ),
                  items: MealCategories.all
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(MealCategories.label(c)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedCat = v);
                  },
                ),
              ],
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.schedule_rounded, size: 16),
                  label: Text('Time: $_selectedTime'),
                  onPressed: () async {
                    final initial = MealTimingSyncPolicy.parseOrFallback(
                      _selectedTime,
                      const TimeOfDay(hour: 5, minute: 30),
                    );
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: initial,
                    );
                    if (picked != null && context.mounted) {
                      setState(() {
                        _selectedTime = MealTimingSyncPolicy.formatTod(picked);
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        if (widget.showPresets) ...[
          OutlinedButton(
            onPressed: () {
              final clean = _nameCtrl.text.trim();
              if (clean.isEmpty) return;
              Navigator.of(context).pop((
                slotLabel: clean,
                categoryKey: _selectedCat,
                targetTime: _selectedTime,
                action: 'slot_only',
              ));
            },
            child: const Text('Add Slot'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final clean = _nameCtrl.text.trim();
              if (clean.isEmpty) return;
              Navigator.of(context).pop((
                slotLabel: clean,
                categoryKey: _selectedCat,
                targetTime: _selectedTime,
                action: 'slot_and_combo',
              ));
            },
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text('Create Slot & Food Combo'),
          ),
        ] else
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final clean = _nameCtrl.text.trim();
              if (clean.isEmpty) return;
              Navigator.of(context).pop((
                slotLabel: clean,
                categoryKey: _selectedCat,
                targetTime: _selectedTime,
                action: 'save',
              ));
            },
            child: const Text('Save Slot'),
          ),
      ],
    );
  }
}

class _ScratchComboDialog extends StatefulWidget {
  final String category;
  final String targetUserId;
  final String patientName;
  final List<ClinicalRecipeModel> foods;
  final String? suggestedComboName;
  final Future<void> Function(MealComboTemplateModel template)? onSaveRemote;
  final Future<void> Function(ClinicalRecipeModel newFood)? onCreateCustomFood;
  final MealComboTemplateModel? initialTemplate;
  final TextEditingController? customSlotLabelController;
  final String? initialCustomSlotTime;
  final ValueChanged<String>? onCustomSlotCategoryChanged;
  final ValueChanged<String>? onCustomSlotTimeChanged;

  const _ScratchComboDialog({
    required this.category,
    required this.targetUserId,
    required this.patientName,
    required this.foods,
    this.suggestedComboName,
    this.initialTemplate,
    this.onSaveRemote,
    this.onCreateCustomFood,
    this.customSlotLabelController,
    this.initialCustomSlotTime,
    this.onCustomSlotCategoryChanged,
    this.onCustomSlotTimeChanged,
  });

  @override
  State<_ScratchComboDialog> createState() => _ScratchComboDialogState();
}

class _ScratchComboDialogState extends State<_ScratchComboDialog> {
  late final TextEditingController _nameCtrl;
  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _newFoodNameCtrl = TextEditingController();
  final TextEditingController _newFoodQtyCtrl = TextEditingController(text: '100');
  final TextEditingController _newFoodCalCtrl = TextEditingController();
  final TextEditingController _newFoodProCtrl = TextEditingController(text: '0');
  final TextEditingController _newFoodCarbCtrl = TextEditingController(text: '0');
  final TextEditingController _newFoodFatCtrl = TextEditingController(text: '0');
  String _newFoodUnit = FoodMeasurementUnits.g;
  bool _showCreateFoodForm = false;
  bool _isSavingFood = false;
  final List<ClinicalRecipeModel> _createdFoods = [];
  final List<MealComboFoodItem> _scratchItems = [];
  late String _customCategory;
  late String _customTime;
  bool _applyImmediately = true;
  bool _nameEditedManually = false;
  String? _errMsg;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final initTpl = widget.initialTemplate;
    _customCategory = initTpl != null
        ? MealCategories.normalize(initTpl.category)
        : widget.category;
    _customTime = widget.initialCustomSlotTime ?? '04:30 PM';
    final slotSeed = widget.customSlotLabelController?.text.trim() ?? '';
    _nameCtrl = TextEditingController(
      text: initTpl != null
          ? initTpl.name
          : (widget.suggestedComboName ??
              (widget.customSlotLabelController != null
                  ? slotSeed
                  : '${MealCategories.label(widget.category)} — Food Combo 1')),
    );
    if (initTpl != null) {
      _descCtrl.text = initTpl.description;
      _scratchItems.addAll(initTpl.foodItems);
      _nameEditedManually = true;
    }
    if (widget.customSlotLabelController != null) {
      widget.customSlotLabelController!.addListener(_syncComboNameFromSlotLabel);
    }
    if (widget.foods.isEmpty && _scratchItems.isEmpty) {
      _showCreateFoodForm = true;
    }
  }

  void _syncComboNameFromSlotLabel() {
    if (_nameEditedManually) return;
    final label = widget.customSlotLabelController?.text ?? '';
    if (_nameCtrl.text != label) {
      _nameCtrl.text = label;
    }
  }

  @override
  void dispose() {
    if (widget.customSlotLabelController != null) {
      widget.customSlotLabelController!.removeListener(_syncComboNameFromSlotLabel);
    }
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _searchCtrl.dispose();
    _newFoodNameCtrl.dispose();
    _newFoodQtyCtrl.dispose();
    _newFoodCalCtrl.dispose();
    _newFoodProCtrl.dispose();
    _newFoodCarbCtrl.dispose();
    _newFoodFatCtrl.dispose();
    super.dispose();
  }

  Future<void> _createAndAddFoodFromScratch() async {
    final foodName = _newFoodNameCtrl.text.trim();
    final refQty = double.tryParse(_newFoodQtyCtrl.text.trim()) ?? 0;
    final cal = double.tryParse(_newFoodCalCtrl.text.trim()) ?? 0;
    final pro = double.tryParse(_newFoodProCtrl.text.trim()) ?? 0;
    final carb = double.tryParse(_newFoodCarbCtrl.text.trim()) ?? 0;
    final fat = double.tryParse(_newFoodFatCtrl.text.trim()) ?? 0;

    if (foodName.isEmpty) {
      setState(() => _errMsg = 'Enter a food name to create from scratch.');
      return;
    }
    if (refQty <= 0) {
      setState(() => _errMsg = 'Enter a valid quantity > 0.');
      return;
    }

    setState(() {
      _isSavingFood = true;
      _errMsg = null;
    });

    final nowMs = DateTime.now().microsecondsSinceEpoch;
    final unitShort = FoodMeasurementUnits.shortLabel(_newFoodUnit);
    final newFood = ClinicalRecipeModel(
      id: 'food_custom_$nowMs',
      name: foodName,
      category: MealCategories.label(_customCategory),
      subCategory: 'Custom Admin Food',
      dietType: 'All',
      calories: cal.round(),
      protein: pro,
      fat: fat,
      carbs: carb,
      fiber: 0,
      portion: '${_fmtQty(refQty)} $unitShort',
      mealSlots: [_customCategory],
      ingredients: [foodName],
      preparationSteps: const [],
      tags: const ['Custom Food'],
      referenceQuantity: refQty,
      referenceUnit: _newFoodUnit,
      isNutritionVerified: true,
    );

    try {
      await widget.onCreateCustomFood?.call(newFood);
    } catch (e) {
      debugPrint('[ScratchComboDialog] save custom food note: $e');
    }

    if (!mounted) return;
    setState(() {
      _isSavingFood = false;
      _createdFoods.insert(0, newFood);
      _scratchItems.add(
        MealComboFoodItem(
          itemId: 's_${nowMs}_${_scratchItems.length}',
          foodId: newFood.id,
          name: newFood.name,
          quantity: refQty,
          unit: _newFoodUnit,
          calories: cal.round(),
          proteinGrams: pro,
          carbsGrams: carb,
          fatsGrams: fat,
          hasVerifiedNutrition: true,
          referenceQuantity: refQty,
          referenceUnit: _newFoodUnit,
          caloriesPerRef: cal,
          proteinPerRef: pro,
          carbsPerRef: carb,
          fatsPerRef: fat,
        ),
      );
      _newFoodNameCtrl.clear();
      _newFoodCalCtrl.clear();
      _newFoodProCtrl.text = '0';
      _newFoodCarbCtrl.text = '0';
      _newFoodFatCtrl.text = '0';
      _showCreateFoodForm = false;
    });
  }

  String _fmtQty(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final combinedFoods = [..._createdFoods, ...widget.foods];
    final q = _searchCtrl.text.trim().toLowerCase();
    final availableFoods = q.isEmpty
        ? combinedFoods.take(25).toList()
        : combinedFoods.where((f) {
            return f.name.toLowerCase().contains(q) ||
                f.category.toLowerCase().contains(q) ||
                f.ingredients.any((i) => i.toLowerCase().contains(q)) ||
                f.tags.any((t) => t.toLowerCase().contains(q));
          }).toList();
    final totals = MealComboNutritionTotals.fromItems(_scratchItems);
    final wide = MediaQuery.of(context).size.width >= 820;

    final leftPicker = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AdminColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search created foods...',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminColors.primaryDeep,
                  side: const BorderSide(color: AdminColors.primary),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                ),
                onPressed: () => setState(() => _showCreateFoodForm = !_showCreateFoodForm),
                icon: Icon(
                  _showCreateFoodForm ? Icons.close_rounded : Icons.add_rounded,
                  size: 16,
                ),
                label: Text(
                  _showCreateFoodForm ? 'Hide Form' : 'Create Food',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (_showCreateFoodForm) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AdminColors.secondarySoft.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AdminColors.primary.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Create Food From Scratch',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AdminColors.primaryDeep,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _newFoodNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Food Name (e.g. Detox Water, Millet Bowl)',
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _newFoodQtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Qty',
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          initialValue: _newFoodUnit,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Unit',
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(),
                          ),
                          items: FoodMeasurementUnits.all
                              .map(
                                (u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(
                                    FoodMeasurementUnits.displayLabel(u),
                                    style: const TextStyle(fontSize: 11.5),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _newFoodUnit = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _newFoodCalCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'kcal',
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: TextField(
                          controller: _newFoodProCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'P (g)',
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: TextField(
                          controller: _newFoodCarbCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'C (g)',
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: TextField(
                          controller: _newFoodFatCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'F (g)',
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 34),
                    ),
                    onPressed: _isSavingFood ? null : _createAndAddFoodFromScratch,
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                    label: Text(_isSavingFood ? 'Saving...' : 'Create & Add to Meal'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            height: _showCreateFoodForm ? 120 : 270,
            child: availableFoods.isEmpty
                ? const Center(
                    child: Text(
                      'No foods created yet. Use "Create Food From Scratch" above to add custom food items.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AdminColors.secondaryText,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: availableFoods.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: AdminColors.border),
                    itemBuilder: (_, i) {
                      final f = availableFoods[i];
                      final refQty = f.effectiveReferenceQuantity;
                      final refUnit = f.effectiveReferenceUnit;
                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        leading: FoodImageAvatar(
                          imageUrl: FoodImageCatalog.resolve(
                            foodId: f.id,
                            explicitImageUrl: f.imageUrl,
                            foodName: f.name,
                            category: f.category,
                          ),
                          foodName: f.name,
                          size: 32,
                          borderRadius: 7,
                        ),
                        title: Text(
                          f.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${_fmtQty(refQty)} ${FoodMeasurementUnits.shortLabel(refUnit)} • ${f.calories} kcal',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AdminColors.primary,
                            minimumSize: const Size(0, 30),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: () {
                            final calc = FoodNutritionCalculator.calculate(
                              selectedQuantity: refQty,
                              selectedUnit: refUnit,
                              referenceQuantity: refQty,
                              referenceUnit: refUnit,
                              caloriesPerRef: f.calories.toDouble(),
                              proteinPerRef: f.protein,
                              carbsPerRef: f.carbs,
                              fatsPerRef: f.fat,
                              hasVerifiedNutrition: f.isNutritionVerified,
                              unitConversions: f.unitConversions,
                            );
                            setState(() {
                              _errMsg = null;
                              _scratchItems.add(
                                MealComboFoodItem(
                                  itemId:
                                      's_${DateTime.now().microsecondsSinceEpoch}_${_scratchItems.length}',
                                  foodId: f.id,
                                  name: f.name,
                                  quantity: refQty,
                                  unit: refUnit,
                                  calories: calc.calories,
                                  proteinGrams: calc.proteinGrams,
                                  carbsGrams: calc.carbsGrams,
                                  fatsGrams: calc.fatsGrams,
                                  hasVerifiedNutrition: calc.isVerified,
                                  referenceQuantity: refQty,
                                  referenceUnit: refUnit,
                                  caloriesPerRef: f.calories.toDouble(),
                                  proteinPerRef: f.protein,
                                  carbsPerRef: f.carbs,
                                  fatsPerRef: f.fat,
                                  unitConversions: Map<String, double>.from(
                                      f.unitConversions),
                                  imageUrl: FoodImageCatalog.resolve(
                                    foodId: f.id,
                                    explicitImageUrl: f.imageUrl,
                                    foodName: f.name,
                                    category: f.category,
                                  ),
                                ),
                              );
                            });
                          },
                          child: const Text('+ Add',
                              style: TextStyle(fontSize: 11.5)),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );

    final rightTable = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Selected Combo Foods (${_scratchItems.length})',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 230,
            child: _scratchItems.isEmpty
                ? const Center(
                    child: Text(
                      'Empty combo — add foods from the left to build from scratch.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AdminColors.secondaryText,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: _scratchItems.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: AdminColors.border),
                    itemBuilder: (_, idx) {
                      final item = _scratchItems[idx];
                      final availUnits =
                          FoodNutritionCalculator.availableUnitsFor(
                        referenceUnit: item.referenceUnit,
                        unitConversions: item.unitConversions,
                      );
                      final unitChoices = availUnits.contains(item.unit)
                          ? availUnits
                          : [item.unit, ...availUnits];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            FoodImageAvatar(
                              imageUrl: item.imageUrl,
                              foodName: item.name,
                              size: 30,
                              borderRadius: 6,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  Text(
                                    '${item.calories} kcal • P ${item.proteinGrams.toStringAsFixed(1)}g C ${item.carbsGrams.toStringAsFixed(1)}g F ${item.fatsGrams.toStringAsFixed(1)}g',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AdminColors.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            SizedBox(
                              width: 64,
                              child: TextFormField(
                                key: ValueKey('qty_${item.itemId}'),
                                initialValue: _fmtQty(item.quantity),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 6),
                                ),
                                onChanged: (raw) {
                                  final v = double.tryParse(raw.trim());
                                  if (v != null && v > 0) {
                                    setState(() {
                                      _scratchItems[idx] =
                                          item.recalculate(v, item.unit);
                                    });
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 6),
                            SizedBox(
                              width: 110,
                              child: DropdownButtonFormField<String>(
                                key: ValueKey('unit_${item.itemId}'),
                                initialValue: item.unit,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 4),
                                ),
                                items: unitChoices
                                    .map((u) => DropdownMenuItem(
                                          value: u,
                                          child: Text(
                                            FoodMeasurementUnits.shortLabel(u),
                                            style:
                                                const TextStyle(fontSize: 11.5),
                                          ),
                                        ))
                                    .toList(),
                                onChanged: (u) {
                                  if (u != null) {
                                    setState(() {
                                      _scratchItems[idx] =
                                          item.recalculate(item.quantity, u);
                                    });
                                  }
                                },
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AdminColors.error,
                                size: 18,
                              ),
                              onPressed: () {
                                setState(() => _scratchItems.removeAt(idx));
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AdminColors.secondarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Total: ${totals.totalCalories} kcal • P ${totals.totalProtein.toStringAsFixed(1)}g • C ${totals.totalCarbs.toStringAsFixed(1)}g • F ${totals.totalFats.toStringAsFixed(1)}g',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: AdminColors.primaryDeep,
              ),
            ),
          ),
        ],
      ),
    );

    return AlertDialog(
      title: Text(
        'Create Custom ${MealCategories.label(widget.category)} From Scratch',
        style: AppTypography.serifHeading(fontSize: 20),
      ),
      content: SizedBox(
        width: 880,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.customSlotLabelController != null) ...[
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 240,
                      child: TextField(
                        controller: widget.customSlotLabelController,
                        decoration: const InputDecoration(
                          labelText: 'Custom Slot Name (e.g. Pre-Workout)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 190,
                      child: DropdownButtonFormField<String>(
                        initialValue: MealCategories.all.contains(_customCategory)
                            ? _customCategory
                            : MealCategories.others,
                        decoration: const InputDecoration(
                          labelText: 'App Tab',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: MealCategories.earlyMorning,
                            child: Text('Early Morning'),
                          ),
                          DropdownMenuItem(
                            value: MealCategories.breakfast,
                            child: Text('Breakfast'),
                          ),
                          DropdownMenuItem(
                            value: MealCategories.lunch,
                            child: Text('Lunch'),
                          ),
                          DropdownMenuItem(
                            value: MealCategories.dinner,
                            child: Text('Dinner'),
                          ),
                          DropdownMenuItem(
                            value: MealCategories.preWorkout,
                            child: Text('Pre-Workout'),
                          ),
                          DropdownMenuItem(
                            value: MealCategories.bedtime,
                            child: Text('Bedtime'),
                          ),
                          DropdownMenuItem(
                            value: MealCategories.others,
                            child: Text('Mid-Day / Custom'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() => _customCategory = v);
                          widget.onCustomSlotCategoryChanged?.call(v);
                        },
                      ),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.schedule_rounded, size: 16),
                      label: Text('Time: $_customTime'),
                      onPressed: () async {
                        final initial = MealTimingSyncPolicy.parseOrFallback(
                          _customTime,
                          const TimeOfDay(hour: 16, minute: 30),
                        );
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: initial,
                        );
                        if (picked != null && mounted) {
                          final fmt = MealTimingSyncPolicy.formatTod(picked);
                          setState(() => _customTime = fmt);
                          widget.onCustomSlotTimeChanged?.call(fmt);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameCtrl,
                      onChanged: (_) => _nameEditedManually = true,
                      decoration: const InputDecoration(
                        labelText: 'Combo Name',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _descCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Notes / Preparation (optional)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: leftPicker),
                    const SizedBox(width: 12),
                    Expanded(flex: 6, child: rightTable),
                  ],
                )
              else ...[
                leftPicker,
                const SizedBox(height: 10),
                rightTable,
              ],
              if (_errMsg != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errMsg!,
                  style: const TextStyle(
                    color: AdminColors.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AdminColors.secondarySoft.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AdminColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: CheckboxListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: AdminColors.primary,
                  value: _applyImmediately,
                  onChanged: _saving
                      ? null
                      : (v) => setState(() => _applyImmediately = v ?? true),
                  title: Text(
                    'Apply immediately to ${widget.patientName}\'s plan in the app',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AdminColors.text,
                    ),
                  ),
                  subtitle: const Text(
                    'Scoped strictly to this exact patient — updates My Plan & Track My Food right away.',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AdminColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: _saving
              ? null
              : () async {
                  final cleanName = _nameCtrl.text.trim();
                  if (cleanName.isEmpty) {
                    setState(() => _errMsg = 'Please enter a combo name.');
                    return;
                  }
                  if (_scratchItems.isEmpty) {
                    setState(
                        () => _errMsg = 'Add at least 1 food item to save.');
                    return;
                  }
                  setState(() => _saving = true);
                  final targetCat = MealCategories.normalize(_customCategory);
                  final id = widget.initialTemplate?.templateId ??
                      'custom_${targetCat}_${widget.targetUserId}_${DateTime.now().millisecondsSinceEpoch}';
                  final newTpl = MealComboTemplateModel(
                    templateId: id,
                    category: targetCat,
                    name: cleanName,
                    description: _descCtrl.text.trim(),
                    foodItems: List<MealComboFoodItem>.from(_scratchItems),
                    targetUserId: widget.targetUserId,
                    targetUserName: widget.patientName,
                    updatedAt: DateTime.now(),
                  );
                  try {
                    if (widget.onSaveRemote != null) {
                      await widget.onSaveRemote!(newTpl);
                    }
                    if (context.mounted) {
                      Navigator.of(context).pop((
                        template: newTpl,
                        applyImmediately: _applyImmediately,
                      ));
                    }
                  } catch (e) {
                    if (mounted) {
                      setState(() => _saving = false);
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Could not save combo: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
          icon: const Icon(Icons.check_rounded, size: 17),
          label: Text(_saving ? 'Saving...' : 'Save & Select Combo'),
        ),
      ],
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryMetricCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AdminColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  final String label;
  const _MacroChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AdminColors.surfaceLight,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AdminColors.borderLight),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
      ),
    );
  }
}
