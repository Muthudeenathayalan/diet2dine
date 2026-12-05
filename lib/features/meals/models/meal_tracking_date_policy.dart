import 'package:intl/intl.dart';

enum MealDatePermission {
  today,
  editablePast,
  futureReadOnly,
  expiredPastReadOnly,
}

class MealDateValidationResult {
  final String targetDateStr;
  final String todayDateStr;
  final MealDatePermission permission;
  final String? reasonMessage;
  final int maxPastDays;

  const MealDateValidationResult({
    required this.targetDateStr,
    required this.todayDateStr,
    required this.permission,
    required this.maxPastDays,
    this.reasonMessage,
  });

  bool get canLog =>
      permission == MealDatePermission.today ||
      permission == MealDatePermission.editablePast;

  bool get isFuture => permission == MealDatePermission.futureReadOnly;

  bool get isBeyondPastLimit =>
      permission == MealDatePermission.expiredPastReadOnly;

  bool get isToday => permission == MealDatePermission.today;

  bool get isPast =>
      permission == MealDatePermission.editablePast ||
      permission == MealDatePermission.expiredPastReadOnly;

  String get badgeLabel {
    switch (permission) {
      case MealDatePermission.today:
        return 'Today • Loggable';
      case MealDatePermission.editablePast:
        return 'Past Date • Editable';
      case MealDatePermission.futureReadOnly:
        return 'Future • View Only';
      case MealDatePermission.expiredPastReadOnly:
        return 'Archived (> $maxPastDays d) • View Only';
    }
  }
}

/// Timezone-aware meal logging date validation policy shared across Today,
/// Track My Food, and Progress screens (default 30 previous days window).
class MealTrackingDatePolicy {
  static const int defaultMaxPastDays = 30;
  static const String clinicTimezone = 'Asia/Kolkata';

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static String formatYmd(DateTime d) =>
      DateFormat('yyyy-MM-dd').format(dateOnly(d));

  /// Resolves today's calendar date in the clinic timezone (`Asia/Kolkata`, UTC+05:30).
  static DateTime clinicToday([DateTime? now]) {
    final instant = (now ?? DateTime.now()).toUtc().add(
          const Duration(hours: 5, minutes: 30),
        );
    return DateTime(instant.year, instant.month, instant.day);
  }

  static DateTime? parseYmd(String raw) {
    final parts = raw.trim().split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  static MealDateValidationResult validate(
    DateTime targetDate, {
    DateTime? todayOverride,
    int maxPastDays = defaultMaxPastDays,
  }) {
    final today = dateOnly(todayOverride ?? clinicToday());
    final target = dateOnly(targetDate);
    final diffDays = target.difference(today).inDays;

    final targetStr = formatYmd(target);
    final todayStr = formatYmd(today);

    if (diffDays > 0) {
      return MealDateValidationResult(
        targetDateStr: targetStr,
        todayDateStr: todayStr,
        permission: MealDatePermission.futureReadOnly,
        maxPastDays: maxPastDays,
        reasonMessage:
            'Future date ($targetStr) is view-only. Meal logging, quantities, and status updates are disabled.',
      );
    }

    if (diffDays == 0) {
      return MealDateValidationResult(
        targetDateStr: targetStr,
        todayDateStr: todayStr,
        permission: MealDatePermission.today,
        maxPastDays: maxPastDays,
      );
    }

    if (diffDays < -maxPastDays) {
      return MealDateValidationResult(
        targetDateStr: targetStr,
        todayDateStr: todayStr,
        permission: MealDatePermission.expiredPastReadOnly,
        maxPastDays: maxPastDays,
        reasonMessage:
            'Date ($targetStr) is outside the $maxPastDays-day historical logging window and is view-only.',
      );
    }

    return MealDateValidationResult(
      targetDateStr: targetStr,
      todayDateStr: todayStr,
      permission: MealDatePermission.editablePast,
      maxPastDays: maxPastDays,
    );
  }

  static MealDateValidationResult validateString(
    String ymd, {
    DateTime? todayOverride,
    int maxPastDays = defaultMaxPastDays,
  }) {
    final parsed = parseYmd(ymd);
    if (parsed == null) {
      final today = dateOnly(todayOverride ?? clinicToday());
      return MealDateValidationResult(
        targetDateStr: ymd,
        todayDateStr: formatYmd(today),
        permission: MealDatePermission.expiredPastReadOnly,
        maxPastDays: maxPastDays,
        reasonMessage: 'Invalid date format "$ymd". Expected YYYY-MM-DD.',
      );
    }
    return validate(
      parsed,
      todayOverride: todayOverride,
      maxPastDays: maxPastDays,
    );
  }
}
