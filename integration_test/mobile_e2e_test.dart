import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:diet2dine/core/firebase/firebase_config.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_theme.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/auth/presentation/screens/login_screen.dart';
import 'package:diet2dine/features/auth/presentation/screens/register_screen.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/bgl_tracker_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/consult_nutritionist_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/medications_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/recipes_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/sleep_tracker_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/step_tracker_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/water_tracker_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/weight_tracker_screen.dart';
import 'package:diet2dine/features/health_trackers/presentation/screens/workouts_screen.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';
import 'package:diet2dine/features/help_requests/controllers/help_request_controller.dart';
import 'package:diet2dine/features/help_requests/models/help_request_model.dart';
import 'package:diet2dine/features/help_requests/presentation/screens/user_get_help_screen.dart';
import 'package:diet2dine/features/questionnaires/presentation/screens/mandatory_intake_screen.dart';
import 'package:diet2dine/features/splash/presentation/screens/splash_screen.dart';
import 'package:diet2dine/features/user_dashboard/presentation/screens/user_follow_up_sks_screen.dart';
import 'package:diet2dine/main.dart';

class _InMemoryFakeHealthRepo extends HealthTrackerRepository {
  double? lastUpdatedWeight;

  _InMemoryFakeHealthRepo() : super(FirebaseConfig.firestore);

  @override
  Future<void> updateWeightLog(String logId, double weightKg) async {
    lastUpdatedWeight = weightKg;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android 16 Hardware E2E: Firebase init, Light-only UI, all mobile screens & weight edit verification',
      (tester) async {
    await FirebaseConfig.initialize();
    expect(FirebaseConfig.isFirebaseInitialized, isTrue);
    expect(FirebaseConfig.databaseId, 'default');

    // 1. App shell boots with strict Warm Cream Light-Only theme (bounded pump so repeating loaders never block)
    await tester.pumpWidget(
      const ProviderScope(child: Diet2DineApp()),
    );
    for (int i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);
    expect(app.theme?.brightness, Brightness.light);
    expect(app.theme?.scaffoldBackgroundColor, AppColors.backgroundLight);

    // 2. Verify Warm Cream light SplashScreen (no dark theme)
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme(),
          home: SplashScreen(onComplete: () {}),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final splashScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(splashScaffold.backgroundColor, const Color(0xFFFFF8F1));

    // 3. Shared Patient Test State
    const testUser = UserModel(
      uid: 'android_hw_test_uid',
      email: 'android_hw@diet2dine.test',
      displayName: 'Android Hardware Tester',
      role: 'user',
      age: 34,
      assignedAdminId: 'rd_test_1',
      assignedAdminName: 'Dr. Ananya Sharma',
      preferredCallTime: '11:00 AM - 01:00 PM',
      sksPrescription: {
        'start': 'Warm water 300 ml upon waking',
        'keep': '40 min daily walk',
        'stop': 'Empty-stomach coffee',
        'updatedBy': 'Dr. Ananya Sharma',
      },
      followUpPlan: {
        'nextDate': '2026-12-12',
        'focus': 'Weight loss',
        'instructions': 'Bring 7-day weight log.',
        'status': 'scheduled',
      },
    );

    final fakeRepo = _InMemoryFakeHealthRepo();

    final baseOverrides = [
          currentUserModelProvider.overrideWith((ref) => Stream.value(testUser)),
          healthTrackerRepositoryProvider.overrideWithValue(fakeRepo),
          weightLogsProvider.overrideWith(
            (ref) => Stream.value([
              WeightLog(
                id: 'wl_1',
                userId: testUser.uid,
                weightKg: 68.5,
                date: '2026-12-04',
                timestamp: DateTime(2026, 12, 4),
              ),
            ]),
          ),
          todayWaterProvider.overrideWith(
            (ref) => Stream.value(WaterLog(
              id: 'w_today',
              userId: 'android_hw_test_uid',
              date: '2026-12-04',
              glasses: 5,
              targetGlasses: 8,
            )),
          ),
          todayStepsProvider.overrideWith(
            (ref) => Stream.value(StepLog(
              id: 's_today',
              userId: 'android_hw_test_uid',
              date: '2026-12-04',
              steps: 4500,
              goalSteps: 6000,
            )),
          ),
          todaySleepProvider.overrideWith(
            (ref) => Stream.value(SleepLog(
              id: 'sl_today',
              userId: 'android_hw_test_uid',
              date: '2026-12-04',
              hours: 7.5,
              bedtime: '10:30 PM',
              wakeTime: '06:00 AM',
              quality: 'Good',
            )),
          ),
          bglLogsProvider.overrideWith(
            (ref) => Stream.value([
              BglLog(
                id: 'bgl_1',
                userId: testUser.uid,
                date: '2026-12-04',
                levelMgDl: 98,
                context: 'Fasting',
                timestamp: DateTime(2026, 12, 4, 7, 30),
              ),
            ]),
          ),
          medicationsProvider.overrideWith(
            (ref) => Stream.value([
              MedicationItem(
                id: 'med_1',
                userId: 'android_hw_test_uid',
                name: 'Vitamin D3',
                dosage: '1 tablet',
                timing: 'Morning',
                isTakenToday: true,
              ),
            ]),
          ),
          workoutLogsProvider.overrideWith((ref) => Stream.value(const [])),
          userConsultationsProvider.overrideWith((ref) => Stream.value(const [])),
          userRequestsProvider.overrideWith((ref, uid) => Stream.value(const <HelpRequestModel>[])),
        ];

    Future<void> pumpMobileScreen(Widget screen) async {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: baseOverrides,
          child: MaterialApp(
            theme: AppTheme.lightTheme(),
            home: screen,
          ),
        ),
      );
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(tester.takeException(), isNull);
    }

