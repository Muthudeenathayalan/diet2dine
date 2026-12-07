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

  const PatientComboAssignmentBuilder({
    super.key,
    required this.patients,
    required this.selectedUserId,
    required this.onPatientChanged,
    required this.templates,
    this.foods = const [],
    this.patientPreferredTimes = const {},
    required this.activePublishedPlan,
    required this.latestDraftPlan,
    required this.startDate,
    this.durationDays = 14,
    required this.onStartDateChanged,
    required this.onDurationChanged,
    required this.isSaving,
    this.onOpenComboLibrary,
    this.onCreateScratchCombo,
    this.onCreateCustomFood,
    required this.onSaveOrPublish,
  });

  @override
  State<PatientComboAssignmentBuilder> createState() =>
      _PatientComboAssignmentBuilderState();
}

class _PatientComboAssignmentBuilderState
    extends State<PatientComboAssignmentBuilder> {
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _patientSearchCtrl = TextEditingController();

  String _patientQuery = '';
  String _activeSlotCategory = MealCategories.breakfast;
  String? _selectedBreakfastId;
  String? _selectedLunchId;
  String? _selectedDinnerId;
  String? _syncedPatientId;
  String? _editingDraftId;
  final Map<String, MealComboTemplateModel> _localScratchCombos = {};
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
      _editingDraftId = seedPlan != null && seedPlan.isDraft
          ? seedPlan.planId
          : null;
      _titleCtrl.text = (seedPlan?.title.isNotEmpty ?? false)
          ? seedPlan!.title
          : '${widget.durationDays}-Day Nutrition Plan — $patientName';
      _notesCtrl.text = (seedPlan?.notes.isNotEmpty ?? false)
          ? seedPlan!.notes
          : 'Follow the prescribed Breakfast, Lunch, and Dinner combos daily for the full plan period.';
      _selectedBreakfastId = null;
      _selectedLunchId = null;
      _selectedDinnerId = null;
      _prescribedTimes = MealTimingSyncPolicy.resolveBuilderPrescribedTimes(
        seedPlan: seedPlan,
        patientPreferredTimes: widget.patientPreferredTimes,
      );
    }

    _selectedBreakfastId ??= _resolveInitialTemplateId(
      category: MealCategories.breakfast,
      seedPlan: seedPlan,
    );
    _selectedLunchId ??= _resolveInitialTemplateId(
      category: MealCategories.lunch,
      seedPlan: seedPlan,
    );
    _selectedDinnerId ??= _resolveInitialTemplateId(
      category: MealCategories.dinner,
      seedPlan: seedPlan,
    );
  }

  String? _resolveInitialTemplateId({
    required String category,
    DietPlanModel? seedPlan,
  }) {
    final catTemplates = _templatesFor(category);
    if (catTemplates.isEmpty) return null;

    final mappedId = seedPlan?.selectedComboIds[category];
    if (mappedId != null &&
        catTemplates.any((t) => t.templateId == mappedId)) {
      return mappedId;
    }

    if (seedPlan != null) {
      for (final meal in seedPlan.meals) {
        if (MealCategories.normalize(meal.mealType) == category) {
          final matchByName = catTemplates.where(
            (t) => t.name.toLowerCase() == meal.name.toLowerCase(),
          );
          if (matchByName.isNotEmpty) return matchByName.first.templateId;
        }
      }
    }

    return catTemplates.first.templateId;
  }

  List<MealComboTemplateModel> _templatesFor(String category) {
    final norm = MealCategories.normalize(category);
    final byId = <String, MealComboTemplateModel>{};
    for (final t in widget.templates) {
      if (MealCategories.normalize(t.category) == norm) {
        byId[t.templateId] = t;
      }
    }
    for (final t in _localScratchCombos.values) {
      if (MealCategories.normalize(t.category) == norm) {
        byId[t.templateId] = t;
      }
    }
    final list = byId.values.toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  MealComboTemplateModel? _selectedFor(String category) {
    final list = _templatesFor(category);
    if (list.isEmpty) return null;
    final targetId = switch (MealCategories.normalize(category)) {
      MealCategories.breakfast => _selectedBreakfastId,
      MealCategories.lunch => _selectedLunchId,
      _ => _selectedDinnerId,
    };
    if (targetId == null) return null;
    final found = list.where((t) => t.templateId == targetId);
    return found.isNotEmpty ? found.first : list.first;
  }

  void _setSelected(String category, String templateId) {
    setState(() {
      switch (MealCategories.normalize(category)) {
        case MealCategories.breakfast:
          _selectedBreakfastId = templateId;
        case MealCategories.lunch:
          _selectedLunchId = templateId;
        default:
          _selectedDinnerId = templateId;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final endDate = widget.startDate.add(Duration(days: widget.durationDays - 1));
    final startFmt = DateFormat('dd MMM yyyy').format(widget.startDate);
    final endFmt = DateFormat('dd MMM yyyy').format(endDate);

    final breakfast = _selectedFor(MealCategories.breakfast);
    final lunch = _selectedFor(MealCategories.lunch);
    final dinner = _selectedFor(MealCategories.dinner);

    final selectedCombos = [breakfast, lunch, dinner]
        .whereType<MealComboTemplateModel>()
        .toList();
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
      setState(() {
        _prescribedTimes[norm] = MealTimingSyncPolicy.formatTod(picked);
      });
    }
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
    final slotMeta = <(String cat, String label, String time, MealComboTemplateModel? sel)>[
      (MealCategories.breakfast, '1. Breakfast', bfTime, breakfast),
      (MealCategories.lunch, '2. Lunch', lnTime, lunch),
      (MealCategories.dinner, '3. Dinner', dnTime, dinner),
    ];

    final activeEntry = slotMeta.firstWhere(
      (s) => s.$1 == _activeSlotCategory,
      orElse: () => slotMeta.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Stepper Tabs for Breakfast / Lunch / Dinner (Zero multi-screen scrolling)
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AdminColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AdminColors.borderLight),
          ),
          child: Row(
            children: slotMeta.map((slot) {
              final isCurrent = slot.$1 == _activeSlotCategory;
              final sel = slot.$4;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _activeSlotCategory = slot.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? AdminColors.primary
                            : (sel != null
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
                        children: [
                          Icon(
                            sel != null
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            size: 16,
                            color: isCurrent
                                ? Colors.white
                                : (sel != null
                                    ? AdminColors.primary
                                    : AdminColors.secondaryText),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  slot.$2,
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
                                  sel != null
                                      ? '${sel.totalCalories} kcal'
                                      : slot.$3,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: isCurrent
                                        ? Colors.white.withValues(alpha: 0.88)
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
        const SizedBox(height: 12),

        _buildCategorySection(
          context: context,
          category: activeEntry.$1,
          heading: MealCategories.label(activeEntry.$1).toUpperCase(),
          timeHint: '${activeEntry.$3} Daily',
          selected: activeEntry.$4,
          showCreateButton: false,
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
    final slotRows = <(String cat, String heading, String time, MealComboTemplateModel? sel)>[
      (MealCategories.breakfast, 'BREAKFAST', bfTime, breakfast),
      (MealCategories.lunch, 'LUNCH', lnTime, lunch),
      (MealCategories.dinner, 'DINNER', dnTime, dinner),
    ];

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
              if (breakfast != null && lunch != null && dinner != null) ...[
                IconButton(
                  tooltip: 'Preview Daily Plan',
                  onPressed: () => _showFullPlanPreview(
                    context,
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
                  icon: const Icon(Icons.visibility_outlined,
                      color: AdminColors.primary, size: 19),
                ),
                TextButton.icon(
                  onPressed: () => _handleDownloadPlan(
                    context,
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
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: const Text('Download Plan'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // 3 Always-Visible Meal Slot Cards
          for (final slot in slotRows) ...[
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _activeSlotCategory = slot.$1),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _activeSlotCategory == slot.$1
                      ? AdminColors.secondarySoft
                      : AdminColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _activeSlotCategory == slot.$1
                        ? AdminColors.primary
                        : AdminColors.borderLight,
                    width: _activeSlotCategory == slot.$1 ? 1.5 : 1,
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
                                  slot.$2,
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
                                  onTap: () => _editPrescribedTime(slot.$1),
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
                                            widget.patientPreferredTimes[slot.$1] !=
                                                        null &&
                                                    widget.patientPreferredTimes[
                                                            slot.$1] !=
                                                        slot.$3
                                                ? '${slot.$3} (Intake: ${widget.patientPreferredTimes[slot.$1]})'
                                                : slot.$3,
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
                            setState(() => _activeSlotCategory = slot.$1);
                            _showScratchComboDialog(context, category: slot.$1);
                          },
                          icon: const Icon(Icons.add_rounded, size: 14),
                          label: const Text(
                            '+ Create From Scratch',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (slot.$4 == null)
                      const Text(
                        'No combo selected — click "+ Create From Scratch" or pick a saved combo on the left.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AdminColors.secondaryText,
                        ),
                      )
                    else
                      Row(
                        children: [
                          if (slot.$4!.foodItems.isNotEmpty) ...[
                            FoodImageAvatar(
                              imageUrl: FoodImageCatalog.resolve(
                                foodId: slot.$4!.foodItems.first.foodId,
                                explicitImageUrl:
                                    slot.$4!.foodItems.first.imageUrl,
                                foodName: slot.$4!.foodItems.first.name,
                              ),
                              foodName: slot.$4!.foodItems.first.name,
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
                                  slot.$4!.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AdminColors.text,
                                  ),
                                ),
                                Text(
                                  slot.$4!.summaryPortion,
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
                            '${slot.$4!.totalCalories} kcal',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AdminColors.primaryDeep,
                            ),
                          ),
                        ],
                      ),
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
                    '${selectedCombos.length} / 3 (${widget.durationDays}d)',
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
                        breakfast == null ||
                        lunch == null ||
                        dinner == null
                    ? null
                    : () => widget.onSaveOrPublish(
                          title: _titleCtrl.text.trim(),
                          notes: _notesCtrl.text.trim(),
                          breakfast: breakfast,
                          lunch: lunch,
                          dinner: dinner,
                          prescribedTimes: Map<String, String>.from(
                            _prescribedTimes,
                          ),
                          isPublish: false,
                          existingDraftId: _editingDraftId,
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
                        breakfast == null ||
                        lunch == null ||
                        dinner == null ||
                        !allVerified
                    ? null
                    : () => _confirmAndPublish(
                          context,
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
                      ? 'Publish New Version (14-Day Sync)'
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
    required MealComboTemplateModel? selected,
    bool showCreateButton = true,
  }) {
    final items = _templatesFor(category);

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
                      '$timeHint • Select 1 combo (${items.length} available)',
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
                  if (showCreateButton)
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
                      label: const Text(
                        '+ Create From Scratch',
                        style: TextStyle(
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
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AdminColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AdminColors.borderLight),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.restaurant_menu_rounded,
                    color: AdminColors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'No saved combos here yet. Use "+ Create From Scratch" in the right panel to build this meal custom for the patient.',
                      style: TextStyle(
                        color: AdminColors.text,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            LayoutBuilder(
              builder: (context, bounds) {
                const spacing = 10.0;
                final cols = bounds.maxWidth >= 560 ? 2 : 1;
                final cardWidth =
                    (bounds.maxWidth - (spacing * (cols - 1))) / cols;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: items.map((tpl) {
                    final isSelected = selected?.templateId == tpl.templateId;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _setSelected(category, tpl.templateId),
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
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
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
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
        ],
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
    required MealComboTemplateModel breakfast,
    required MealComboTemplateModel lunch,
    required MealComboTemplateModel dinner,
    required String startFmt,
    required String endFmt,
    required int totalKcal,
    required double totalP,
    required double totalC,
    required double totalF,
  }) {
    final combos = [breakfast, lunch, dinner];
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
    required MealComboTemplateModel breakfast,
    required MealComboTemplateModel lunch,
    required MealComboTemplateModel dinner,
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
                for (final c in [breakfast, lunch, dinner])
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
      await widget.onSaveOrPublish(
        title: _titleCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
        breakfast: breakfast,
        lunch: lunch,
        dinner: dinner,
        prescribedTimes: Map<String, String>.from(_prescribedTimes),
        isPublish: true,
        existingDraftId: _editingDraftId,
      );
    }
  }

  Future<void> _handleDownloadPlan(
    BuildContext context, {
    required MealComboTemplateModel breakfast,
    required MealComboTemplateModel lunch,
    required MealComboTemplateModel dinner,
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

    for (final c in [breakfast, lunch, dinner]) {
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
    final patientName = widget.patients
            .firstWhere(
              (p) => p['id'] == widget.selectedUserId,
              orElse: () => {'name': 'Patient'},
            )['name'] ??
        'Patient';

    final created = await showDialog<MealComboTemplateModel>(
      context: context,
      builder: (_) => _ScratchComboDialog(
        category: category,
        patientName: patientName,
        foods: widget.foods,
        onSaveRemote: widget.onCreateScratchCombo,
      ),
    );

    if (created != null && mounted) {
      setState(() {
        _localScratchCombos[created.templateId] = created;
      });
      _setSelected(category, created.templateId);
    }
  }
}

class _ScratchComboDialog extends StatefulWidget {
  final String category;
  final String patientName;
  final List<ClinicalRecipeModel> foods;
  final Future<void> Function(MealComboTemplateModel template)? onSaveRemote;

  const _ScratchComboDialog({
    required this.category,
    required this.patientName,
    required this.foods,
    this.onSaveRemote,
  });

  @override
  State<_ScratchComboDialog> createState() => _ScratchComboDialogState();
}

class _ScratchComboDialogState extends State<_ScratchComboDialog> {
  late final TextEditingController _nameCtrl;
  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  final List<MealComboFoodItem> _scratchItems = [];
  String? _errMsg;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(
      text:
          'Custom ${MealCategories.label(widget.category)} — ${widget.patientName}',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  String _fmtQty(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final availableFoods = (q.isEmpty
            ? widget.foods
            : widget.foods.where((f) {
                return f.name.toLowerCase().contains(q) ||
                    f.category.toLowerCase().contains(q);
              }).toList())
        .take(15)
        .toList();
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
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search food library...',
              prefixIcon: Icon(Icons.search_rounded, size: 18),
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 270,
            child: availableFoods.isEmpty
                ? const Center(
                    child: Text(
                      'No matching foods found.',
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
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameCtrl,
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
                  final id =
                      'custom_${MealCategories.normalize(widget.category)}_${DateTime.now().millisecondsSinceEpoch}';
                  final newTpl = MealComboTemplateModel(
                    templateId: id,
                    category: MealCategories.normalize(widget.category),
                    name: cleanName,
                    description: _descCtrl.text.trim(),
                    foodItems: List<MealComboFoodItem>.from(_scratchItems),
                    updatedAt: DateTime.now(),
                  );
                  try {
                    if (widget.onSaveRemote != null) {
                      await widget.onSaveRemote!(newTpl);
                    }
                    if (context.mounted) Navigator.of(context).pop(newTpl);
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
