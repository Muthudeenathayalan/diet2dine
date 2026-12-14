import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/firebase/firebase_config.dart';
import '../../auth/controllers/auth_controller.dart';
import '../models/food_combination_model.dart';
import '../models/meal_tracking_date_policy.dart';
import 'meal_controller.dart';

class FoodTrackingState {
  final String activeCategory; // 'breakfast', 'lunch', 'dinner', 'pre_workout', 'bed_time', 'others'
  final Map<String, String> selectedComboIds; // category -> comboId
  final Map<String, bool> trackedCategories; // category -> isTicked/tracked
  final Map<String, Set<String>> unselectedItemIds; // comboId -> unselected itemIds
  final Map<String, List<ComboFoodItem>> customAddedItems; // comboId -> custom added items
  final bool isAutoSwiping;

  const FoodTrackingState({
    this.activeCategory = 'breakfast',
    this.selectedComboIds = const {
      'breakfast': 'breakfast_combo_1',
      'lunch': 'lunch_combo_1',
      'dinner': 'dinner_combo_1',
      'pre_workout': 'pre_workout_combo_1',
      'bed_time': 'bed_time_combo_1',
      'others': 'others_combo_1',
    },
    this.trackedCategories = const {},
    this.unselectedItemIds = const {},
    this.customAddedItems = const {},
    this.isAutoSwiping = true,
  });

  bool isItemChecked(String comboId, String itemId) {
    final unselected = unselectedItemIds[comboId] ?? {};
    return !unselected.contains(itemId);
  }

  FoodTrackingState copyWith({
    String? activeCategory,
    Map<String, String>? selectedComboIds,
    Map<String, bool>? trackedCategories,
    Map<String, Set<String>>? unselectedItemIds,
    Map<String, List<ComboFoodItem>>? customAddedItems,
    bool? isAutoSwiping,
  }) {
    return FoodTrackingState(
      activeCategory: activeCategory ?? this.activeCategory,
      selectedComboIds: selectedComboIds ?? this.selectedComboIds,
      trackedCategories: trackedCategories ?? this.trackedCategories,
      unselectedItemIds: unselectedItemIds ?? this.unselectedItemIds,
      customAddedItems: customAddedItems ?? this.customAddedItems,
      isAutoSwiping: isAutoSwiping ?? this.isAutoSwiping,
    );
  }
}

class FoodTrackingCarouselController extends Notifier<FoodTrackingState> {
  String _activeUid = 'guest';
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _cloudSub;

  @override
  FoodTrackingState build() {
    var disposed = false;
    _cloudSub?.cancel();
    _cloudSub = null;
    ref.onDispose(() {
      disposed = true;
      _cloudSub?.cancel();
      _cloudSub = null;
    });

    final uid =
        ref.watch(currentUserModelProvider.select((u) => u.value?.uid)) ??
        'guest';
    _activeUid = uid;
    _hasLoadedPrefs = false;
    Future.microtask(() async {
      await _loadFromPreferences(uid);
      if (disposed || _activeUid != uid) return;
      _listenToCloudCustomizations(uid, isDisposed: () => disposed);
    });
    return const FoodTrackingState();
  }

  static const String _prefPrefix = 'tracked_combo_';
  bool _hasLoadedPrefs = false;

  String _scopedPrefix(String uid, String todayStr) =>
      '$_prefPrefix${uid}_${todayStr}_';

  Future<void> _loadFromPreferences(String uid) async {
    if (_hasLoadedPrefs) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_activeUid != uid) return;
      _hasLoadedPrefs = true;
      final todayStr = MealTrackingDatePolicy.formatYmd(
        MealTrackingDatePolicy.clinicToday(),
      );
      final prefix = _scopedPrefix(uid, todayStr);

      final newSelected = Map<String, String>.from(state.selectedComboIds);
      final newTracked = Map<String, bool>.from(state.trackedCategories);

