import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/firebase/firebase_config.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../questionnaires/models/clinical_intake_profile.dart';
import '../models/food_combination_model.dart';
import '../models/meal_tracking_date_policy.dart';

class DiarySlotDef {
  final String id;
  final String label;

  const DiarySlotDef(this.id, this.label);
}

const List<DiarySlotDef> selfFoodDiarySlots = [
  DiarySlotDef('breakfast', 'Breakfast'),
  DiarySlotDef('morning_snack', 'Morning Snack'),
  DiarySlotDef('lunch', 'Lunch'),
  DiarySlotDef('afternoon_snack', 'Afternoon Snack'),
  DiarySlotDef('dinner', 'Dinner'),
];

class MacroTargetSummary {
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatsGrams;
  final bool hasBiometrics;
  final String effectiveGoalMode; // 'growth' | 'maintain' | 'loss'
  final String goalLabel;
  final String contextSummary;

  const MacroTargetSummary({
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatsGrams,
    this.hasBiometrics = true,
    this.effectiveGoalMode = 'maintain',
    this.goalLabel = 'Maintain',
    this.contextSummary = 'Balanced Daily Target',
  });

  static double activityFactorFor(String activityLevel) {
    switch (activityLevel) {
      case 'sedentary':
        return 1.2;
      case 'moderate':
        return 1.55;
      case 'active':
        return 1.725;
      case 'light':
      default:
        return 1.375;
    }
  }

