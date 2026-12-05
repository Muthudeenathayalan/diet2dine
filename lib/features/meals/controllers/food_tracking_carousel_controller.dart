import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/food_combination_model.dart';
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
  @override
  FoodTrackingState build() {
    _loadFromPreferences();
    return const FoodTrackingState();
  }

  static const String _prefPrefix = 'tracked_combo_';
  bool _hasLoadedPrefs = false;

  Future<void> _loadFromPreferences() async {
    if (_hasLoadedPrefs) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _hasLoadedPrefs = true;
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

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
        final savedComboId = prefs.getString('$_prefPrefix${todayStr}_${cat}_id');
        if (savedComboId != null && savedComboId.isNotEmpty) {
          newSelected[cat] = savedComboId;
        }
        final isTracked = prefs.getBool('$_prefPrefix${todayStr}_${cat}_tracked');
        if (isTracked != null) {
          newTracked[cat] = isTracked;
        }
      }

      // Restore custom added items
      final Map<String, List<ComboFoodItem>> loadedCustom = {};
      final customJson = prefs.getString('$_prefPrefix${todayStr}_custom_items');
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
        } catch (_) {}
      }

      // Restore unselected item IDs
      final Map<String, Set<String>> loadedUnselected = {};
      final unselectedJson = prefs.getString('$_prefPrefix${todayStr}_unselected_items');
      if (unselectedJson != null) {
        try {
          final decoded = jsonDecode(unselectedJson) as Map<String, dynamic>;
          decoded.forEach((key, val) {
            if (val is List) {
              loadedUnselected[key] = val.map((e) => e.toString()).toSet();
            }
          });
        } catch (_) {}
      }

      state = state.copyWith(
        selectedComboIds: newSelected,
        trackedCategories: newTracked,
        customAddedItems: loadedCustom.isNotEmpty ? loadedCustom : null,
        unselectedItemIds: loadedUnselected.isNotEmpty ? loadedUnselected : null,
      );
    } catch (_) {}
  }

  Future<void> _saveItemCustomizations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

      // Save custom items
      final customMap = <String, dynamic>{};
      state.customAddedItems.forEach((comboId, list) {
        customMap[comboId] = list.map((i) => i.toMap()).toList();
      });
      await prefs.setString(
        '$_prefPrefix${todayStr}_custom_items',
        jsonEncode(customMap),
      );

      // Save unselected items
      final unselectedMap = <String, dynamic>{};
      state.unselectedItemIds.forEach((comboId, set) {
        unselectedMap[comboId] = set.toList();
      });
      await prefs.setString(
        '$_prefPrefix${todayStr}_unselected_items',
        jsonEncode(unselectedMap),
      );
    } catch (_) {}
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

  Future<bool> tickCombination({
    required FoodCombinationModel combination,
    required String userId,
    required String planId,
    required int planVersion,
    String status = 'completed',
    String? actualQuantity,
    String? skipReason,
    String? patientNote,
    String? localDate,
  }) async {
    final targetDateStr =
        localDate ?? DateFormat('yyyy-MM-dd').format(DateTime.now());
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

    final updatedCombos = Map<String, String>.from(state.selectedComboIds);
    updatedCombos[cat] = combination.id;

    final updatedTracked = Map<String, bool>.from(state.trackedCategories);
    updatedTracked[cat] = newTrackedState;

    state = state.copyWith(
      selectedComboIds: updatedCombos,
      trackedCategories: updatedTracked,
    );

    // Persist to SharedPreferences for today
    if (localDate == null ||
        localDate == DateFormat('yyyy-MM-dd').format(DateTime.now())) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
            '$_prefPrefix${targetDateStr}_${cat}_id', combination.id);
        await prefs.setBool(
          '$_prefPrefix${targetDateStr}_${cat}_tracked',
          newTrackedState,
        );
      } catch (_) {}
    }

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

    // Synchronize with MealActionController for Today's screen progress & Firestore logs
    try {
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
        totalAssignedMeals: 5,
      );
    } catch (_) {}

    return newTrackedState;
  }
}

final foodTrackingCarouselProvider =
    NotifierProvider<FoodTrackingCarouselController, FoodTrackingState>(
      FoodTrackingCarouselController.new,
    );
