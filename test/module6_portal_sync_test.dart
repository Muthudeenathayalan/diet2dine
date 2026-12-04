import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourish/features/admin_dashboard/repositories/admin_portal_repository.dart';
import 'package:nourish/features/auth/controllers/auth_controller.dart';
import 'package:nourish/features/auth/models/user_model.dart';
import 'package:nourish/features/health_trackers/models/health_tracker_models.dart';
import 'package:nourish/features/help_requests/controllers/help_request_controller.dart';
import 'package:nourish/features/help_requests/models/help_request_model.dart';
import 'package:nourish/features/help_requests/presentation/screens/admin_requests_screen.dart';
import 'package:nourish/features/meals/models/meal_log_model.dart';
import 'package:nourish/features/questionnaires/controllers/questionnaire_controller.dart';
import 'package:nourish/features/questionnaires/models/submission_model.dart';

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
}