  /// Assigns personalized Calorie, Protein, Carbs & Fats targets directly from
  /// user biometrics (heightCm, latestWeightKg / intake weight, age, gender, BMI)
  /// and goal focus ('growth' vs 'maintain' vs 'loss').
  static MacroTargetSummary compute({
    required ClinicalIntakeProfile intake,
    double? latestWeightKg,
    String goalModeOverride = 'auto', // 'auto' | 'growth' | 'maintain' | 'loss'
    String activityLevel = 'light',
    int? overrideCalories,
  }) {
    final effectiveWeightKg = (latestWeightKg != null && latestWeightKg > 25)
        ? latestWeightKg
        : intake.weightKg;
    final hasValidBiometrics =
        effectiveWeightKg > 25 && intake.heightCm > 90 && intake.age > 5;
    final hasManualCalories = overrideCalories != null && overrideCalories >= 900;

    if (!hasValidBiometrics && !hasManualCalories) {
      return const MacroTargetSummary(
        calories: 0,
        proteinGrams: 0,
        carbsGrams: 0,
        fatsGrams: 0,
        hasBiometrics: false,
        effectiveGoalMode: 'maintain',
        goalLabel: 'Pending',
        contextSummary: 'Complete Clinical Health Form to calculate targets',
      );
    }

    final weightKg = effectiveWeightKg > 25 ? effectiveWeightKg : 60.0;
    final heightCm = intake.heightCm > 90 ? intake.heightCm : 160.0;
    final age = intake.age > 5 ? intake.age : 30;
    final heightM = heightCm / 100.0;
    final bmi = weightKg / (heightM * heightM);
    final idealWeightKg = 22.0 * heightM * heightM;

    final rawGoal = <String>[
      ...intake.effectivePrimaryGoals,
      if (intake.primaryGoal.trim().isNotEmpty) intake.primaryGoal.trim(),
      if (intake.customGoal != null && intake.customGoal!.trim().isNotEmpty)
        intake.customGoal!.trim(),
    ].join(' ').toLowerCase();

    late String mode;
    if (goalModeOverride == 'growth' ||
        goalModeOverride == 'maintain' ||
        goalModeOverride == 'loss') {
      mode = goalModeOverride;
    } else if (rawGoal.contains('gain') ||
        rawGoal.contains('muscle') ||
        rawGoal.contains('growth') ||
        rawGoal.contains('bulk') ||
        rawGoal.contains('sports') ||
        (bmi < 18.5 && !rawGoal.contains('loss'))) {
      mode = 'growth';
    } else if ((rawGoal.contains('loss') ||
            rawGoal.contains('deficit') ||
            rawGoal.contains('reduce') ||
            rawGoal.contains('fat') ||
            rawGoal.contains('recomp') ||
            ((rawGoal.contains('pcos') || rawGoal.contains('diabet')) &&
                bmi >= 25.0)) &&
        bmi >= 18.5) {
      mode = 'loss';
    } else {
      mode = 'maintain';
    }

    final bmr = ClinicalIntakeProfile.computeBmr(
      weightKg: weightKg,
      heightCm: heightCm,
      age: age,
      gender: intake.gender,
    );
    double tdee = bmr * activityFactorFor(activityLevel);

    if (mode == 'growth') {
      tdee += bmi < 18.5 ? 450 : 350;
    } else if (mode == 'loss') {
      tdee -= 350;
    }

    final int targetCalories = hasManualCalories
        ? overrideCalories
        : tdee.round().clamp(1200, 4200);

    // Weight- and height-scaled Protein & Fats + remainder Carbs
    final conditionsLower =
        intake.medicalConditions.map((e) => e.toLowerCase()).join(' ');
    final needsLowerGlycemic = conditionsLower.contains('diabet') ||
        conditionsLower.contains('pcos') ||
        conditionsLower.contains('sugar') ||
        rawGoal.contains('pcos') ||
        rawGoal.contains('diabet');

    late double refWeight;
    late double proteinPerKg;
    late double fatPerKg;
    late String goalLabel;

    if (mode == 'growth') {
      refWeight = weightKg > idealWeightKg ? weightKg : idealWeightKg;
      proteinPerKg = 1.6;
      fatPerKg = 0.90;
      goalLabel = 'Growth';
    } else if (mode == 'loss') {
      // Adjusted ideal body weight protects lean mass without overshooting calories
      refWeight = weightKg > idealWeightKg
          ? idealWeightKg + 0.25 * (weightKg - idealWeightKg)
          : weightKg;
      proteinPerKg = needsLowerGlycemic ? 1.4 : 1.3;
      fatPerKg = 0.75;
      goalLabel = 'Fat Loss';
    } else {
      refWeight = weightKg;
      proteinPerKg = needsLowerGlycemic ? 1.2 : 1.1;
      fatPerKg = 0.85;
      goalLabel = 'Maintain';
    }

    double proteinG = (refWeight * proteinPerKg);
    // Keep protein within safe 15% - 35% of calories
    final minPro = (targetCalories * 0.15) / 4.0;
    final maxPro = (targetCalories * 0.35) / 4.0;
    proteinG = proteinG.clamp(minPro, maxPro);

    double fatsG = (refWeight * fatPerKg);
    final minFat = ((targetCalories * 0.20) / 9.0).clamp(32.0, 200.0);
    final maxFat = (targetCalories * 0.35) / 9.0;
    fatsG = fatsG.clamp(minFat, maxFat);

    double remainingKcal =
        targetCalories - (proteinG * 4.0) - (fatsG * 9.0);
    if (remainingKcal < targetCalories * 0.30) {
      remainingKcal = targetCalories * 0.30;
    }
    double carbsG = remainingKcal / 4.0;

    // Slight glycemic carb moderation for Diabetes / PCOS on non-growth days
    if (needsLowerGlycemic && mode != 'growth' && carbsG > 140) {
      final deltaCarbs = (carbsG * 0.10);
      carbsG -= deltaCarbs;
      proteinG = (proteinG + (deltaCarbs * 0.5)).clamp(minPro, maxPro);
      fatsG = (fatsG + (deltaCarbs * 4.0 * 0.5) / 9.0).clamp(minFat, maxFat);
    }

    double round1(double v) => (v * 10).round() / 10.0;

    return MacroTargetSummary(
      calories: targetCalories,
      proteinGrams: round1(proteinG),
      carbsGrams: round1(carbsG),
      fatsGrams: round1(fatsG),
      hasBiometrics: hasValidBiometrics,
      effectiveGoalMode: mode,
      goalLabel: goalLabel,
      contextSummary: hasValidBiometrics
          ? '$goalLabel • ${heightCm.toStringAsFixed(0)} cm, ${weightKg.toStringAsFixed(1)} kg'
          : 'Custom Daily Target',
    );
  }
}