      for (final cat in [
        'breakfast',
        'lunch',
        'dinner',
        'pre_workout',
        'bed_time',
        'others'
      ]) {
        final savedComboId = prefs.getString('$prefix${cat}_id');
        if (savedComboId != null && savedComboId.isNotEmpty) {
          newSelected[cat] = savedComboId;
        }
        final isTracked = prefs.getBool('$prefix${cat}_tracked');
        if (isTracked != null) {
          newTracked[cat] = isTracked;
        }
      }

      // Restore custom added items
      final Map<String, List<ComboFoodItem>> loadedCustom = {};
      final customJson = prefs.getString('${prefix}custom_items');
      if (customJson != null) {
        try {
          final decoded = jsonDecode(customJson) as Map<String, dynamic>;
          decoded.forEach((key, val) {
            if (val is List) {
              loadedCustom[key] = val
                  .map((e) => ComboFoodItem.fromMap(Map<String, dynamic>.from(e as Map)))
                  .toList();
            }
          });
        } catch (e) {
          debugPrint('[FoodTrackingCarouselController] Custom item restore note: $e');
        }
      }

      // Restore unselected item IDs
      final Map<String, Set<String>> loadedUnselected = {};
      final unselectedJson = prefs.getString('${prefix}unselected_items');
      if (unselectedJson != null) {
        try {
          final decoded = jsonDecode(unselectedJson) as Map<String, dynamic>;
          decoded.forEach((key, val) {
            if (val is List) {
              loadedUnselected[key] = val.map((e) => e.toString()).toSet();
            }
          });
        } catch (e) {
          debugPrint('[FoodTrackingCarouselController] Unselected restore note: $e');
        }
      }

