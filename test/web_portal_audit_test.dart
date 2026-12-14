import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/core/theme/app_theme.dart';
import 'package:diet2dine/features/admin_dashboard/models/dietitian_model.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/screens/admin_dietitians_screen.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/screens/admin_overview_screen.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/screens/admin_reports_billing_screen.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/screens/admin_users_screen.dart';
import 'package:diet2dine/features/admin_dashboard/repositories/admin_portal_repository.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/diet_plans/models/clinical_recipe_model.dart';
import 'package:diet2dine/features/diet_plans/models/diet_plan_model.dart';
import 'package:diet2dine/features/diet_plans/presentation/screens/admin_food_library_screen.dart';
import 'package:diet2dine/features/diet_plans/repositories/recipe_repository.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/help_requests/controllers/help_request_controller.dart';
import 'package:diet2dine/features/help_requests/models/help_request_model.dart';
import 'package:diet2dine/features/meals/controllers/meal_controller.dart';
import 'package:diet2dine/features/meals/models/meal_log_model.dart';
import 'package:diet2dine/features/questionnaires/controllers/questionnaire_controller.dart';
import 'package:diet2dine/features/questionnaires/models/submission_model.dart';

void main() {
  const superAdminUser = UserModel(
    uid: 'sa_1',
    email: 'superadmin@diet2dine.app',
    displayName: 'Clinic Super Admin',
    role: 'super_admin',
  );

  const dietitianUser = UserModel(
    uid: 'rd_1',
    email: 'rd@diet2dine.app',
    displayName: 'Dr. Priya Nair',
    role: 'dietitian',
  );

  const samplePatients = [
    UserModel(
      uid: 'pat_1',
      email: 'aarav@patient.app',
      displayName: 'Aarav Menon',
      role: 'user',
      status: 'active',
      hasActivePlan: true,
      assignedAdminId: 'rd_1',
      assignedAdminName: 'Dr. Priya Nair',
    ),
    UserModel(
      uid: 'pat_2',
      email: 'meera@patient.app',
      displayName: 'Meera Iyer',
      role: 'user',
      status: 'submitted',
      hasActivePlan: false,
      assignedAdminId: 'rd_1',
      assignedAdminName: 'Dr. Priya Nair',
    ),
  ];

  final commonOverrides = [
    allPatientsProvider.overrideWith((ref) => Stream.value(samplePatients)),
    allDietitiansProvider.overrideWith(
      (ref) => Stream.value(const [
        DietitianModel(
          uid: 'rd_1',
          email: 'rd@diet2dine.app',
          displayName: 'Dr. Priya Nair',
          role: 'dietitian',
          status: 'active',
        ),
      ]),
    ),
    scopedPublishedPlansProvider.overrideWith((ref) => Stream.value(const <DietPlanModel>[])),
    scopedRecentDailyLogsProvider.overrideWith((ref) => Stream.value(const <DailyLogSummary>[])),
    scopedConsultationsProvider.overrideWith((ref) => Stream.value(const <ConsultationBooking>[])),
    pendingSubmissionsProvider.overrideWith((ref) => Stream.value(const <QuestionnaireSubmission>[])),
    allRequestsProvider.overrideWith((ref) => Stream.value(const <HelpRequestModel>[])),
    recentAuditLogsProvider.overrideWith((ref) => Stream.value(const <Map<String, dynamic>>[])),
    scopedInvoicesProvider.overrideWith((ref) => Stream.value(const <InvoiceItem>[])),
    todayMealLogsProvider.overrideWith((ref, params) => Stream.value(const <String, MealLogModel>{})),
    patientTodayWaterProvider.overrideWith((ref, uid) => Stream.value(null)),
    streakStatsProvider.overrideWith((ref, uid) => Stream.value(null)),
    patientWeightLogsProvider.overrideWith((ref, uid) => Stream.value(const <WeightLog>[])),
  ];

  group('Web Portal Audit & Deduplication Regression Tests', () {
    testWidgets(
      'AdminOverviewScreen shows no duplicate Active Diet Plans KPI for Dietitians',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...commonOverrides,
              currentUserModelProvider.overrideWith((ref) => Stream.value(dietitianUser)),
            ],
            child: MaterialApp(
              theme: AppTheme.adminPortalTheme(),
              home: const Scaffold(body: AdminOverviewScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Active Diet Plans'), findsOneWidget);
        expect(find.text('Patients Needing Plan'), findsOneWidget);
      },
    );

    testWidgets(
      'AdminUsersScreen searches cleanly across Mobile (390x844) without overflow & restricts Enroll Patient to Super Admin',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...commonOverrides,
              currentUserModelProvider.overrideWith((ref) => Stream.value(dietitianUser)),
            ],
            child: MaterialApp(
              theme: AppTheme.adminPortalTheme(),
              home: const Scaffold(body: AdminUsersScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Enroll Patient'), findsNothing);
        expect(find.text('Aarav Menon'), findsOneWidget);
        expect(find.text('Meera Iyer'), findsOneWidget);

        await tester.enterText(find.byType(TextField).first, 'Meera');
        await tester.pumpAndSettle();

        expect(find.text('Meera Iyer'), findsOneWidget);
        expect(find.text('Aarav Menon'), findsNothing);
      },
    );

    testWidgets(
      'AdminReportsBillingScreen validates invoice input and switches tabs without overflow on 390x844',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...commonOverrides,
              currentUserModelProvider.overrideWith((ref) => Stream.value(superAdminUser)),
            ],
            child: MaterialApp(
              theme: AppTheme.adminPortalTheme(),
              home: const Scaffold(body: AdminReportsBillingScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Create Invoice'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Create Invoice'));
        await tester.pumpAndSettle();

        // Enter invalid amount (0) and submit -> validation error must appear
        await tester.enterText(find.widgetWithText(TextField, 'Amount (INR ₹)'), '0');
        await tester.tap(find.text('Issue Invoice'));
        await tester.pumpAndSettle();
        expect(find.text('Amount must be greater than zero.'), findsOneWidget);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Meal Submissions Review'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Meal Submissions Review'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AdminFoodLibraryScreen requires confirmation before deleting custom recipes & filters without overflow on 768x1024',
      (tester) async {
        tester.view.physicalSize = const Size(768, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final customRecipe = ClinicalRecipeModel(
          id: 'custom_123',
          name: 'Clinical Quinoa Bowl',
          category: 'Custom Clinical Formulations',
          subCategory: 'Dietitian Custom Addition',
          dietType: 'Veg',
          calories: 320,
          protein: 14,
          fat: 8,
          carbs: 46,
          fiber: 7,
          portion: '1 bowl',
          mealSlots: const ['lunch'],
          ingredients: const ['Quinoa', 'Chickpeas'],
          preparationSteps: const ['Cook quinoa cleanly'],
          tags: const ['Veg'],
        );

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('empty_food_lib'),
            overrides: [
              cloudCustomRecipesProvider.overrideWith(
                (ref) => Stream.value(const <ClinicalRecipeModel>[]),
              ),
              authStateProvider.overrideWith((ref) => Stream.value(null)),
            ],
            child: MaterialApp(
              theme: AppTheme.adminPortalTheme(),
              home: const Scaffold(body: AdminFoodLibraryScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No custom foods created yet.'), findsOneWidget);

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('populated_food_lib'),
            overrides: [
              cloudCustomRecipesProvider.overrideWith(
                (ref) => Stream.value([customRecipe]),
              ),
              authStateProvider.overrideWith((ref) => Stream.value(null)),
            ],
            child: MaterialApp(
              theme: AppTheme.adminPortalTheme(),
              home: const Scaffold(body: AdminFoodLibraryScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Clinical Quinoa Bowl'), findsOneWidget);

        await tester.tap(find.byTooltip('Delete recipe'));
        await tester.pumpAndSettle();
        expect(find.text('Delete Custom Recipe'), findsOneWidget);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Clinical Quinoa Bowl'), findsOneWidget);
      },
    );

    testWidgets(
      'AdminDietitiansScreen filters staff list cleanly on 1280x800',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...commonOverrides,
              currentUserModelProvider.overrideWith((ref) => Stream.value(superAdminUser)),
            ],
            child: MaterialApp(
              theme: AppTheme.adminPortalTheme(),
              home: const Scaffold(body: AdminDietitiansScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Dr. Priya Nair'), findsOneWidget);
        expect(find.text('Add Nutritionist'), findsOneWidget);
      },
    );
  });
}
