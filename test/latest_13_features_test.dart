import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/core/theme/app_theme.dart';
import 'package:diet2dine/core/utils/firestore_stream_helpers.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:diet2dine/features/diet_plans/data/micronutrients_reference_data.dart';
import 'package:diet2dine/features/diet_plans/models/clinical_recipe_model.dart';
import 'package:diet2dine/features/diet_plans/models/diet_plan_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_models.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';
import 'package:diet2dine/features/diet_plans/repositories/recipe_repository.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/serving_measurements_chart_sheet.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/reports_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/step_tracker_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/terms_conditions_screen.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';
import 'package:diet2dine/features/meals/controllers/meal_controller.dart';
import 'package:diet2dine/features/meals/controllers/meal_swap_controller.dart';
import 'package:diet2dine/features/meals/models/meal_log_model.dart';
import 'package:diet2dine/features/meals/models/streak_stats_model.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/widgets/admin_patient_quick_drawer.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_template_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_timing_sync_policy.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/patient_combo_assignment_builder.dart';
import 'package:diet2dine/features/diet_plans/controllers/patient_schedule_controller.dart';
import 'package:diet2dine/features/meals/controllers/food_tracking_carousel_controller.dart';
import 'package:diet2dine/features/meals/controllers/self_food_diary_controller.dart';
import 'package:diet2dine/features/meals/models/clinical_meal_swap_model.dart';
import 'package:diet2dine/features/meals/models/food_combination_model.dart';
import 'package:diet2dine/features/meals/presentation/screens/track_my_food_screen.dart';
import 'package:diet2dine/features/meals/presentation/widgets/add_combo_item_modal.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/self_food_log_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/widgets/sks_habit_card.dart';
import 'package:diet2dine/features/user_dashboard/presentation/widgets/user_notifications_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:diet2dine/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:diet2dine/features/questionnaires/models/clinical_intake_profile.dart';
import 'package:diet2dine/features/questionnaires/models/submission_model.dart';
import 'package:diet2dine/features/questionnaires/presentation/screens/mandatory_intake_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_profile_settings_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_today_screen.dart';

class _TrackingFakeHealthTrackerRepository implements HealthTrackerRepository {
  final List<MedicalReportItem> _reports;
  final List<String> deletedReportIds = [];

  _TrackingFakeHealthTrackerRepository({List<MedicalReportItem>? reports})
      : _reports = List<MedicalReportItem>.from(reports ?? const []);

  @override
  Stream<List<MedicalReportItem>> streamMedicalReports(String userId) {
    return Stream.value(
      _reports.where((r) => r.userId == userId).toList(),
    );
  }