class SelfFoodDiaryState {
  /// date (YYYY-MM-DD) -> slotId -> items
  final Map<String, Map<String, List<ComboFoodItem>>> entriesByDate;
  /// date (YYYY-MM-DD) -> {adminVerified, verifiedByAdminName, verificationNote}
  final Map<String, Map<String, dynamic>> dailyMetaByDate;
  final int? customCalorieTarget;
  final String goalMode; // 'auto' | 'growth' | 'maintain' | 'loss'
  final String activityLevel; // 'sedentary' | 'light' | 'moderate' | 'active'

  const SelfFoodDiaryState({
    this.entriesByDate = const {},
    this.dailyMetaByDate = const {},
    this.customCalorieTarget,
    this.goalMode = 'auto',
    this.activityLevel = 'light',
  });

  Map<String, List<ComboFoodItem>> slotsForDate(String dateYmd) =>
      entriesByDate[dateYmd] ?? const {};

  bool isVerifiedForDate(String dateYmd) =>
      dailyMetaByDate[dateYmd]?['adminVerified'] == true;

  String? verifiedByForDate(String dateYmd) =>
      dailyMetaByDate[dateYmd]?['verifiedByAdminName'] as String?;

  String? verificationNoteForDate(String dateYmd) =>
      dailyMetaByDate[dateYmd]?['verificationNote'] as String?;

  SelfFoodDiaryState copyWith({
    Map<String, Map<String, List<ComboFoodItem>>>? entriesByDate,
    Map<String, Map<String, dynamic>>? dailyMetaByDate,
    int? customCalorieTarget,
    bool clearCustomTarget = false,
    String? goalMode,
    String? activityLevel,
  }) {
    return SelfFoodDiaryState(
      entriesByDate: entriesByDate ?? this.entriesByDate,
      dailyMetaByDate: dailyMetaByDate ?? this.dailyMetaByDate,
      customCalorieTarget: clearCustomTarget
          ? null
          : (customCalorieTarget ?? this.customCalorieTarget),
      goalMode: goalMode ?? this.goalMode,
      activityLevel: activityLevel ?? this.activityLevel,
    );
  }
}

class SelfFoodDiaryController extends Notifier<SelfFoodDiaryState> {
  String _activeUid = 'guest';
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _cloudSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _goalSettingsSub;

  @override
  SelfFoodDiaryState build() {
    var disposed = false;
    _cloudSub?.cancel();
    _cloudSub = null;
    _goalSettingsSub?.cancel();
    _goalSettingsSub = null;
    ref.onDispose(() {
      disposed = true;
      _cloudSub?.cancel();
      _cloudSub = null;
      _goalSettingsSub?.cancel();
      _goalSettingsSub = null;
    });

    if (FirebaseConfig.isFirebaseInitialized) {
      final uid = ref.watch(authStateProvider).value?.uid;
      if (uid != null && uid.isNotEmpty) {
        _activeUid = uid;
        Future.microtask(() async {
          if (disposed || !ref.mounted) return;
          await _loadFromPrefs(uid, isDisposed: () => disposed || !ref.mounted);
          if (disposed || !ref.mounted) return;
          _listenToCloud(uid, isDisposed: () => disposed || !ref.mounted);
        });
      } else {
        _activeUid = 'guest';
        Future.microtask(() async {
          if (disposed || !ref.mounted) return;
          await _loadFromPrefs('guest', isDisposed: () => disposed || !ref.mounted);
        });
      }
    }
    return const SelfFoodDiaryState();
  }

  String _entriesKey(String uid) => 'self_diary_entries_$uid';
  String _targetKey(String uid) => 'self_diary_kcal_target_$uid';
  String _goalModeKey(String uid) => 'self_diary_goal_mode_$uid';
  String _activityKey(String uid) => 'self_diary_activity_$uid';

