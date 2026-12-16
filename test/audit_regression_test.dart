import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/core/firebase/firebase_config.dart';
import 'package:diet2dine/core/widgets/dietitian_care_card.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/screens/admin_reports_billing_screen.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/widgets/patient_analytics_insights_card.dart';
import 'package:diet2dine/features/admin_dashboard/repositories/admin_portal_repository.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/auth/services/account_deletion_service.dart';
import 'package:diet2dine/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:diet2dine/features/diet_plans/data/indian_food_composition_data.dart';
import 'package:diet2dine/features/diet_plans/models/clinical_recipe_model.dart';
import 'package:diet2dine/features/diet_plans/models/diet_plan_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_models.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_template_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_schedule_slot.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/printable_diet_sheet_modal.dart';
import 'package:diet2dine/features/diet_plans/services/clinical_document_parser_service.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/consult_nutritionist_screen.dart';
import 'package:diet2dine/features/help_requests/controllers/help_request_controller.dart';
import 'package:diet2dine/features/help_requests/models/help_request_model.dart';
import 'package:diet2dine/features/help_requests/presentation/screens/user_get_help_screen.dart';
import 'package:diet2dine/features/meals/controllers/meal_controller.dart';
import 'package:diet2dine/features/meals/controllers/self_food_diary_controller.dart';
import 'package:diet2dine/features/meals/models/food_combination_model.dart';
import 'package:diet2dine/features/meals/models/meal_log_model.dart';
import 'package:diet2dine/features/meals/models/meal_tracking_date_policy.dart';
import 'package:diet2dine/features/meals/models/streak_stats_model.dart';
import 'package:diet2dine/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:diet2dine/features/questionnaires/models/clinical_intake_profile.dart';
import 'package:diet2dine/core/widgets/nourish_text_field.dart';
import 'package:diet2dine/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:diet2dine/features/auth/presentation/screens/login_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_care_hub_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_profile_settings_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_today_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/widgets/daily_macro_rings_strip.dart';

class _SpyAuthController extends AuthController {
  String? lastResetEmail;

  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  @override
  Future<bool> sendPasswordReset(String email) async {
    lastResetEmail = email;
    return true;
  }
}

class _TestIntakeNotifier extends ClinicalIntakeController {
  @override
  ClinicalIntakeProfile build() => const ClinicalIntakeProfile(
    userId: 'p_reg_test',
    isCompleted: true,
    status: 'approved',
    wakeUpTime: '06:30 AM',
    breakfastTime: '08:30 AM',
    lunchTime: '01:00 PM',
    dinnerTime: '08:00 PM',
    bedTime: '10:30 PM',
  );
}

