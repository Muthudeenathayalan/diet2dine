import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/features/admin_dashboard/models/dietitian_model.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/widgets/patient_analytics_insights_card.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/meals/models/meal_log_model.dart';

void main() {
  group('PatientAnalyticsInsightsCard Graphical & Next-Step Tests', () {
    testWidgets(
      'Renders graphical gauges, 7-day trend, and actionable improvement hints',
      (tester) async {
        const patient = UserModel(
          uid: 'u1',
          email: 'patient@clinic.com',
          displayName: 'Meera Nair',
          hasActivePlan: false,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: PatientAnalyticsInsightsCard(
                  patient: patient,
                  activePlan: null,
                  todayMealLogs: {
                    'breakfast': MealLogModel(
                      id: 'breakfast',
                      userId: 'u1',
                      planId: 'p1',
                      planVersion: 1,
                      mealId: 'breakfast',
                      mealName: 'Idli',
                      localDate: '2026-12-04',
                      completed: true,
                    ),
                  },
                  recentDailyLogs: [
                    DailyLogSummary(
                      id: 'd1',
                      userId: 'u1',
                      date: '2026-12-03',
                      completedMealCount: 3,
                      totalMealCount: 4,
                    ),
                  ],
                  todayWater: WaterLog(
                    id: 'w1',
                    userId: 'u1',
                    date: '2026-12-04',
                    glasses: 2,
                    targetGlasses: 8,
                  ),
                  todaySteps: StepLog(
                    id: 's1',
                    userId: 'u1',
                    date: '2026-12-04',
                    steps: 1500,
                    goalSteps: 6000,
                  ),
                  todaySleep: null,
                  weightLogs: [
                    WeightLog(
                      id: 'wt1',
                      userId: 'u1',
                      weightKg: 68.0,
                      date: '2026-12-01',
                      timestamp: DateTime(2026, 12, 1),
                    ),
                    WeightLog(
                      id: 'wt2',
                      userId: 'u1',
                      weightKg: 66.8,
                      date: '2026-12-04',
                      timestamp: DateTime(2026, 12, 4),
                    ),
                  ],
                  targetWeightKg: 60.0,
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

        expect(find.text('Visual Health Progress & Care Insights'), findsOneWidget);
        expect(find.text('Meal Adherence'), findsOneWidget);
        expect(find.text('Hydration Goal'), findsOneWidget);
        expect(find.text('Daily Movement'), findsOneWidget);
        expect(find.text('7-Day Meal Adherence Trend'), findsOneWidget);
        expect(find.text('Weight Trajectory'), findsOneWidget);
        expect(find.text('Where to Improve & Recommended Next Steps'), findsOneWidget);
        expect(find.text('Create Diet Plan'), findsOneWidget);
        expect(find.text('Log Water'), findsOneWidget);
        expect(find.text('Update Steps'), findsOneWidget);
      },
    );
  });
}
