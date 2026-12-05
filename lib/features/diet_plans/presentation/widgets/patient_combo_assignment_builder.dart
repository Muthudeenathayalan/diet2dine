import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/food_image_avatar.dart';
import '../../data/food_image_catalog.dart';
import '../../models/diet_plan_model.dart';
import '../../models/meal_combo_models.dart';
import '../../models/meal_combo_template_model.dart';
import '../../services/diet_plan_download_helper.dart';

/// Interactive Admin workspace to assign 1 reusable Breakfast, 1 Lunch, and 1
/// Dinner combo to a patient for a fixed daily regimen (defaulting to 14 days).
class PatientComboAssignmentBuilder extends StatefulWidget {
  final List<Map<String, String>> patients;
  final String selectedUserId;
  final ValueChanged<String> onPatientChanged;
  final List<MealComboTemplateModel> templates;
  final DietPlanModel? activePublishedPlan;
  final DietPlanModel? latestDraftPlan;
  final DateTime startDate;
  final int durationDays;
  final ValueChanged<DateTime> onStartDateChanged;
  final ValueChanged<int> onDurationChanged;
  final bool isSaving;
  final VoidCallback? onOpenComboLibrary;
  final Future<void> Function({
    required String title,
    required String notes,
    required MealComboTemplateModel breakfast,
    required MealComboTemplateModel lunch,
    required MealComboTemplateModel dinner,
    required bool isPublish,
    String? existingDraftId,
  }) onSaveOrPublish;

  const PatientComboAssignmentBuilder({
    super.key,
    required this.patients,
    required this.selectedUserId,
    required this.onPatientChanged,
    required this.templates,
    required this.activePublishedPlan,
    required this.latestDraftPlan,
    required this.startDate,
    this.durationDays = 14,
    required this.onStartDateChanged,
    required this.onDurationChanged,
    required this.isSaving,
    this.onOpenComboLibrary,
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
  String? _selectedBreakfastId;
  String? _selectedLunchId;
  String? _selectedDinnerId;
  String? _syncedPatientId;
  String? _editingDraftId;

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
        oldWidget.latestDraftPlan?.planId != widget.latestDraftPlan?.planId ||
        (oldWidget.templates.isEmpty && widget.templates.isNotEmpty)) {
      _syncFromProps(
        force: oldWidget.selectedUserId != widget.selectedUserId,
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
    final seedPlan = widget.latestDraftPlan ?? widget.activePublishedPlan;
    final patientChanged = _syncedPatientId != widget.selectedUserId;

    if (force || patientChanged) {
      _syncedPatientId = widget.selectedUserId;
      _editingDraftId = widget.latestDraftPlan?.planId;
      _titleCtrl.text = (seedPlan?.title.isNotEmpty ?? false)
          ? seedPlan!.title
          : '14-Day Personalized Nutrition Plan';
      _notesCtrl.text = (seedPlan?.notes.isNotEmpty ?? false)
          ? seedPlan!.notes
          : 'Follow the prescribed Breakfast, Lunch, and Dinner combos daily for the full plan period.';
      _selectedBreakfastId = null;
      _selectedLunchId = null;
      _selectedDinnerId = null;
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
    final list = widget.templates
        .where((t) => MealCategories.normalize(t.category) == norm)
        .toList();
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

        // 3 Independent Combo Libraries: Breakfast, Lunch, Dinner
        _buildCategorySection(
          context: context,
          category: MealCategories.breakfast,
          heading: 'BREAKFAST',
          timeHint: '08:30 AM Daily',
          selected: breakfast,
        ),
        const SizedBox(height: 14),
        _buildCategorySection(
          context: context,
          category: MealCategories.lunch,
          heading: 'LUNCH',
          timeHint: '01:00 PM Daily',
          selected: lunch,
        ),
        const SizedBox(height: 14),
        _buildCategorySection(
          context: context,
          category: MealCategories.dinner,
          heading: 'DINNER',
          timeHint: '08:00 PM Daily',
          selected: dinner,
        ),

        const SizedBox(height: 16),

        // Combined Daily Nutritional Summary
        Container(
          padding: const EdgeInsets.all(18),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.analytics_outlined,
                    color: AdminColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Combined Daily Nutritional Summary ($startFmt - $endFmt)',
                      style: AppTypography.title(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (breakfast != null && lunch != null && dinner != null) ...[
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
                    TextButton.icon(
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
                      icon: const Icon(Icons.visibility_outlined, size: 16),
                      label: const Text('Preview Daily Plan'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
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
                          'One or more selected combos contain food items with unverified unit conversions. Review in Combo Library before publishing.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 10,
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
                              isPublish: false,
                              existingDraftId: _editingDraftId,
                            ),
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Save Draft'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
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
        ),
      ],
    );
  }

  Widget _buildCategorySection({
    required BuildContext context,
    required String category,
    required String heading,
    required String timeHint,
    required MealComboTemplateModel? selected,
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
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
              Text(
                '$timeHint • Select 1 combo (${items.length} available)',
                style: const TextStyle(
                  fontSize: 12,
                  color: AdminColors.textSecondary,
                ),
              ),
              const Spacer(),
              if (widget.onOpenComboLibrary != null)
                TextButton.icon(
                  onPressed: widget.onOpenComboLibrary,
                  icon: const Icon(Icons.edit_note_rounded, size: 16),
                  label: const Text('Edit in Library'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No combos in this category yet. Create one in the Meal Combo Library tab.',
                style: TextStyle(color: AdminColors.textSecondary, fontSize: 13),
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: items.map((tpl) {
                final isSelected = selected?.templateId == tpl.templateId;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _setSelected(category, tpl.templateId),
                  child: Container(
                    width: 268,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AdminColors.primary.withValues(alpha: 0.08)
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
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 18,
                              color: isSelected
                                  ? AdminColors.primary
                                  : AdminColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                tpl.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: isSelected
                                      ? AdminColors.primary
                                      : AdminColors.textLight,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Preview combo',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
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
                            _MacroChip('P ${tpl.totalProtein.toStringAsFixed(1)}g'),
                            _MacroChip('C ${tpl.totalCarbs.toStringAsFixed(1)}g'),
                            _MacroChip('F ${tpl.totalFats.toStringAsFixed(1)}g'),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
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
