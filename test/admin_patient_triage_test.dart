import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/widgets/admin_circadian_live_board.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/widgets/admin_patient_datewise_logs_dialog.dart';
import 'package:diet2dine/features/admin_dashboard/presentation/widgets/admin_patient_quick_drawer.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';

void main() {
  group('Admin Patient Triage & Live Control Tests (Phase 1)', () {
    testWidgets('AdminCircadianLiveBoard renders 4 meal capsules, hydration, and streak',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AdminCircadianLiveBoard(
              breakfastStatus: 'logged',
              lunchStatus: 'active',
              snackStatus: 'upcoming',
              dinnerStatus: 'upcoming',
              breakfastTime: '11:00 AM',
              lunchTime: '03:00 PM',
              snackTime: '05:00 PM',
              dinnerTime: '08:30 PM',
              waterLiters: 2.8,
              targetWaterLiters: 3.0,
              streakDays: 7,
            ),
          ),
        ),
      );

      expect(find.text('Breakfast'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Snack'), findsOneWidget);
      expect(find.text('Dinner'), findsOneWidget);
      expect(find.text('Logged'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('2.8L / 3.0L'), findsOneWidget);
      expect(find.text('7 Days Streak'), findsOneWidget);
    });

    testWidgets('AdminPatientQuickDrawer renders biometrics, shift buttons, and clinical nudges',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const testPatient = UserModel(
        uid: 'test_kayal_37',
        email: 'kayal@test.com',
        displayName: 'Dr. Kayal Vilizhi',
        role: 'user',
        age: 37,
        status: 'active',
        hasActivePlan: true,
      );

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: AdminPatientQuickDrawer(patient: testPatient),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Header & Patient Name
      expect(find.text('Dr. Kayal Vilizhi'), findsOneWidget);
      expect(find.text('kayal@test.com'), findsOneWidget);

      // Verify Quick Shift Buttons
      expect(find.text('-30 Mins'), findsOneWidget);
      expect(find.text('+30 Mins'), findsOneWidget);
      expect(find.text('11 AM Preset'), findsOneWidget);

      // Verify Meal Swaps section
      expect(find.text('🥗 Quick Meal Replacements'), findsOneWidget);

      // Verify Nudge Presets
      expect(find.text('💬 Send Clinical Nudge / Reminder'), findsOneWidget);
      expect(find.text('💧 Drink 500ml Water Before Lunch'), findsOneWidget);
    });

    testWidgets('Tapping +30 Mins shift button triggers schedule update and snackbar',
        (tester) async {
      const testPatient = UserModel(
        uid: 'test_kayal_37',
        email: 'kayal@test.com',
        displayName: 'Dr. Kayal Vilizhi',
        role: 'user',
        age: 37,
        status: 'active',
        hasActivePlan: true,
      );

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: AdminPatientQuickDrawer(patient: testPatient),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final plus30Button = find.text('+30 Mins');
      expect(plus30Button, findsOneWidget);

      await tester.tap(plus30Button);
      await tester.pump();

      // Snackbar should display with timing adjustment notice
      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.textContaining('Adjusted all meal slots by +30 mins'),
        findsOneWidget,
      );
    });

    testWidgets(
        'AdminPatientDatewiseLogsDialog renders date strip, day count, and 4 meal slots',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final patient = UserModel(
        uid: 'test_kayal',
        displayName: 'Dr. Kayal Vilizhi',
        email: 'kayal.vilizhi@diet2dine.app',
        createdAt: DateTime.now().subtract(const Duration(days: 14)),
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: AdminPatientDatewiseLogsDialog(
                patient: patient,
                initialDate: DateTime.now(),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.textContaining('Patient Logs'), findsWidgets);
      expect(find.textContaining('DAY 15 OF 60'), findsOneWidget);
      expect(find.text('BREAKFAST'), findsOneWidget);
      expect(find.text('LUNCH'), findsOneWidget);
      expect(find.text('EVENING SNACK'), findsOneWidget);
      expect(find.text('DINNER'), findsOneWidget);
    });
  });
}
