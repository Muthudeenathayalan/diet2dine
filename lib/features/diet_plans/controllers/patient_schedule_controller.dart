import 'dart:async';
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
      var normalized = slotId.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
      if (normalized == 'bedtime') normalized = 'bed_time';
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
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _cloudSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _planSub;

  String _normalizeSlotId(String slotId) =>
      slotId.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');

  @override
  PatientScheduleState build() {
    var disposed = false;
    _cloudSub?.cancel();
    _cloudSub = null;
    _planSub?.cancel();
    _planSub = null;
    ref.onDispose(() {
      disposed = true;
      _cloudSub?.cancel();
      _cloudSub = null;
      _planSub?.cancel();
      _planSub = null;
    });

    final uid = FirebaseConfig.isFirebaseInitialized
        ? ref.watch(authStateProvider).value?.uid
        : null;
    final defaultSlots = MealScheduleSlot.standardSchedule;
    final activeId = _computeActiveSlotId(defaultSlots, DateTime.now());
    Future.microtask(() async {
      await _loadFromPreferences(defaultSlots);
      if (disposed || uid == null || uid.isEmpty) return;
      _listenToPatientSchedule(uid, isDisposed: () => disposed);
    });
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
      final user = FirebaseConfig.isFirebaseInitialized
          ? ref.read(currentUserModelProvider).value
          : null;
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

    final normalized = _normalizeSlotId(slotId);
    final updatedList = state.slots.map((s) {
      if (_normalizeSlotId(s.slotId) == normalized) {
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

    await _persistAndSyncSlots(updatedList, onlySlotId: normalized);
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

    await _persistAndSyncSlots(updatedList);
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

    await _persistAndSyncSlots(slots);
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

    await _persistAndSyncSlots(slots);
  }

  void _listenToPatientSchedule(
    String uid, {
    required bool Function() isDisposed,
  }) {
    if (!FirebaseConfig.isFirebaseInitialized || uid.isEmpty) return;
    try {
      _cloudSub?.cancel();
      _cloudSub = FirebaseConfig.firestore
          .collection('patients')
          .doc(uid)
          .snapshots()
          .listen(
            (doc) {
              if (isDisposed()) return;
              final data = doc.data();
              final rawSchedule = data?['circadianSchedule'];
              if (rawSchedule is! Map) return;
              final updatedSlots = List<MealScheduleSlot>.from(state.slots);
              var anyChanged = false;
              for (int i = 0; i < updatedSlots.length; i++) {
                final s = updatedSlots[i];
                final norm = _normalizeSlotId(s.slotId);
                final cloudTime = rawSchedule[norm]?.toString().trim();
                if (cloudTime != null &&
                    cloudTime.isNotEmpty &&
                    cloudTime != s.targetTime) {
                  updatedSlots[i] = s.copyWith(targetTime: cloudTime);
                  anyChanged = true;
                }
              }
              if (!anyChanged) return;
              final activeId = _computeActiveSlotId(
                updatedSlots,
                DateTime.now(),
              );
              state = state.copyWith(
                slots: updatedSlots,
                activeSlotId: activeId,
              );
              unawaited(_cacheSlotsToPrefs(updatedSlots, uid: uid));
            },
            onError: (Object e) {
              debugPrint('[PatientScheduleController] cloud stream note: $e');
            },
          );

      _planSub?.cancel();
      _planSub = FirebaseConfig.firestore
          .collection('diet_plans')
          .where('userId', isEqualTo: uid)
          .where('status', isEqualTo: 'published')
          .snapshots()
          .listen(
            (snap) {
              if (isDisposed() || snap.docs.isEmpty) return;
              final docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
                snap.docs,
              )..sort((a, b) {
                  final av = (a.data()['version'] as num?)?.toInt() ?? 0;
                  final bv = (b.data()['version'] as num?)?.toInt() ?? 0;
                  return bv.compareTo(av);
                });
              final topPlan = docs.first.data();
              final rawMeals = topPlan['meals'] as List<dynamic>? ?? const [];
              if (rawMeals.isEmpty) return;

              final planTimeMap = <String, String>{};
              for (final item in rawMeals) {
                if (item is! Map) continue;
                final mt = _normalizeSlotId((item['mealType'] ?? '').toString());
                final t = (item['time'] ?? '').toString().trim();
                if (mt.isNotEmpty && t.isNotEmpty) {
                  planTimeMap[mt] = t;
                }
              }
              if (planTimeMap.isEmpty) return;

              final updatedSlots = List<MealScheduleSlot>.from(state.slots);
              var anyChanged = false;
              for (int i = 0; i < updatedSlots.length; i++) {
                final s = updatedSlots[i];
                final norm = _normalizeSlotId(s.slotId);
                final t = planTimeMap[norm];
                if (t != null && t.isNotEmpty && t != s.targetTime) {
                  updatedSlots[i] = s.copyWith(targetTime: t);
                  anyChanged = true;
                }
              }
              if (!anyChanged) return;
              final activeId = _computeActiveSlotId(
                updatedSlots,
                DateTime.now(),
              );
              state = state.copyWith(
                slots: updatedSlots,
                activeSlotId: activeId,
              );
              unawaited(_cacheSlotsToPrefs(updatedSlots, uid: uid));
            },
            onError: (Object e) {
              debugPrint('[PatientScheduleController] plan stream note: $e');
            },
          );
    } catch (e) {
      debugPrint('[PatientScheduleController] cloud subscribe note: $e');
    }
  }

  Future<void> _cacheSlotsToPrefs(
    List<MealScheduleSlot> slots, {
    String? uid,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userPrefix = (uid != null && uid.isNotEmpty) ? '${uid}_' : '';
      for (final s in slots) {
        final norm = _normalizeSlotId(s.slotId);
        await prefs.setString('$_prefKeyPrefix$userPrefix$norm', s.targetTime);
      }
    } catch (_) {}
  }

  Future<void> _persistAndSyncSlots(
    List<MealScheduleSlot> slots, {
    String? onlySlotId,
  }) async {
    try {
      final uid = FirebaseConfig.isFirebaseInitialized
          ? (ref.read(currentUserModelProvider).value?.uid ??
                ref.read(authStateProvider).value?.uid)
          : null;
      await _cacheSlotsToPrefs(slots, uid: uid);

      if (FirebaseConfig.isFirebaseInitialized && uid != null && uid.isNotEmpty) {
        final circadianMap = <String, String>{};
        for (final s in slots) {
          final norm = _normalizeSlotId(s.slotId);
          if (onlySlotId == null || norm == onlySlotId) {
            circadianMap[norm] = s.targetTime;
          }
        }
        if (circadianMap.isNotEmpty) {
          await FirebaseConfig.firestore.collection('patients').doc(uid).set({
            'circadianSchedule': circadianMap,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      }
    } catch (e) {
      debugPrint('[PatientScheduleController] persist/sync note: $e');
    }
  }
}

final patientScheduleProvider =
    NotifierProvider<PatientScheduleController, PatientScheduleState>(
      PatientScheduleController.new,
    );
