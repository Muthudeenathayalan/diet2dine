import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/smart_grocery_list_modal.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/printable_diet_sheet_modal.dart';
import 'package:diet2dine/features/meals/presentation/widgets/adherence_streak_card.dart';
import 'package:diet2dine/features/health_trackers/presentation/widgets/bedtime_reminder_card.dart';
import 'package:diet2dine/features/meals/presentation/widgets/monthly_celebration_modal.dart';

void main() {
  group('Feature 1: Smart Weekly Grocery & Shopping List Generator', () {
    testWidgets('Renders grocery list with categories and item count', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SmartGroceryListModal(),
          ),
        ),
      );

      expect(find.text('Smart Grocery List'), findsOneWidget);
      expect(find.text('WEEKLY'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Vegetables'), findsWidgets);
      expect(find.text('Grains & Flours'), findsOneWidget);
      expect(find.text('Dairy & Protein'), findsOneWidget);
    });

    testWidgets('Tapping grocery item toggles checkbox and updates count', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SmartGroceryListModal(),
          ),
        ),
      );

      expect(find.text('0 of 35 items acquired'), findsOneWidget);

      // Tap on the first item tile (French Beans)
      final beansTile = find.text('French Beans');
      expect(beansTile, findsOneWidget);
      await tester.tap(beansTile);
      await tester.pump();

      expect(find.text('1 of 35 items acquired'), findsOneWidget);
    });
  });

  group('Feature 2: Printable Refrigerator Diet Sheet', () {
    testWidgets('Renders Refrigerator Diet Sheet with schedule and portion rules', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PrintableDietSheetModal(
              patientName: 'Kavitha Ramanathan',
              dailyCalories: '1,450 kcal',
              dailyProtein: '70g',
              meals: [
                MealModel(
                  mealId: 'bf',
                  name: 'Idli & Sambar',
                  mealType: 'breakfast',
                  time: '08:30 AM',
                  portion: '2 idli',
                  description: 'Breakfast',
                ),
                MealModel(
                  mealId: 'ln',
                  name: 'Brown Rice & Dal',
                  mealType: 'lunch',
                  time: '01:30 PM',
                  portion: '1 bowl',
                  description: 'Lunch',
                ),
                MealModel(
                  mealId: 'dn',
                  name: 'Phulka & Sabzi',
                  mealType: 'dinner',
                  time: '08:00 PM',
                  portion: '2 phulkas',
                  description: 'Dinner',
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Refrigerator Diet Sheet'), findsOneWidget);
      expect(find.text('Kavitha Ramanathan'), findsOneWidget);
      expect(find.text('1,450 kcal'), findsOneWidget);
      expect(find.text('Target Calories'), findsOneWidget);
      expect(find.text('Target Protein'), findsOneWidget);
      expect(find.text('BREAKFAST'), findsOneWidget);
      expect(find.text('LUNCH'), findsOneWidget);
      expect(find.text('DINNER'), findsOneWidget);
    });
  });

  group('Feature 4: Patient Adherence Score & Behavioral Streak System', () {
    testWidgets('Renders AdherenceStreakCard with Platinum tier for 30+ days and 94% score', (tester) async {
      bool detailsOpened = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdherenceStreakCard(
              currentStreak: 30,
              longestStreak: 30,
              adherenceRate: 0.94,
              todayCompletedMeals: 3,
              totalAssignedMeals: 3,
              onViewDetails: () => detailsOpened = true,
            ),
          ),
        ),
      );

      expect(find.text('94%'), findsOneWidget);
      expect(find.text('30-Day Adherence'), findsOneWidget);
      expect(find.text('30 DAYS'), findsOneWidget);
      expect(find.text('Platinum Master Tier'), findsOneWidget);

      // Tap View Breakdown
      final viewDetailsButton = find.text('View Breakdown & Badges');
      expect(viewDetailsButton, findsOneWidget);
      await tester.tap(viewDetailsButton);
      await tester.pump();

      expect(detailsOpened, isTrue);
    });

    testWidgets('Renders Gold Rhythm tier for 15-29 day streaks', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AdherenceStreakCard(
              currentStreak: 18,
              longestStreak: 18,
              adherenceRate: 0.89,
            ),
          ),
        ),
      );

      expect(find.text('Gold Rhythm Tier'), findsOneWidget);
      expect(find.text('89%'), findsOneWidget);
      expect(find.text('18 DAYS'), findsOneWidget);
    });
  });

  group('Bedtime Reminders & Circadian Wind-down Protocol', () {
    testWidgets('Renders BedtimeReminderCard and toggles wind-down checklist', (tester) async {
      bool loggedBedtime = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BedtimeReminderCard(
              targetBedtime: '09:30 PM',
              onLogBedtimeMeal: () => loggedBedtime = true,
            ),
          ),
        ),
      );

      expect(find.text('Bedtime Reminder'), findsOneWidget);
      expect(find.text('09:30 PM'), findsOneWidget);
      expect(find.text('Night Wind-Down Checklist'), findsOneWidget);
      expect(find.text('Log Bedtime Infusion & Snack'), findsOneWidget);

      // Tap Log Bedtime Infusion
      final logBtn = find.text('Log Bedtime Infusion & Snack');
      await tester.tap(logBtn);
      await tester.pump();
      expect(loggedBedtime, isTrue);

      // Verify and toggle checklist items
      final checkboxes = find.byType(Checkbox);
      expect(checkboxes, findsNWidgets(3));
      expect(tester.widget<Checkbox>(checkboxes.first).value, isFalse);

      await tester.tap(checkboxes.first);
      await tester.pump();

      expect(tester.widget<Checkbox>(checkboxes.first).value, isTrue);
    });
  });

  group('1-Month Data Analysis & Patient Congratulations', () {
    testWidgets('Renders 30-Day Milestone Analysis with 96.7% adherence and doctor letter', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MonthlyCelebrationModal(
              patientName: 'Kavitha Ramanathan',
              totalMealsLogged: 116,
              totalPrescribedMeals: 120,
              adherenceRate: 0.967,
              avgDailyWaterLiters: 2.8,
              streakDays: 30,
            ),
          ),
        ),
      );

      expect(find.text('Congratulations, Kavitha Ramanathan!'), findsOneWidget);
      expect(find.text('DAY 30 / 30 COMPLETE'), findsOneWidget);
      expect(find.text('1 Month Clinical Nutrition Transformation Analyzed'), findsOneWidget);
      expect(find.text('Dr. Preethi Nathan, MBBS, M.Sc.'), findsOneWidget);
      expect(find.text('116/120'), findsOneWidget);
      expect(find.text('30 Days'), findsOneWidget);
      expect(find.text('2.8 L/day'), findsOneWidget);
      expect(find.text('96.7% Adherence'), findsOneWidget);

      // Switch to Badges Earned Tab
      final badgesTab = find.text('🏅 Badges Earned');
      expect(badgesTab, findsOneWidget);
      await tester.tap(badgesTab);
      await tester.pumpAndSettle();

      expect(find.text('30-Day Master of Habit'), findsOneWidget);
      expect(find.text('Therapeutic Recipe Champion'), findsOneWidget);
      expect(find.text('Hydration Sentinel'), findsOneWidget);

      // Switch to Clinical Certificate Tab
      final certTab = find.text('📜 Clinical Certificate');
      expect(certTab, findsOneWidget);
      await tester.tap(certTab);
      await tester.pumpAndSettle();

      expect(find.text('CERTIFICATE OF CLINICAL EXCELLENCE'), findsOneWidget);
      expect(find.text('KAVITHA RAMANATHAN'), findsOneWidget);
    });
  });
}
