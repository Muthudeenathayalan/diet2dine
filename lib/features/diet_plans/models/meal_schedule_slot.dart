import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Represents a personalized circadian schedule slot for a patient.
/// Accommodates unique patient lifestyle timings (e.g., Dr. Kayal Vilizhi's 11:00 AM breakfast).
class MealScheduleSlot {
  final String slotId;
  final String label;
  final String targetTime; // Format: "11:00 AM" or "03:00 PM"
  final int order;
  final IconData icon;

  const MealScheduleSlot({
    required this.slotId,
    required this.label,
    required this.targetTime,
    required this.order,
    this.icon = Icons.restaurant_rounded,
  });

  /// Parse the 12-hour "hh:mm a" string into Flutter's TimeOfDay
  TimeOfDay toTimeOfDay() {
    try {
      final clean = targetTime.trim().toUpperCase();
      final format = DateFormat("hh:mm a");
      final dt = format.parse(clean);
      return TimeOfDay(hour: dt.hour, minute: dt.minute);
    } catch (_) {
      try {
        final format2 = DateFormat("h:mm a");
        final dt = format2.parse(targetTime.trim().toUpperCase());
        return TimeOfDay(hour: dt.hour, minute: dt.minute);
      } catch (_) {
        return const TimeOfDay(hour: 12, minute: 0);
      }
    }
  }

  /// Convert targetTime to minutes since midnight for easy comparison
  int get minutesSinceMidnight {
    final tod = toTimeOfDay();
    return tod.hour * 60 + tod.minute;
  }

  /// Calculates whether this slot is currently the active meal window (within ±45 mins)
  bool isCurrentlyActive(DateTime now) {
    final currentMinutes = now.hour * 60 + now.minute;
    final diff = currentMinutes - minutesSinceMidnight;
    return diff >= -30 && diff <= 60;
  }

  /// Difference in minutes between now and this slot's target time
  int minutesFromNow(DateTime now) {
    final currentMinutes = now.hour * 60 + now.minute;
    return minutesSinceMidnight - currentMinutes;
  }

  /// Human-readable status badge for patient UI
  String getStatusBadge(DateTime now) {
    final diff = minutesFromNow(now);
    if (diff > 0 && diff <= 45) {
      return 'IN $diff MINS';
    } else if (diff >= -45 && diff <= 0) {
      return 'ACTIVE NOW';
    } else if (diff < -45) {
      return 'PASSED';
    } else {
      return 'UPCOMING';
    }
  }

  MealScheduleSlot copyWith({
    String? slotId,
    String? label,
    String? targetTime,
    int? order,
    IconData? icon,
  }) {
    return MealScheduleSlot(
      slotId: slotId ?? this.slotId,
      label: label ?? this.label,
      targetTime: targetTime ?? this.targetTime,
      order: order ?? this.order,
      icon: icon ?? this.icon,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'slotId': slotId,
      'label': label,
      'targetTime': targetTime,
      'order': order,
    };
  }

  factory MealScheduleSlot.fromMap(Map<String, dynamic> map) {
    return MealScheduleSlot(
      slotId: map['slotId'] as String? ?? 'breakfast',
      label: map['label'] as String? ?? 'Breakfast',
      targetTime: map['targetTime'] as String? ?? '08:30 AM',
      order: map['order'] as int? ?? 0,
      icon: _getIconForSlot(map['slotId'] as String? ?? ''),
    );
  }

  static IconData _getIconForSlot(String slotId) {
    final lower = slotId.toLowerCase();
    if (lower.contains('early') || lower.contains('morning')) {
      return Icons.wb_twilight_rounded;
    }
    if (lower.contains('breakfast')) {
      return Icons.wb_sunny_rounded;
    }
    if (lower.contains('lunch')) {
      return Icons.lunch_dining_rounded;
    }
    if (lower.contains('snack') || lower.contains('tea') || lower.contains('coffee')) {
      return Icons.local_cafe_rounded;
    }
    if (lower.contains('dinner')) {
      return Icons.nights_stay_rounded;
    }
    if (lower.contains('workout')) {
      return Icons.fitness_center_rounded;
    }
    if (lower.contains('bed')) {
      return Icons.bedtime_rounded;
    }
    return Icons.restaurant_rounded;
  }

  // Pre-configured real clinical profile from Dr. Kayal Vilizhi's documents:
  static const List<MealScheduleSlot> drKayalSchedule = [
    MealScheduleSlot(
      slotId: 'early_morning',
      label: 'Early Morning',
      targetTime: '06:30 AM',
      order: 0,
      icon: Icons.wb_twilight_rounded,
    ),
    MealScheduleSlot(
      slotId: 'morning_booster',
      label: 'Morning Booster',
      targetTime: '08:00 AM',
      order: 1,
      icon: Icons.spa_rounded,
    ),
    MealScheduleSlot(
      slotId: 'breakfast',
      label: 'Breakfast',
      targetTime: '11:00 AM', // Dr. Kayal Vilizhi late breakfast
      order: 2,
      icon: Icons.wb_sunny_rounded,
    ),
    MealScheduleSlot(
      slotId: 'midday_coffee',
      label: 'Afternoon Refresh',
      targetTime: '02:00 PM',
      order: 3,
      icon: Icons.coffee_rounded,
    ),
    MealScheduleSlot(
      slotId: 'lunch',
      label: 'Lunch',
      targetTime: '03:00 PM', // Dr. Kayal Vilizhi late lunch
      order: 4,
      icon: Icons.lunch_dining_rounded,
    ),
    MealScheduleSlot(
      slotId: 'evening_snack',
      label: 'Evening Snack',
      targetTime: '05:00 PM',
      order: 5,
      icon: Icons.local_cafe_rounded,
    ),
    MealScheduleSlot(
      slotId: 'dinner',
      label: 'Dinner',
      targetTime: '07:45 PM',
      order: 6,
      icon: Icons.nights_stay_rounded,
    ),
    MealScheduleSlot(
      slotId: 'bed_time',
      label: 'Bedtime',
      targetTime: '09:30 PM',
      order: 7,
      icon: Icons.bedtime_rounded,
    ),
  ];

  // Standard patient schedule:
  static const List<MealScheduleSlot> standardSchedule = [
    MealScheduleSlot(
      slotId: 'breakfast',
      label: 'Breakfast',
      targetTime: '08:30 AM',
      order: 0,
      icon: Icons.wb_sunny_rounded,
    ),
    MealScheduleSlot(
      slotId: 'lunch',
      label: 'Lunch',
      targetTime: '01:00 PM',
      order: 1,
      icon: Icons.lunch_dining_rounded,
    ),
    MealScheduleSlot(
      slotId: 'dinner',
      label: 'Dinner',
      targetTime: '08:00 PM',
      order: 2,
      icon: Icons.nights_stay_rounded,
    ),
    MealScheduleSlot(
      slotId: 'pre_workout',
      label: 'Pre-Workout',
      targetTime: '05:30 PM',
      order: 3,
      icon: Icons.fitness_center_rounded,
    ),
    MealScheduleSlot(
      slotId: 'bed_time',
      label: 'Bedtime',
      targetTime: '10:00 PM',
      order: 4,
      icon: Icons.bedtime_rounded,
    ),
    MealScheduleSlot(
      slotId: 'others',
      label: 'Others',
      targetTime: '04:00 PM',
      order: 5,
      icon: Icons.local_cafe_rounded,
    ),
  ];
}
