import 'package:flutter_test/flutter_test.dart';
import 'package:nourish/features/diet_plans/services/clinical_document_parser_service.dart';

void main() {
  group('ClinicalDocumentParserService Tests', () {
    test('Correctly extracts Dr. Kayal Vilizhi clinical sample', () {
      final plan = ClinicalDocumentParserService.getDrKayalClinicalSample();

      expect(plan.patientName, 'Dr Kayal vilizhi');
      expect(plan.age, 37);
      expect(plan.gender, 'Female');
      expect(plan.weightKg, 65.0);
      expect(plan.heightCm, 154.0);
      expect(plan.bmi, closeTo(27.4, 0.1));
      expect(plan.dislikes, contains('cheese'));
      expect(plan.circadianSlots.length, greaterThanOrEqualTo(5));
      expect(plan.meals.length, 8);

      // Verify circadian slots
      final breakfastSlot = plan.circadianSlots
          .firstWhere((s) => s.slotId == 'breakfast');
      expect(breakfastSlot.targetTime, '11:00 AM');

      final lunchSlot =
          plan.circadianSlots.firstWhere((s) => s.slotId == 'lunch');
      expect(lunchSlot.targetTime, '03:00 PM');

      // Verify DietPlanModel generation
      final dietPlanModel = plan.toDietPlanModel(
        planId: 'plan_test_kayal',
        userId: 'patient_kayal_1',
      );

      expect(dietPlanModel.planId, 'plan_test_kayal');
      expect(dietPlanModel.userId, 'patient_kayal_1');
      expect(dietPlanModel.meals.length, 8);
      expect(dietPlanModel.status, 'published');
    });

    test('Parses raw text / EMR clinical notes dynamically', () {
      const rawClinicalNotes = '''
PATIENT NUTRITION ASSESSMENT
Name: Ramesh Kumar
Age: 42 Years
Gender: Male
Weight: 78.5 kg
Height: 175 cm
BMI: 25.6
Allergies: Peanuts, Shellfish
Dislikes: Bitter gourd, Raw onions

CIRCADIAN MEAL TIMINGS:
- Early Morning (07:00 AM): Warm Lemon Jeera Water
- Breakfast (09:30 AM): 3 Steamed Idlis with Sambhar & Mint Chutney
- Lunch (01:30 PM): Brown rice (1 cup), Spinach dal, Cucumber salad
- Evening Tea (05:00 PM): Roasted Makhana (30g) + Green Tea
- Dinner (08:30 PM): 2 Phulkas + Paneer Bhurji + Bottle Gourd Soup

CLINICAL GUIDELINES:
Drink at least 3.5 liters of water daily. Avoid refined sugar.
''';

      final parsed = ClinicalDocumentParserService.parsePlainText(
        rawClinicalNotes,
        fileName: 'ramesh_kumar_assessment.txt',
      );

      expect(parsed.patientName, 'Ramesh Kumar');
      expect(parsed.age, 42);
      expect(parsed.gender, 'Male');
      expect(parsed.weightKg, 78.5);
      expect(parsed.heightCm, 175.0);
      expect(parsed.bmi, 25.6);
      expect(parsed.allergies, contains('Peanuts'));
      expect(parsed.dislikes, contains('Bitter gourd'));
      expect(parsed.meals.isNotEmpty, isTrue);

      final model = parsed.toDietPlanModel(
        planId: 'plan_ramesh',
        userId: 'ramesh_id',
      );
      expect(model.userId, 'ramesh_id');
      expect(model.meals.any((m) => m.name.toLowerCase().contains('idli')), isTrue);
    });

    test('Gracefully handles empty text and supplies clinical defaults', () {
      final parsed = ClinicalDocumentParserService.parsePlainText(
        '',
        fileName: 'empty.txt',
      );

      expect(parsed.patientName.isNotEmpty, isTrue);
      expect(parsed.meals.isNotEmpty, isTrue);
      expect(parsed.circadianSlots.length, greaterThanOrEqualTo(4));
    });
  });
}
