import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../diet_plans/models/meal_model.dart';
import '../models/clinical_meal_swap_model.dart';

final mealSwapProvider =
    NotifierProvider<MealSwapController, Map<String, ClinicalMealSwapModel>>(
  MealSwapController.new,
);

class MealSwapController extends Notifier<Map<String, ClinicalMealSwapModel>> {
  static const String _prefKeyPrefix = 'diet2dine_meal_swaps_';

  @override
  Map<String, ClinicalMealSwapModel> build() {
    final user = ref.watch(currentUserModelProvider).value;
    final uid = user?.uid ?? 'guest_patient';

    Future.microtask(() => _loadPersistedSwaps(uid));

    return <String, ClinicalMealSwapModel>{};
  }

  String _normalizeSlotId(String slotId) {
    final s = slotId.toLowerCase().trim().replaceAll('-', '_').replaceAll(' ', '_');
    if (s.contains('breakfast')) return 'breakfast';
    if (s.contains('lunch')) return 'lunch';
    if (s.contains('dinner')) return 'dinner';
    if (s.contains('snack') || s.contains('workout') || s.contains('tea')) {
      return 'pre_workout';
    }
    if (s.contains('bed') || s.contains('night')) return 'bed_time';
    if (s.startsWith('custom_')) return s;
    return 'others';
  }

  Future<void> _loadPersistedSwaps(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      final raw = prefs.getString('$_prefKeyPrefix$uid');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final loaded = <String, ClinicalMealSwapModel>{};
        decoded.forEach((key, value) {
          loaded[key] = ClinicalMealSwapModel.fromMap(value as Map<String, dynamic>);
        });
        state = loaded;
      }
    } catch (e) {
      debugPrint('[MealSwapController] Failed to load persisted swaps: $e');
    }
  }

  Future<void> _persistSwaps(String uid, Map<String, ClinicalMealSwapModel> swaps) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final mapToSave = swaps.map((k, v) => MapEntry(k, v.toMap()));
      await prefs.setString('$_prefKeyPrefix$uid', jsonEncode(mapToSave));
    } catch (e) {
      debugPrint('[MealSwapController] Failed to save swaps: $e');
    }
  }

  /// Sets a clinically approved swap for the given meal slot
  Future<void> swapMeal(String rawSlotId, ClinicalMealSwapModel swap) async {
    final user = ref.read(currentUserModelProvider).value;
    final uid = user?.uid ?? 'guest_patient';
    final normalized = _normalizeSlotId(rawSlotId);

    final updated = Map<String, ClinicalMealSwapModel>.from(state);
    updated[normalized] = swap;
    state = updated;

    await _persistSwaps(uid, updated);

    // Sync to Firestore for Clinical Auditing & Dashboard Triage
    if (uid != 'guest_patient') {
      try {
        final today = DateTime.now().toIso8601String().split('T').first;
        final swapDocId = '${uid}_${normalized}_$today';
        await FirebaseConfig.firestore.collection('meal_swaps').doc(swapDocId).set({
          'userId': uid,
          'slotId': normalized,
          'date': today,
          'dishName': swap.dishName,
          'portion': swap.portion,
          'calories': swap.calories,
          'proteinGrams': swap.proteinGrams,
          'carbsGrams': swap.carbsGrams,
          'fatsGrams': swap.fatsGrams,
          'fiberGrams': swap.fiberGrams,
          'clinicalRationale': swap.clinicalRationale,
          'clinicalTags': swap.clinicalTags,
          'swappedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        await FirebaseConfig.firestore.collection('daily_logs').doc('${uid}_$today').set({
          'userId': uid,
          'date': today,
          'swappedSlots': {
            normalized: swap.dishName,
          },
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('[MealSwapController] Firestore sync note: $e');
      }
    }
  }

  /// Reverts a swapped meal slot back to the original dietitian published meal
  Future<void> revertMeal(String rawSlotId) async {
    final user = ref.read(currentUserModelProvider).value;
    final uid = user?.uid ?? 'guest_patient';
    final normalized = _normalizeSlotId(rawSlotId);

    final updated = Map<String, ClinicalMealSwapModel>.from(state);
    updated.remove(normalized);
    state = updated;

    await _persistSwaps(uid, updated);

    if (uid != 'guest_patient') {
      try {
        final today = DateTime.now().toIso8601String().split('T').first;
        final swapDocId = '${uid}_${normalized}_$today';
        await FirebaseConfig.firestore.collection('meal_swaps').doc(swapDocId).delete();
        await FirebaseConfig.firestore.collection('daily_logs').doc('${uid}_$today').set({
          'userId': uid,
          'date': today,
          'swappedSlots': {
            normalized: FieldValue.delete(),
          },
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('[MealSwapController] Firestore revert note: $e');
      }
    }
  }

  /// Checks if the slot is currently swapped
  bool isSlotSwapped(String rawSlotId) {
    final normalized = _normalizeSlotId(rawSlotId);
    return state.containsKey(normalized);
  }

  /// Returns the active swap for the slot, or null if original is active
  ClinicalMealSwapModel? getActiveSwap(String rawSlotId) {
    final normalized = _normalizeSlotId(rawSlotId);
    return state[normalized];
  }

  /// Resolves the effective MealModel: returns the swapped MealModel if swapped,
  /// otherwise returns originalMeal.
  MealModel resolveMeal(String rawSlotId, MealModel originalMeal) {
    final normalized = _normalizeSlotId(rawSlotId);
    final swap = state[normalized];
    if (swap != null) {
      return swap.toMealModel(
        mealId: originalMeal.mealId,
        time: originalMeal.time,
      );
    }
    return originalMeal;
  }
}

