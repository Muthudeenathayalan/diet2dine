import 'package:flutter/material.dart';
import '../../questionnaires/models/clinical_intake_profile.dart';
import '../controllers/patient_schedule_controller.dart';
import 'diet_plan_model.dart';
import 'meal_combo_models.dart';

/// Patient-authored Step 3 (Circadian Eating Schedule) settings captured during
/// clinical onboarding, kept visible in Admin Plan Builder without inventing defaults.
class PatientStep3Schedule {
  final String? wakeUpTime;
  final String? breakfastTime;
  final String? lunchTime;
  final String? dinnerTime;
  final String? bedTime;
  final String? customSlotName;
  final String? customSlotTime;
  final String? scheduleNote;
  final String? programStartDate;
  final String? programEndDate;

  const PatientStep3Schedule({
    this.wakeUpTime,
    this.breakfastTime,
    this.lunchTime,
    this.dinnerTime,
    this.bedTime,
    this.customSlotName,
    this.customSlotTime,
    this.scheduleNote,
    this.programStartDate,
    this.programEndDate,
  });

  bool get hasAnyData =>
      (wakeUpTime?.isNotEmpty ?? false) ||
      (breakfastTime?.isNotEmpty ?? false) ||
      (lunchTime?.isNotEmpty ?? false) ||
      (dinnerTime?.isNotEmpty ?? false) ||
      (bedTime?.isNotEmpty ?? false) ||
      (customSlotName?.isNotEmpty ?? false) ||
      (customSlotTime?.isNotEmpty ?? false) ||
      (scheduleNote?.isNotEmpty ?? false) ||
      (programStartDate?.isNotEmpty ?? false) ||
      (programEndDate?.isNotEmpty ?? false);

  DateTime? get parsedStartDate =>
      ClinicalIntakeProfile.parseYmdDate(programStartDate);

  DateTime? get parsedEndDate =>
      ClinicalIntakeProfile.parseYmdDate(programEndDate);

  /// Inclusive program duration in days when both start & end dates exist.
  int? get resolvedDurationDays {
    final s = parsedStartDate;
    final e = parsedEndDate;
    if (s == null || e == null || e.isBefore(s)) return null;
    final days = e.difference(s).inDays + 1;
    return days.clamp(1, 365);
  }

  Map<String, String> toPreferredMealMap() => {
        if (breakfastTime != null && breakfastTime!.isNotEmpty)
          MealCategories.breakfast: breakfastTime!,
        if (lunchTime != null && lunchTime!.isNotEmpty)
          MealCategories.lunch: lunchTime!,
        if (dinnerTime != null && dinnerTime!.isNotEmpty)
          MealCategories.dinner: dinnerTime!,
      };

  String signature() => [
        wakeUpTime ?? '',
        breakfastTime ?? '',
        lunchTime ?? '',
        dinnerTime ?? '',
        bedTime ?? '',
        customSlotName ?? '',
        customSlotTime ?? '',
        programStartDate ?? '',
        programEndDate ?? '',
      ].join('|');
}

/// Enforces clean separation between:
/// 1. Patient Preferred Timings (from Clinical Intake, immutable by plan edits)
/// 2. Admin Prescribed Timings (stored per published DietPlanModel meal snapshot)
/// 3. Actual Logged Timings (recorded on MealLogModel.completedAt)
class MealTimingSyncPolicy {
  const MealTimingSyncPolicy._();

  static const Map<String, String> defaultMealTimes = {
    MealCategories.breakfast: '08:30 AM',
    MealCategories.lunch: '01:00 PM',
    MealCategories.dinner: '08:00 PM',
  };

  /// Reads raw patient preferred timing from either Firestore clinicalIntake map
  /// or ClinicalIntakeProfile without inventing defaults when absent.
  static String? patientPreferredTime(
    String category, {
    Map<String, dynamic>? intakeMap,
    ClinicalIntakeProfile? intake,
  }) {
    final norm = MealCategories.normalize(category);
    String? raw;
    if (intakeMap != null) {
      raw = switch (norm) {
        MealCategories.breakfast => intakeMap['breakfastTime']?.toString(),
        MealCategories.lunch => intakeMap['lunchTime']?.toString(),
        MealCategories.dinner => intakeMap['dinnerTime']?.toString(),
        MealCategories.bedtime => intakeMap['bedTime']?.toString(),
        MealCategories.others => intakeMap['customScheduleSlotTime']?.toString(),
        _ => null,
      };
    }
    if ((raw == null || raw.trim().isEmpty) && intake != null) {
      raw = switch (norm) {
        MealCategories.breakfast => intake.breakfastTime,
        MealCategories.lunch => intake.lunchTime,
        MealCategories.dinner => intake.dinnerTime,
        MealCategories.bedtime => intake.bedTime,
        MealCategories.others => intake.customScheduleSlotTime,
        _ => null,
      };
    }
    final cleaned = raw?.trim();
    if (cleaned == null || cleaned.isEmpty) return null;
    return cleaned;
  }

