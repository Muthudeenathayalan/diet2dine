import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourish/core/firebase/firebase_config.dart';
import 'package:nourish/core/widgets/dietitian_care_card.dart';
import 'package:nourish/features/auth/controllers/auth_controller.dart';
import 'package:nourish/features/auth/models/user_model.dart';
import 'package:nourish/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:nourish/features/diet_plans/models/diet_plan_model.dart';
import 'package:nourish/features/diet_plans/models/meal_combo_models.dart';
import 'package:nourish/features/diet_plans/models/meal_combo_template_model.dart';
import 'package:nourish/features/diet_plans/models/meal_schedule_slot.dart';
import 'package:nourish/features/diet_plans/services/clinical_document_parser_service.dart';
import 'package:nourish/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:nourish/features/health_trackers/models/health_tracker_models.dart';
import 'package:nourish/features/health_trackers/presentation/screens/consult_nutritionist_screen.dart';
import 'package:nourish/features/help_requests/controllers/help_request_controller.dart';
import 'package:nourish/features/help_requests/models/help_request_model.dart';
import 'package:nourish/features/help_requests/presentation/screens/user_get_help_screen.dart';
import 'package:nourish/features/meals/controllers/meal_controller.dart';
import 'package:nourish/features/meals/models/food_combination_model.dart';
import 'package:nourish/features/meals/models/meal_log_model.dart';
import 'package:nourish/features/meals/models/meal_tracking_date_policy.dart';
import 'package:nourish/features/meals/models/streak_stats_model.dart';
import 'package:nourish/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:nourish/features/questionnaires/models/clinical_intake_profile.dart';
import 'package:nourish/features/user_dashboard/presentation/screens/user_care_hub_screen.dart';
import 'package:nourish/features/user_dashboard/presentation/screens/user_today_screen.dart';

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

    test('Spark guardrails default Cloud Functions and Storage to disabled', () {
      expect(FirebaseConfig.hasCloudFunctions, isFalse);
      expect(FirebaseConfig.hasStorage, isFalse);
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

      expect(find.text('Requests & Messages'), findsOneWidget);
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
      expect(
        find.text(
          'Your meals will be assigned soon. Until then, you can track your own food log.',
        ),
        findsOneWidget,
      );
      expect(find.text('Clinical Intake Approved by Nutritionist'), findsNothing);
      expect(find.text('INTAKE APPROVED BY NUTRITIONIST'), findsNothing);
      // SKS Habits, Bedtime Reminder, and one-button Quick Hydration live on Home
      expect(find.textContaining('Warm water in morning'), findsOneWidget);
      expect(find.textContaining('+1 Glass (0/8)'), findsOneWidget);
      // Weekly Grocery is hidden when meals are not assigned yet
      expect(find.text('Weekly Grocery & Supplies'), findsNothing);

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
  });
}
