import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../auth/controllers/auth_controller.dart';
import '../models/meal_schedule_slot.dart';

class PatientScheduleState {
  final List<MealScheduleSlot> slots;
  final String activeSlotId;
  final bool isCustomized;

  const PatientScheduleState({
    required this.slots,
    required this.activeSlotId,
    this.isCustomized = false,
  });

  MealScheduleSlot? get activeSlot {
    try {
      return slots.firstWhere((s) => s.slotId == activeSlotId);
    } catch (_) {
      return slots.isNotEmpty ? slots.first : null;
    }
  }

  MealScheduleSlot? getSlot(String slotId) {
    try {
      final normalized = slotId.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
      return slots.firstWhere((s) => s.slotId.toLowerCase() == normalized);
    } catch (_) {
      return null;
    }
  }

  PatientScheduleState copyWith({
    List<MealScheduleSlot>? slots,
    String? activeSlotId,
    bool? isCustomized,
  }) {
    return PatientScheduleState(
      slots: slots ?? this.slots,
      activeSlotId: activeSlotId ?? this.activeSlotId,
      isCustomized: isCustomized ?? this.isCustomized,
    );
  }
}

class PatientScheduleController extends Notifier<PatientScheduleState> {
  static const String _prefKeyPrefix = 'diet2dine_meal_schedule_';

  @override
  PatientScheduleState build() {
    final defaultSlots = MealScheduleSlot.standardSchedule;
    final activeId = _computeActiveSlotId(defaultSlots, DateTime.now());
    Future.microtask(() => _loadFromPreferences(defaultSlots));
    return PatientScheduleState(
      slots: defaultSlots,
      activeSlotId: activeId,
    );
  }

  String _computeActiveSlotId(List<MealScheduleSlot> slots, DateTime now) {
    if (slots.isEmpty) return 'breakfast';

    // 1. Look for a slot that is currently within active window (±45 mins)
    for (final slot in slots) {
      if (slot.isCurrentlyActive(now)) {
        return slot.slotId;
      }
    }

    // 2. Otherwise find the upcoming slot with minimum positive minutes
    MealScheduleSlot? closestUpcoming;
    int minPositiveDiff = 999999;
    for (final slot in slots) {
      final diff = slot.minutesFromNow(now);
      if (diff > 0 && diff < minPositiveDiff) {
        minPositiveDiff = diff;
        closestUpcoming = slot;
      }
    }

    if (closestUpcoming != null) {
      return closestUpcoming.slotId;
    }

    // 3. Fallback to first slot
    return slots.first.slotId;
  }

  Future<void> _loadFromPreferences(List<MealScheduleSlot> baseSlots) async {
    final updatedSlots = List<MealScheduleSlot>.from(baseSlots);
    try {
      final prefs = await SharedPreferences.getInstance();
      final user = ref.read(currentUserModelProvider).value;
      final userPrefix = user != null ? '${user.uid}_' : '';

      // 1. Seed from submitted clinicalIntake timings first (before overrides)
      final intake = user?.clinicalIntake;
      if (intake != null) {
        final intakeMap = <String, String>{
          if ((intake['breakfastTime']?.toString() ?? '').isNotEmpty)
            'breakfast': intake['breakfastTime'].toString(),
          if ((intake['lunchTime']?.toString() ?? '').isNotEmpty)
            'lunch': intake['lunchTime'].toString(),
          if ((intake['dinnerTime']?.toString() ?? '').isNotEmpty)
            'dinner': intake['dinnerTime'].toString(),
          if ((intake['bedTime']?.toString() ?? '').isNotEmpty)
            'bed_time': intake['bedTime'].toString(),
        };
        for (int i = 0; i < updatedSlots.length; i++) {
          final norm = updatedSlots[i]
              .slotId
              .toLowerCase()
              .replaceAll('-', '_')
              .replaceAll(' ', '_');
          final t = intakeMap[norm];
          if (t != null && t.isNotEmpty) {
            updatedSlots[i] = updatedSlots[i].copyWith(targetTime: t);
          }
        }
      }

      // 2. Apply local user adjustments
      for (int i = 0; i < updatedSlots.length; i++) {
        final slot = updatedSlots[i];
        final savedTime = prefs.getString('$_prefKeyPrefix$userPrefix${slot.slotId}') ??
            prefs.getString('$_prefKeyPrefix${slot.slotId}');
        if (savedTime != null && savedTime.isNotEmpty) {
          updatedSlots[i] = slot.copyWith(targetTime: savedTime);
        }
      }

      // 3. Apply authoritative Firestore circadianSchedule & active plan times
      if (user != null) {
        try {
          final patientDoc = await FirebaseConfig.firestore
              .collection('patients')
              .doc(user.uid)
              .get();
          if (patientDoc.exists && patientDoc.data() != null) {
            final schedule = patientDoc.data()!['circadianSchedule']
                as Map<String, dynamic>?;
            if (schedule != null && schedule.isNotEmpty) {
              for (int i = 0; i < updatedSlots.length; i++) {
                final s = updatedSlots[i];
                final norm = s.slotId
                    .toLowerCase()
                    .replaceAll('-', '_')
                    .replaceAll(' ', '_');
                final cloudTime = schedule[norm] as String?;
                if (cloudTime != null && cloudTime.isNotEmpty) {
                  updatedSlots[i] = s.copyWith(targetTime: cloudTime);
                }
              }
            }
          }
        } catch (_) {}
      }

      if (state.isCustomized) return;
      final activeId = _computeActiveSlotId(updatedSlots, DateTime.now());
      state = state.copyWith(
        slots: updatedSlots,
        activeSlotId: activeId,
      );
    } catch (_) {}
  }