  Future<void> _loadFromPrefs(
    String uid, {
    bool Function()? isDisposed,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if ((isDisposed?.call() ?? !ref.mounted) || _activeUid != uid) return;
      final raw = prefs.getString(_entriesKey(uid));
      final savedTarget = prefs.getInt(_targetKey(uid));
      final savedGoalMode = prefs.getString(_goalModeKey(uid)) ?? 'auto';
      final savedActivity = prefs.getString(_activityKey(uid)) ?? 'light';
      final parsed = <String, Map<String, List<ComboFoodItem>>>{};
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        decoded.forEach((date, slotsMap) {
          if (slotsMap is Map) {
            final slotParsed = <String, List<ComboFoodItem>>{};
            slotsMap.forEach((slotId, itemsList) {
              if (itemsList is List) {
                slotParsed[slotId.toString()] = itemsList
                    .whereType<Map>()
                    .map((m) => ComboFoodItem.fromMap(Map<String, dynamic>.from(m)))
                    .toList();
              }
            });
            parsed[date] = slotParsed;
          }
        });
      }
      state = SelfFoodDiaryState(
        entriesByDate: parsed,
        customCalorieTarget: savedTarget,
        goalMode: savedGoalMode,
        activityLevel: savedActivity,
      );
    } catch (e) {
      debugPrint('[SelfFoodDiaryController] load prefs note: $e');
    }
  }

  void _listenToCloud(String uid, {required bool Function() isDisposed}) {
    if (!FirebaseConfig.isFirebaseInitialized || uid == 'guest') return;
    try {
      _cloudSub?.cancel();
      _cloudSub = FirebaseConfig.firestore
          .collection('users')
          .doc(uid)
          .collection('daily_logs')
          .orderBy('date', descending: true)
          .limit(31)
          .snapshots()
          .listen(
            (snap) {
              if (isDisposed() || _activeUid != uid) return;
              _applyCloudSnapshot(snap);
            },
            onError: (Object e) {
              debugPrint('[SelfFoodDiaryController] cloud stream note: $e');
            },
          );

      _goalSettingsSub?.cancel();
      _goalSettingsSub = FirebaseConfig.firestore
          .collection('users')
          .doc(uid)
          .collection('daily_logs')
          .doc('self_goal_settings')
          .snapshots()
          .listen(
            (doc) {
              if (isDisposed() || _activeUid != uid || !doc.exists || doc.data() == null) {
                return;
              }
              final data = doc.data()!;
              final nextGoalMode = data['goalMode'] is String
                  ? data['goalMode'] as String
                  : state.goalMode;
              final nextActivity = data['activityLevel'] is String
                  ? data['activityLevel'] as String
                  : state.activityLevel;
              final hasCustom = data.containsKey('customCalorieTarget');
              final nextCustom = hasCustom
                  ? (data['customCalorieTarget'] as num?)?.toInt()
                  : state.customCalorieTarget;
              state = state.copyWith(
                goalMode: nextGoalMode,
                activityLevel: nextActivity,
                customCalorieTarget: nextCustom,
                clearCustomTarget: hasCustom && nextCustom == null,
              );
            },
            onError: (Object e) {
              debugPrint('[SelfFoodDiaryController] goal settings stream note: $e');
            },
          );
    } catch (e) {
      debugPrint('[SelfFoodDiaryController] cloud subscribe note: $e');
    }
  }

  void _applyCloudSnapshot(QuerySnapshot<Map<String, dynamic>> snap) {
    try {
      final merged = Map<String, Map<String, List<ComboFoodItem>>>.from(
        state.entriesByDate,
      );
      final metaMerged = Map<String, Map<String, dynamic>>.from(
        state.dailyMetaByDate,
      );
      String goalMode = state.goalMode;
      String activityLevel = state.activityLevel;
      int? customTarget = state.customCalorieTarget;

      for (final doc in snap.docs) {
        final data = doc.data();
        if (doc.id == 'self_goal_settings') {
          if (data['goalMode'] is String) goalMode = data['goalMode'] as String;
          if (data['activityLevel'] is String) {
            activityLevel = data['activityLevel'] as String;
          }
          if (data.containsKey('customCalorieTarget')) {
            customTarget = (data['customCalorieTarget'] as num?)?.toInt();
          }
          continue;
        }
        final date = data['date'] as String? ?? doc.id;
        metaMerged[date] = {
          'adminVerified': data['adminVerified'] == true,
          if (data['verifiedByAdminName'] is String)
            'verifiedByAdminName': data['verifiedByAdminName'],
          if (data['verificationNote'] is String)
            'verificationNote': data['verificationNote'],
        };
        if (!data.containsKey('selfDiarySlots')) continue;
        final rawSlots = data['selfDiarySlots'];
        if (rawSlots is Map) {
          final parsedSlots = <String, List<ComboFoodItem>>{};
          rawSlots.forEach((slotId, items) {
            if (items is List) {
              final list = items
                  .whereType<Map>()
                  .map((m) => ComboFoodItem.fromMap(Map<String, dynamic>.from(m)))
                  .toList();
              if (list.isNotEmpty) {
                parsedSlots[slotId.toString()] = list;
              }
            }
          });
          if (parsedSlots.isEmpty) {
            merged.remove(date);
          } else {
            merged[date] = parsedSlots;
          }
        }
      }

      state = state.copyWith(
        entriesByDate: merged,
        dailyMetaByDate: metaMerged,
        goalMode: goalMode,
        activityLevel: activityLevel,
        customCalorieTarget: customTarget,
        clearCustomTarget: customTarget == null,
      );
      unawaited(_persistPrefs());
    } catch (e) {
      debugPrint('[SelfFoodDiaryController] cloud snapshot parse note: $e');
    }
  }

  Future<void> _persistPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = <String, dynamic>{};
      state.entriesByDate.forEach((date, slotMap) {
        final slotJson = <String, dynamic>{};
        slotMap.forEach((slotId, list) {
          slotJson[slotId] = list.map((i) => i.toMap()).toList();
        });
        encoded[date] = slotJson;
      });
      await prefs.setString(_entriesKey(_activeUid), jsonEncode(encoded));
      await prefs.setString(_goalModeKey(_activeUid), state.goalMode);
      await prefs.setString(_activityKey(_activeUid), state.activityLevel);
      if (state.customCalorieTarget != null) {
        await prefs.setInt(_targetKey(_activeUid), state.customCalorieTarget!);
      } else {
        await prefs.remove(_targetKey(_activeUid));
      }
    } catch (e) {
      debugPrint('[SelfFoodDiaryController] save prefs note: $e');
    }
  }

  Future<void> setNutritionGoalPreferences({
    String? goalMode,
    String? activityLevel,
    int? customCalorieTarget,
    bool clearCustomTarget = false,
    MacroTargetSummary? resolvedTargets,
    String? userId,
  }) async {
    if (userId != null && userId.isNotEmpty) _activeUid = userId;
    state = state.copyWith(
      goalMode: goalMode,
      activityLevel: activityLevel,
      customCalorieTarget: customCalorieTarget,
      clearCustomTarget: clearCustomTarget,
    );
    unawaited(_persistPrefs());
    unawaited(_syncGoalSettingsToCloud(resolvedTargets: resolvedTargets));
  }

  Future<void> setCustomCalorieTarget(int? kcal) async {
    await setNutritionGoalPreferences(
      customCalorieTarget: kcal,
      clearCustomTarget: kcal == null,
    );
  }

  Future<void> _syncGoalSettingsToCloud({
    MacroTargetSummary? resolvedTargets,
  }) async {
    if (!FirebaseConfig.isFirebaseInitialized ||
        _activeUid.isEmpty ||
        _activeUid == 'guest') {
      return;
    }
    try {
      await FirebaseConfig.firestore
          .collection('users')
          .doc(_activeUid)
          .collection('daily_logs')
          .doc('self_goal_settings')
          .set({
            'userId': _activeUid,
            'goalMode': state.goalMode,
            'activityLevel': state.activityLevel,
            'customCalorieTarget': state.customCalorieTarget,
            if (resolvedTargets != null) ...{
              'targetCalories': resolvedTargets.calories,
              'targetProtein': resolvedTargets.proteinGrams,
              'targetCarbs': resolvedTargets.carbsGrams,
              'targetFats': resolvedTargets.fatsGrams,
              'goalLabel': resolvedTargets.goalLabel,
              'contextSummary': resolvedTargets.contextSummary,
            },
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[SelfFoodDiaryController] goal cloud sync note: $e');
    }
  }

  Future<void> addEntry({
    required String date,
    required String slotId,
    required ComboFoodItem item,
    String? userId,
    String? planId,
    int? planVersion,
  }) async {
    if (userId != null && userId.isNotEmpty) _activeUid = userId;
    final nextByDate = Map<String, Map<String, List<ComboFoodItem>>>.from(
      state.entriesByDate,
    );
    final slots = Map<String, List<ComboFoodItem>>.from(nextByDate[date] ?? {});
    final list = List<ComboFoodItem>.from(slots[slotId] ?? [])..add(item);
    slots[slotId] = list;
    nextByDate[date] = slots;
    state = state.copyWith(entriesByDate: nextByDate);
    unawaited(_persistPrefs());
    unawaited(
      _syncSlotToCloud(
        date: date,
        slotId: slotId,
        items: list,
        dateSlots: slots,
        userId: userId,
        planId: planId,
        planVersion: planVersion,
      ),
    );
  }

  Future<void> updateEntry({
    required String date,
    required String slotId,
    required ComboFoodItem updatedItem,
    String? userId,
    String? planId,
    int? planVersion,
  }) async {
    if (userId != null && userId.isNotEmpty) _activeUid = userId;
    final nextByDate = Map<String, Map<String, List<ComboFoodItem>>>.from(
      state.entriesByDate,
    );
    final slots = Map<String, List<ComboFoodItem>>.from(nextByDate[date] ?? {});
    final list = List<ComboFoodItem>.from(slots[slotId] ?? []);
    final idx = list.indexWhere((i) => i.id == updatedItem.id);
    if (idx >= 0) {
      list[idx] = updatedItem;
    } else {
      list.add(updatedItem);
    }
    slots[slotId] = list;
    nextByDate[date] = slots;
    state = state.copyWith(entriesByDate: nextByDate);
    unawaited(_persistPrefs());
    unawaited(
      _syncSlotToCloud(
        date: date,
        slotId: slotId,
        items: list,
        dateSlots: slots,
        userId: userId,
        planId: planId,
        planVersion: planVersion,
      ),
    );
  }

  Future<void> removeEntry({
    required String date,
    required String slotId,
    required String itemId,
    String? userId,
    String? planId,
    int? planVersion,
  }) async {
    if (userId != null && userId.isNotEmpty) _activeUid = userId;
    final nextByDate = Map<String, Map<String, List<ComboFoodItem>>>.from(
      state.entriesByDate,
    );
    final slots = Map<String, List<ComboFoodItem>>.from(nextByDate[date] ?? {});
    final list = (slots[slotId] ?? const <ComboFoodItem>[])
        .where((i) => i.id != itemId)
        .toList();
    if (list.isEmpty) {
      slots.remove(slotId);
    } else {
      slots[slotId] = list;
    }
    nextByDate[date] = slots;
    state = state.copyWith(entriesByDate: nextByDate);
    unawaited(_persistPrefs());
    unawaited(
      _syncSlotToCloud(
        date: date,
        slotId: slotId,
        items: list,
        dateSlots: slots,
        userId: userId,
        planId: planId,
        planVersion: planVersion,
      ),
    );
  }

  /// Fast direct Firestore write to BOTH `users/{uid}/meal_logs` AND
  /// `users/{uid}/daily_logs` (no cold Cloud Function lag) so patient changes
  /// sync instantaneously across devices and into the Admin Care Portal.
  Future<void> _syncSlotToCloud({
    required String date,
    required String slotId,
    required List<ComboFoodItem> items,
    required Map<String, List<ComboFoodItem>> dateSlots,
    String? userId,
    String? planId,
    int? planVersion,
  }) async {
    if (!FirebaseConfig.isFirebaseInitialized) return;
    final uid = (userId != null && userId.isNotEmpty) ? userId : _activeUid;
    if (uid.isEmpty || uid == 'guest') return;
    if (!MealTrackingDatePolicy.validateString(date).canLog) return;

    final totalSlotKcal = items.fold<int>(0, (s, i) => s + i.calories);
    final totalSlotP = items.fold<double>(0, (s, i) => s + i.proteinGrams);
    final totalSlotC = items.fold<double>(0, (s, i) => s + i.carbsGrams);
    final totalSlotF = items.fold<double>(0, (s, i) => s + i.fatsGrams);
    final summaryText = items.isEmpty
        ? 'No items logged'
        : '${items.map((i) => i.displayText).join(', ')} • $totalSlotKcal kcal';
    final macroNote = items.isEmpty
        ? 'Cleared self-logged food entries'
        : 'Self Food Log: $totalSlotKcal kcal (P ${totalSlotP.toStringAsFixed(1)}g, C ${totalSlotC.toStringAsFixed(1)}g, F ${totalSlotF.toStringAsFixed(1)}g)';

    int dayKcal = 0;
    double dayP = 0;
    double dayC = 0;
    double dayF = 0;
    double dayFiber = 0;
    double dayIron = 0;
    double dayCalcium = 0;
    double dayVitC = 0;
    double dayPotassium = 0;
    double dayFolate = 0;
    final serializedSlots = <String, dynamic>{};
    dateSlots.forEach((k, list) {
      serializedSlots[k] = list.map((e) => e.toMap()).toList();
      for (final i in list) {
        dayKcal += i.calories;
        dayP += i.proteinGrams;
        dayC += i.carbsGrams;
        dayF += i.fatsGrams;
        dayFiber += i.fibreGrams;
        dayIron += i.ironMg;
        dayCalcium += i.calciumMg;
        dayVitC += i.vitaminCMg;
        dayPotassium += i.potassiumMg;
        dayFolate += i.folateMcg;
      }
    });

    double r1(double v) => double.parse(v.toStringAsFixed(1));

    try {
      final db = FirebaseConfig.firestore;
      final userRef = db.collection('users').doc(uid);
      final mealId = 'diary_$slotId';
      final logDocId = '${date}_$mealId';

      final batch = db.batch();
      batch.set(
        userRef.collection('meal_logs').doc(logDocId),
        {
          'userId': uid,
          'planId': (planId != null && planId.isNotEmpty)
              ? planId
              : 'self_food_diary',
          'planVersion': (planVersion != null && planVersion > 0)
              ? planVersion
              : 1,
          'mealId': mealId,
          'mealName': summaryText,
          'localDate': date,
          'completed': items.isNotEmpty,
          'status': items.isNotEmpty ? 'completed' : 'skipped',
          'patientNote': macroNote,
          'logTimestamp': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      batch.set(
        userRef.collection('daily_logs').doc(date),
        {
          'userId': uid,
          'date': date,
          'selfDiarySlots': serializedSlots,
          'totalCalories': dayKcal,
          'totalProtein': r1(dayP),
          'totalCarbs': r1(dayC),
          'totalFats': r1(dayF),
          'totalFiber': r1(dayFiber),
          'micronutrients': {
            'ironMg': r1(dayIron),
            'calciumMg': r1(dayCalcium),
            'vitaminCMg': r1(dayVitC),
            'potassiumMg': r1(dayPotassium),
            'folateMcg': r1(dayFolate),
          },
          'adminVerified': false,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      await batch.commit();
    } catch (e) {
      debugPrint('[SelfFoodDiaryController] cloud sync note: $e');
    }
  }
}

final selfFoodDiaryProvider =
    NotifierProvider<SelfFoodDiaryController, SelfFoodDiaryState>(
  SelfFoodDiaryController.new,
);
