import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/core/theme/admin_colors.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_theme.dart';
import 'package:diet2dine/features/admin_dashboard/models/dietitian_model.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/screens/admin_main_scaffold.dart';
import 'package:diet2dine/features/admin_dashboard/repositories/admin_portal_repository.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/diet_plans/models/diet_plan_model.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/help_requests/controllers/help_request_controller.dart';
import 'package:diet2dine/features/help_requests/models/help_request_model.dart';
import 'package:diet2dine/features/help_requests/presentation/screens/admin_requests_screen.dart';
import 'package:diet2dine/features/meals/models/meal_log_model.dart';
import 'package:diet2dine/features/questionnaires/controllers/questionnaire_controller.dart';
import 'package:diet2dine/features/questionnaires/models/submission_model.dart';

void main() {
  group('Portal Communications, Meal Review, Workouts & Billing (Module 6)', () {
    test('HelpRequestModel parses read/unread flags and metadata', () {
      final model = HelpRequestModel.fromMap({
        'userId': 'u1',
        'userName': 'Patient One',
        'userEmail': 'p1@test.com',
        'subject': 'Swap rice for millet',
        'message': 'Can I have millet khichdi tonight?',
        'status': 'open',
        'unreadByAdmin': true,
        'unreadByPatient': false,
      }, 'req_1');

      expect(model.unreadByAdmin, isTrue);
      expect(model.unreadByPatient, isFalse);
      expect(model.status, 'open');
      expect(model.toMap()['unreadByAdmin'], isTrue);
    });

    test('MealLogModel preserves photoUrl, patientNote, reviewed, and dietitianFeedback', () {
      final log = MealLogModel.fromMap({
        'userId': 'u1',
        'planId': 'plan_u1_v2',
        'planVersion': 2,
        'mealId': 'lunch',
        'mealName': 'Moong Dal Bowl',
        'localDate': '2026-12-05',
        'completed': true,
        'photoUrl': 'https://example.com/meal.jpg',
        'patientNote': 'Light ghee only',
        'reviewed': true,
        'dietitianFeedback': 'Great portion balance!',
        'reviewedBy': 'rd_1',
      }, '2026-12-05_lunch');

      expect(log.photoUrl, 'https://example.com/meal.jpg');
      expect(log.patientNote, 'Light ghee only');
      expect(log.reviewed, isTrue);
      expect(log.dietitianFeedback, 'Great portion balance!');
      expect(log.reviewedBy, 'rd_1');
    });

    test('WorkoutLogEntry serializes completed state properly', () {
      final entry = WorkoutLogEntry(
        id: 'w1',
        userId: 'u1',
        workoutId: 'w2',
        title: 'Brisk Indoor Walking',
        duration: '15 Mins',
        intensity: 'Moderate',
        date: '2026-12-05',
        completed: true,
        timestamp: DateTime(2026, 12, 5),
      );
      final map = entry.toMap();
      expect(map['workoutId'], 'w2');
      expect(map['completed'], isTrue);
      expect(map['duration'], '15 Mins');
    });

    testWidgets(
      'AdminRequestsScreen switches cleanly between Messages, Consultations, and Intake Reviews',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              allRequestsProvider.overrideWith(
                (ref) => Stream.value(const <HelpRequestModel>[]),
              ),
              scopedConsultationsProvider.overrideWith(
                (ref) => Stream.value(const <ConsultationBooking>[]),
              ),
              pendingSubmissionsProvider.overrideWith(
                (ref) => Stream.value(const <QuestionnaireSubmission>[]),
              ),
              allPatientsProvider.overrideWith(
                (ref) => Stream.value(const <UserModel>[]),
              ),
              currentUserModelProvider.overrideWith(
                (ref) => Stream.value(
                  const UserModel(
                    uid: 'sa_1',
                    email: 'sa@clinic.com',
                    displayName: 'Clinic Lead',
                    role: 'super_admin',
                  ),
                ),
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: AdminRequestsScreen())),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Messages & Help'), findsOneWidget);
        expect(find.text('Consultations'), findsOneWidget);
        expect(find.text('Intake Reviews'), findsOneWidget);

        await tester.tap(find.text('Consultations'));
        await tester.pumpAndSettle();
        expect(find.text('No consultation requests booked yet.'), findsOneWidget);

        await tester.tap(find.text('Intake Reviews'));
        await tester.pumpAndSettle();
        expect(
          find.text('All clinical intakes and questionnaires are up to date.'),
          findsOneWidget,
        );
      },
    );
  });

  group('Regression Tests: Intake Isolation & Cross-Account Protection', () {
    test('New patient profile defaults to pending_approval without active plan', () {
      const p1 = UserModel(
        uid: 'new_user_1',
        email: 'new1@test.com',
        displayName: 'New Patient',
        role: 'user',
        status: 'pending_approval',
        hasActivePlan: false,
      );
      expect(p1.hasActivePlan, isFalse);
      expect(p1.hasPendingApproval, isTrue);
      expect(p1.dietitianApproved, isFalse);
    });

    for (final entry in <String, Size>{
      'Desktop (1280x800)': const Size(1280, 800),
      'Tablet (768x1024)': const Size(768, 1024),
      'Mobile (390x844)': const Size(390, 844),
    }.entries) {
      testWidgets('AdminMainScaffold renders cleanly on ${entry.key} without overflow and scopes Dietitian nav',
          (tester) async {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final isDesktop = entry.value.width >= 860;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              allPatientsProvider.overrideWith((ref) => Stream.value(const <UserModel>[])),
              allDietitiansProvider.overrideWith((ref) => Stream.value(const <DietitianModel>[])),
              scopedPublishedPlansProvider.overrideWith((ref) => Stream.value(const <DietPlanModel>[])),
              scopedRecentDailyLogsProvider.overrideWith((ref) => Stream.value(const <DailyLogSummary>[])),
              scopedConsultationsProvider.overrideWith((ref) => Stream.value(const <ConsultationBooking>[])),
              pendingSubmissionsProvider.overrideWith((ref) => Stream.value(const <QuestionnaireSubmission>[])),
              allRequestsProvider.overrideWith((ref) => Stream.value(const <HelpRequestModel>[])),
              recentAuditLogsProvider.overrideWith((ref) => Stream.value(const <Map<String, dynamic>>[])),
              currentUserModelProvider.overrideWith(
                (ref) => Stream.value(
                  const UserModel(
                    uid: 'rd_1',
                    email: 'rd@clinic.com',
                    displayName: 'Dr. Ananya RD',
                    role: 'dietitian',
                  ),
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.adminPortalTheme(),
              home: const AdminMainScaffold(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        expect(scaffold.backgroundColor, AdminColors.background);
        expect(find.text('diet2dine'), findsOneWidget);
        if (entry.value.width >= 1040) {
          expect(find.text('Nutritionist Workspace'), findsOneWidget);
        }
        if (isDesktop) {
          expect(find.text('Nutritionists'), findsNothing);
          expect(find.text('Overview'), findsWidgets);
        }
      });
    }

    test('Admin Portal uses Sage & Botanical Olive while Mobile retains Warm Cream palette', () {
      final adminTheme = AppTheme.adminPortalTheme();
      final mobileTheme = AppTheme.lightTheme();

      expect(adminTheme.scaffoldBackgroundColor, const Color(0xFFF3F6F2));
      expect(adminTheme.cardTheme.color, const Color(0xFFFFFFFF));
      expect(adminTheme.colorScheme.primary, const Color(0xFF3B6E52));
      expect(adminTheme.colorScheme.secondary, const Color(0xFFDCE8DC));
      expect(adminTheme.colorScheme.tertiary, const Color(0xFFE9E0D2));
      expect(adminTheme.colorScheme.onSurface, const Color(0xFF243129));

      expect(mobileTheme.scaffoldBackgroundColor, AppColors.backgroundLight);
      expect(mobileTheme.colorScheme.primary, AppColors.primaryLight);
    });
  });
}
