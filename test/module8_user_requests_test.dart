import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourish/features/auth/controllers/auth_controller.dart';
import 'package:nourish/features/auth/models/user_model.dart';
import 'package:nourish/features/diet_plans/models/diet_plan_model.dart';
import 'package:nourish/features/diet_plans/models/meal_model.dart';
import 'package:nourish/features/user_dashboard/presentation/screens/user_follow_up_sks_screen.dart';

void main() {
  group('Program Types, Multi-Combo Meals, Call Booking & Admin SKS/Follow-Up', () {
    test('UserModel parses sksPrescription, followUpPlan, and preferredCallTime', () {
      final user = UserModel.fromMap({
        'email': 'patient@clinic.com',
        'displayName': 'Aarav',
        'role': 'user',
        'preferredCallTime': '04:30 PM',
        'sksPrescription': {
          'start': 'Warm jeera water at 7 AM',
          'keep': '35 min evening walk',
          'stop': 'Late night sugary snacks',
          'updatedBy': 'Dr. Priya RD',
        },
        'followUpPlan': {
          'nextDate': '2026-12-12',
          'focus': 'Muscle building',
          'instructions': 'Bring weekly weight average.',
          'updatedBy': 'Dr. Priya RD',
        },
      }, 'u_1');

      expect(user.preferredCallTime, '04:30 PM');
      expect(user.sksPrescription?['start'], 'Warm jeera water at 7 AM');
      expect(user.followUpPlan?['nextDate'], '2026-12-12');
      expect(user.followUpPlan?['focus'], 'Muscle building');
    });

    test('DietPlanModel preserves multiple combos per slot and custom timed meals', () {
      final plan = DietPlanModel(
        planId: 'plan_u1_v3',
        userId: 'u1',
        title: 'Body recom Plan',
        effectiveStartDate: '2026-12-05',
        meals: const [
          MealModel(
            mealId: 'breakfast_1',
            name: 'Idli Sambar',
            mealType: 'breakfast',
            time: '08:30 AM',
            portion: '2 idlis',
            description: 'Combo 1',
          ),
          MealModel(
            mealId: 'breakfast_combo_2',
            name: 'Paneer Oats Chilla',
            mealType: 'breakfast',
            time: '09:00 AM',
            portion: '2 chillas',
            description: 'Combo 2',
          ),
          MealModel(
            mealId: 'custom_preworkout',
            name: 'Soaked Almonds & Black Coffee',
            mealType: 'pre-workout',
            time: '05:30 PM',
            portion: '6 almonds + 1 cup',
            description: 'Pre-workout custom meal',
          ),
        ],
      );

      final roundtrip = DietPlanModel.fromMap(plan.toMap(), plan.planId);
      final breakfastCombos =
          roundtrip.meals.where((m) => m.mealType == 'breakfast').toList();
      final customTimed =
          roundtrip.meals.where((m) => m.mealType == 'pre-workout').toList();

      expect(breakfastCombos.length, 2);
      expect(customTimed.single.time, '05:30 PM');
    });

    testWidgets(
      'UserFollowUpSksScreen renders Admin-assigned Follow-Up and SKS habits',
      (tester) async {
        const patient = UserModel(
          uid: 'u_sks',
          email: 'sks@clinic.com',
          displayName: 'Karthik',
          assignedAdminName: 'Coach Meena',
          sksPrescription: {
            'start': 'Start soaked fenugreek seeds at 7:00 AM',
            'keep': 'Keep 8,000 daily steps',
            'stop': 'Stop fried evening snacks',
          },
          followUpPlan: {
            'nextDate': '2026-12-15',
            'focus': 'Weight loss',
            'instructions': 'Track water and upload weekly weight.',
            'updatedBy': 'Coach Meena',
          },
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentUserModelProvider.overrideWith(
                (ref) => Stream.value(patient),
              ),
            ],
            child: const MaterialApp(home: UserFollowUpSksScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Dietitian Follow-Up Plan'), findsOneWidget);
        expect(find.text('Next: 2026-12-15'), findsOneWidget);
        expect(find.text('Weight loss'), findsOneWidget);
        expect(find.text('Start soaked fenugreek seeds at 7:00 AM'), findsOneWidget);
        expect(find.text('Keep 8,000 daily steps'), findsOneWidget);
        expect(find.text('Stop fried evening snacks'), findsOneWidget);
      },
    );
  });
}