      if (!ref.mounted) return;
      state = state.copyWith(
        selectedComboIds: newSelected,
        trackedCategories: newTracked,
        customAddedItems: loadedCustom.isNotEmpty ? loadedCustom : null,
        unselectedItemIds: loadedUnselected.isNotEmpty ? loadedUnselected : null,
      );
    } catch (e) {
      debugPrint('[FoodTrackingCarouselController] _loadFromPreferences note: $e');
    }
  }

  Future<void> _saveItemCustomizations() async {
    try {
      final uidSnapshot = _activeUid;
      final customSnapshot = Map<String, List<ComboFoodItem>>.from(
        state.customAddedItems,
      );
      final unselectedSnapshot = Map<String, Set<String>>.from(
        state.unselectedItemIds,
      );
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      final todayStr = MealTrackingDatePolicy.formatYmd(
        MealTrackingDatePolicy.clinicToday(),
      );
      final prefix = _scopedPrefix(uidSnapshot, todayStr);

      // Save custom items
      final customMap = <String, dynamic>{};
      customSnapshot.forEach((comboId, list) {
        customMap[comboId] = list.map((i) => i.toMap()).toList();
      });
      await prefs.setString(
        '${prefix}custom_items',
        jsonEncode(customMap),
      );

      // Save unselected items
      final unselectedMap = <String, dynamic>{};
      unselectedSnapshot.forEach((comboId, set) {
        unselectedMap[comboId] = set.toList();
      });
      await prefs.setString(
        '${prefix}unselected_items',
        jsonEncode(unselectedMap),
      );

      if (FirebaseConfig.isFirebaseInitialized &&
          uidSnapshot.isNotEmpty &&
          uidSnapshot != 'guest') {
        await FirebaseConfig.firestore
            .collection('users')
            .doc(uidSnapshot)
            .collection('daily_logs')
            .doc(todayStr)
            .set({
              'userId': uidSnapshot,
              'date': todayStr,
              'comboCustomAdded': customMap,
              'comboUnselectedIds': unselectedMap,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('[FoodTrackingCarouselController] _saveItemCustomizations note: $e');
    }
  }

  void _listenToCloudCustomizations(
    String uid, {
    required bool Function() isDisposed,
  }) {
    if (!FirebaseConfig.isFirebaseInitialized ||
        uid.isEmpty ||
        uid == 'guest') {
      return;
    }
    try {
      final todayStr = MealTrackingDatePolicy.formatYmd(
        MealTrackingDatePolicy.clinicToday(),
      );
      _cloudSub?.cancel();
      _cloudSub = FirebaseConfig.firestore
          .collection('users')
          .doc(uid)
          .collection('daily_logs')
          .doc(todayStr)
          .snapshots()
          .listen(
            (doc) {
              if (isDisposed() || _activeUid != uid) return;
              final data = doc.data();
              if (data == null) return;
              unawaited(_applyCloudCustomizations(uid, todayStr, data));
            },
            onError: (Object e) {
              debugPrint(
                '[FoodTrackingCarouselController] cloud stream note: $e',
              );
            },
          );
    } catch (e) {
      debugPrint('[FoodTrackingCarouselController] cloud subscribe note: $e');
    }
  }

  Future<void> _applyCloudCustomizations(
    String uid,
    String todayStr,
    Map<String, dynamic> data,
  ) async {
    try {
      var changed = false;
      final newSelected = Map<String, String>.from(state.selectedComboIds);
      final newTracked = Map<String, bool>.from(state.trackedCategories);
      var newCustom = state.customAddedItems;
      var newUnselected = state.unselectedItemIds;

      final rawSelected = data['comboSelectedIds'];
      if (rawSelected is Map) {
        rawSelected.forEach((k, v) {
          if (v is String && v.isNotEmpty) {
            newSelected[k.toString()] = v;
            changed = true;
          }
        });
      }

      final rawTracked = data['comboTrackedCategories'];
      if (rawTracked is Map) {
        rawTracked.forEach((k, v) {
          if (v is bool) {
            newTracked[k.toString()] = v;
            changed = true;
          }
        });
      }

      if (data.containsKey('comboCustomAdded') &&
          data['comboCustomAdded'] is Map) {
        final parsedCustom = <String, List<ComboFoodItem>>{};
        (data['comboCustomAdded'] as Map).forEach((key, val) {
          if (val is List) {
            final items = val
                .whereType<Map>()
                .map((m) => ComboFoodItem.fromMap(Map<String, dynamic>.from(m)))
                .toList();
            if (items.isNotEmpty) {
              parsedCustom[key.toString()] = items;
            }
          }
        });
        newCustom = parsedCustom;
        changed = true;
      }

      if (data.containsKey('comboUnselectedIds') &&
          data['comboUnselectedIds'] is Map) {
        final parsedUnselected = <String, Set<String>>{};
        (data['comboUnselectedIds'] as Map).forEach((key, val) {
          if (val is List) {
            parsedUnselected[key.toString()] =
                val.map((e) => e.toString()).toSet();
          }
        });
        newUnselected = parsedUnselected;
        changed = true;
      }

      if (!changed) return;

      state = state.copyWith(
        selectedComboIds: newSelected,
        trackedCategories: newTracked,
        customAddedItems: newCustom,
        unselectedItemIds: newUnselected,
      );

      final prefs = await SharedPreferences.getInstance();
      final prefix = _scopedPrefix(uid, todayStr);
      for (final entry in newSelected.entries) {
        await prefs.setString('$prefix${entry.key}_id', entry.value);
      }
      for (final entry in newTracked.entries) {
        await prefs.setBool('$prefix${entry.key}_tracked', entry.value);
      }
      final customMap = <String, dynamic>{};
      newCustom.forEach((comboId, list) {
        customMap[comboId] = list.map((i) => i.toMap()).toList();
      });
      await prefs.setString('${prefix}custom_items', jsonEncode(customMap));
      final unselectedMap = <String, dynamic>{};
      newUnselected.forEach((comboId, set) {
        unselectedMap[comboId] = set.toList();
      });
      await prefs.setString(
        '${prefix}unselected_items',
        jsonEncode(unselectedMap),
      );
    } catch (e) {
      debugPrint('[FoodTrackingCarouselController] cloud apply note: $e');
    }
  }

  void setActiveCategory(String category) {
    final normalized = category.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    if (state.activeCategory != normalized) {
      state = state.copyWith(activeCategory: normalized);
    }
  }

  void setAutoSwiping(bool isSwiping) {
    if (state.isAutoSwiping != isSwiping) {
      state = state.copyWith(isAutoSwiping: isSwiping);
    }
  }

  void selectAllItems(String comboId) {
    final currentUnselected = Map<String, Set<String>>.from(state.unselectedItemIds);
    currentUnselected[comboId] = {};
    state = state.copyWith(unselectedItemIds: currentUnselected);
    _saveItemCustomizations();
  }

  void deselectAllItems(String comboId, List<ComboFoodItem> allItems) {
    final currentUnselected = Map<String, Set<String>>.from(state.unselectedItemIds);
    currentUnselected[comboId] = allItems.map((e) => e.id).toSet();
    state = state.copyWith(unselectedItemIds: currentUnselected);
    _saveItemCustomizations();
  }

  ComboNutrientTotal getNutrientsForCombo(FoodCombinationModel combo) {
    final unselected = state.unselectedItemIds[combo.id] ?? {};
    final custom = state.customAddedItems[combo.id] ?? [];
    return combo.calculateNutrients(
      unselectedItemIds: unselected,
      customItems: custom,
    );
  }

  void toggleItemChecked(String comboId, String itemId) {
    final currentUnselected = Map<String, Set<String>>.from(state.unselectedItemIds);
    final comboSet = Set<String>.from(currentUnselected[comboId] ?? {});

    if (comboSet.contains(itemId)) {
      comboSet.remove(itemId);
    } else {
      comboSet.add(itemId);
    }

    currentUnselected[comboId] = comboSet;
    state = state.copyWith(unselectedItemIds: currentUnselected);
    _saveItemCustomizations();
  }

  void addCustomItem(String comboId, ComboFoodItem item) {
    final currentCustom = Map<String, List<ComboFoodItem>>.from(state.customAddedItems);
    final list = List<ComboFoodItem>.from(currentCustom[comboId] ?? [])..add(item);
    currentCustom[comboId] = list;
    state = state.copyWith(customAddedItems: currentCustom);
    _saveItemCustomizations();
  }

  void removeCustomItem(String comboId, String itemId) {
    final currentCustom = Map<String, List<ComboFoodItem>>.from(state.customAddedItems);
    final existing = currentCustom[comboId];
    if (existing == null || existing.isEmpty) return;
    final filtered = existing.where((i) => i.id != itemId).toList();
    if (filtered.isEmpty) {
      currentCustom.remove(comboId);
    } else {
      currentCustom[comboId] = filtered;
    }
    state = state.copyWith(customAddedItems: currentCustom);
    _saveItemCustomizations();
  }

  Future<bool> tickCombination({
    required FoodCombinationModel combination,
    required String userId,
    required String planId,
    required int planVersion,
    int? totalAssignedMeals,
    String status = 'completed',
    String? actualQuantity,
    String? skipReason,
    String? patientNote,
    String? localDate,
  }) async {
    final clinicTodayStr = MealTrackingDatePolicy.formatYmd(
      MealTrackingDatePolicy.clinicToday(),
    );
    final targetDateStr = localDate ?? clinicTodayStr;
    final dateValidation = MealTrackingDatePolicy.validateString(targetDateStr);
    if (!dateValidation.canLog) {
      throw StateError(
        dateValidation.reasonMessage ?? 'Meal logging is disabled for this date.',
      );
    }

    final cat = combination.category.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    final normStatus = status == 'partial' || status == 'skipped'
        ? status
        : 'completed';
    final isExplicitUpdate = actualQuantity != null ||
        skipReason != null ||
        patientNote != null ||
        normStatus != 'completed';
    final isAlreadySelectedAndTracked =
        (state.selectedComboIds[cat] == combination.id) &&
        (state.trackedCategories[cat] == true);

    final newTrackedState = normStatus == 'completed'
        ? (isExplicitUpdate ? true : !isAlreadySelectedAndTracked)
        : false;

    final prevState = state;
    final updatedCombos = Map<String, String>.from(state.selectedComboIds);
    updatedCombos[cat] = combination.id;

    final updatedTracked = Map<String, bool>.from(state.trackedCategories);
    updatedTracked[cat] = newTrackedState;

    state = state.copyWith(
      selectedComboIds: updatedCombos,
      trackedCategories: updatedTracked,
    );

    // Calculate dynamic nutrients and list of consumed items for dietitian
    final unselected = state.unselectedItemIds[combination.id] ?? {};
    final custom = state.customAddedItems[combination.id] ?? [];
    final allItems = [...combination.itemDetails, ...custom];
    final consumed = allItems.where((i) => !unselected.contains(i.id)).toList();
    final nutrients = combination.calculateNutrients(
      unselectedItemIds: unselected,
      customItems: custom,
    );

    String mealLogName;
    if (consumed.length == allItems.length) {
      mealLogName = '${combination.title} (All ${allItems.length} items • ${nutrients.totalCalories} kcal)';
    } else if (consumed.isEmpty) {
      mealLogName = '${combination.title} (Logged without specific items)';
    } else {
      final names = consumed.map((i) => i.name).join(', ');
      mealLogName = '${combination.title} (Ate: $names • ${nutrients.totalCalories} kcal)';
    }

    try {
      if (FirebaseConfig.isFirebaseInitialized) {
        final mealController = ref.read(mealControllerProvider.notifier);
        await mealController.toggleMeal(
          userId: userId,
          planId: planId.isNotEmpty ? planId : 'diet2dine_plan_standard',
          planVersion: planVersion > 0 ? planVersion : 1,
          mealId: cat,
          mealName: mealLogName,
          localDate: targetDateStr,
          completed: normStatus == 'completed' ? newTrackedState : false,
          status: normStatus,
          actualQuantity: actualQuantity,
          skipReason: skipReason,
          patientNote: patientNote,
          totalAssignedMeals:
              totalAssignedMeals != null && totalAssignedMeals > 0
              ? totalAssignedMeals
              : 3,
        );
      }

      // Persist scoped local preference after remote/local check-in succeeds
      if (targetDateStr == clinicTodayStr) {
        try {
          final effectiveUid = userId.isNotEmpty ? userId : _activeUid;
          final prefs = await SharedPreferences.getInstance();
          final prefix = _scopedPrefix(effectiveUid, targetDateStr);
          await prefs.setString('$prefix${cat}_id', combination.id);
          await prefs.setBool('$prefix${cat}_tracked', newTrackedState);

          if (ref.mounted &&
              FirebaseConfig.isFirebaseInitialized &&
              effectiveUid.isNotEmpty &&
              effectiveUid != 'guest') {
            await FirebaseConfig.firestore
                .collection('users')
                .doc(effectiveUid)
                .collection('daily_logs')
                .doc(targetDateStr)
                .set({
                  'userId': effectiveUid,
                  'date': targetDateStr,
                  'comboSelectedIds': state.selectedComboIds,
                  'comboTrackedCategories': state.trackedCategories,
                  'updatedAt': FieldValue.serverTimestamp(),
                }, SetOptions(merge: true));
          }
        } catch (e) {
          debugPrint('[FoodTrackingCarouselController] Pref persist note: $e');
        }
      }
      return newTrackedState;
    } catch (e) {
      if (ref.mounted) {
        state = prevState;
      }
      debugPrint('[FoodTrackingCarouselController] tickCombination error: $e');
      rethrow;
    }
  }
}

final foodTrackingCarouselProvider =
    NotifierProvider<FoodTrackingCarouselController, FoodTrackingState>(
      FoodTrackingCarouselController.new,
    );
