import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/core/theme/app_theme.dart';
import 'package:diet2dine/features/admin_dashboard/models/dietitian_model.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/screens/admin_reports_billing_screen.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/widgets/patient_analytics_insights_card.dart';
import 'package:diet2dine/features/admin_dashboard/repositories/admin_portal_repository.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:diet2dine/features/diet_plans/data/clinical_recipes_data.dart';
import 'package:diet2dine/features/diet_plans/models/clinical_recipe_model.dart';
import 'package:diet2dine/features/diet_plans/models/diet_plan_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';
import 'package:diet2dine/features/diet_plans/presentation/screens/user_diet_plan_screen.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/smart_grocery_list_modal.dart';
import 'package:diet2dine/features/diet_plans/repositories/recipe_repository.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/reports_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/sleep_tracker_screen.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';
import 'package:diet2dine/features/help_requests/controllers/help_request_controller.dart';
import 'package:diet2dine/features/help_requests/models/help_request_model.dart';
import 'package:diet2dine/features/meals/controllers/food_tracking_carousel_controller.dart';
import 'package:diet2dine/features/meals/controllers/meal_controller.dart';
import 'package:diet2dine/features/meals/controllers/meal_swap_controller.dart';
import 'package:diet2dine/features/meals/controllers/self_food_diary_controller.dart';
import 'package:diet2dine/features/meals/models/food_combination_model.dart';
import 'package:diet2dine/features/meals/models/meal_log_model.dart';
import 'package:diet2dine/features/meals/presentation/screens/user_progress_screen.dart';
import 'package:diet2dine/features/meals/presentation/widgets/add_combo_item_modal.dart';
import 'package:diet2dine/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:diet2dine/features/questionnaires/controllers/questionnaire_controller.dart';
import 'package:diet2dine/features/questionnaires/models/clinical_intake_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:diet2dine/features/questionnaires/models/submission_model.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_care_hub_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_main_scaffold.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_profile_settings_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_today_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/widgets/botanical_daily_summary_card.dart';

class _FakeHealthTrackerRepository implements HealthTrackerRepository {
  final List<String> deletedInvoiceIds = [];
  final List<MedicalReportItem> reports;
  SleepLog? savedSleep;

  _FakeHealthTrackerRepository({this.reports = const []});

  @override
  Future<void> logSleep(SleepLog log) async {
    savedSleep = log;
  }

  @override
  Future<void> deleteInvoice(String invoiceId) async {
    deletedInvoiceIds.add(invoiceId);
  }

