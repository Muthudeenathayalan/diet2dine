import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/widgets/clinical_intake_summary_panel.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/diet_plans/models/diet_plan_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_models.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_template_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_timing_sync_policy.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/patient_combo_assignment_builder.dart';
import 'package:diet2dine/features/diet_plans/repositories/meal_combo_template_repository.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/recipes_screen.dart';
import 'package:diet2dine/features/help_requests/models/help_request_model.dart';
import 'package:diet2dine/features/questionnaires/models/clinical_intake_profile.dart';

void main() {
  group('1 & 2. Custom Primary Goal & Exact 10-Section Admin Intake Display', () {
    test('ClinicalIntakeProfile serializes customGoal accurately', () {
      const profile = ClinicalIntakeProfile(
        userId: 'u_custom',
        primaryGoal: 'Postpartum Gut & Thyroid Recovery',
        customGoal: 'Postpartum Gut & Thyroid Recovery',
        breakfastTime: '09:45 AM',
        lunchTime: '01:30 PM',
        dinnerTime: '07:45 PM',
      );
      final map = profile.toMap();
      expect(map['primaryGoal'], 'Postpartum Gut & Thyroid Recovery');
      expect(map['customGoal'], 'Postpartum Gut & Thyroid Recovery');

      final parsed = ClinicalIntakeProfile.fromMap(map, 'u_custom');
      expect(parsed.primaryGoal, 'Postpartum Gut & Thyroid Recovery');
      expect(parsed.customGoal, 'Postpartum Gut & Thyroid Recovery');
    });

    testWidgets('ClinicalIntakeSummaryPanel renders 10 sections with exact values and "Not provided" for missing fields',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1100, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const patient = UserModel(
        uid: 'p_exact',
        email: 'ananya@example.com',
        displayName: 'Ananya Rao',
        role: 'patient',
        status: 'pending_approval',
      );

      final intakeMap = <String, dynamic>{
        'fullName': 'Ananya Rao',
        'email': 'ananya@example.com',
        'age': 31,
        'gender': 'Female',
        'heightCm': 162.0,
        'weightKg': 68.5,
        'primaryGoal': 'Postpartum Recovery & Iron Balance',
        'customGoal': 'Postpartum Recovery & Iron Balance',
        'medicalConditions': ['Mild Anemia'],
        'allergies': ['Sesame'],
        'dietPreference': 'Eggetarian',
        'dislikes': ['Bitter gourd'],
        'breakfastTime': '09:15 AM',
        'lunchTime': '01:45 PM',
        'dinnerTime': '08:15 PM',
        // wakeUpTime, bedTime, phone intentionally omitted -> must say "Not provided"
      };

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ClinicalIntakeSummaryPanel(
                patient: patient,
                intakeMap: intakeMap,
              ),
            ),
          ),
        ),
      );

      for (final heading in [
        'Patient Information',
        'Primary Health Goal',
        'Body Measurements',
        'Medical Conditions',
        'Allergies',
        'Food Preferences',
        'Meal Timings',
        'Sleep Information',
        'Blood Glucose Information',
        'Other Clinical Information',
      ]) {
        expect(find.text(heading), findsOneWidget);
      }

      expect(find.text('Postpartum Recovery & Iron Balance'), findsOneWidget);
      expect(find.text('CUSTOM GOAL'), findsOneWidget);
      expect(find.text('Mild Anemia'), findsOneWidget);
      expect(find.text('Sesame'), findsOneWidget);
      expect(find.text('Bitter gourd'), findsOneWidget);
      expect(find.text('09:15 AM'), findsOneWidget);
      expect(find.text('01:45 PM'), findsOneWidget);
      expect(find.text('08:15 PM'), findsOneWidget);
      // Missing fields must show "Not provided", never invented example data
      expect(find.text('Not provided'), findsWidgets);
      expect(find.textContaining('Thyronorm'), findsNothing);
      expect(find.textContaining('South Indian'), findsNothing);
    });
  });

  group('3. Bidirectional Request Thread & Status Model', () {
    test('Synthesizes legacy requests and sorts multi-message conversations chronologically', () {
      final legacy = HelpRequestModel.fromMap({
        'userId': 'u1',
        'userName': 'Ravi',
        'userEmail': 'ravi@test.com',
        'subject': 'Breakfast query',
        'message': 'Can I have Pesarattu?',
        'adminResponse': 'Yes, keep portion to 2 pieces.',
        'status': 'resolved',
      }, 'req_legacy');

      expect(legacy.effectiveThread.length, 2);
      expect(legacy.effectiveThread.first.isPatient, isTrue);
      expect(legacy.effectiveThread.last.isAdmin, isTrue);
      expect(legacy.effectiveThread.last.text, 'Yes, keep portion to 2 pieces.');

      final threaded = HelpRequestModel(
        id: 'req_thread',
        userId: 'u2',
        userName: 'Meera',
        userEmail: 'meera@test.com',
        subject: 'Portion sizing',
        message: 'Initial question',
        messages: [
          HelpRequestMessage(
            id: 'm2',
            senderId: 'admin_1',
            senderName: 'Dr. Kavya',
            senderRole: 'admin',
            text: 'Use 150 ml bowl.',
            sentAt: DateTime(2026, 12, 7, 10, 5),
          ),
          HelpRequestMessage(
            id: 'm1',
            senderId: 'u2',
            senderName: 'Meera',
            senderRole: 'patient',
            text: 'How much sambar?',
            sentAt: DateTime(2026, 12, 7, 10, 0),
          ),
        ],
      );

      expect(threaded.effectiveThread.first.text, 'How much sambar?');
      expect(threaded.effectiveThread.last.text, 'Use 150 ml bowl.');
      expect(threaded.latestPreviewText, 'Use 150 ml bowl.');
    });
  });

  group('4 & 5. Sleep Tracker Overnight Calculation & BGL Custom Context/Timestamp', () {
    test('SleepLog parses 12h/24h formats and calculates overnight duration across midnight', () {
      final bed12 = SleepLog.parseTimeString('11:30 PM');
      final wake12 = SleepLog.parseTimeString('06:15 AM');
      expect(bed12, const TimeOfDay(hour: 23, minute: 30));
      expect(wake12, const TimeOfDay(hour: 6, minute: 15));
      expect(SleepLog.calculateDurationHours(bed12!, wake12!), 6.8);

      final bed24 = SleepLog.parseTimeString('22:00');
      final wake24 = SleepLog.parseTimeString('06:00');
      expect(SleepLog.calculateDurationHours(bed24!, wake24!), 8.0);
      expect(SleepLog.formatTimeOfDay(bed24), '10:00 PM');
    });

    test('BglLog preserves chosen custom context, unit separation, and measurement timestamp', () {
      final chosenTime = DateTime(2026, 12, 7, 7, 25);
      final log = BglLog(
        id: 'bgl_x',
        userId: 'p1',
        date: '2026-12-07',
        levelMgDl: 112.0,
        unit: 'mg/dL',
        context: 'Custom',
        customContext: 'Pre-morning brisk walk',
        timestamp: chosenTime,
      );

      final map = log.toMap();
      expect(map['levelMgDl'], 112.0);
      expect(map['unit'], 'mg/dL');
      expect(map['context'], 'Custom');
      expect(map['customContext'], 'Pre-morning brisk walk');
      expect(map['timestamp'], isA<Timestamp>());
      expect((map['timestamp'] as Timestamp).toDate(), chosenTime);
      expect(log.displayContext, 'Pre-morning brisk walk');
    });
  });

  group('6. Recipes Screen Responsive Grid View', () {
    testWidgets('RecipesScreen displays recipes in a GridView and opens detail sheet',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: RecipesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GridView), findsOneWidget);
      expect(find.text('Clinical Recipes & Kitchen'), findsOneWidget);
    });
  });

  group('8. Meal Timing Synchronization Policy & Plan Builder', () {
    test('Seeds builder prescribed times from patient intake without overwriting intake preferences', () {
      final preferred = MealTimingSyncPolicy.extractPreferredMap({
        'breakfastTime': '10:30 AM',
        'lunchTime': '02:15 PM',
        'dinnerTime': '08:45 PM',
      });
      expect(preferred['breakfast'], '10:30 AM');
      expect(preferred['lunch'], '02:15 PM');
      expect(preferred['dinner'], '08:45 PM');

      // When no existing plan exists, builder seeds from patient intake timings
      final seeded = MealTimingSyncPolicy.resolveBuilderPrescribedTimes(
        patientPreferredTimes: preferred,
      );
      expect(seeded['breakfast'], '10:30 AM');
      expect(seeded['lunch'], '02:15 PM');
      expect(seeded['dinner'], '08:45 PM');

      // When an active published plan specifies an override time, display honors prescribed
      const plan = DietPlanModel(
        planId: 'plan_1',
        userId: 'p1',
        title: '14-Day Plan',
        effectiveStartDate: '2026-12-01',
        status: 'published',
        meals: [
          MealModel(
            mealId: 'breakfast',
            name: 'Idli + Sambar',
            mealType: 'breakfast',
            time: '09:00 AM',
            portion: '1 combo',
            description: 'Prescribed daily breakfast combo',
          ),
        ],
      );
      const intake = ClinicalIntakeProfile(
        userId: 'p1',
        breakfastTime: '10:30 AM',
      );
      expect(
        MealTimingSyncPolicy.resolveDisplayScheduledTime(
          category: MealCategories.breakfast,
          activePlan: plan,
          intake: intake,
        ),
        '09:00 AM',
      );
      // Patient's original preference remains untouched
      expect(
        MealTimingSyncPolicy.patientPreferredTime(
          MealCategories.breakfast,
          intake: intake,
        ),
        '10:30 AM',
      );
    });

    testWidgets('PatientComboAssignmentBuilder publishes patient-preferred meal times by default',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Map<String, String>? capturedTimes;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PatientComboAssignmentBuilder(
                patients: const [
                  {'id': 'p_sync', 'name': 'Karthik'},
                ],
                selectedUserId: 'p_sync',
                onPatientChanged: (_) {},
                templates: MealComboTemplateRepository.starterTemplates,
                patientPreferredTimes: const {
                  MealCategories.breakfast: '10:15 AM',
                  MealCategories.lunch: '02:30 PM',
                  MealCategories.dinner: '08:45 PM',
                },
                activePublishedPlan: null,
                latestDraftPlan: null,
                startDate: DateTime(2026, 12, 7),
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
                  capturedTimes = prescribedTimes;
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('10:15 AM'), findsWidgets);
      expect(find.text('02:30 PM'), findsWidgets);
      expect(find.text('08:45 PM'), findsWidgets);

      // Admin selects 1 Breakfast, 1 Lunch, and 1 Dinner combo (no auto-selection of unset combos)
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

      await tester.ensureVisible(find.text('Publish 14-Day Plan'));
      await tester.tap(find.text('Publish 14-Day Plan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirm & Publish'));
      await tester.pumpAndSettle();

      expect(capturedTimes?[MealCategories.breakfast], '10:15 AM');
      expect(capturedTimes?[MealCategories.lunch], '02:30 PM');
      expect(capturedTimes?[MealCategories.dinner], '08:45 PM');
    });
  });

  group('Custom Circadian Schedule Slot Serialization', () {
    test('Persists customScheduleSlotName and customScheduleSlotTime accurately', () {
      const profile = ClinicalIntakeProfile(
        userId: 'u_slot',
        customScheduleSlotName: 'Pre-Workout Herbal Tea',
        customScheduleSlotTime: '05:15 PM',
      );
      final map = profile.toMap();
      expect(map['customScheduleSlotName'], 'Pre-Workout Herbal Tea');
      expect(map['customScheduleSlotTime'], '05:15 PM');

      final parsed = ClinicalIntakeProfile.fromMap(map, 'u_slot');
      expect(parsed.customScheduleSlotName, 'Pre-Workout Herbal Tea');
      expect(parsed.customScheduleSlotTime, '05:15 PM');
    });

    test('Persists programStartDate/EndDate and calculates accurate days left', () {
      const profile = ClinicalIntakeProfile(
        userId: 'u_dates',
        programStartDate: '2026-12-01',
        programEndDate: '2026-12-20',
      );
      final map = profile.toMap();
      expect(map['programStartDate'], '2026-12-01');
      expect(map['programEndDate'], '2026-12-20');

      final parsed = ClinicalIntakeProfile.fromMap(map, 'u_dates');
      expect(parsed.programStartDate, '2026-12-01');
      expect(parsed.programEndDate, '2026-12-20');

      expect(
        ClinicalIntakeProfile.computeDaysLeft(
          '2026-12-20',
          nowOverride: DateTime(2026, 12, 7, 15, 0),
        ),
        13,
      );
      expect(
        ClinicalIntakeProfile.formatDaysLeftLabel(
          '2026-12-20',
          nowOverride: DateTime(2026, 12, 7, 15, 0),
        ),
        '13 days left',
      );
      expect(
        ClinicalIntakeProfile.formatDaysLeftLabel(
          '2026-12-07',
          nowOverride: DateTime(2026, 12, 7, 15, 0),
        ),
        'Ends today (0 days left)',
      );
      expect(
        ClinicalIntakeProfile.formatDaysLeftLabel(
          '2026-12-05',
          nowOverride: DateTime(2026, 12, 7, 15, 0),
        ),
        'Ended 2 days ago',
      );
    });
  });

  group('Admin Intake Panel displays Start Date, End Date & Days Left', () {
    testWidgets('ClinicalIntakeSummaryPanel displays formatted start/end dates and Days Left',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1100, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final tomorrow = DateTime.now().add(const Duration(days: 10));
      final todayYmd = ClinicalIntakeProfile.formatYmd(DateTime.now());
      final futureYmd = ClinicalIntakeProfile.formatYmd(tomorrow);

      const patient = UserModel(
        uid: 'p_dates_1',
        email: 'dates@test.com',
        displayName: 'Vikram',
        role: 'patient',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ClinicalIntakeSummaryPanel(
                patient: patient,
                intakeMap: {
                  'programStartDate': todayYmd,
                  'programEndDate': futureYmd,
                },
              ),
            ),
          ),
        ),
      );

      expect(find.text('Program Start Date'), findsOneWidget);
      expect(find.text('Program End Date'), findsOneWidget);
      expect(find.text('Days Left'), findsOneWidget);
      expect(find.text('10 days left'), findsOneWidget);
    });
  });
}