void main() {
  group('Audit Regression Verification', () {
    test('UserModel.copyWith preserves clinicalIntake, sksPrescription, followUpPlan & preferredCallTime', () {
      final original = UserModel(
        uid: 'u_reg_1',
        email: 'patient@diet2dine.app',
        displayName: 'Test Patient',
        role: 'user',
        preferredCallTime: '06:00 PM',
        sksPrescription: const {'start': 'Warm water', 'keep': 'Walk', 'stop': 'Sugar'},
        followUpPlan: const {'nextReview': '2026-12-19'},
        clinicalIntake: const {'status': 'approved', 'primaryGoal': 'Weight loss'},
      );

      final copied = original.copyWith(role: 'user', status: 'active');
      expect(copied.preferredCallTime, '06:00 PM');
      expect(copied.sksPrescription?['start'], 'Warm water');
      expect(copied.followUpPlan?['nextReview'], '2026-12-19');
      expect(copied.clinicalIntake?['status'], 'approved');
    });

    test('FoodCombinationModel.calculateNutrients does not inflate 0 kcal items when explicit item calories exist', () {
      final combo = FoodCombinationModel(
        id: 'combo_idli_tea',
        comboNumber: 1,
        category: 'breakfast',
        title: 'Steamed Idli, Sambar & Herbal Tea',
        portion: '2 idli + 150 ml + 1 cup',
        calories: 350,
        proteinGrams: 10.0,
        carbsGrams: 60.0,
        fatsGrams: 4.0,
        fibreGrams: 5.0,
        itemDetails: const [
          ComboFoodItem(id: '1', name: 'Steamed Idli', quantity: '2', unit: 'pieces', calories: 150, proteinGrams: 4.0),
          ComboFoodItem(id: '2', name: 'Vegetable Sambar', quantity: '150', unit: 'ml', calories: 200, proteinGrams: 6.0),
          ComboFoodItem(id: '3', name: 'Plain Herbal Tea', quantity: '1', unit: 'cups', calories: 0, proteinGrams: 0.0),
        ],
        clinicalTip: 'Drink tea without sugar.',
        imageAsset: 'assets/images/foods/food_idli.jpg',
        tags: const ['Breakfast'],
      );

      final full = combo.calculateNutrients(unselectedItemIds: const {});
      expect(full.totalCalories, 350);
      expect(full.totalProtein, closeTo(10.0, 0.01));

      final withoutSambar = combo.calculateNutrients(unselectedItemIds: const {'2'});
      expect(withoutSambar.totalCalories, 150);
    });

    test('MealComboTemplateModel snapshots stay immutable when reusable template changes later', () {
      final template = MealComboTemplateModel(
        templateId: 'breakfast_t1',
        category: 'breakfast',
        name: 'Idli & Sambar',
        foodItems: const [
          MealComboFoodItem(
            itemId: 'i1',
            foodId: 'std_idli',
            name: 'Steamed Idli',
            quantity: 2,
            unit: 'pieces',
            calories: 140,
            proteinGrams: 4.0,
            carbsGrams: 28.0,
            fatsGrams: 1.0,
            referenceQuantity: 2,
            referenceUnit: 'pieces',
            caloriesPerRef: 140,
            proteinPerRef: 4.0,
            carbsPerRef: 28.0,
            fatsPerRef: 1.0,
            hasVerifiedNutrition: true,
          ),
        ],
      );

      final snapshot = template.toMealModelSnapshot(mealId: 'breakfast', version: 1);
      final mutatedTemplate = template.copyWith(
        name: 'Modified Poha Combo',
        foodItems: const [],
      );

      expect(mutatedTemplate.name, 'Modified Poha Combo');
      expect(snapshot.name, 'Idli & Sambar');
      expect(snapshot.effectiveCalories, 140);
      expect(snapshot.foodItems.length, 1);
    });

    test('Blaze config enables Cloud Functions and Storage by default', () {
      expect(FirebaseConfig.hasCloudFunctions, isTrue);
      expect(FirebaseConfig.hasStorage, isTrue);
    });

    test('Rumetha presets and date tracking policy behave deterministically', () {
      final sample = ClinicalDocumentParserService.getRumethaClinicalSample();
      expect(sample.patientName, 'Rumetha');
      expect(MealScheduleSlot.rumethaSchedule.firstWhere((s) => s.slotId == 'breakfast').targetTime, '11:00 AM');

      final today = MealTrackingDatePolicy.clinicToday(DateTime.utc(2026, 12, 5, 10, 0));
      final futureCheck = MealTrackingDatePolicy.validate(
        today.add(const Duration(days: 1)),
        todayOverride: today,
      );
      final pastLimitCheck = MealTrackingDatePolicy.validate(
        today.subtract(const Duration(days: 31)),
        todayOverride: today,
      );
      expect(futureCheck.canLog, isFalse);
      expect(pastLimitCheck.canLog, isFalse);
      expect(
        MealTrackingDatePolicy.validate(today.subtract(const Duration(days: 10)), todayOverride: today).canLog,
        isTrue,
      );
    });

    test('ClinicalIntakeProfile persists optional phone and custom notes for each section', () {
      const intake = ClinicalIntakeProfile(
        userId: 'u_custom_1',
        phone: '+91 9876543210',
        customGoalNote: 'Prefer South Indian home meals',
        customSafetyNote: 'Avoid deep-fried snacks at night',
        customScheduleNote: 'Night shift every Friday',
      );

      final roundTripped = ClinicalIntakeProfile.fromMap(intake.toMap(), 'u_custom_1');
      expect(roundTripped.phone, '+91 9876543210');
      expect(roundTripped.customGoalNote, 'Prefer South Indian home meals');
      expect(roundTripped.customSafetyNote, 'Avoid deep-fried snacks at night');
      expect(roundTripped.customScheduleNote, 'Night shift every Friday');
    });

    testWidgets('UserGetHelpScreen displays clean Patient-Nutritionist conversation thread without auto-bot spam', (tester) async {
      const patient = UserModel(
        uid: 'p_reg_test',
        email: 'patient@diet2dine.app',
        displayName: 'Kavya',
        role: 'user',
        hasActivePlan: true,
        status: 'active',
      );
      final req = HelpRequestModel(
        id: 'req_chat_1',
        userId: 'p_reg_test',
        userName: 'Kavya',
        userEmail: 'patient@diet2dine.app',
        subject: 'Dinner portion question',
        message: 'Can I split dinner into two small bowls?',
        status: 'resolved',
        adminResponse: 'Yes, have half at 7:30 PM and finish by 8:30 PM.',
        respondedByName: 'Dr. Anjali',
        createdAt: DateTime(2026, 12, 7, 11, 0),
        respondedAt: DateTime(2026, 12, 7, 11, 15),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserModelProvider.overrideWithValue(const AsyncValue.data(patient)),
            clinicalIntakeProvider.overrideWith(() => _TestIntakeNotifier()),
            userRequestsProvider.overrideWith((ref, uid) => Stream.value([req])),
            userActivePlanProvider.overrideWith((ref, p) => Stream<DietPlanModel?>.value(null)),
          ],
          child: const MaterialApp(home: UserGetHelpScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chat with Nutritionist'), findsOneWidget);
      expect(find.text('Requests & Messages'), findsNothing);
      expect(find.text('Nutritionist Care Bot'), findsNothing);
      expect(find.text('Dinner portion question'), findsWidgets);
      expect(find.text('Answered'), findsOneWidget);
      expect(find.text('Can I split dinner into two small bowls?'), findsOneWidget);
      expect(find.text('Yes, have half at 7:30 PM and finish by 8:30 PM.'), findsOneWidget);
    });

    testWidgets('ConsultNutritionistScreen displays optional phone and Book a Call History', (tester) async {
      const patient = UserModel(
        uid: 'p_reg_test',
        email: 'patient@diet2dine.app',
        displayName: 'Kavya',
        role: 'user',
      );
      final booking = ConsultationBooking(
        id: 'b1',
        userId: 'p_reg_test',
        patientName: 'Kavya',
        phone: '',
        age: '31',
        healthGoals: 'Weight balance',
        medicalNotes: '',
        preferredDate: '2026-12-07',
        preferredTimeSlot: '10:00 AM - 10:45 AM',
        status: 'Confirmed',
        assignedDietitianName: 'Nutritionist Priya',
        createdAt: DateTime(2026, 12, 6, 9, 0),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserModelProvider.overrideWithValue(const AsyncValue.data(patient)),
            userConsultationsProvider.overrideWith((ref) => Stream.value([booking])),
          ],
          child: const MaterialApp(home: ConsultNutritionistScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Phone Number *'), findsOneWidget);
      expect(find.text('Phone Number (Optional)'), findsNothing);
      expect(find.textContaining('Rumetha G.S.'), findsWidgets);
      expect(find.textContaining('Founder & Head Nutritionist at Diet2Dine'), findsOneWidget);
      expect(find.text('Book a Call History (1)'), findsOneWidget);
      expect(find.textContaining('Nutritionist: Nutritionist Priya'), findsOneWidget);
    });

    testWidgets('UserTodayScreen shows Book Now near top and omits DietitianCareCard', (tester) async {
      const patient = UserModel(
        uid: 'p_reg_test',
        email: 'patient@diet2dine.app',
        displayName: 'Kavya',
        role: 'user',
        hasActivePlan: false,
        status: 'approved',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserModelProvider.overrideWithValue(const AsyncValue.data(patient)),
            clinicalIntakeProvider.overrideWith(() => _TestIntakeNotifier()),
            userActivePlanProvider.overrideWith((ref, p) => Stream<DietPlanModel?>.value(null)),
            todayMealLogsProvider.overrideWith((ref, p) => Stream.value(const <String, MealLogModel>{})),
            streakStatsProvider.overrideWith((ref, uid) => Stream<StreakStatsModel?>.value(null)),
            todayWaterProvider.overrideWith((ref) => Stream<WaterLog?>.value(null)),
            weightLogsProvider.overrideWith((ref) => Stream.value(const <WeightLog>[])),
            todayStepsProvider.overrideWith((ref) => Stream<StepLog?>.value(null)),
            todaySleepProvider.overrideWith((ref) => Stream<SleepLog?>.value(null)),
            bglLogsProvider.overrideWith((ref) => Stream.value(const <BglLog>[])),
            medicationsProvider.overrideWith((ref) => Stream.value(const <MedicationItem>[])),
          ],
          child: const MaterialApp(home: UserTodayScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Consult a Nutritionist'), findsOneWidget);
      expect(find.text('Book Now'), findsOneWidget);
      expect(find.byType(DietitianCareCard), findsNothing);
      // Intake approval alone keeps Self Food Log active until Admin publishes a food plan
      expect(find.text('Self Food Log'), findsAtLeastNWidgets(1));
      expect(find.text('Clinical Intake Approved by Nutritionist'), findsNothing);
      expect(find.text('INTAKE APPROVED BY NUTRITIONIST'), findsNothing);
      // SKS Habits live on Home; Bedtime Reminder & Quick Hydration button removed from Home
      expect(find.textContaining('Warm water in morning'), findsOneWidget);
      expect(find.text('Bedtime Reminder'), findsNothing);
      expect(find.textContaining('+1 Glass'), findsNothing);
      // Weekly Grocery is hidden when meals are not assigned yet
      expect(find.text('Weekly Grocery & Supplies'), findsNothing);

      // Once Admin publishes a food plan, Self Food Log disappears from Home & Track My Food shows
      final publishedPlan = DietPlanModel(
        planId: 'plan_reg_1',
        userId: 'p_reg_test',
        title: 'Published Care Plan',
        effectiveStartDate: '2026-12-06',
        effectiveEndDate: '2026-12-19',
        status: 'published',
        meals: const [
          MealModel(
            mealId: 'breakfast',
            name: 'Idli Combo 1',
            mealType: 'breakfast',
            time: '09:30 AM',
            portion: '2 idli',
            description: 'Published breakfast',
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('today_published_plan_scope'),
          overrides: [
            currentUserModelProvider.overrideWithValue(const AsyncValue.data(patient)),
            clinicalIntakeProvider.overrideWith(() => _TestIntakeNotifier()),
            userActivePlanProvider.overrideWith((ref, p) => Stream.value(publishedPlan)),
            todayMealLogsProvider.overrideWith((ref, p) => Stream.value(const <String, MealLogModel>{})),
            streakStatsProvider.overrideWith((ref, uid) => Stream<StreakStatsModel?>.value(null)),
            todayWaterProvider.overrideWith((ref) => Stream<WaterLog?>.value(null)),
            weightLogsProvider.overrideWith((ref) => Stream.value(const <WeightLog>[])),
            todayStepsProvider.overrideWith((ref) => Stream<StepLog?>.value(null)),
            todaySleepProvider.overrideWith((ref) => Stream<SleepLog?>.value(null)),
            bglLogsProvider.overrideWith((ref) => Stream.value(const <BglLog>[])),
            medicationsProvider.overrideWith((ref) => Stream.value(const <MedicationItem>[])),
          ],
          child: const MaterialApp(home: UserTodayScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Self Food Log'), findsNothing);
      expect(find.text('Track My Food'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('care_hub_reg_scope'),
          overrides: [
            currentUserModelProvider.overrideWithValue(const AsyncValue.data(patient)),
            clinicalIntakeProvider.overrideWith(() => _TestIntakeNotifier()),
            todayWaterProvider.overrideWith((ref) => Stream<WaterLog?>.value(null)),
            bglLogsProvider.overrideWith((ref) => Stream.value(const <BglLog>[])),
            medicationsProvider.overrideWith((ref) => Stream.value(const <MedicationItem>[])),
          ],
          child: const MaterialApp(home: UserCareHubScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Recipes'), findsOneWidget);
      expect(find.text('SKS Habits'), findsOneWidget);
      expect(find.text('Quick Hydration'), findsNothing);
      expect(find.text('Weekly Grocery & Supplies'), findsNothing);
      expect(
        find.text('30-Day Milestone Analysis & Doctor Letter'),
        findsNothing,
      );
    });

    testWidgets('LoginScreen hides Create Account & disables password autofill; ForgotPasswordScreen trims and sends reset link', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Don't have an account? Create Account"), findsNothing);
      final fields = tester.widgetList<NourishTextField>(find.byType(NourishTextField)).toList();
      expect(fields.length, 2);
      for (final f in fields) {
        expect(f.autofillHints, isEmpty);
        expect(f.enableSuggestions, isFalse);
        expect(f.autocorrect, isFalse);
      }

      final spyAuth = _SpyAuthController();
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('forgot_pw_reg_scope'),
          overrides: [
            authControllerProvider.overrideWith(() => spyAuth),
          ],
          child: const MaterialApp(home: ForgotPasswordScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '  diettodine@gmail.com  ');
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(spyAuth.lastResetEmail, 'diettodine@gmail.com');
      expect(find.text('Password Reset Sent'), findsOneWidget);
      expect(find.text('Try another email or resend'), findsOneWidget);
    });

    testWidgets(
        'MacroTargetSummary & DailyMacroRingsStrip gate unsubmitted intake and compute real BMR/goal targets',
        (tester) async {
      final blank = ClinicalIntakeProfile.fromMap(const {}, 'u_blank');
      expect(blank.hasValidBiometrics, isFalse);
      final uncalc = MacroTargetSummary.compute(intake: blank);
      expect(uncalc.hasBiometrics, isFalse);
      expect(uncalc.calories, 0);
      expect(uncalc.contextSummary, contains('Complete Clinical Health Form'));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DailyMacroRingsStrip(
              consumedCalories: 0,
              targetCalories: uncalc.calories,
              consumedProtein: 0,
              targetProtein: uncalc.proteinGrams,
              consumedCarbs: 0,
              targetCarbs: uncalc.carbsGrams,
              consumedFats: 0,
              targetFats: uncalc.fatsGrams,
              hasTargets: uncalc.hasBiometrics,
              onCompleteIntake: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1904 kcal'), findsNothing);
      expect(find.text('Complete Clinical Health Form to calculate daily targets'),
          findsOneWidget);

      const valid = ClinicalIntakeProfile(
        userId: 'u_valid',
        isCompleted: true,
        status: 'submitted',
        gender: 'Female',
        age: 30,
        heightCm: 162,
        weightKg: 60,
        primaryGoals: ['Weight Loss & Caloric Deficit'],
        customGoal: 'Improve sleep',
      );
      expect(valid.hasValidBiometrics, isTrue);
      final calc = MacroTargetSummary.compute(intake: valid);
      expect(calc.hasBiometrics, isTrue);
      expect(calc.calories, greaterThan(0));
      expect(calc.contextSummary, contains('Fat Loss'));
    });

    testWidgets(
        'PrintableDietSheetModal renders actual published meals without mock dishes and FoodCombinationModel skips 0-kcal add-ons',
        (tester) async {
      const zeroAddonCombo = FoodCombinationModel(
        id: 'combo_water_addon',
        comboNumber: 1,
        category: 'breakfast',
        title: 'Warm Water & Soaked Almonds',
        portion: '1 glass + 5 pcs',
        calories: 35,
        proteinGrams: 1.5,
        carbsGrams: 1.0,
        fatsGrams: 3.0,
        fibreGrams: 0.8,
        itemDetails: [
          ComboFoodItem(
            id: 'a1',
            name: 'Warm Water',
            quantity: '1',
            unit: 'glass',
            calories: 0,
            isAddOn: true,
          ),
          ComboFoodItem(
            id: 'a2',
            name: 'Soaked Almonds',
            quantity: '5',
            unit: 'pieces',
            calories: 35,
            proteinGrams: 1.5,
            carbsGrams: 1.0,
            fatsGrams: 3.0,
          ),
        ],
        clinicalTip: '',
        imageAsset: '',
        tags: [],
      );
      final computed = zeroAddonCombo.calculateNutrients(
        unselectedItemIds: const {},
      );
      expect(computed.totalCalories, 35);

      const meals = [
        MealModel(
          mealId: 'm1',
          mealType: 'breakfast',
          name: 'Oats & Berries',
          time: '08:30 AM',
          portion: '1 bowl',
          description: 'Rolled oats with chia',
          calories: 320,
          proteinGrams: 12,
          carbsGrams: 48,
          fatsGrams: 8,
        ),
      ];

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PrintableDietSheetModal(
              patientName: 'Ananya',
              dailyCalories: '1600 kcal',
              dailyProtein: '80 g',
              dietitianName: 'Dr. Kavitha RD',
              meals: meals,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Oats & Berries'), findsOneWidget);
      expect(find.textContaining('Ananya'), findsWidgets);
      expect(find.textContaining('1,450 kcal'), findsNothing);
      expect(find.textContaining('Pumpkin Millet Pasta'), findsNothing);
    });

    testWidgets(
        'MedicalReportItem preserves uploader/patient names and AdminReportsBillingScreen shows Medical Reports tab',
        (tester) async {
      final report = MedicalReportItem(
        id: 'rep_1',
        userId: 'u_p1',
        title: 'HbA1c Lab Panel',
        category: 'Lab Report',
        fileName: 'hba1c.pdf',
        storagePath: 'users/u_p1/reports/hba1c.pdf',
        fileUrl: 'https://example.com/hba1c.pdf',
        uploadedBy: 'user',
        uploadedByName: 'Priya Sharma',
        patientName: 'Priya Sharma',
        status: 'Pending Review',
        createdAt: DateTime(2026, 12, 14),
      );
      final map = report.toMap();
      expect(map['uploadedByName'], 'Priya Sharma');
      expect(map['patientName'], 'Priya Sharma');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserModelProvider.overrideWithValue(
              AsyncValue.data(
                UserModel(
                  uid: 'admin_1',
                  email: 'admin@diet2dine.com',
                  displayName: 'Admin',
                  role: 'super_admin',
                ),
              ),
            ),
            allPatientsProvider.overrideWith((ref) => Stream.value(const [])),
            scopedInvoicesProvider.overrideWith((ref) => Stream.value(const [])),
          ],
          child: const MaterialApp(
            home: Scaffold(body: AdminReportsBillingScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Medical Reports'), findsOneWidget);
    });

    testWidgets(
        'UserProfileSettingsScreen hides Delete Account button for guest mode',
        (tester) async {
      expect(AccountDeletionService.deleteUserStorageFiles, isNotNull);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserModelProvider.overrideWithValue(const AsyncValue.data(null)),
            clinicalIntakeProvider.overrideWith(() => _TestIntakeNotifier()),
          ],
          child: const MaterialApp(home: UserProfileSettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Delete Account & All Data'), findsNothing);
    });

    test('ClinicalRecipeModel shows micronutrients only when admin sets them visible', () {
      const hidden = ClinicalRecipeModel(
        id: 'r_hidden',
        name: 'Spinach Soup',
        category: 'Soups',
        subCategory: '',
        dietType: 'Veg',
        calories: 90,
        protein: 4,
        fat: 2,
        carbs: 14,
        fiber: 3,
        portion: '1 bowl',
        mealSlots: ['dinner'],
        ingredients: ['Spinach'],
        preparationSteps: [],
        tags: [],
        micronutrients: {'Iron (mg)': 3.2},
        showMicronutrients: false,
      );
      expect(hidden.visibleMicronutrientBadges, isEmpty);

      final visible = ClinicalRecipeModel.fromMap({
        'id': 'r_vis',
        'name': 'Spinach Soup',
        'micronutrients': {'Iron (mg)': 3.2, 'Calcium (mg)': 120},
        'showMicronutrients': true,
      }, 'r_vis');
      expect(visible.visibleMicronutrientBadges.length, 2);
      expect(visible.visibleMicronutrientBadges.first.label, 'Iron');
      expect(visible.visibleMicronutrientBadges.first.value, '3.2 mg');
    });

    test('IndianFoodCompositionData scales Chapati 3 pieces differently by Small/Medium/Large size', () {
      final chapati = IndianFoodCompositionData.resolve('Chapati');
      expect(chapati, isNotNull);
      final small = chapati!.calculateFor(
        quantity: 3,
        unit: 'pieces',
        sizeFactor: 0.8,
      );
      final medium = chapati.calculateFor(
        quantity: 3,
        unit: 'pieces',
        sizeFactor: 1.0,
      );
      final large = chapati.calculateFor(
        quantity: 3,
        unit: 'pieces',
        sizeFactor: 1.25,
      );

      expect(small.calories, lessThan(medium.calories));
      expect(medium.calories, lessThan(large.calories));
      expect(small.protein, lessThan(medium.protein));
      expect(medium.protein, lessThan(large.protein));
    });

    testWidgets('PatientAnalyticsInsightsCard ignores Self Food Log diary_ entries and shows No Plan when activePlan is null', (tester) async {
      const patient = UserModel(
        uid: 'p_no_plan',
        displayName: 'Test Patient',
        email: 'patient@example.com',
        role: 'patient',
      );
      final diaryLog = MealLogModel(
        id: '2026-12-15_diary_breakfast',
        userId: 'p_no_plan',
        planId: 'self_food_diary',
        planVersion: 1,
        mealId: 'diary_breakfast',
        mealName: 'Breakfast',
        localDate: '2026-12-15',
        completed: true,
        completedAt: DateTime(2026, 12, 15, 9, 0),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PatientAnalyticsInsightsCard(
                patient: patient,
                activePlan: null,
                todayMealLogs: {'diary_breakfast': diaryLog},
                recentDailyLogs: const [],
                todayWater: null,
                todaySteps: null,
                todaySleep: null,
                weightLogs: const [],
                targetWeightKg: 0,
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

      expect(find.text('No Plan'), findsOneWidget);
      expect(find.text('Awaiting admin plan'), findsOneWidget);
      expect(find.text('1/4 meals'), findsNothing);
    });
  });
}