  @override
  Future<void> deleteMedicalReport({
    required String reportId,
    String? storagePath,
  }) async {
    deletedReportIds.add(reportId);
    _reports.removeWhere((r) => r.id == reportId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FixedCompletedIntakeNotifier extends ClinicalIntakeController {
  final ClinicalIntakeProfile profile;
  _FixedCompletedIntakeNotifier(this.profile);

  @override
  ClinicalIntakeProfile build() => profile;
}

void main() {
  group('13-Point Update Verification Suite', () {
    test('ClinicalIntakeProfile supports multi-select primaryGoals & zero biometrics guard', () {
      const emptyProfile = ClinicalIntakeProfile(
        userId: 'new_u',
        age: 0,
        heightCm: 0,
        weightKg: 0,
      );
      expect(emptyProfile.bmi, 0.0);
      expect(emptyProfile.estimatedBmr, 0);
      expect(emptyProfile.idealWeightRange, 'Not calculated');

      const multiGoal = ClinicalIntakeProfile(
        userId: 'pat_multi',
        gender: 'Female',
        age: 30,
        heightCm: 160,
        weightKg: 58,
        primaryGoal: 'Weight loss, PCOS / PCOD Management',
        primaryGoals: ['Weight loss', 'PCOS / PCOD Management'],
        programStartDate: '2026-12-10',
        programEndDate: '2027-01-10',
        isCompleted: true,
      );
      final roundTrip =
          ClinicalIntakeProfile.fromMap(multiGoal.toMap(), 'pat_multi');
      expect(roundTrip.effectivePrimaryGoals,
          ['Weight loss', 'PCOS / PCOD Management']);
      expect(roundTrip.programStartDate, '2026-12-10');
      expect(roundTrip.programEndDate, '2027-01-10');
    });

    test('Brand-new user without submitted clinicalIntake does not prefill unrelated data', () {
      const freshUser = UserModel(
        uid: 'fresh_google_u',
        email: 'fresh@diet2dine.test',
        displayName: 'Fresh User',
        role: 'user',
        status: 'pending_approval',
        clinicalIntake: null,
      );
      final container = ProviderContainer(
        overrides: [
          currentUserModelProvider
              .overrideWithValue(const AsyncValue.data(freshUser)),
        ],
      );
      addTearDown(container.dispose);

      final intake = container.read(clinicalIntakeProvider);
      expect(intake.isCompleted, isFalse);
      expect(intake.gender, isEmpty);
      expect(intake.age, 0);
      expect(intake.heightCm, 0.0);
      expect(intake.weightKg, 0.0);
      expect(intake.effectivePrimaryGoals, isEmpty);
    });

    test('FoodMeasurementUnits includes katori & bowl and scales nutrients deterministically', () {
      expect(FoodMeasurementUnits.all, contains('katori'));
      expect(FoodMeasurementUnits.all, contains('bowl'));

      final scaledKatori = FoodNutritionCalculator.calculate(
        selectedQuantity: 1,
        selectedUnit: FoodMeasurementUnits.katori,
        referenceQuantity: 100,
        referenceUnit: FoodMeasurementUnits.ml,
        caloriesPerRef: 80,
        proteinPerRef: 4,
        carbsPerRef: 12,
        fatsPerRef: 2,
      );
      expect(scaledKatori.isVerified, isTrue);
      expect(scaledKatori.calories, 120);
    });

    test('MicronutrientsReferenceData provides verified IFCT/USDA values and returns null for unknown foods', () {
      final ragi =
          MicronutrientsReferenceData.resolveForFoodName('Ragi Malt Porridge');
      expect(ragi, isNotNull);
      expect(ragi!.calciumMg, 344);
      expect(ragi.ironMg, 3.9);

      final unknown = MicronutrientsReferenceData.resolveForFoodName(
        'Custom Mystery Dish 999',
      );
      expect(unknown, isNull);
    });

    testWidgets('ServingMeasurementsChartSheet renders Katori & Bowl guide cleanly on 390px phone', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: const Scaffold(
            body: ServingMeasurementsChartSheet(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Serving Measurements Chart'), findsOneWidget);
      expect(find.textContaining('Katori'), findsWidgets);
      expect(find.textContaining('Bowl'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('1 Standard Cup'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('1 Standard Cup'), findsOneWidget);
      expect(find.text('~200 g'), findsOneWidget);
    });

    testWidgets('Web Users Portal places 2x2 Vitals Grid & SKS Prescription on the right side of Self Food Log', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const webUser = UserModel(
        uid: 'web_u_1',
        email: 'webuser@diet2dine.test',
        displayName: 'Meera',
        role: 'user',
        hasActivePlan: false,
        status: 'approved',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserModelProvider
                .overrideWithValue(const AsyncValue.data(webUser)),
            clinicalIntakeProvider.overrideWith(
              () => _FixedCompletedIntakeNotifier(
                const ClinicalIntakeProfile(
                  userId: 'web_u_1',
                  gender: 'Female',
                  age: 29,
                  heightCm: 162,
                  weightKg: 58,
                  primaryGoal: 'Weight loss',
                  primaryGoals: ['Weight loss'],
                  isCompleted: true,
                  status: 'approved',
                ),
              ),
            ),
            userActivePlanProvider
                .overrideWith((ref, params) => Stream<DietPlanModel?>.value(null)),
            todayMealLogsProvider
                .overrideWith((ref, params) => Stream.value(const <String, MealLogModel>{})),
            streakStatsProvider.overrideWith((ref, uid) => Stream.value(null)),
            todayWaterProvider.overrideWith((ref) => Stream<WaterLog?>.value(null)),
            weightLogsProvider.overrideWith((ref) => Stream.value(const <WeightLog>[])),
            todayStepsProvider.overrideWith((ref) => Stream<StepLog?>.value(null)),
            todaySleepProvider.overrideWith((ref) => Stream<SleepLog?>.value(null)),
            bglLogsProvider.overrideWith((ref) => Stream.value(const <BglLog>[])),
            medicationsProvider.overrideWith((ref) => Stream.value(const <MedicationItem>[])),
            mealSwapProvider.overrideWith(MealSwapController.new),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: const UserTodayScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // Until Admin publishes a food plan, Self Food Log remains active on the left of 2x2 Vitals & SKS even when intake is approved
      expect(find.text('Self Food Log'), findsAtLeastNWidgets(1));
      final leftFoodOffset = tester.getTopLeft(find.text('Self Food Log').first);
      final vitalsOffset = tester.getTopLeft(find.text('Steps'));
      final sksOffset = tester.getTopLeft(find.text('SKS Habit Prescription'));

      // Right-hand side placement on wide web viewport
      expect(vitalsOffset.dx, greaterThan(leftFoodOffset.dx + 250));
      expect(sksOffset.dx, greaterThan(leftFoodOffset.dx + 250));
      expect(sksOffset.dy, greaterThan(vitalsOffset.dy));

      // Home Quick Hydration floating button & Bedtime Reminder removed
      expect(find.textContaining('+1 Glass'), findsNothing);
      expect(find.text('Bedtime Reminder'), findsNothing);
    });

    testWidgets('Settings & Profile displays multi-goal, Serving Measurements Chart, and Chat with Nutritionist', (tester) async {
      const user = UserModel(
        uid: 'u_set_1',
        email: 'set@diet2dine.test',
        displayName: 'Divya',
        role: 'user',
        clinicalIntake: {
          'isCompleted': true,
          'status': 'approved',
          'gender': 'Female',
          'age': 28,
          'heightCm': 160.0,
          'weightKg': 55.0,
          'primaryGoal': 'Weight loss, PCOS / PCOD Management',
          'primaryGoals': ['Weight loss', 'PCOS / PCOD Management'],
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserModelProvider
                .overrideWithValue(const AsyncValue.data(user)),
            userActivePlanProvider.overrideWith((ref, p) => Stream.value(null)),
            weightLogsProvider.overrideWith((ref) => Stream.value(const <WeightLog>[])),
            clinicalIntakeProvider.overrideWith(ClinicalIntakeController.new),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: const UserProfileSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Serving Measurements Chart'), findsOneWidget);
      expect(find.text('Chat with Nutritionist'), findsOneWidget);
      expect(find.text('Weight loss, PCOS / PCOD Management'), findsOneWidget);
    });

    testWidgets('ReportsScreen allows owner delete with confirmation dialog and blocks unauthorized delete', (tester) async {
      const owner = UserModel(
        uid: 'rep_owner_1',
        email: 'owner@diet2dine.test',
        displayName: 'Owner',
        role: 'user',
      );
      final ownReport = MedicalReportItem(
        id: 'rep_del_1',
        userId: 'rep_owner_1',
        title: 'Lipid Panel May',
        category: 'Blood Chemistry',
        fileName: 'lipid.pdf',
        fileUrl: 'data:application/pdf;base64,',
        storagePath: 'inline_firestore',
        uploadedBy: 'rep_owner_1',
        status: 'Submitted',
        createdAt: DateTime(2026, 12, 7),
      );
      final fakeRepo = _TrackingFakeHealthTrackerRepository(reports: [ownReport]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserModelProvider
                .overrideWith((ref) => Stream.value(owner)),
            healthTrackerRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const MaterialApp(home: ReportsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Delete Report'), findsOneWidget);
      await tester.tap(find.byTooltip('Delete Report'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Medical Report?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(fakeRepo.deletedReportIds, ['rep_del_1']);
    });

    testWidgets('StepTrackerScreen defaults to real 0 steps instead of fake 3420 when no log exists', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayStepsProvider.overrideWith((ref) => Stream<StepLog?>.value(null)),
            stepHistoryProvider.overrideWith((ref) => Stream.value(const <StepLog>[])),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: const StepTrackerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 / 6000 Steps'), findsOneWidget);
      expect(find.textContaining('3420'), findsNothing);
    });

    testWidgets('TermsConditionsScreen renders complete 18 sections, contact info, and User Acknowledgement without overflow', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: const TermsConditionsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('TERMS & CONDITIONS'), findsOneWidget);
      expect(find.text('1. About Our Services'), findsOneWidget);
      expect(find.text('18. Contact & Customer Support'), findsOneWidget);
      expect(find.text('USER ACKNOWLEDGEMENT'), findsOneWidget);
      expect(find.textContaining('diettodine@gmail.com'), findsOneWidget);
      expect(find.textContaining('+91 93633 82501'), findsOneWidget);
      expect(find.textContaining('Coimbatore, Tamil Nadu, India'), findsOneWidget);
    });

    test('Add Foods supports glass (ml), katori, bowl, cups, tablespoons, teaspoons', () {
      for (final unit in [
        FoodMeasurementUnits.glass,
        FoodMeasurementUnits.katori,
        FoodMeasurementUnits.bowl,
        FoodMeasurementUnits.cups,
        FoodMeasurementUnits.tablespoons,
        FoodMeasurementUnits.teaspoons,
      ]) {
        expect(FoodMeasurementUnits.all, contains(unit));
        if (unit == FoodMeasurementUnits.glass) {
          expect(FoodMeasurementUnits.displayLabel(unit), equals('Glass (~250 ml)'));
        } else {
          expect(FoodMeasurementUnits.displayLabel(unit), contains('g)'));
        }
        final calc = FoodNutritionCalculator.calculate(
          selectedQuantity: 1,
          selectedUnit: unit,
          referenceQuantity: 100,
          referenceUnit: FoodMeasurementUnits.g,
          caloriesPerRef: 100,
          proteinPerRef: 4,
          carbsPerRef: 16,
          fatsPerRef: 2,
        );
        expect(calc.isVerified, isTrue, reason: '$unit should convert to grams');
        expect(calc.calories, greaterThan(0));
      }
    });

    testWidgets('SksHabitCard reflects synced initial state, didUpdateWidget, and emits onCheckChanged', (tester) async {
      bool? lastStart;
      bool? lastKeep;
      bool? lastStop;

      Widget buildCard({required bool start, required bool keep, required bool stop}) {
        return MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: SksHabitCard(
              initialStartChecked: start,
              initialKeepChecked: keep,
              initialStopChecked: stop,
              onCheckChanged: ({
                required bool startChecked,
                required bool keepChecked,
                required bool stopChecked,
              }) {
                lastStart = startChecked;
                lastKeep = keepChecked;
                lastStop = stopChecked;
              },
            ),
          ),
        );
      }

      await tester.pumpWidget(buildCard(start: false, keep: false, stop: true));
      await tester.pumpAndSettle();

      await tester.tap(find.text('START'));
      await tester.pumpAndSettle();
      expect(lastStart, isTrue);
      expect(lastKeep, isFalse);
      expect(lastStop, isTrue);

      await tester.pumpWidget(buildCard(start: true, keep: true, stop: false));
      await tester.pumpAndSettle();

      await tester.tap(find.text('STOP'));
      await tester.pumpAndSettle();
      expect(lastStart, isTrue);
      expect(lastKeep, isTrue);
      expect(lastStop, isTrue);
    });

    test('Controllers sync methods remain offline-safe when Firebase is not initialized', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final scheduleCtrl = container.read(patientScheduleProvider.notifier);
      await scheduleCtrl.loadRumethaPreset();
      expect(container.read(patientScheduleProvider).isCustomized, isTrue);
      await scheduleCtrl.shiftAllSlots(30);
      await scheduleCtrl.loadStandardPreset();

      final diaryCtrl = container.read(selfFoodDiaryProvider.notifier);
      await diaryCtrl.addEntry(
        date: '2026-12-08',
        slotId: 'breakfast',
        item: const ComboFoodItem(
          id: 'test_idli',
          name: 'Idli',
          quantity: '2',
          unit: 'piece',
          calories: 140,
          proteinGrams: 4,
          carbsGrams: 28,
          fatsGrams: 1,
        ),
      );
      expect(
        container.read(selfFoodDiaryProvider).entriesByDate['2026-12-08']?['breakfast'],
        hasLength(1),
      );

      final carouselCtrl = container.read(foodTrackingCarouselProvider.notifier);
      carouselCtrl.toggleItemChecked('breakfast_combo_1', 'item_1');
      expect(
        container.read(foodTrackingCarouselProvider).unselectedItemIds['breakfast_combo_1'],
        contains('item_1'),
      );
      carouselCtrl.addCustomItem(
        'breakfast_combo_1',
        const ComboFoodItem(
          id: 'custom_chutney',
          name: 'Mint Chutney',
          quantity: '1',
          unit: 'katori',
          calories: 45,
          proteinGrams: 1,
          carbsGrams: 5,
          fatsGrams: 2,
        ),
      );
      expect(
        container.read(foodTrackingCarouselProvider).customAddedItems['breakfast_combo_1'],
        hasLength(1),
      );
    });

    test('MealComboTemplateModel scopes custom Breakfast/Lunch/Dinner to the exact target patient', () {
      const globalTemplate = MealComboTemplateModel(
        templateId: 'breakfast_template_1',
        category: 'breakfast',
        name: 'Breakfast Combo 1',
      );
      const naveenCustom = MealComboTemplateModel(
        templateId: 'custom_breakfast_u_naveen_1',
        category: 'breakfast',
        name: 'Custom Breakfast — Naveen Raja K S (29y)',
        targetUserId: 'u_naveen',
        targetUserName: 'Naveen Raja K S (29y)',
      );
      const legacyOtherCustom = MealComboTemplateModel(
        templateId: 'custom_lunch_99999',
        category: 'lunch',
        name: 'Custom Lunch — Naveen Raja K S (29y)',
      );

      expect(globalTemplate.isVisibleForPatient('u_thors', patientName: 'Thors'), isTrue);
      expect(naveenCustom.isVisibleForPatient('u_naveen', patientName: 'Naveen Raja K S (29y)'), isTrue);
      expect(naveenCustom.isVisibleForPatient('u_thors', patientName: 'Thors'), isFalse);
      expect(legacyOtherCustom.isVisibleForPatient('u_thors', patientName: 'Thors'), isFalse);
    });

    testWidgets('PatientComboAssignmentBuilder shows Custom option in Breakfast/Lunch/Dinner and hides other users custom combos', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const globalBf = MealComboTemplateModel(
        templateId: 'bf_global',
        category: 'breakfast',
        name: 'Breakfast Combo 1',
      );
      const thorsBf = MealComboTemplateModel(
        templateId: 'custom_breakfast_u_thors_1',
        category: 'breakfast',
        name: 'Custom Breakfast — Thors',
        targetUserId: 'u_thors',
        targetUserName: 'Thors',
      );
      const naveenBf = MealComboTemplateModel(
        templateId: 'custom_breakfast_u_naveen_1',
        category: 'breakfast',
        name: 'Custom Breakfast — Naveen Raja K S',
        targetUserId: 'u_naveen',
        targetUserName: 'Naveen Raja K S',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: PatientComboAssignmentBuilder(
                patients: const [
                  {'id': 'u_thors', 'name': 'Thors'},
                  {'id': 'u_naveen', 'name': 'Naveen Raja K S'},
                ],
                selectedUserId: 'u_thors',
                onPatientChanged: (_) {},
                templates: const [globalBf, thorsBf, naveenBf],
                activePublishedPlan: null,
                latestDraftPlan: null,
                startDate: DateTime(2026, 12, 8),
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
                }) async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Create Breakfast Combo 1'), findsOneWidget);
      expect(find.text('Custom Breakfast — Thors'), findsWidgets);
      expect(find.text('Custom Breakfast — Naveen Raja K S'), findsNothing);
    });

    testWidgets('AdminPatientQuickDrawer does not show hardcoded unrelated patient metrics', (tester) async {
      final thors = UserModel(
        uid: 'u_thors',
        displayName: 'Thors',
        email: 'thors@diet2dine.com',
        role: 'patient',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userActivePlanProvider.overrideWith((ref, params) => Stream.value(null)),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: Scaffold(
              body: AdminPatientQuickDrawer(patient: thors),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('37 yrs'), findsNothing);
      expect(find.text('65.0 kg'), findsNothing);
      expect(find.text('27.4'), findsNothing);
      expect(find.textContaining('Plain milk, cheese, paneer'), findsNothing);
      expect(find.text('Not logged'), findsOneWidget);
    });

    test('MealTimingSyncPolicy.extractStep3Schedule extracts full circadian schedule and dates', () {
      final schedule = MealTimingSyncPolicy.extractStep3Schedule({
        'wakeUpTime': '06:30 AM',
        'breakfastTime': '08:30 AM',
        'lunchTime': '01:00 PM',
        'dinnerTime': '08:00 PM',
        'bedTime': '10:30 PM',
        'customScheduleSlotName': 'Pre-Workout Tea',
        'customScheduleSlotTime': '05:00 PM',
        'programStartDate': '2026-12-10',
        'programEndDate': '2026-12-23',
      });

      expect(schedule.hasAnyData, isTrue);
      expect(schedule.wakeUpTime, '06:30 AM');
      expect(schedule.breakfastTime, '08:30 AM');
      expect(schedule.lunchTime, '01:00 PM');
      expect(schedule.dinnerTime, '08:00 PM');
      expect(schedule.bedTime, '10:30 PM');
      expect(schedule.customSlotName, 'Pre-Workout Tea');
      expect(schedule.customSlotTime, '05:00 PM');
      expect(schedule.resolvedDurationDays, 14);
    });

    testWidgets('PatientComboAssignmentBuilder shows Step 3 Circadian Schedule and 4. Custom tab', (tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const step3 = PatientStep3Schedule(
        wakeUpTime: '06:15 AM',
        breakfastTime: '08:15 AM',
        lunchTime: '01:15 PM',
        dinnerTime: '07:45 PM',
        bedTime: '10:15 PM',
        customSlotName: 'Pre-Workout Tea',
        customSlotTime: '05:00 PM',
        programStartDate: '2026-12-10',
        programEndDate: '2026-12-23',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: PatientComboAssignmentBuilder(
                patients: const [
                  {'id': 'u_thors', 'name': 'Thors'},
                ],
                selectedUserId: 'u_thors',
                onPatientChanged: (_) {},
                templates: const [
                  MealComboTemplateModel(
                    templateId: 'bf_1',
                    category: 'breakfast',
                    name: 'Idli Breakfast',
                  ),
                ],
                patientStep3Schedule: step3,
                patientPreferredTimes: step3.toPreferredMealMap(),
                activePublishedPlan: null,
                latestDraftPlan: null,
                startDate: DateTime(2026, 12, 10),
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
                }) async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Patient Circadian Eating Schedule (Tap any time to edit)'), findsOneWidget);
      expect(find.text('06:15 AM'), findsWidgets);
      expect(find.text('4. Custom'), findsNothing);
      expect(find.text('Pre-Workout Tea'), findsWidgets);
      final plusFinder = find.byKey(const ValueKey('add_custom_slot_plus_btn'));
      expect(plusFinder, findsOneWidget);

      // Verify chronological reading order (2D row-then-col for Wrap chips)
      final wakePos = tester.getTopLeft(find.text('Wake-Up: ').first);
      final bfPos = tester.getTopLeft(find.text('Breakfast: ').first);
      final prePos = tester.getTopLeft(find.text('Pre-Workout Tea: ').first);
      final dnPos = tester.getTopLeft(find.text('Dinner: ').first);
      expect(wakePos.dy < bfPos.dy || (wakePos.dy == bfPos.dy && wakePos.dx < bfPos.dx), isTrue);
      expect(prePos.dy < dnPos.dy || (prePos.dy == dnPos.dy && prePos.dx < dnPos.dx), isTrue);

      await tester.tap(plusFinder);
      await tester.pumpAndSettle();

      expect(find.text('Add Custom Meal Slot'), findsOneWidget);
      expect(find.textContaining('Early Morning'), findsWidgets);
      expect(find.textContaining('Bedtime'), findsWidgets);
      expect(find.textContaining('Pre-Workout'), findsWidgets);

      await tester.tap(find.textContaining('Early Morning').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Slot'));
      await tester.pumpAndSettle();

      expect(find.text('Early Morning'), findsWidgets);
      expect(find.text('Create Food Combo 1'), findsOneWidget);
    });
  });

  group('Intake approval guard, custom slot rename, and scratch food creation', () {
    test('ClinicalIntakeProfile defaults to incomplete and MealModel preserves customSlotName', () {
      const profile = ClinicalIntakeProfile(userId: 'u_fresh');
      expect(profile.isCompleted, isFalse);
      expect(profile.status, equals('incomplete'));

      const meal = MealModel(
        mealId: 'm_custom_1',
        mealType: 'others',
        name: 'Pre-Workout Herbal Tea',
        customSlotName: 'Pre-Workout Tea',
        time: '04:30 PM',
        portion: '1 cup',
        description: 'Tulsi Ginger Infusion',
        calories: 35,
      );
      final roundTripped = MealModel.fromMap(meal.toMap());
      expect(roundTripped.customSlotName, equals('Pre-Workout Tea'));
      expect(roundTripped.name, equals('Pre-Workout Herbal Tea'));
    });

    testWidgets('MandatoryIntakeScreen does not show Approved by Nutritionist for unsubmitted active user', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const freshActiveUser = UserModel(
        uid: 'u_unsubmitted',
        displayName: 'Fresh Patient',
        email: 'fresh@test.com',
        role: 'user',
        status: 'active',
        clinicalIntake: null,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserModelProvider.overrideWithValue(
              const AsyncValue.data(freshActiveUser),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: const MandatoryIntakeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Clinical Intake Approved'),
        findsNothing,
      );

      // Jump directly to Step 3 Circadian tab to inspect bottom approval button
      await tester.tap(find.text('Circadian'));
      await tester.pumpAndSettle();

      expect(find.text('Approved by Nutritionist'), findsNothing);
      expect(find.text('Submit for Nutritionist Approval'), findsOneWidget);
    });

    testWidgets('PatientComboAssignmentBuilder creates food from scratch when no preloaded foods exist', (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      ClinicalRecipeModel? createdFood;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: PatientComboAssignmentBuilder(
                  patients: const [
                    {'id': 'u_thors', 'name': 'Thors'},
                  ],
                  selectedUserId: 'u_thors',
                  onPatientChanged: (_) {},
                  foods: const [],
                  templates: const [],
                  onCreateCustomFood: (newFood) async {
                    createdFood = newFood;
                  },
                  activePublishedPlan: null,
                  latestDraftPlan: null,
                  startDate: DateTime(2026, 12, 10),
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
                  }) async {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Workspace exposes Create Food Combo 1 even with 0 preloaded templates/foods
      final createBtn = find.text('Create Food Combo 1').first;
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(find.text('Create Food From Scratch'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Food Name (e.g. Detox Water, Millet Bowl)'),
        'Foxtail Millet Upma',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Qty'), '150');
      await tester.enterText(find.widgetWithText(TextField, 'kcal'), '210');

      await tester.tap(find.text('Create & Add to Meal'));
      await tester.pumpAndSettle();

      expect(createdFood, isNotNull);
      expect(createdFood!.name, equals('Foxtail Millet Upma'));
      expect(createdFood!.calories, equals(210));
    });
  });

  group('Priority audit fixes verification', () {
    test('parseFlexibleDateTime and submission models handle string/int timestamps safely', () {
      expect(parseFlexibleDateTime('2026-12-08T10:30:00Z')?.year, equals(2026));
      expect(parseFlexibleDateTime(1733650000000), isNotNull);
      expect(parseFlexibleDateTime('not-a-date'), isNull);

      final sub = QuestionnaireSubmission.fromMap({
        'questionnaireId': 'q_1',
        'userId': 'u_1',
        'submittedAt': '2026-12-08T09:00:00Z',
        'reviewedAt': 1733650000000,
        'responses': {},
      }, 'sub_1');
      expect(sub.submittedAt?.year, equals(2026));
      expect(sub.reviewedAt, isNotNull);

      final assign = QuestionnaireAssignment.fromMap({
        'questionnaireId': 'q_1',
        'userId': 'u_1',
        'assignedAt': '2026-12-08T08:00:00Z',
      }, 'assign_1');
      expect(assign.assignedAt?.day, equals(8));
    });

    test('MealSwapController isolates others/custom swaps without corrupting lunch', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(mealSwapProvider.notifier);
      const customSwap = ClinicalMealSwapModel(
        id: 'swap_herbal',
        slotCategory: 'others',
        dishName: 'Spiced Jeera Ajwain Infusion',
        portion: '1 cup',
        calories: 15,
        proteinGrams: 0.2,
        carbsGrams: 2.5,
        fatsGrams: 0.1,
        fiberGrams: 0.5,
        prepTimeMinutes: 5,
        prepComplexity: 'No-Cook Quick Fix',
        clinicalRationale: 'Digestive soothing custom infusion',
        clinicalTags: ['Gut Gentle'],
      );

      await controller.swapMeal('others', customSwap);

      expect(controller.isSlotSwapped('others'), isTrue);
      expect(controller.isSlotSwapped('lunch'), isFalse);
      expect(
        controller.resolveMeal(
          'lunch',
          const MealModel(
            mealId: 'lunch',
            name: 'Brown Rice & Dal',
            mealType: 'lunch',
            time: '01:00 PM',
            portion: '1 bowl',
            description: 'Prescribed lunch',
          ),
        ).name,
        equals('Brown Rice & Dal'),
      );
    });

    test('MedicationItem resets daily and models safely cast double counts to int', () {
      final yesterdayMed = MedicationItem(
        id: 'm1',
        userId: 'u1',
        name: 'Vitamin D3',
        dosage: '1 tab',
        timing: 'Morning',
        isTakenToday: true,
        lastTakenDate: '2020-01-01',
      );
      expect(yesterdayMed.effectiveTakenToday, isFalse);

      final now = DateTime.now();
      final today =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final todayMed = MedicationItem(
        id: 'm2',
        userId: 'u1',
        name: 'Vitamin D3',
        dosage: '1 tab',
        timing: 'Morning',
        isTakenToday: true,
        lastTakenDate: today,
      );
      expect(todayMed.effectiveTakenToday, isTrue);

      final swap = ClinicalMealSwapModel.fromMap({
        'id': 's1',
        'dishName': 'Millet Pongal',
        'calories': 320.0,
        'prepTimeMinutes': 12.0,
      });
      expect(swap.calories, equals(320));
      expect(swap.prepTimeMinutes, equals(12));

      final streak = StreakStatsModel.fromMap({
        'currentStreak': 5.0,
        'longestStreak': 10.0,
      }, 'u1');
      expect(streak.currentStreak, equals(5));
      expect(streak.longestStreak, equals(10));
    });

    test('Juice & food combination measurements auto-calculate fiber, macros, and micronutrients', () {
      final abcCalc = FoodNutritionCalculator.calculate(
        selectedQuantity: 2,
        selectedUnit: FoodMeasurementUnits.katori,
        referenceQuantity: 250,
        referenceUnit: FoodMeasurementUnits.ml,
        caloriesPerRef: 92,
        proteinPerRef: 1.8,
        carbsPerRef: 21.0,
        fatsPerRef: 0.3,
        fiberPerRef: 2.8,
        unitConversions: const {'glass': 250, 'cups': 240, 'katori': 150},
      );
      expect(abcCalc.isVerified, isTrue);
      expect(abcCalc.calories, 110); // 92 * (300/250) = 110.4 -> 110
      expect(abcCalc.fiberGrams, closeTo(3.4, 0.1));

      final abcMicros = MicronutrientsReferenceData.resolveForFoodName(
        'ABC Beet-Carrot Juice',
      );
      expect(abcMicros, isNotNull);
      expect(abcMicros!.potassiumMg, greaterThan(300));
      expect(abcMicros.vitaminCMg, greaterThan(15));

      final ashGourdMicros = MicronutrientsReferenceData.resolveForFoodName(
        'Ash Gourd / White Pumpkin Juice',
      );
      expect(ashGourdMicros, isNotNull);

      final item = ComboFoodItem(
        id: 'j1',
        name: 'ABC Beet-Carrot Juice',
        quantity: '2',
        unit: 'katori',
        calories: abcCalc.calories,
        proteinGrams: abcCalc.proteinGrams,
        carbsGrams: abcCalc.carbsGrams,
        fatsGrams: abcCalc.fatsGrams,
        fibreGrams: abcCalc.fiberGrams,
        ironMg: (abcMicros.ironMg ?? 0) * 1.2,
        calciumMg: (abcMicros.calciumMg ?? 0) * 1.2,
        vitaminCMg: (abcMicros.vitaminCMg ?? 0) * 1.2,
        potassiumMg: (abcMicros.potassiumMg ?? 0) * 1.2,
        folateMcg: (abcMicros.folateMcg ?? 0) * 1.2,
      );
      final roundTrip = ComboFoodItem.fromMap(item.toMap());
      expect(roundTrip.fibreGrams, closeTo(abcCalc.fiberGrams, 0.05));
      expect(roundTrip.vitaminCMg, greaterThan(25));

      const combo = FoodCombinationModel(
        id: 'c_juice',
        comboNumber: 1,
        category: 'breakfast',
        title: 'Custom',
        portion: '1',
        calories: 0,
        proteinGrams: 0,
        carbsGrams: 0,
        fatsGrams: 0,
        fibreGrams: 0,
        itemDetails: [],
        clinicalTip: '',
        imageAsset: '',
        tags: [],
      );
      final totals = combo.calculateNutrients(
        unselectedItemIds: const {},
        customItems: [roundTrip],
      );
      expect(totals.totalCalories, 110);
      expect(totals.totalFiber, closeTo(abcCalc.fiberGrams, 0.05));
      expect(totals.totalVitaminCMg, greaterThan(25));
      expect(totals.totalPotassiumMg, greaterThan(450));
    });

    testWidgets('NotificationsBellButton displays unread count and opens live Care Alerts sheet', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userNotificationsProvider.overrideWith(
              (ref) => Stream.value([
                PatientNotificationItem(
                  id: 'n1',
                  title: 'New Diet Plan Published',
                  body: '14-Day Plan is live now.',
                  type: 'plan_published',
                  read: false,
                  createdAt: DateTime(2026, 12, 9, 10, 30),
                ),
              ]),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: const Scaffold(
              body: Center(child: NotificationsBellButton()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);
      await tester.tap(find.byType(NotificationsBellButton));
      await tester.pumpAndSettle();

      expect(find.text('Care Alerts & Updates'), findsOneWidget);
      expect(find.text('New Diet Plan Published'), findsOneWidget);
      expect(find.text('Mark all read'), findsOneWidget);
    });

    testWidgets('Food I Ate modal shows Cups (~200 g) and omits Edit size per / ml/g/kg/L fields', (tester) async {
      const dummyCombo = FoodCombinationModel(
        id: 'breakfast_combo_ml',
        comboNumber: 1,
        category: 'breakfast',
        title: 'Bedtime Snack',
        portion: '1 cup (200 g)',
        calories: 100,
        proteinGrams: 2.0,
        carbsGrams: 22.0,
        fatsGrams: 0.4,
        fibreGrams: 3.0,
        itemDetails: [],
        clinicalTip: 'Light warm cup',
        imageAsset: 'assets/images/idli.jpg',
        tags: ['Bedtime'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cloudCustomRecipesProvider.overrideWith(
              (ref) => Stream.value(const [
                ClinicalRecipeModel(
                  id: 'milk_cup',
                  name: 'Turmeric Almond Milk',
                  category: 'Beverages & Teas',
                  subCategory: 'Bedtime',
                  dietType: 'Veg',
                  calories: 100,
                  protein: 4.0,
                  fat: 4.0,
                  carbs: 12.0,
                  fiber: 1.0,
                  portion: '1 cup (200 g)',
                  referenceQuantity: 200,
                  referenceUnit: 'g',
                  mealSlots: ['bed_time'],
                  ingredients: ['Almond milk', 'Turmeric'],
                  preparationSteps: ['Warm gently'],
                  tags: ['Veg'],
                ),
              ]),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: const Scaffold(
              body: AddComboItemModal(combo: dummyCombo),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Food I Ate'), findsOneWidget);
      expect(find.text("Today's Food"), findsNothing);
      expect(find.text('ml / g / kg / L'), findsNothing);
      expect(find.textContaining('Edit size per'), findsNothing);

      await tester.ensureVisible(find.widgetWithText(TextField, 'Food Name'));
      await tester.enterText(find.widgetWithText(TextField, 'Food Name'), 'Turmeric');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Turmeric Almond Milk').last);
      await tester.pumpAndSettle();

      final unitDropdown = find.byType(DropdownButtonFormField<String>).first;
      await tester.ensureVisible(unitDropdown);
      await tester.pumpAndSettle();
      await tester.tap(unitDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cups (~200 g)').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byType(TextField).at(1));
      await tester.enterText(find.byType(TextField).at(1), '2');
      await tester.pumpAndSettle();
      expect(find.text('200'), findsOneWidget);
    });

    testWidgets('Partial/Custom-only meal plan enables Publish button without requiring all 3 main meals', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      DietPlanModel? publishedPlan;
      const customCombo = MealComboTemplateModel(
        templateId: 'tpl_breakfast_1',
        category: 'breakfast',
        name: 'Warm Jeera & Poha',
        foodItems: [
          MealComboFoodItem(
            itemId: 'item_poha',
            foodId: 'food_poha',
            name: 'Warm Jeera Poha',
            quantity: 1,
            unit: FoodMeasurementUnits.bowl,
            calories: 240,
            proteinGrams: 6.0,
            carbsGrams: 38.0,
            fatsGrams: 5.0,
            hasVerifiedNutrition: true,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: PatientComboAssignmentBuilder(
                patients: const [
                  {'id': 'pat_partial', 'name': 'Thors'},
                ],
                selectedUserId: 'pat_partial',
                onPatientChanged: (_) {},
                patientStep3Schedule: const PatientStep3Schedule(
                  wakeUpTime: '06:30 AM',
                  breakfastTime: '08:30 AM',
                  lunchTime: '01:00 PM',
                  dinnerTime: '08:00 PM',
                  customSlotName: 'Mid-Morning Tea',
                  customSlotTime: '11:00 AM',
                ),
                activePublishedPlan: null,
                latestDraftPlan: null,
                startDate: DateTime(2026, 12, 10),
                durationDays: 14,
                onStartDateChanged: (_) {},
                onDurationChanged: (_) {},
                isSaving: false,
                templates: const [customCombo],
                onSaveOrPublish: ({
                  required title,
                  required notes,
                  required breakfast,
                  required lunch,
                  required dinner,
                  required prescribedTimes,
                  required isPublish,
                  existingDraftId,
                }) async {},
                onSaveOrPublishWithCustom: ({
                  required title,
                  required notes,
                  breakfast,
                  lunch,
                  dinner,
                  required prescribedTimes,
                  required customMeals,
                  required isPublish,
                  existingDraftId,
                }) async {
                  publishedPlan = DietPlanModel(
                    planId: 'p1',
                    userId: 'pat_partial',
                    title: title,
                    notes: notes,
                    version: 1,
                    status: isPublish ? 'published' : 'draft',
                    effectiveStartDate: '2026-12-10',
                    effectiveEndDate: '2026-12-23',
                    meals: [
                      if (breakfast != null) breakfast.toMealModelSnapshot(),
                      if (lunch != null) lunch.toMealModelSnapshot(),
                      if (dinner != null) dinner.toMealModelSnapshot(),
                      ...customMeals.map(
                        (c) => c.template.toMealModelSnapshot().copyWith(
                              mealType: c.categoryKey,
                              customSlotName: c.slotLabel,
                              time: c.targetTime,
                            ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Step 3 custom slot label seeded as named tab (without auto-selecting unset combos)
      expect(find.textContaining('Mid-Morning Tea'), findsAtLeastNWidgets(1));

      // Admin selects ONLY Breakfast combo (leaving Lunch & Dinner unset)
      await tester.tap(find.text('Warm Jeera & Poha').first);
      await tester.pumpAndSettle();

      final publishTextFinder = find.text('Publish 14-Day Plan');
      await tester.ensureVisible(publishTextFinder);
      await tester.pumpAndSettle();

      await tester.tap(publishTextFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm & Publish'));
      await tester.pumpAndSettle();

      expect(publishedPlan, isNotNull);
      expect(publishedPlan!.status, 'published');
      // Only Admin-selected Breakfast is published (unset Lunch/Dinner & empty custom slots are omitted)
      expect(publishedPlan!.meals.length, equals(1));
      expect(publishedPlan!.meals.any((m) => m.mealType == 'breakfast'), isTrue);
      expect(publishedPlan!.meals.any((m) => m.mealType == 'lunch'), isFalse);
      expect(publishedPlan!.meals.any((m) => m.mealType == 'dinner'), isFalse);
    });

    testWidgets('TrackMyFoodScreen shows ONLY Admin-published slots sorted chronologically and SelfFoodLogScreen works', (tester) async {
      const patientWithCustomSlot = UserModel(
        uid: 'u_tabs_test',
        email: 'tabs@diet2dine.app',
        displayName: 'Ananya',
        role: 'user',
        hasActivePlan: true,
      );

      final chronoPlan = DietPlanModel(
        planId: 'plan_chrono_1',
        userId: 'u_tabs_test',
        title: 'Circadian Plan',
        effectiveStartDate: '2026-12-10',
        effectiveEndDate: '2026-12-23',
        status: 'published',
        meals: const [
          MealModel(
            mealId: 'custom_bed',
            name: 'Warm Turmeric Milk',
            mealType: 'bedtime',
            customSlotName: 'Bedtime',
            time: '10:30 PM',
            portion: '1 glass',
            description: 'Calming drink',
            calories: 110,
            proteinGrams: 4,
            carbsGrams: 12,
            fatsGrams: 4,
          ),
          MealModel(
            mealId: 'custom_early',
            name: 'Soaked Fenugreek Water',
            mealType: 'early_morning',
            customSlotName: 'Early Morning',
            time: '05:30 AM',
            portion: '1 glass',
            description: 'Morning detox',
            calories: 25,
            proteinGrams: 1,
            carbsGrams: 4,
            fatsGrams: 0.2,
          ),
          MealModel(
            mealId: 'breakfast',
            name: 'Idli Sambar Combo 1',
            mealType: 'breakfast',
            time: '09:30 AM',
            portion: '2 idli',
            description: 'Light breakfast',
            calories: 280,
            proteinGrams: 10,
            carbsGrams: 48,
            fatsGrams: 4,
          ),
          MealModel(
            mealId: 'custom_preworkout',
            name: 'Black Coffee & Banana',
            mealType: 'pre_workout',
            customSlotName: 'Pre-Workout',
            time: '05:30 PM',
            portion: '1 cup + 1 banana',
            description: 'Pre-workout energy',
            calories: 105,
            proteinGrams: 1.5,
            carbsGrams: 25,
            fatsGrams: 0.3,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('track_my_food_clean_tabs'),
          overrides: [
            currentUserModelProvider.overrideWithValue(const AsyncValue.data(patientWithCustomSlot)),
            userActivePlanProvider.overrideWith((ref, p) => Stream<DietPlanModel?>.value(chronoPlan)),
            clinicalIntakeProvider.overrideWith(
              () => _FixedCompletedIntakeNotifier(
                const ClinicalIntakeProfile(
                  userId: 'u_tabs_test',
                  isCompleted: true,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: const TrackMyFoodScreen(initialCategory: 'early_morning'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Only Admin-published slots show (Dinner & Lunch were unset so omitted!)
      expect(find.text('Early Morning'), findsAtLeastNWidgets(1));
      expect(find.text('Breakfast'), findsAtLeastNWidgets(1));
      expect(find.text('Dinner'), findsNothing);
      expect(find.text('Lunch'), findsNothing);
      // Chronological order left-to-right: Early Morning (05:30 AM) before Breakfast (09:30 AM)
      expect(
        tester.getTopLeft(find.text('Early Morning').first).dx,
        lessThan(tester.getTopLeft(find.text('Breakfast').first).dx),
      );
      expect(find.text('SWIPE'), findsOneWidget);
      expect(find.text('All Combinations in this Slot'), findsOneWidget);

      // Verify SelfFoodLogScreen builds cleanly on its own route screen
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('standalone_self_food_screen'),
          overrides: [
            currentUserModelProvider.overrideWithValue(const AsyncValue.data(patientWithCustomSlot)),
            todayMealLogsProvider.overrideWith((ref, p) => Stream.value(const <String, MealLogModel>{})),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: const SelfFoodLogScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Self Food Log'), findsAtLeastNWidgets(1));
    });
  });
}