  /// Updates the target time for any slot (e.g., Breakfast -> 11:00 AM)
  Future<void> updateSlotTime(String slotId, TimeOfDay time) async {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    final formattedTime = DateFormat('hh:mm a').format(dt);

    final normalized = slotId.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    final updatedList = state.slots.map((s) {
      if (s.slotId.toLowerCase() == normalized) {
        return s.copyWith(targetTime: formattedTime);
      }
      return s;
    }).toList();

    final activeId = _computeActiveSlotId(updatedList, DateTime.now());
    state = state.copyWith(
      slots: updatedList,
      activeSlotId: activeId,
      isCustomized: true,
    );

    try {
      final user = ref.read(currentUserModelProvider).value;
      final userPrefix = user != null ? '${user.uid}_' : '';
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefKeyPrefix$userPrefix$normalized', formattedTime);

      if (user != null) {
        await FirebaseConfig.firestore
            .collection('patients')
            .doc(user.uid)
            .set({
          'circadianSchedule': {normalized: formattedTime}
        }, SetOptions(merge: true));
      }
    } catch (_) {}
  }

  /// Shifts all meal times forward or backward by X minutes (e.g., +30 mins or +60 mins)
  Future<void> shiftAllSlots(int offsetMinutes) async {
    final updatedList = state.slots.map((s) {
      final tod = s.toTimeOfDay();
      final totalMins = (tod.hour * 60 + tod.minute + offsetMinutes) % 1440;
      final newHour = (totalMins ~/ 60) % 24;
      final newMin = totalMins % 60;
      final dt = DateTime(2026, 1, 1, newHour, newMin);
      final formattedTime = DateFormat('hh:mm a').format(dt);
      return s.copyWith(targetTime: formattedTime);
    }).toList();

    final activeId = _computeActiveSlotId(updatedList, DateTime.now());
    state = state.copyWith(
      slots: updatedList,
      activeSlotId: activeId,
      isCustomized: true,
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      for (final s in updatedList) {
        await prefs.setString('$_prefKeyPrefix${s.slotId}', s.targetTime);
      }
    } catch (_) {}
  }

  /// Load Rumetha's preset (11:00 AM Breakfast, 3:00 PM Lunch, 7:45 PM Dinner)
  Future<void> loadRumethaPreset() async {
    final slots = MealScheduleSlot.rumethaSchedule;
    final activeId = _computeActiveSlotId(slots, DateTime.now());
    state = state.copyWith(
      slots: slots,
      activeSlotId: activeId,
      isCustomized: true,
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      for (final s in slots) {
        await prefs.setString('$_prefKeyPrefix${s.slotId}', s.targetTime);
      }
    } catch (_) {}
  }

  /// Load standard early schedule (8:30 AM Breakfast, 1:00 PM Lunch, 8:00 PM Dinner)
  Future<void> loadStandardPreset() async {
    final slots = MealScheduleSlot.standardSchedule;
    final activeId = _computeActiveSlotId(slots, DateTime.now());
    state = state.copyWith(
      slots: slots,
      activeSlotId: activeId,
      isCustomized: true,
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      for (final s in slots) {
        await prefs.setString('$_prefKeyPrefix${s.slotId}', s.targetTime);
      }
    } catch (_) {}
  }
}

final patientScheduleProvider =
    NotifierProvider<PatientScheduleController, PatientScheduleState>(
      PatientScheduleController.new,
    );
