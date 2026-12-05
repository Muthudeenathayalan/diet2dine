import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourish/features/diet_plans/models/meal_schedule_slot.dart';
import 'package:nourish/features/diet_plans/controllers/patient_schedule_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MealScheduleSlot Unit Tests', () {
    test('Correctly parses 12-hour AM/PM times into TimeOfDay and minutes', () {
      const slot1 = MealScheduleSlot(
        slotId: 'breakfast',
        label: 'Breakfast',
        targetTime: '11:00 AM',
        order: 1,
      );

      final tod1 = slot1.toTimeOfDay();
      expect(tod1.hour, 11);
      expect(tod1.minute, 0);
      expect(slot1.minutesSinceMidnight, 660);

      const slot2 = MealScheduleSlot(
        slotId: 'lunch',
        label: 'Lunch',
        targetTime: '03:00 PM',
        order: 2,
      );

      final tod2 = slot2.toTimeOfDay();
      expect(tod2.hour, 15);
      expect(tod2.minute, 0);
      expect(slot2.minutesSinceMidnight, 900);
    });

    test('isCurrentlyActive returns true within -30 to +60 minutes window', () {
      const slot = MealScheduleSlot(
        slotId: 'breakfast',
        label: 'Breakfast',
        targetTime: '11:00 AM',
        order: 1,
      );

      // Exactly at 11:00 AM
      final atTime = DateTime(2026, 10, 21, 11, 0);
      expect(slot.isCurrentlyActive(atTime), isTrue);
      expect(slot.getStatusBadge(atTime), 'ACTIVE NOW');

      // 20 minutes before (10:40 AM) -> Active window
      final beforeTime = DateTime(2026, 10, 21, 10, 40);
      expect(slot.isCurrentlyActive(beforeTime), isTrue);
      expect(slot.getStatusBadge(beforeTime), 'IN 20 MINS');

      // 40 minutes after (11:40 AM) -> Active window
      final afterTime = DateTime(2026, 10, 21, 11, 40);
      expect(slot.isCurrentlyActive(afterTime), isTrue);
      expect(slot.getStatusBadge(afterTime), 'ACTIVE NOW');

      // 2 hours after (1:00 PM) -> Passed
      final passedTime = DateTime(2026, 10, 21, 13, 0);
      expect(slot.isCurrentlyActive(passedTime), isFalse);
      expect(slot.getStatusBadge(passedTime), 'PASSED');
    });

    test('Dr. Kayal Vilizhi preset contains late morning breakfast at 11:00 AM', () {
      final presets = MealScheduleSlot.drKayalSchedule;
      expect(presets.length, greaterThanOrEqualTo(5));

      final breakfast = presets.firstWhere((s) => s.slotId == 'breakfast');
      expect(breakfast.targetTime, '11:00 AM');

      final lunch = presets.firstWhere((s) => s.slotId == 'lunch');
      expect(lunch.targetTime, '03:00 PM');

      final dinner = presets.firstWhere((s) => s.slotId == 'dinner');
      expect(dinner.targetTime, '07:45 PM');
    });
  });

  group('PatientScheduleController State Management Tests', () {
    late ProviderContainer container;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('Initializes with standard schedule preset and resolves active slot', () {
      final state = container.read(patientScheduleProvider);
      expect(state.slots, isNotEmpty);
      expect(state.getSlot('breakfast')?.targetTime, '08:30 AM');
      expect(state.activeSlotId, isNotEmpty);
    });

    test('updateSlotTime alters target time for specific slot and saves to preferences', () async {
      final controller = container.read(patientScheduleProvider.notifier);
      await controller.updateSlotTime('breakfast', const TimeOfDay(hour: 10, minute: 30));

      final state = container.read(patientScheduleProvider);
      expect(state.getSlot('breakfast')?.targetTime, '10:30 AM');
      expect(state.isCustomized, isTrue);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('diet2dine_meal_schedule_breakfast'), '10:30 AM');
    });

    test('shiftAllSlots offsets all slots by given minutes', () async {
      final controller = container.read(patientScheduleProvider.notifier);
      await controller.loadDrKayalPreset();

      // Shift by +30 minutes
      await controller.shiftAllSlots(30);

      final state = container.read(patientScheduleProvider);
      expect(state.getSlot('breakfast')?.targetTime, '11:30 AM');
      expect(state.getSlot('lunch')?.targetTime, '03:30 PM');
    });

    test('loadStandardPreset switches slots to standard morning timings', () async {
      final controller = container.read(patientScheduleProvider.notifier);
      await controller.loadStandardPreset();

      final state = container.read(patientScheduleProvider);
      expect(state.getSlot('breakfast')?.targetTime, '08:30 AM');
      expect(state.getSlot('lunch')?.targetTime, '01:00 PM');
      expect(state.getSlot('dinner')?.targetTime, '08:00 PM');
    });
  });
}
