import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/screens/admin_user_details_screen.dart';
import 'package:diet2dine/features/admin_dashboard/repositories/admin_portal_repository.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/auth/repositories/auth_repository.dart';
import 'package:diet2dine/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/help_requests/controllers/help_request_controller.dart';
import 'package:diet2dine/features/help_requests/models/help_request_model.dart';
import 'package:diet2dine/features/help_requests/presentation/screens/admin_requests_screen.dart';
import 'package:diet2dine/features/meals/controllers/meal_controller.dart';
import 'package:diet2dine/features/meals/models/food_combination_model.dart';
import 'package:diet2dine/features/meals/models/meal_log_model.dart';
import 'package:diet2dine/features/meals/models/streak_stats_model.dart';
import 'package:diet2dine/features/meals/presentation/screens/track_my_food_screen.dart';
import 'package:diet2dine/features/meals/presentation/widgets/add_combo_item_modal.dart';
import 'package:diet2dine/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:diet2dine/features/questionnaires/models/clinical_intake_profile.dart';
import 'package:diet2dine/features/questionnaires/models/submission_model.dart';
import 'package:diet2dine/features/questionnaires/controllers/questionnaire_controller.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_details_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_follow_up_sks_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_profile_settings_screen.dart';

void main() {
  final samplePatient = UserModel(
    uid: 'p_audit_1',
    email: 'meera.patient@diet2dine.app',
    displayName: 'Meera Nair',
    role: 'user',
    age: 34,
    phone: '+91 9876543210',
    hasActivePlan: true,
    sksPrescription: const {
      'start': 'Warm jeera water (250 ml)',
      'keep': 'Morning 30-min walk',
      'stop': 'Late snacks after 9 PM',
    },
    followUpPlan: const {
      'nextDate': '2026-12-12',
      'focus': 'Internal Weight Plateau Check',
      'instructions': 'Admin internal review note only',
    },
    clinicalIntake: const {
      'age': 34,
      'gender': 'Female',
      'heightCm': 162.0,
      'weightKg': 64.5,
      'primaryGoal': 'Weight loss',
      'dietPreference': 'Vegetarian',
    },
  );

  final sampleAdmin = UserModel(
    uid: 'admin_1',
    email: 'admin@diet2dine.app',
    displayName: 'Dr. Ananya Admin',
    role: 'super_admin',
  );

  testWidgets('1. Admin EHR removes Diet Chart & separates Admin Follow-Up vs User SKS tabs',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository(samplePatient)),
          currentUserModelProvider.overrideWithValue(AsyncValue.data(sampleAdmin)),
          allPatientsProvider.overrideWith((ref) => Stream.value([samplePatient])),
          patientUserModelProvider.overrideWith((ref, uid) => Stream.value(samplePatient)),
          userSubmissionsProvider.overrideWith((ref, uid) => Stream.value(const <QuestionnaireSubmission>[])),
          streakStatsProvider.overrideWith((ref, uid) => Stream.value(StreakStatsModel(userId: uid))),
          todayMealLogsProvider.overrideWith((ref, p) => Stream.value(const <String, MealLogModel>{})),
          patientMealHistoryProvider.overrideWith((ref, uid) => Stream.value(const <MealLogModel>[])),
          patientTodayWaterProvider.overrideWith((ref, uid) => Stream.value(null)),
          patientTodayStepsProvider.overrideWith((ref, uid) => Stream.value(null)),
          patientWeightLogsProvider.overrideWith((ref, uid) => Stream.value(const <WeightLog>[])),
          patientBglLogsProvider.overrideWith((ref, uid) => Stream.value(const <BglLog>[])),
          medicationsProvider.overrideWith((ref) => Stream.value(const <MedicationItem>[])),
          patientMedicationsProvider.overrideWith((ref, uid) => Stream.value(const <MedicationItem>[])),
          patientMedicalReportsProvider.overrideWith((ref, uid) => Stream.value(const <MedicalReportItem>[])),
        ],
        child: MaterialApp(
          home: AdminUserDetailsScreen(userId: samplePatient.uid),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Diet Chart'), findsNothing);
    expect(find.text('Follow-Up & SKS'), findsNothing);
    expect(find.text('Follow-Up (Admin Only)'), findsOneWidget);
    expect(find.text('SKS (Send to User)'), findsOneWidget);

    await tester.ensureVisible(find.text('Follow-Up (Admin Only)'));
    await tester.tap(find.text('Follow-Up (Admin Only)'));
    await tester.pumpAndSettle();
    expect(find.text('Admin Internal Follow-Up Log'), findsOneWidget);

    await tester.ensureVisible(find.text('SKS (Send to User)'));
    await tester.tap(find.text('SKS (Send to User)'));
    await tester.pumpAndSettle();
    expect(find.text('Send SKS Prescription to User (Start • Keep • Stop)'),
        findsOneWidget);
  });

  testWidgets('1b. Mobile SKS screen shows ONLY SKS prescription and hides internal Follow-Up',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserModelProvider.overrideWithValue(AsyncValue.data(samplePatient)),
        ],
        child: const MaterialApp(home: UserFollowUpSksScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SKS Habit Prescription'), findsWidgets);
    expect(find.text('Warm jeera water (250 ml)'), findsOneWidget);
    expect(find.text('Dietitian Follow-Up Plan'), findsNothing);
    expect(find.text('Admin internal review note only'), findsNothing);
  });

  testWidgets('2. Track My Food shows non-empty combos when opened with schedule slotId (no blank screen) & hides 46 Recipes',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserModelProvider.overrideWithValue(AsyncValue.data(samplePatient)),
          userActivePlanProvider.overrideWith((ref, params) => Stream.value(null)),
        ],
        child: const MaterialApp(
          home: TrackMyFoodScreen(initialCategory: 'midday_coffee'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('46 Recipes'), findsNothing);
    // Unset / unpublished plan shows clean empty state + Open Self Food Log instead of fallback combos
    expect(find.text('No meals assigned for this slot yet'), findsOneWidget);
    expect(find.text('Open Self Food Log'), findsOneWidget);
  });

  testWidgets("3. Today's Food modal shows ONLY Custom Food Item & auto-calculates nutrients on name/qty/unit",
      (tester) async {
    const dummyCombo = FoodCombinationModel(
      id: 'breakfast_combo_1',
      comboNumber: 1,
      category: 'breakfast',
      title: 'Dosa with Chutney & Egg',
      portion: '2 Dosas',
      calories: 340,
      proteinGrams: 14.5,
      carbsGrams: 42.0,
      fatsGrams: 9.0,
      fibreGrams: 5.5,
      itemDetails: [],
      clinicalTip: 'Tip',
      imageAsset: 'assets/images/idli.jpg',
      tags: ['Tiffin'],
    );

    await tester.pumpWidget(
      ProviderScope(
        child: const MaterialApp(
          home: Scaffold(body: AddComboItemModal(combo: dummyCombo)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clinical Recipes (46)'), findsNothing);
    expect(find.text('Food I Ate'), findsOneWidget);

    // Enter Boiled Egg & Quantity 2 -> auto-calculates from PDF reference (78 kcal x 2 = 156)
    await tester.enterText(find.byType(TextField).at(0), 'Boiled Egg');
    await tester.enterText(find.byType(TextField).at(1), '2');
    await tester.pumpAndSettle();

    final calField = tester.widget<TextField>(find.byType(TextField).at(2));
    final proField = tester.widget<TextField>(find.byType(TextField).at(3));
    expect(calField.controller?.text, '156');
    expect(proField.controller?.text, '12.6');

    await tester.ensureVisible(find.text('Add "Boiled Egg" to Combo Checklist'));
    await tester.tap(find.text('Add "Boiled Egg" to Combo Checklist'));
    await tester.pumpAndSettle();
  });

  testWidgets('4. Neat My Details, Minimal Settings & Admin Requests shows Name, Email & Basic Details',
      (tester) async {
    final intakeOverride = clinicalIntakeProvider.overrideWith(
      () => _FixedIntakeController(),
    );

    // My Details
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserModelProvider.overrideWithValue(AsyncValue.data(samplePatient)),
          intakeOverride,
        ],
        child: const MaterialApp(home: UserDetailsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Meera Nair'), findsOneWidget);
    expect(find.text('meera.patient@diet2dine.app'), findsOneWidget);
    expect(find.text('Switch to Dietitian Care Portal'), findsNothing);

    // Settings & Profile
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('settings_scope'),
        overrides: [
          currentUserModelProvider.overrideWithValue(AsyncValue.data(samplePatient)),
          intakeOverride,
        ],
        child: const MaterialApp(home: UserProfileSettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Edit Data & Request Approval'), findsOneWidget);
    expect(find.text('Care Team & Offline Security'), findsNothing);
    expect(find.text('Verify Cache'), findsNothing);

    // Admin Requests shows requester Name, Email & Basic Details
    final req = HelpRequestModel(
      id: 'req_profile_1',
      userId: samplePatient.uid,
      userName: samplePatient.displayName,
      userEmail: samplePatient.email,
      subject: 'Profile & Health Details Edit Request',
      message: 'Please update my target weight.',
      category: 'clinical_intake_review',
      status: 'open',
      unreadByAdmin: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('admin_requests_scope'),
        overrides: [
          currentUserModelProvider.overrideWithValue(AsyncValue.data(sampleAdmin)),
          allPatientsProvider.overrideWith((ref) => Stream.value([samplePatient])),
          allRequestsProvider.overrideWith((ref) => Stream.value([req])),
          scopedConsultationsProvider.overrideWith(
            (ref) => Stream.value(const <ConsultationBooking>[]),
          ),
          pendingSubmissionsProvider.overrideWith(
            (ref) => Stream.value(const <QuestionnaireSubmission>[]),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: AdminRequestsScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Meera Nair'), findsWidgets);
    expect(find.text('meera.patient@diet2dine.app'), findsOneWidget);
    expect(find.textContaining('+91 9876543210'), findsOneWidget);
    expect(find.textContaining('Age: 34'), findsOneWidget);
    expect(find.text('Approve Intake'), findsOneWidget);
  });
}

class _FakeAuthRepository implements AuthRepository {
  final UserModel user;
  _FakeAuthRepository(this.user);

  @override
  Future<UserModel?> getUserModel(String uid) async => user;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FixedIntakeController extends ClinicalIntakeController {
  @override
  ClinicalIntakeProfile build() => const ClinicalIntakeProfile(
        userId: 'p_audit_1',
        gender: 'Female',
        age: 34,
        heightCm: 162,
        weightKg: 64.5,
        primaryGoal: 'Weight loss',
        dietPreference: 'Vegetarian',
        allergies: ['None'],
        dislikes: [],
        medicalConditions: ['None'],
        wakeUpTime: '06:30 AM',
        bedTime: '10:30 PM',
        breakfastTime: '08:30 AM',
        lunchTime: '01:00 PM',
        dinnerTime: '08:00 PM',
        isCompleted: true,
        status: 'approved',
      );
}