  /// Extracts the full Step 3 Circadian Eating Schedule + Program Start/End Date
  /// from an intake map (returns null fields when omitted rather than guessing).
  static PatientStep3Schedule extractStep3Schedule(
    Map<String, dynamic>? intakeMap,
  ) {
    if (intakeMap == null) return const PatientStep3Schedule();
    String? clean(String key) {
      final v = intakeMap[key]?.toString().trim();
      if (v == null || v.isEmpty || v == 'Not specified') return null;
      return v;
    }

    return PatientStep3Schedule(
      wakeUpTime: clean('wakeUpTime'),
      breakfastTime: clean('breakfastTime'),
      lunchTime: clean('lunchTime'),
      dinnerTime: clean('dinnerTime'),
      bedTime: clean('bedTime'),
      customSlotName: clean('customScheduleSlotName'),
      customSlotTime: clean('customScheduleSlotTime'),
      scheduleNote: clean('customScheduleNote'),
      programStartDate: clean('programStartDate'),
      programEndDate: clean('programEndDate'),
    );
  }

  /// Extracts all three main preferred meal timings from an intake map.
  static Map<String, String> extractPreferredMap(
    Map<String, dynamic>? intakeMap,
  ) {
    final result = <String, String>{};
    for (final cat in [
      MealCategories.breakfast,
      MealCategories.lunch,
      MealCategories.dinner,
    ]) {
      final pref = patientPreferredTime(cat, intakeMap: intakeMap);
      if (pref != null) result[cat] = pref;
    }
    return result;
  }

  /// Resolves initial prescribed times for Admin Plan Builder:
  /// Existing seed plan -> Patient Intake preferred -> Clinical fallback.
  static Map<String, String> resolveBuilderPrescribedTimes({
    DietPlanModel? seedPlan,
    Map<String, String> patientPreferredTimes = const {},
  }) {
    final resolved = <String, String>{};
    for (final cat in [
      MealCategories.breakfast,
      MealCategories.lunch,
      MealCategories.dinner,
    ]) {
      String? fromPlan;
      if (seedPlan != null) {
        for (final meal in seedPlan.meals) {
          if (MealCategories.normalize(meal.mealType) == cat &&
              meal.time.trim().isNotEmpty) {
            fromPlan = meal.time.trim();
            break;
          }
        }
      }
      resolved[cat] =
          fromPlan ??
          patientPreferredTimes[cat] ??
          defaultMealTimes[cat]!;
    }
    return resolved;
  }

  /// Resolves authoritative scheduled meal time for the Patient app UI.
  /// Published Plan Prescribed time overrides Intake preference for display,
  /// without ever mutating the patient's saved intake preference.
  static String resolveDisplayScheduledTime({
    required String category,
    DietPlanModel? activePlan,
    ClinicalIntakeProfile? intake,
    PatientScheduleState? scheduleState,
  }) {
    final norm = MealCategories.normalize(category);
    if (activePlan != null) {
      for (final meal in activePlan.meals) {
        final mealNorm = MealCategories.normalize(meal.mealType);
        final isOthersCustom = norm == MealCategories.others &&
            meal.mealId.startsWith('custom_') &&
            mealNorm != MealCategories.breakfast &&
            mealNorm != MealCategories.lunch &&
            mealNorm != MealCategories.dinner &&
            mealNorm != MealCategories.preWorkout &&
            mealNorm != MealCategories.bedtime;
        if ((mealNorm == norm || isOthersCustom) &&
            meal.time.trim().isNotEmpty) {
          return meal.time.trim();
        }
      }
    }

    final slot = scheduleState?.getSlot(norm);
    final preferred = patientPreferredTime(norm, intake: intake);
    if (slot != null && slot.targetTime.trim().isNotEmpty) {
      return slot.targetTime.trim();
    }

    if (preferred != null) return preferred;

    return defaultMealTimes[norm] ?? 'Scheduled';
  }

  static TimeOfDay parseOrFallback(String timeStr, TimeOfDay fallback) {
    final raw = timeStr.trim().toUpperCase();
    final m12 = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$').firstMatch(raw);
    if (m12 != null) {
      final h = int.tryParse(m12.group(1)!);
      final m = int.tryParse(m12.group(2)!);
      final p = m12.group(3)!;
      if (h != null && m != null && h >= 1 && h <= 12 && m >= 0 && m < 60) {
        var h24 = h % 12;
        if (p == 'PM') h24 += 12;
        return TimeOfDay(hour: h24, minute: m);
      }
    }
    final m24 = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(raw);
    if (m24 != null) {
      final h = int.tryParse(m24.group(1)!);
      final m = int.tryParse(m24.group(2)!);
      if (h != null && m != null && h >= 0 && h < 24 && m >= 0 && m < 60) {
        return TimeOfDay(hour: h, minute: m);
      }
    }
    return fallback;
  }

  static String formatTod(TimeOfDay tod) {
    final period = tod.hour >= 12 ? 'PM' : 'AM';
    final h12 = (tod.hour % 12 == 0) ? 12 : (tod.hour % 12);
    return '${h12.toString().padLeft(2, '0')}:${tod.minute.toString().padLeft(2, '0')} $period';
  }
}
