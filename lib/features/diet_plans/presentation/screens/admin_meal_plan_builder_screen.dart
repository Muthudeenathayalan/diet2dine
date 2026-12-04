import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/meal_plan_editor.dart';
import '../../../auth/controllers/auth_controller.dart';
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
  late String _selectedUserId;
  late String _selectedUserName;
  late DateTime _selectedDate;
  bool _isSaving = false;

  final List<Map<String, String>> _assignedPatients = [
    {'id': 'martha_demo', 'name': 'Martha Jenkins (72y)'},
    {'id': 'david_demo', 'name': 'David Vance (45y)'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedUserId = widget.initialUserId ?? _assignedPatients.first['id']!;
    _selectedUserName =
        widget.initialUserName ?? _assignedPatients.first['name']!;
    _selectedDate = DateTime.now();
  }

  List<PlanSlotDraft> _buildDefaultSlots(bool isToday) {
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
        isCompletedAndProtected:
            isToday &&
            _selectedUserId.contains(
              'martha',
            ), // Martha has breakfast checked in today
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
        isCompletedAndProtected: false,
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
        isCompletedAndProtected: false,
      ),
    ];
  }

  Future<void> _handleSavePlan(
    List<PlanSlotDraft> slots,
    bool isPublish,
  ) async {
    setState(() => _isSaving = true);

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final meals = slots
          .map(
            (s) => MealModel(
              mealId: s.slotId,
              name: s.name,
              mealType: s.slotId,
              time: s.time,
              portion: s.portion,
              description: s.dietitianNote,
              instructions: s.dietitianNote,
              imageUrl: s.imageUrl,
              videoUrl: s.videoUrl,
            ),
          )
          .toList();

      final plan = DietPlanModel(
        planId: '${_selectedUserId}_$dateStr',
        userId: _selectedUserId,
        title: 'Personalized Daily Plan for $dateStr',
        effectiveStartDate: dateStr,
        effectiveEndDate: dateStr,
        meals: meals,
        status: isPublish ? 'published' : 'draft',
        version: 1,
      );

      await ref.read(dietPlanControllerProvider.notifier).publishPlan(plan);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isPublish
                  ? 'Plan published successfully for $_selectedUserName on $dateStr!'
                  : 'Draft plan saved.',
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;

    final allPatientsAsync = ref.watch(allPatientsProvider);
    final patientModels = allPatientsAsync.value ?? [];
    final patients = patientModels.isNotEmpty
        ? patientModels
            .map((p) => {
                  'id': p.uid,
                  'name': '${p.displayName}${(p.age ?? 0) > 0 ? " (${p.age}y)" : ""}',
                })
            .toList()
        : _assignedPatients;

    final effectiveSelectedId = patients.any((p) => p['id'] == _selectedUserId)
        ? _selectedUserId
        : patients.first['id']!;

    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final isToday = dateStr == todayStr;

    final slots = _buildDefaultSlots(isToday);

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Meal Plan Builder',
          style: AppTypography.serifHeading(fontSize: 22, color: textColor),
        ),
        actions: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark
                  ? AppColors.selectedSurfaceDark
                  : AppColors.peachSurface,
              foregroundColor: AppColors.primary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            icon: const Icon(Icons.upload_file_rounded, size: 16),
            label: const Text('Auto-Plan from File'),
            onPressed: () {
              AdminDocumentUploadSheet.show(
                context,
                onPlanParsedAndApproved: (plan) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AdminDietPlanEditorScreen(
                        targetUserId: _selectedUserId,
                        targetUserName: plan.patientName,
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
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Patient & Date Filter Row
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
                          'Select Patient & Target Date',
                          style: AppTypography.title(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            // Patient Selector
                            Expanded(
                              flex: 3,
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
                                      _selectedUserName = patients
                                          .firstWhere(
                                            (p) => p['id'] == val,
                                            orElse: () => patients.first,
                                          )['name']!;
                                    });
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Date Picker Button
                            Expanded(
                              flex: 2,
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
                                    initialDate: _selectedDate,
                                    firstDate: DateTime.now().subtract(
                                      const Duration(days: 7),
                                    ),
                                    lastDate: DateTime.now().add(
                                      const Duration(days: 30),
                                    ),
                                  );
                                  if (picked != null) {
                                    setState(() => _selectedDate = picked);
                                  }
                                },
                                icon: const Icon(Icons.event_rounded, size: 18),
                                label: Text(
                                  DateFormat('d MMM').format(_selectedDate),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Direct Shortcut to Full Clinical Editor
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AdminDietPlanEditorScreen(
                                    targetUserId: effectiveSelectedId,
                                    targetUserName: _selectedUserName,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.tune_rounded, size: 16),
                            label: Text(
                              'Open Advanced Clinical Editor (Multi-Version & Macros) for $_selectedUserName →',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // MealPlanEditor
                  MealPlanEditor(
                    dateString: dateStr,
                    patientName: _selectedUserName,
                    slots: slots,
                    reviewedIntakeRevision: 1,
                    isSaving: _isSaving,
                    onSave: _handleSavePlan,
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
