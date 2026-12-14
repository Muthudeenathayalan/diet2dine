import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/features/questionnaires/models/clinical_intake_profile.dart';
import 'package:diet2dine/features/questionnaires/presentation/screens/mandatory_intake_screen.dart';

void main() {
  group('Clinical Intake Profile Engine Tests (Phase 2)', () {
    test('Calculates BMI, category, ideal weight range, and BMR for Female patient', () {
      // Calibrated against Dr. Kayal Vilizhi (Age 37, 154cm, 65kg)
      const profile = ClinicalIntakeProfile(
        userId: 'patient_kayal',
        gender: 'Female',
        age: 37,
        heightCm: 154.0,
        weightKg: 65.0,
      );

      // BMI = 65 / (1.54 * 1.54) = 27.41 -> 27.4
      expect(profile.bmi, 27.4);
      expect(profile.bmiCategory, 'Overweight');
      expect(profile.idealWeightRange, '43.9 - 59.1 kg');

      // Mifflin-St Jeor Female: 10*65 + 6.25*154 - 5*37 - 161 = 650 + 962.5 - 185 - 161 = 1266.5 -> 1267 kcal
      expect(profile.estimatedBmr, 1267);
    });

    test('Calculates BMI and BMR for Male patient', () {
      // Calibrated against Ramesh Kumar (Age 42, 172cm, 78.5kg)
      const profile = ClinicalIntakeProfile(
        userId: 'patient_ramesh',
        gender: 'Male',
        age: 42,
        heightCm: 172.0,
        weightKg: 78.5,
      );

      // BMI = 78.5 / (1.72 * 1.72) = 26.54 -> 26.5
      expect(profile.bmi, 26.5);
      expect(profile.bmiCategory, 'Overweight');

      // Mifflin-St Jeor Male: 10*78.5 + 6.25*172 - 5*42 + 5 = 785 + 1075 - 210 + 5 = 1655 kcal
      expect(profile.estimatedBmr, 1655);
    });

    test('Serializes toMap and deserializes fromMap correctly', () {
      const original = ClinicalIntakeProfile(
        userId: 'patient_101',
        gender: 'Female',
        age: 35,
        heightCm: 162.0,
        weightKg: 58.0,
        primaryGoal: 'PCOS / PCOD Management',
        dietPreference: 'Vegetarian',
        allergies: ['Lactose / Dairy'],
        dislikes: ['Plain milk', 'Paneer'],
        medicalConditions: ['PCOS'],
        wakeUpTime: '06:00 AM',
        bedTime: '10:00 PM',
        breakfastTime: '09:00 AM',
        lunchTime: '01:30 PM',
        dinnerTime: '07:30 PM',
        isCompleted: true,
      );

      final map = original.toMap();
      final restored = ClinicalIntakeProfile.fromMap(map, 'patient_101');

      expect(restored.userId, 'patient_101');
      expect(restored.gender, 'Female');
      expect(restored.age, 35);
      expect(restored.heightCm, 162.0);
      expect(restored.weightKg, 58.0);
      expect(restored.primaryGoal, 'PCOS / PCOD Management');
      expect(restored.allergies, contains('Lactose / Dairy'));
      expect(restored.dislikes, contains('Plain milk'));
      expect(restored.medicalConditions, contains('PCOS'));
      expect(restored.breakfastTime, '09:00 AM');
      expect(restored.isCompleted, isTrue);
    });
  });

  group('MandatoryIntakeScreen Widget Flow Tests (Phase 2)', () {
    testWidgets('Renders Step 1 Biometrics with live physiological calculation card',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MandatoryIntakeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify title & step indicators
      expect(find.text('Clinical Health Intake'), findsOneWidget);
      expect(find.text('1. Physical Metrics & Health Goals'), findsOneWidget);
      expect(find.text('CALCULATED BMI'), findsOneWidget);
      expect(find.text('ESTIMATED BMR'), findsOneWidget);
      expect(find.text('Continue to Step 2'), findsOneWidget);
    });

    testWidgets('Navigates from Step 1 to Step 2 Safety & Allergies when Continue is tapped',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MandatoryIntakeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // New user intake starts blank (no pre-filled unrelated clinical biometrics)
      expect(find.text('37'), findsNothing);
      expect(find.text('154'), findsNothing);
      expect(find.text('65'), findsNothing);
      expect(find.text('--'), findsWidgets);

      // Select Gender + fill required biometrics, Primary Goal & Dietary Preference
      await tester.tap(find.text('Female'));
      final step1Fields = find.byType(TextFormField);
      await tester.enterText(step1Fields.at(0), '29');
      await tester.enterText(step1Fields.at(1), '164');
      await tester.enterText(step1Fields.at(2), '58');
      await tester.ensureVisible(find.text('Weight loss'));
      await tester.tap(find.text('Weight loss'));
      await tester.ensureVisible(find.text('Vegetarian'));
      await tester.tap(find.text('Vegetarian'));
      await tester.pumpAndSettle();

      final continueBtn = find.text('Continue to Step 2');
      expect(continueBtn, findsOneWidget);

      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Verify Step 2 is active
      expect(find.text('2. Medical Safety, Allergies & Dislikes'), findsOneWidget);
      expect(find.text('Food Allergies & Intolerances (Mandatory)'), findsOneWidget);
      expect(find.text('Food Dislikes & Avoidances'), findsOneWidget);
      expect(find.text('Continue to Step 3'), findsOneWidget);
    });

    testWidgets('Navigates through all 3 steps with multi-select goals, optional phone, Program Dates in Step 3, and Circadian Timings',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MandatoryIntakeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Step 1: Fill clean biometrics + select multiple goals; Program dates are NOT in Step 1
      await tester.tap(find.text('Female'));
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '29');
      await tester.enterText(fields.at(1), '164');
      await tester.enterText(fields.at(2), '58');

      expect(find.text('Phone Number (Optional)'), findsOneWidget);
      expect(find.text('Program Start & End Date'), findsNothing);
      expect(find.textContaining('Your Own Words'), findsNothing);
      expect(
        find.text('Additional Health & Dietary Notes (Optional)'),
        findsOneWidget,
      );
      expect(find.text('Custom'), findsOneWidget);
      await tester.ensureVisible(find.text('Weight loss'));
      await tester.tap(find.text('Weight loss'));
      await tester.ensureVisible(find.text('Custom'));
      await tester.tap(find.text('Custom'));
      await tester.ensureVisible(find.text('Vegetarian'));
      await tester.tap(find.text('Vegetarian'));
      await tester.pumpAndSettle();
      expect(find.text('Custom Primary Health Goal'), findsOneWidget);
      await tester.enterText(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              (w.decoration?.hintText?.contains('Postpartum recovery') ?? false),
        ),
        'Post-partum recovery',
      );

      // Step 1 -> Step 2
      final continueBtn1 = find.text('Continue to Step 2');
      await tester.ensureVisible(continueBtn1);
      await tester.tap(continueBtn1);
      await tester.pumpAndSettle();
      expect(find.textContaining('Your Own Words'), findsNothing);
      expect(
        find.text('Clinical Safety & Food Notes (Optional)'),
        findsOneWidget,
      );

      // Step 2 -> Step 3
      final continueBtn2 = find.text('Continue to Step 3');
      await tester.ensureVisible(continueBtn2);
      await tester.tap(continueBtn2);
      await tester.pumpAndSettle();

      // Verify clean Step 3 Circadian Timings, Program Dates below meal times, & note field
      expect(find.text('3. Circadian Eating Schedule'), findsOneWidget);
      expect(find.text('Program Start & End Date'), findsOneWidget);
      expect(find.text('Start Date'), findsOneWidget);
      expect(find.text('End Date'), findsOneWidget);
      final dinnerY = tester.getTopLeft(find.text('Dinner Target Time')).dy;
      final customTimingY = tester.getTopLeft(find.text('Custom Timing Setting (Optional)')).dy;
      final programDatesY = tester.getTopLeft(find.text('Program Start & End Date')).dy;
      expect(programDatesY, greaterThan(dinnerY));
      expect(programDatesY, greaterThan(customTimingY));
      expect(find.text('Rumetha 11 AM Preset'), findsNothing);
      expect(find.text('Circadian Fasting Balance'), findsNothing);
      expect(find.textContaining('Your Own Words'), findsNothing);
      expect(
        find.text('Custom Timing Setting (Optional)'),
        findsOneWidget,
      );
      expect(find.text('Custom Timing Name'), findsOneWidget);
      expect(
        find.text('Additional Schedule Notes (Optional)'),
        findsOneWidget,
      );
      expect(find.text('Submit for Nutritionist Approval'), findsOneWidget);
    });
  });
}