    // 4. Verify Auth & Intake screens on real Android viewport
    await pumpMobileScreen(const LoginScreen());
    await pumpMobileScreen(const RegisterScreen());
    await pumpMobileScreen(const MandatoryIntakeScreen());

    // 5. WeightTrackerScreen + TEST 6 Edit action verification on real device
    await pumpMobileScreen(const WeightTrackerScreen());
    expect(find.text('68.5 kg'), findsWidgets);
    await tester.tap(find.byTooltip('Edit weight entry').first);
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.enterText(find.byType(TextField).first, '67.4');
    await tester.tap(find.text('Update'));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(fakeRepo.lastUpdatedWeight, 67.4);

    // 6. All other health trackers, Follow-Up & SKS, Consultation, Help, Recipes
    await pumpMobileScreen(const WaterTrackerScreen());
    expect(find.textContaining('5'), findsWidgets);

    await pumpMobileScreen(const StepTrackerScreen());
    expect(find.textContaining('4500'), findsWidgets);

    await pumpMobileScreen(const SleepTrackerScreen());
    expect(find.textContaining('7.5'), findsWidgets);

    await pumpMobileScreen(const BglTrackerScreen());
    expect(find.textContaining('98'), findsWidgets);

    await pumpMobileScreen(const MedicationsScreen());
    expect(find.text('Vitamin D3'), findsOneWidget);

    await pumpMobileScreen(const WorkoutsScreen());
    expect(find.text('Workouts & Exercises'), findsOneWidget);

    await pumpMobileScreen(const ConsultNutritionistScreen());
    expect(find.text('Book a Call'), findsOneWidget);

    await pumpMobileScreen(const UserFollowUpSksScreen());
    expect(find.text('Follow-Up & SKS Plan'), findsOneWidget);
    expect(find.text('Warm water 300 ml upon waking'), findsOneWidget);

    await pumpMobileScreen(const UserGetHelpScreen());
    expect(find.text('Get Help & Ask Dietitian'), findsOneWidget);

    await pumpMobileScreen(const RecipesScreen());
    expect(find.byType(RecipesScreen), findsOneWidget);
  });
}
