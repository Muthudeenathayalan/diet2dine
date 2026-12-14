import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/features/diet_plans/models/clinical_recipe_model.dart';
import 'package:diet2dine/features/diet_plans/models/diet_plan_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_models.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_template_model.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/combo_library_table_editor.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/patient_combo_assignment_builder.dart';
import 'package:diet2dine/features/diet_plans/repositories/meal_combo_template_repository.dart';
import 'package:diet2dine/features/meals/models/food_combination_model.dart';
import 'package:diet2dine/features/meals/models/meal_log_model.dart';
import 'package:diet2dine/features/meals/presentation/widgets/meal_confirmation_modal.dart';

void main() {
  final sampleFoods = <ClinicalRecipeModel>[
    const ClinicalRecipeModel(
      id: 'food_idli',
      name: 'Steamed Idli',
      category: 'South Indian',
      subCategory: 'Breakfast',
      dietType: 'Veg',
      calories: 140,
      protein: 4.0,
      carbs: 28.0,
      fat: 1.0,
      fiber: 2.0,
      portion: '2 pieces',
      mealSlots: ['breakfast'],
      ingredients: ['Rice', 'Urad dal'],
      preparationSteps: ['Steam'],
      tags: ['Veg'],
      referenceQuantity: 2,
      referenceUnit: 'pieces',
      unitConversions: {'g': 100},
      isNutritionVerified: true,
    ),
    const ClinicalRecipeModel(
      id: 'food_rice',
      name: 'Steamed Red Rice',
      category: 'Grains',
      subCategory: 'Lunch',
      dietType: 'Veg',
      calories: 130,
      protein: 3.0,
      carbs: 28.0,
      fat: 0.5,
      fiber: 1.8,
      portion: '100 g',
      mealSlots: ['lunch'],
      ingredients: ['Red rice'],
      preparationSteps: ['Boil'],
      tags: ['Veg'],
      referenceQuantity: 100,
      referenceUnit: 'g',
      unitConversions: {'cups': 180},
      isNutritionVerified: true,
    ),
  ];

  group('Reusable Meal Combo Templates & 14-Day Plan Model', () {
    test('Starter library provides 5 Breakfast, 5 Lunch, and 5 Dinner combos', () {
      final templates = MealComboTemplateRepository.starterTemplates;
      final bf = templates.where((t) => t.category == 'breakfast').toList();
      final ln = templates.where((t) => t.category == 'lunch').toList();
      final dn = templates.where((t) => t.category == 'dinner').toList();

      expect(bf.length, 5);
      expect(ln.length, 5);
      expect(dn.length, 5);

      for (final tpl in templates) {
        expect(tpl.totalCalories, greaterThan(0));
        expect(tpl.hasVerifiedNutrition, isTrue);
      }
    });

    test('toMealModelSnapshot creates immutable snapshot unaffected by later template edits', () {
      final original = MealComboTemplateRepository.starterTemplates.first;
      final snapshot = original.toMealModelSnapshot(
        mealId: 'breakfast',
        time: '08:30 AM',
        order: 0,
      );

      final edited = original.copyWith(name: 'Modified Template Name');
      expect(snapshot.name, original.name);
      expect(edited.name, 'Modified Template Name');
      expect(snapshot.foodItems.length, original.foodItems.length);
    });

    test('DietPlanModel round-trips durationDays (default 14) and selectedComboIds', () {
      final plan = DietPlanModel(
        planId: 'plan_u1_v1',
        userId: 'u1',
        title: '14-Day Care Plan',
        effectiveStartDate: '2026-12-05',
        effectiveEndDate: '2026-12-18',
        selectedComboIds: const {
          'breakfast': 'bf_combo_1',
          'lunch': 'ln_combo_1',
          'dinner': 'dn_combo_1',
        },
      );

      final roundTripped = DietPlanModel.fromMap(plan.toMap(), plan.planId);
      expect(roundTripped.durationDays, 14);
      expect(roundTripped.effectiveStartDate, '2026-12-05');
      expect(roundTripped.effectiveEndDate, '2026-12-18');
      expect(roundTripped.selectedComboIds['breakfast'], 'bf_combo_1');
      expect(roundTripped.selectedComboIds['lunch'], 'ln_combo_1');
      expect(roundTripped.selectedComboIds['dinner'], 'dn_combo_1');
    });
  });

  group('Admin Combo Library & 14-Day Assignment Widgets', () {
    testWidgets('ComboLibraryTableEditor renders required columns and triggers save/duplicate', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      MealComboTemplateModel? savedTpl;
      MealComboTemplateModel? duplicatedTpl;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ComboLibraryTableEditor(
                templates: MealComboTemplateRepository.starterTemplates,
                foods: sampleFoods,
                onSaveTemplate: (t) async => savedTpl = t,
                onDuplicateTemplate: (t) async => duplicatedTpl = t,
                onDeleteTemplate: (_) async {},
                onCreateCustomFood: (_) async {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Food Name'), findsOneWidget);
      expect(find.text('Quantity'), findsOneWidget);
      expect(find.text('Measurement'), findsOneWidget);
      expect(find.text('Calories'), findsOneWidget);
      expect(find.text('Protein'), findsOneWidget);
      expect(find.text('Carbs'), findsOneWidget);
      expect(find.text('Fats'), findsOneWidget);
      expect(find.text('Actions'), findsOneWidget);
      expect(find.text('Breakfast (5)'), findsOneWidget);
      expect(find.text('Lunch (5)'), findsOneWidget);
      expect(find.text('Dinner (5)'), findsOneWidget);

      await tester.ensureVisible(find.text('Save Combo'));
      await tester.tap(find.text('Save Combo'));
      await tester.pumpAndSettle();
      expect(savedTpl, isNotNull);

      await tester.ensureVisible(find.byTooltip('Duplicate combo').first);
      await tester.tap(find.byTooltip('Duplicate combo').first);
      await tester.pumpAndSettle();
      expect(duplicatedTpl, isNotNull);
    });

    testWidgets('PatientComboAssignmentBuilder defaults to 14 days and publishes Breakfast+Lunch+Dinner', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      bool? capturedPublish;
      MealComboTemplateModel? capturedBf;
      MealComboTemplateModel? capturedLn;
      MealComboTemplateModel? capturedDn;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PatientComboAssignmentBuilder(
                patients: const [
                  {'id': 'p1', 'name': 'Rumetha (37y)'},
                ],
                selectedUserId: 'p1',
                onPatientChanged: (_) {},
                templates: MealComboTemplateRepository.starterTemplates,
                activePublishedPlan: null,
                latestDraftPlan: null,
                startDate: DateTime(2026, 12, 5),
                durationDays: 14,
                onStartDateChanged: (_) {},
                onDurationChanged: (_) {},
                isSaving: false,
                onSaveOrPublish: ({
                  required String title,
                  required String notes,
                  required MealComboTemplateModel breakfast,
                  required MealComboTemplateModel lunch,
                  required MealComboTemplateModel dinner,
                  required Map<String, String> prescribedTimes,
                  required bool isPublish,
                  String? existingDraftId,
                }) async {
                  capturedPublish = isPublish;
                  capturedBf = breakfast;
                  capturedLn = lunch;
                  capturedDn = dinner;
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Unset categories start empty until Admin selects combos
      await tester.tap(find.byIcon(Icons.check_box_outline_blank_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lunch').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.check_box_outline_blank_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dinner').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.check_box_outline_blank_rounded).first);
      await tester.pumpAndSettle();

      expect(find.text('BREAKFAST'), findsWidgets);
      expect(find.text('LUNCH'), findsWidgets);
      expect(find.text('DINNER'), findsWidgets);
      expect(find.text('End Date: 18 Dec 2026'), findsOneWidget);

      await tester.ensureVisible(find.text('Publish 14-Day Plan'));
      await tester.tap(find.text('Publish 14-Day Plan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirm & Publish'));
      await tester.pumpAndSettle();

      expect(capturedPublish, isTrue);
      expect(capturedBf?.category, MealCategories.breakfast);
      expect(capturedLn?.category, MealCategories.lunch);
      expect(capturedDn?.category, MealCategories.dinner);
    });

    testWidgets('Create From Scratch modal builds an empty custom combo and selects it for patient',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      MealComboTemplateModel? savedScratch;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PatientComboAssignmentBuilder(
                patients: const [
                  {'id': 'p_new', 'name': 'Thors'},
                ],
                selectedUserId: 'p_new',
                onPatientChanged: (_) {},
                templates: const [],
                foods: sampleFoods,
                activePublishedPlan: null,
                latestDraftPlan: null,
                startDate: DateTime(2026, 12, 5),
                durationDays: 14,
                onStartDateChanged: (_) {},
                onDurationChanged: (_) {},
                isSaving: false,
                onCreateScratchCombo: (tpl) async {
                  savedScratch = tpl;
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
                }) async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Auto-populated plan title includes the active new patient name
      expect(find.text('14-Day Nutrition Plan — Thors'), findsOneWidget);
      expect(find.text('Create Food Combo 1'), findsOneWidget);

      // Open Breakfast scratch dialog
      await tester.tap(find.text('Create Food Combo 1'));
      await tester.pumpAndSettle();

      expect(find.text('Create Custom Breakfast From Scratch'), findsOneWidget);
      expect(find.textContaining('Empty combo'), findsOneWidget);

      // Add Steamed Idli from food list
      await tester.tap(find.text('+ Add').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save & Select Combo'));
      await tester.pumpAndSettle();

      expect(savedScratch, isNotNull);
      expect(savedScratch!.name, 'Breakfast — Food Combo 1');
      expect(savedScratch!.foodItems.length, 1);
      expect(savedScratch!.foodItems.first.name, 'Steamed Idli');
      expect(find.text('Breakfast — Food Combo 1'), findsWidgets);
    });
  });

  group('Mobile Activity Statuses Without Photo Upload', () {
    test('MealLogModel serializes status, actualQuantity, skipReason, and patientNote', () {
      final partialLog = MealLogModel.fromMap({
        'userId': 'u1',
        'planId': 'plan_u1_v1',
        'planVersion': 1,
        'mealId': 'lunch',
        'mealName': 'Lunch Combo 1',
        'localDate': '2026-12-06',
        'completed': false,
        'status': 'partial',
        'actualQuantity': 'Half bowl only',
        'patientNote': 'Felt full early',
      }, '2026-12-06_lunch');

      expect(partialLog.isPartial, isTrue);
      expect(partialLog.isCompleted, isFalse);
      expect(partialLog.isSkipped, isFalse);
      expect(partialLog.actualQuantity, 'Half bowl only');
      expect(partialLog.patientNote, 'Felt full early');

      final skippedLog = MealLogModel.fromMap({
        'userId': 'u1',
        'planId': 'plan_u1_v1',
        'planVersion': 1,
        'mealId': 'dinner',
        'mealName': 'Dinner Combo 1',
        'localDate': '2026-12-06',
        'completed': false,
        'status': 'skipped',
        'skipReason': 'Travelling',
      }, '2026-12-06_dinner');

      expect(skippedLog.isSkipped, isTrue);
      expect(skippedLog.skipReason, 'Travelling');
    });

    testWidgets('MealConfirmationModal captures Partial/Skipped details without any photo upload UI', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      String? submittedStatus;
      String? submittedQty;
      String? submittedNote;

      const combo = FoodCombinationModel(
        id: 'bf_1',
        category: 'breakfast',
        comboNumber: 1,
        title: 'Breakfast Combo 1',
        portion: '2 idlis + chutney',
        calories: 320,
        proteinGrams: 11,
        carbsGrams: 54,
        fatsGrams: 6,
        fibreGrams: 4,
        itemDetails: [],
        clinicalTip: 'Eat warm',
        imageAsset: 'assets/images/idli.jpg',
        tags: ['VEG'],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: MealConfirmationModal(
                combo: combo,
                category: 'breakfast',
                onSubmitActivity: ({
                  required String status,
                  String? actualQuantity,
                  String? skipReason,
                  String? patientNote,
                }) async {
                  submittedStatus = status;
                  submittedQty = actualQuantity;
                  submittedNote = patientNote;
                },
              ),
            ),
          ),
        ),
      );

      expect(find.textContaining('Attach Food Photo'), findsNothing);
      expect(find.textContaining('Camera'), findsNothing);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('Partially Completed'), findsOneWidget);
      expect(find.text('Skipped'), findsOneWidget);

      await tester.ensureVisible(find.text('Partially Completed'));
      await tester.tap(find.text('Partially Completed'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.widgetWithText(TextField, 'Actual Quantity Consumed'),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Actual Quantity Consumed'),
        '1 idli only',
      );
      await tester.ensureVisible(
        find.widgetWithText(TextField, 'Daily Meal Feedback (optional)'),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Daily Meal Feedback (optional)'),
        'Light appetite',
      );

      await tester.ensureVisible(find.text('Save Partial Breakfast'));
      await tester.tap(find.text('Save Partial Breakfast'));
      await tester.pumpAndSettle();

      expect(submittedStatus, 'partial');
      expect(submittedQty, '1 idli only');
      expect(submittedNote, 'Light appetite');
    });
  });
}