  @override
  Stream<List<MedicalReportItem>> streamMedicalReports(String userId) {
    return Stream.value(
      reports.where((r) => r.userId == userId).toList(),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('New Features & Fixes Audit Suite', () {
    test(
      'Food Library includes everyday common foods and mathematically verified macros across every recipe',
      () {
        final recipes = ClinicalRecipesData.recipes;
        expect(recipes.length, greaterThanOrEqualTo(210));

        for (final r in recipes) {
          final calcKcal = (4 * r.protein) + (4 * r.carbs) + (9 * r.fat);
          expect(
            (r.calories - calcKcal).abs(),
            lessThanOrEqualTo(15.0),
            reason:
                'Recipe "${r.name}" (${r.id}) has mismatched kcal=${r.calories} vs calculated=${calcKcal.toStringAsFixed(1)}',
          );
        }

        ClinicalRecipeModel byId(String id) =>
            recipes.firstWhere((r) => r.id == id);

        expect(byId('detox_water').calories, lessThanOrEqualTo(35));
        expect(byId('ginger_ajwain_detox_water').calories, lessThanOrEqualTo(20));
        expect(byId('ginger_jeera_detox_water').calories, lessThanOrEqualTo(20));
        expect(byId('dressing').name, 'Mint Yogurt Dressing');
        expect(byId('dressing').calories, lessThanOrEqualTo(60));
        expect(byId('fermented_veggies_carrot_cucumber').dietType, 'Veg');
        expect(byId('broccoli_egg_white_pome_salad_kettle').dietType, 'Eggetarian');

        for (final commonId in [
          'common_steamed_idli',
          'common_whole_wheat_chapati',
          'common_steamed_white_rice',
          'common_boiled_whole_egg',
          'common_low_fat_curd',
          'common_medium_apple',
          'common_poori',
          'common_potato_podimas',
          'common_fresh_lemon_juice',
          'common_instant_noodles',
          'common_curd_rice',
          'common_palak_paneer',
          'common_whey_protein_scoop',
          'online_red_kara_chutney',
          'online_watermelon_juice',
          'combo_idli_sambar_chutney',
          'combo_masala_dosa_sambar_chutney',
          'online_veg_burger',
        ]) {
          final item = byId(commonId);
          expect(item.hasVerifiedNutrition, isTrue);
          expect(item.effectiveReferenceQuantity, greaterThan(0));
        }
      },
    );

    testWidgets(
      'AddComboItemModal suggests library foods, auto-calculates macros, and stores carbs & fats on ComboFoodItem',
      (tester) async {
        const combo = FoodCombinationModel(
          id: 'lunch_combo_1',
          comboNumber: 1,
          category: 'lunch',
          title: 'Brown Rice & Dal',
          portion: '1 Bowl',
          calories: 320,
          proteinGrams: 12.0,
          carbsGrams: 48.0,
          fatsGrams: 6.0,
          fibreGrams: 6.0,
          itemDetails: [],
          clinicalTip: 'Eat mindfully',
          imageAsset: 'assets/images/rice_dal.jpg',
          tags: ['Veg'],
        );

        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            child: Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                return const MaterialApp(
                  home: Scaffold(body: AddComboItemModal(combo: combo)),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Enter common Food Library item -> suggestion chip appears -> tap chip
        await tester.enterText(find.byType(TextField).at(0), 'Steamed Idli');
        await tester.pumpAndSettle();

        // Update qty to 4 pieces (2 pcs = 116 kcal, 4.0 P, 23.6 C, 0.6 F -> 4 pcs = 232 kcal, 8.0 P)
        await tester.enterText(find.byType(TextField).at(1), '4');
        await tester.pumpAndSettle();

        final calField = tester.widget<TextField>(find.byType(TextField).at(2));
        final proField = tester.widget<TextField>(find.byType(TextField).at(3));
        expect(calField.controller?.text, '232');
        expect(proField.controller?.text, '8.0');

        await tester.ensureVisible(
          find.text('Add "Steamed Idli" to Combo Checklist'),
        );
        await tester.tap(find.text('Add "Steamed Idli" to Combo Checklist'));
        await tester.pumpAndSettle();

        final addedList = container
                .read(foodTrackingCarouselProvider)
                .customAddedItems[combo.id] ??
            const [];
        expect(addedList, hasLength(1));
        final savedItem = addedList.first;
        expect(savedItem.calories, 232);
        expect(savedItem.proteinGrams, closeTo(8.0, 0.1));
        expect(savedItem.carbsGrams, closeTo(47.2, 0.2));
        expect(savedItem.fatsGrams, closeTo(1.2, 0.1));

        final nutrientTotals = combo.calculateNutrients(
          unselectedItemIds: const {},
          customItems: addedList,
        );
        expect(nutrientTotals.totalCalories, 232);
        expect(nutrientTotals.totalCarbs, closeTo(47.2, 0.2));
        expect(nutrientTotals.totalFats, closeTo(1.2, 0.1));
      },
    );

    testWidgets(
      'AdminReportsBillingScreen allows Super Admin to delete a sent invoice with confirmation',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fakeRepo = _FakeHealthTrackerRepository();
        const superAdmin = UserModel(
          uid: 'sa_1',
          email: 'superadmin@diet2dine.app',
          displayName: 'Clinic Super Admin',
          role: 'super_admin',
        );
        final invoice = InvoiceItem(
          id: 'inv_999',
          userId: 'pat_1',
          patientName: 'Naruto',
          invoiceNo: 'INV-999',
          serviceName: 'Monthly Clinical Nutrition Plan',
          amount: 2500,
          date: '2026-12-07',
          status: 'Pending',
          createdAt: DateTime(2026, 12, 7),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              healthTrackerRepositoryProvider.overrideWithValue(fakeRepo),
              currentUserModelProvider.overrideWith((ref) => Stream.value(superAdmin)),
              allPatientsProvider.overrideWith((ref) => Stream.value(const <UserModel>[])),
              allDietitiansProvider.overrideWith((ref) => Stream.value(const <DietitianModel>[])),
              scopedPublishedPlansProvider.overrideWith((ref) => Stream.value(const <DietPlanModel>[])),
              scopedRecentDailyLogsProvider.overrideWith((ref) => Stream.value(const <DailyLogSummary>[])),
              scopedInvoicesProvider.overrideWith((ref) => Stream.value([invoice])),
              scopedConsultationsProvider.overrideWith((ref) => Stream.value(const <ConsultationBooking>[])),
              allRequestsProvider.overrideWith((ref) => Stream.value(const <HelpRequestModel>[])),
              pendingSubmissionsProvider.overrideWith((ref) => Stream.value(const <QuestionnaireSubmission>[])),
              recentAuditLogsProvider.overrideWith((ref) => Stream.value(const <Map<String, dynamic>>[])),
              todayMealLogsProvider.overrideWith((ref, params) => Stream.value(const <String, MealLogModel>{})),
              patientTodayWaterProvider.overrideWith((ref, uid) => Stream.value(null)),
              streakStatsProvider.overrideWith((ref, uid) => Stream.value(null)),
              patientWeightLogsProvider.overrideWith((ref, uid) => Stream.value(const <WeightLog>[])),
            ],
            child: MaterialApp(
              theme: AppTheme.adminPortalTheme(),
              home: const Scaffold(body: AdminReportsBillingScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('INV-999'), findsOneWidget);
        await tester.tap(find.byTooltip('Delete Invoice'));
        await tester.pumpAndSettle();

        expect(find.text('Delete Invoice'), findsOneWidget);
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(fakeRepo.deletedInvoiceIds, ['inv_999']);
      },
    );

    testWidgets(
      'PatientAnalyticsInsightsCard renders redesigned action priorities without overflow across wide and narrow viewports',
      (tester) async {
        const patient = UserModel(
          uid: 'u_redesign',
          email: 'naruto@clinic.com',
          displayName: 'Naruto',
          hasActivePlan: false,
        );

        for (final size in const [Size(1280, 900), Size(390, 844)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.adminPortalTheme(),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: PatientAnalyticsInsightsCard(
                    patient: patient,
                    activePlan: null,
                    todayMealLogs: {
                      'breakfast': MealLogModel(
                        id: 'breakfast',
                        userId: 'u_redesign',
                        planId: 'p1',
                        planVersion: 1,
                        mealId: 'breakfast',
                        mealName: 'Steamed Idli',
                        localDate: '2026-12-07',
                        completed: true,
                      ),
                    },
                    recentDailyLogs: [
                      DailyLogSummary(
                        id: 'd1',
                        userId: 'u_redesign',
                        date: '2026-12-06',
                        completedMealCount: 2,
                        totalMealCount: 3,
                      ),
                    ],
                    todayWater: WaterLog(
                      id: 'w1',
                      userId: 'u_redesign',
                      date: '2026-12-07',
                      glasses: 5,
                      targetGlasses: 8,
                    ),
                    todaySteps: StepLog(
                      id: 's1',
                      userId: 'u_redesign',
                      date: '2026-12-07',
                      steps: 3420,
                      goalSteps: 6000,
                    ),
                    todaySleep: null,
                    weightLogs: [
                      WeightLog(
                        id: 'wt1',
                        userId: 'u_redesign',
                        weightKg: 45,
                        date: '2026-12-07',
                        timestamp: DateTime(2026, 12, 7),
                      ),
                    ],
                    targetWeightKg: 58,
                    bglLogs: const [],
                    onOpenPatientLogs: () {},
                    onOpenDietEditor: () {},
                    onLogVitalsOrData: () {},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.text('Where to Improve & Recommended Next Steps'),
            findsOneWidget,
          );
          expect(find.text('Create Diet Plan'), findsOneWidget);
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets(
      'ReportsScreen displays uploaded inline image report and opens preview without throwing',
      (tester) async {
        // Minimal 1x1 transparent PNG bytes as data URI
        final pngBytes = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
        );
        final dataUrl = 'data:image/png;base64,${base64Encode(Uint8List.fromList(pngBytes))}';
        const patient = UserModel(
          uid: 'pat_rep_1',
          email: 'naruto@clinic.com',
          displayName: 'Naruto',
          role: 'user',
        );
        final report = MedicalReportItem(
          id: 'rep_1',
          userId: 'pat_rep_1',
          title: 'Thyroid Profile Lab Sheet',
          category: 'Blood Chemistry',
          fileName: 'thyroid_lab.png',
          fileUrl: dataUrl,
          storagePath: 'inline_firestore',
          uploadedBy: 'pat_rep_1',
          status: 'Submitted',
          createdAt: DateTime(2026, 12, 7),
        );
        final fakeRepo = _FakeHealthTrackerRepository(reports: [report]);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentUserModelProvider.overrideWith((ref) => Stream.value(patient)),
              healthTrackerRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: const MaterialApp(home: ReportsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Thyroid Profile Lab Sheet'), findsOneWidget);
        await tester.tap(find.text('Thyroid Profile Lab Sheet'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(Image), findsOneWidget);
      },
    );

    testWidgets(
      'BotanicalDailySummaryCard renders 2x2 pastel vitals grid (Image 1) cleanly on 390px screens',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        bool openedSteps = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: BotanicalDailySummaryCard(
                  currentWaterGlasses: 5,
                  targetWaterGlasses: 8,
                  stepsCount: 3420,
                  weightLabel: '45.0 kg',
                  sleepLabel: '7.8 hrs',
                  onQuickLogFood: () {},
                  onTapWater: () {},
                  onTapSteps: () => openedSteps = true,
                  onTapWeight: () {},
                  onTapSleep: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('3,420'), findsOneWidget);
        expect(find.text('Steps'), findsOneWidget);
        expect(find.text('Water (5/8)'), findsOneWidget);
        expect(find.text('45.0 kg'), findsOneWidget);
        expect(find.text('7.8 hrs'), findsOneWidget);
        expect(find.text('THIS WEEK'), findsNothing);

        await tester.tap(find.text('Steps'));
        await tester.pumpAndSettle();
        expect(openedSteps, isTrue);
      },
    );

    testWidgets(
      'UserProgressScreen renders graphical charts for every uploaded log type cleanly on 390px screens',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const patient = UserModel(
          uid: 'pat_prog_1',
          email: 'meera@clinic.com',
          displayName: 'Meera Nair',
          role: 'user',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentUserModelProvider.overrideWith((ref) => Stream.value(patient)),
              streakStatsProvider.overrideWith((ref, uid) => Stream.value(null)),
              todayMealLogsProvider.overrideWith((ref, p) => Stream.value(const {})),
              userActivePlanProvider.overrideWith((ref, p) => Stream.value(null)),
              weightLogsProvider.overrideWith(
                (ref) => Stream.value([
                  WeightLog(
                    id: 'w1',
                    userId: 'pat_prog_1',
                    weightKg: 66.0,
                    date: '2026-12-01',
                    timestamp: DateTime(2026, 12, 1),
                  ),
                  WeightLog(
                    id: 'w2',
                    userId: 'pat_prog_1',
                    weightKg: 65.2,
                    date: '2026-12-07',
                    timestamp: DateTime(2026, 12, 7),
                  ),
                ]),
              ),
              waterHistoryProvider.overrideWith(
                (ref) => Stream.value([
                  WaterLog(
                    id: 'wa1',
                    userId: 'pat_prog_1',
                    date: '2026-12-07',
                    glasses: 6,
                    targetGlasses: 8,
                  ),
                ]),
              ),
              stepHistoryProvider.overrideWith(
                (ref) => Stream.value([
                  StepLog(
                    id: 'st1',
                    userId: 'pat_prog_1',
                    date: '2026-12-07',
                    steps: 4500,
                    goalSteps: 6000,
                  ),
                ]),
              ),
              sleepHistoryProvider.overrideWith(
                (ref) => Stream.value([
                  SleepLog(
                    id: 'sl1',
                    userId: 'pat_prog_1',
                    date: '2026-12-07',
                    hours: 7.5,
                    bedtime: '10:30 PM',
                    wakeTime: '06:00 AM',
                    quality: 'Good',
                  ),
                ]),
              ),
              bglLogsProvider.overrideWith(
                (ref) => Stream.value([
                  BglLog(
                    id: 'bg1',
                    userId: 'pat_prog_1',
                    levelMgDl: 105,
                    context: 'Fasting',
                    date: '2026-12-07',
                    timestamp: DateTime(2026, 12, 7, 7),
                  ),
                ]),
              ),
              workoutLogsProvider.overrideWith(
                (ref) => Stream.value([
                  WorkoutLogEntry(
                    id: 'wk1',
                    userId: 'pat_prog_1',
                    workoutId: 'w1',
                    title: 'Morning Walk',
                    duration: '20 Mins',
                    intensity: 'Moderate',
                    date: '2026-12-07',
                    completed: true,
                    timestamp: DateTime(2026, 12, 7, 8),
                  ),
                ]),
              ),
              patientMealHistoryProvider.overrideWith(
                (ref, uid) => Stream.value([
                  MealLogModel(
                    id: 'breakfast',
                    userId: 'pat_prog_1',
                    planId: 'p1',
                    planVersion: 1,
                    mealId: 'breakfast',
                    mealName: 'Steamed Idli',
                    localDate: '2026-12-07',
                    completed: true,
                  ),
                ]),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme(),
              home: const UserProgressScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('View Breakdown & Badges'), findsNothing);
        expect(find.textContaining('Tier'), findsNothing);
        expect(find.text('Your Uploaded Logs (Graphs)'), findsOneWidget);
        expect(find.text('Meal Logs'), findsOneWidget);
        expect(find.text('Weight Trend'), findsNothing);

        final switcherAssertions = <String, String>{
          'Weight': 'Weight Trend',
          'Water': 'Hydration (Water)',
          'Steps': 'Daily Steps',
          'Sleep': 'Sleep Duration',
          'BGL': 'Blood Glucose (BGL)',
          'Workouts': 'Workouts',
        };
        for (final entry in switcherAssertions.entries) {
          final pill = find.text(entry.key).first;
          await tester.ensureVisible(pill);
          await tester.tap(pill);
          await tester.pumpAndSettle();
          expect(find.text(entry.value), findsWidgets);
          expect(tester.takeException(), isNull);
        }

        await tester.ensureVisible(find.text('3M'));
        await tester.tap(find.text('3M'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'MacroTargetSummary scales nutrients and calories from user height, weight, and Growth vs Maintain goals',
      () {
        const intake = ClinicalIntakeProfile(
          userId: 'u_macro_1',
          gender: 'Male',
          age: 25,
          heightCm: 175,
          weightKg: 60,
          primaryGoal: 'Maintain weight',
        );

        final maintain = MacroTargetSummary.compute(
          intake: intake,
          goalModeOverride: 'maintain',
          activityLevel: 'light',
        );
        final growth = MacroTargetSummary.compute(
          intake: intake,
          goalModeOverride: 'growth',
          activityLevel: 'light',
        );

        expect(growth.calories, greaterThan(maintain.calories));
        expect(growth.proteinGrams, greaterThan(maintain.proteinGrams));
        expect(growth.goalLabel, 'Growth');
        expect(maintain.goalLabel, 'Maintain');
        expect(growth.contextSummary, contains('175 cm'));
        expect(growth.contextSummary, contains('60.0 kg'));
      },
    );

    testWidgets(
      'Foods & Plan (2nd tab) shows only Nutritionist Plan / Coming Soon without Self Food Log toggle',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const user = UserModel(
          uid: 'random_user_1',
          email: 'random@diet2dine.test',
          displayName: 'Random User',
          role: 'user',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentUserModelProvider.overrideWithValue(const AsyncValue.data(user)),
              userActivePlanProvider.overrideWith(
                (ref, params) => Stream.value(null),
              ),
              todayMealLogsProvider.overrideWith(
                (ref, params) => Stream.value(const <String, MealLogModel>{}),
              ),
              clinicalRecipesProvider.overrideWith(
                (ref) => Stream.value(ClinicalRecipesData.recipes),
              ),
              clinicalIntakeProvider.overrideWith(ClinicalIntakeController.new),
              mealSwapProvider.overrideWith(MealSwapController.new),
              cloudCustomRecipesProvider.overrideWith(
                (ref) => Stream.value(const [
                  ClinicalRecipeModel(
                    id: 'custom_poori',
                    name: 'Poori',
                    category: 'South Indian',
                    subCategory: 'Bread',
                    dietType: 'Veg',
                    calories: 150,
                    protein: 3.0,
                    fat: 8.0,
                    carbs: 16.0,
                    fiber: 1.5,
                    portion: '2 pieces',
                    referenceQuantity: 2,
                    referenceUnit: 'pieces',
                    mealSlots: ['breakfast'],
                    ingredients: ['Wheat flour'],
                    preparationSteps: ['Fry until puffed'],
                    tags: ['Veg'],
                  ),
                ]),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme(),
              home: const Scaffold(body: UserDietPlanScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Prescribed Plan'), findsNothing);
        expect(find.text('Self Food Log'), findsNothing);
        expect(find.text('Nutritionist Plan Coming Soon'), findsOneWidget);
      },
    );

    testWidgets(
      'SleepTrackerScreen saves sleep schedule cleanly using current user UID and shows feedback',
      (tester) async {
        final fakeRepo = _FakeHealthTrackerRepository();
        const user = UserModel(
          uid: 'sleep_user_1',
          email: 'sleep@diet2dine.test',
          displayName: 'Sleep Tester',
          role: 'user',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentUserModelProvider.overrideWithValue(const AsyncValue.data(user)),
              healthTrackerRepositoryProvider.overrideWithValue(fakeRepo),
              todaySleepProvider.overrideWith((ref) => Stream.value(null)),
              sleepHistoryProvider.overrideWith(
                (ref) => Stream.value(const <SleepLog>[]),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme(),
              home: const SleepTrackerScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Not Logged Yet'), findsOneWidget);
        await tester.tap(find.text('Log Sleep Schedule'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save Sleep Log'));
        await tester.pumpAndSettle();

        expect(fakeRepo.savedSleep, isNotNull);
        expect(fakeRepo.savedSleep!.userId, 'sleep_user_1');
        expect(fakeRepo.savedSleep!.hours, 7.5);
      },
    );

    testWidgets(
      'Dashboard swaps Self Food Log to Track My Food when Admin assigns meals, puts 2x2 grid below, and uses Option A logos',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const randomUser = UserModel(
          uid: 'random_dash_1',
          email: 'random@diet2dine.test',
          displayName: 'Ananya',
          role: 'user',
          hasActivePlan: false,
          status: 'active',
        );

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('unassigned_dashboard_scope'),
            overrides: [
              currentUserModelProvider.overrideWithValue(const AsyncValue.data(randomUser)),
              userActivePlanProvider.overrideWith((ref, params) => Stream.value(null)),
              todayMealLogsProvider.overrideWith(
                (ref, params) => Stream.value(const <String, MealLogModel>{}),
              ),
              streakStatsProvider.overrideWith((ref, uid) => Stream.value(null)),
              todayWaterProvider.overrideWith((ref) => Stream.value(null)),
              weightLogsProvider.overrideWith((ref) => Stream.value(const <WeightLog>[])),
              todayStepsProvider.overrideWith((ref) => Stream.value(null)),
              todaySleepProvider.overrideWith((ref) => Stream.value(null)),
              bglLogsProvider.overrideWith((ref) => Stream.value(const <BglLog>[])),
              medicationsProvider.overrideWith((ref) => Stream.value(const <MedicationItem>[])),
              clinicalIntakeProvider.overrideWith(ClinicalIntakeController.new),
              mealSwapProvider.overrideWith(MealSwapController.new),
              cloudCustomRecipesProvider.overrideWith(
                (ref) => Stream.value(const [
                  ClinicalRecipeModel(
                    id: 'custom_poori',
                    name: 'Poori',
                    category: 'South Indian',
                    subCategory: 'Bread',
                    dietType: 'Veg',
                    calories: 150,
                    protein: 3.0,
                    fat: 8.0,
                    carbs: 16.0,
                    fiber: 1.5,
                    portion: '2 pieces',
                    referenceQuantity: 2,
                    referenceUnit: 'pieces',
                    mealSlots: ['breakfast'],
                    ingredients: ['Wheat flour'],
                    preparationSteps: ['Fry until puffed'],
                    tags: ['Veg'],
                  ),
                ]),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme(),
              home: const UserTodayScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        // Unapproved intake sees inline Self Food Log directly on Dashboard
        const noticeText =
            'Your meals will be assigned soon. Until then, log your daily foods below.';
        expect(find.text(noticeText), findsOneWidget);
        expect(find.text('Self Food Log'), findsOneWidget);
        expect(find.text('Track My Food'), findsNothing);

        final noticeTop = tester.getTopLeft(find.text(noticeText)).dy;
        final selfLogTop = tester.getTopLeft(find.text('Self Food Log')).dy;
        final stepsGridTop = tester.getTopLeft(find.text('Steps')).dy;
        final sksTop = tester.getTopLeft(find.text('SKS Habit Prescription')).dy;
        expect(noticeTop, greaterThan(selfLogTop));
        expect(stepsGridTop, greaterThan(noticeTop));
        expect(sksTop, greaterThan(stepsGridTop));
        expect(find.textContaining('+1 Glass'), findsNothing);
        expect(find.text('Bedtime Reminder'), findsNothing);
        expect(find.text('Weekly Grocery & Supplies'), findsNothing);

        // Add Poori inside inline Dashboard Self Food Log -> "Food I Ate" -> My Entry -> delete cleanly
        final addBtn = find.text('Add').first;
        await tester.ensureVisible(addBtn);
        await tester.pumpAndSettle();
        await tester.tap(addBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.text('Food I Ate'), findsOneWidget);
        expect(find.text('Add Other Food I Ate'), findsNothing);

        final foodField = find.widgetWithText(TextField, 'Food Name');
        await tester.enterText(foodField, 'Poor');
        await tester.pumpAndSettle();

        final pooriChip = find.textContaining('Poori').first;
        await tester.ensureVisible(pooriChip);
        await tester.tap(pooriChip);
        await tester.pumpAndSettle();

        final saveBtn = find.textContaining('Add "Poori" to Combo Checklist');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(find.text('My Entry'), findsOneWidget);
        expect(find.text('Poori'), findsOneWidget);

        final removeBtn = find.byIcon(Icons.close_rounded).first;
        await tester.ensureVisible(removeBtn);
        await tester.tap(removeBtn);
        await tester.pumpAndSettle();
        expect(find.text('My Entry'), findsNothing);

        // Verify Tab 4 (Health & Care Hub) hosts Option A Health Trackers & Care
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('care_hub_audit_scope'),
            overrides: [
              currentUserModelProvider.overrideWithValue(const AsyncValue.data(randomUser)),
              todayWaterProvider.overrideWith((ref) => Stream.value(null)),
              bglLogsProvider.overrideWith((ref) => Stream.value(const <BglLog>[])),
              medicationsProvider.overrideWith((ref) => Stream.value(const <MedicationItem>[])),
              clinicalIntakeProvider.overrideWith(ClinicalIntakeController.new),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme(),
              home: const UserCareHubScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Health Trackers & Care'), findsOneWidget);
        expect(find.text('Care & Wellness'), findsNothing);
        expect(find.text('14 Clinical Features'), findsNothing);
        expect(find.text('BGL'), findsOneWidget);
        expect(find.text('Workouts'), findsOneWidget);
        expect(find.text('Medications'), findsOneWidget);
        expect(find.text('Reports'), findsOneWidget);
        expect(find.text('SKS Habits'), findsOneWidget);
        expect(find.text('Recipes'), findsOneWidget);
        expect(find.text('Bill'), findsOneWidget);
        expect(find.text('Terms & conditions'), findsOneWidget);
        // Moved off Care Hub onto Home dashboard
        expect(find.text('Quick Hydration'), findsNothing);
        expect(find.text('Weekly Grocery & Supplies'), findsNothing);

        // Now simulate Admin assigning meals -> Dashboard switches to Track My Food
        const assignedPlan = DietPlanModel(
          planId: 'plan_1',
          userId: 'random_dash_1',
          title: 'Personalized Clinical Diet Plan',
          version: 1,
          effectiveStartDate: '2026-12-01',
          effectiveEndDate: '2026-12-31',
          status: 'published',
          meals: [
            MealModel(
              mealId: 'breakfast',
              name: 'Moong Dal Chilla & Mint Chutney',
              mealType: 'breakfast',
              time: '08:30 AM',
              portion: '2 chillas',
              description: 'Prescribed clinical breakfast',
              imageUrl: 'assets/images/foods/dosa.jpg',
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('assigned_dashboard_scope'),
            overrides: [
              currentUserModelProvider.overrideWithValue(const AsyncValue.data(randomUser)),
              userActivePlanProvider.overrideWith(
                (ref, params) => Stream.value(assignedPlan),
              ),
              todayMealLogsProvider.overrideWith(
                (ref, params) => Stream.value(const <String, MealLogModel>{}),
              ),
              streakStatsProvider.overrideWith((ref, uid) => Stream.value(null)),
              todayWaterProvider.overrideWith((ref) => Stream.value(null)),
              weightLogsProvider.overrideWith((ref) => Stream.value(const <WeightLog>[])),
              todayStepsProvider.overrideWith((ref) => Stream.value(null)),
              todaySleepProvider.overrideWith((ref) => Stream.value(null)),
              bglLogsProvider.overrideWith((ref) => Stream.value(const <BglLog>[])),
              medicationsProvider.overrideWith((ref) => Stream.value(const <MedicationItem>[])),
              clinicalIntakeProvider.overrideWith(ClinicalIntakeController.new),
              mealSwapProvider.overrideWith(MealSwapController.new),
              cloudCustomRecipesProvider.overrideWith(
                (ref) => Stream.value(const [
                  ClinicalRecipeModel(
                    id: 'custom_poori',
                    name: 'Poori',
                    category: 'South Indian',
                    subCategory: 'Bread',
                    dietType: 'Veg',
                    calories: 150,
                    protein: 3.0,
                    fat: 8.0,
                    carbs: 16.0,
                    fiber: 1.5,
                    portion: '2 pieces',
                    referenceQuantity: 2,
                    referenceUnit: 'pieces',
                    mealSlots: ['breakfast'],
                    ingredients: ['Wheat flour'],
                    preparationSteps: ['Fry until puffed'],
                    tags: ['Veg'],
                  ),
                ]),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme(),
              home: const UserTodayScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Track My Food'), findsAtLeastNWidgets(1));
        expect(find.text('TRACK MY FOOD'), findsOneWidget);
        expect(find.textContaining('Kitchen Stories'), findsNothing);
        expect(find.text('Self Food Log'), findsNothing);
        // Weekly Grocery appears once Admin assigns meals & reflects diet plan items
        expect(find.text('Weekly Grocery & Supplies'), findsOneWidget);
        final generatedItems = SmartGroceryListModal.buildItemsForMeals(assignedPlan.meals);
        expect(
          generatedItems.any((g) => g.name.contains('Moong')),
          isTrue,
        );
        expect(
          generatedItems.any((g) => g.name.contains('Mint')),
          isTrue,
        );
      },
    );

    testWidgets(
      'Unified Settings & Profile renders full personal metrics, clinical profile, and 5-tab bar removes My Details cleanly on 320px',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const user = UserModel(
          uid: 'u_align_1',
          email: 'karthik.aligned@diet2dine.test',
          displayName: 'Karthik',
          role: 'user',
          clinicalIntake: {
            'isCompleted': true,
            'status': 'approved',
            'gender': 'Female',
            'age': 30,
            'heightCm': 160.0,
            'weightKg': 60.0,
            'primaryGoal': 'Weight loss',
            'primaryGoals': ['Weight loss', 'Energy Boost'],
          },
        );

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('settings_align_scope'),
            overrides: [
              currentUserModelProvider.overrideWithValue(const AsyncValue.data(user)),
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
        expect(tester.takeException(), isNull);
        expect(find.text('Personal & Body Metrics'), findsOneWidget);
        expect(find.text('Diet & Clinical Profile'), findsOneWidget);
        expect(find.text('Meal Schedule & Routine'), findsOneWidget);
        // Smart Grocery List is hidden until a diet plan is assigned
        expect(find.text('Smart Grocery List'), findsNothing);
        expect(find.text('My Details & Body Metrics'), findsNothing);
        // Ideal Weight value is rendered in full without stripping
        expect(find.text('47.4 - 63.7 kg'), findsOneWidget);

        // Verify brand-new Google/Email account with status pending_approval & no clinicalIntake
        // still enforces mandatory clinical intake form
        const brandNewGoogleUser = UserModel(
          uid: 'brand_new_google_user',
          email: 'newgoogle@diet2dine.test',
          displayName: 'New Member',
          role: 'user',
          status: 'pending_approval',
          hasActivePlan: false,
          clinicalIntake: null,
        );
        final workflowContainer = ProviderContainer(
          overrides: [
            currentUserModelProvider.overrideWithValue(
              const AsyncValue.data(brandNewGoogleUser),
            ),
          ],
        );
        addTearDown(workflowContainer.dispose);
        expect(workflowContainer.read(clinicalIntakeProvider).isCompleted, isFalse);

        // Verify 5-tab nav order removes My Details and includes Health & Care as 4th & Help as 5th
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('main_scaffold_tabs_scope'),
            overrides: [
              currentUserModelProvider.overrideWithValue(const AsyncValue.data(user)),
              userActivePlanProvider.overrideWith((ref, p) => Stream.value(null)),
              todayMealLogsProvider.overrideWith(
                (ref, p) => Stream.value(const <String, MealLogModel>{}),
              ),
              streakStatsProvider.overrideWith((ref, uid) => Stream.value(null)),
              todayWaterProvider.overrideWith((ref) => Stream.value(null)),
              weightLogsProvider.overrideWith((ref) => Stream.value(const <WeightLog>[])),
              todayStepsProvider.overrideWith((ref) => Stream.value(null)),
              todaySleepProvider.overrideWith((ref) => Stream.value(null)),
              bglLogsProvider.overrideWith((ref) => Stream.value(const <BglLog>[])),
              medicationsProvider.overrideWith((ref) => Stream.value(const <MedicationItem>[])),
              clinicalIntakeProvider.overrideWith(ClinicalIntakeController.new),
              mealSwapProvider.overrideWith(MealSwapController.new),
              cloudCustomRecipesProvider.overrideWith(
                (ref) => Stream.value(const [
                  ClinicalRecipeModel(
                    id: 'custom_poori',
                    name: 'Poori',
                    category: 'South Indian',
                    subCategory: 'Bread',
                    dietType: 'Veg',
                    calories: 150,
                    protein: 3.0,
                    fat: 8.0,
                    carbs: 16.0,
                    fiber: 1.5,
                    portion: '2 pieces',
                    referenceQuantity: 2,
                    referenceUnit: 'pieces',
                    mealSlots: ['breakfast'],
                    ingredients: ['Wheat flour'],
                    preparationSteps: ['Fry until puffed'],
                    tags: ['Veg'],
                  ),
                ]),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme(),
              home: const UserMainScaffold(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byTooltip('Home'), findsOneWidget);
        expect(find.byTooltip('Foods & Plan'), findsOneWidget);
        expect(find.byTooltip('Progress'), findsOneWidget);
        expect(find.byTooltip('Health & Care'), findsOneWidget);
        expect(find.byTooltip('Help'), findsOneWidget);
        expect(find.byTooltip('My Details'), findsNothing);
      },
    );
  });
}
