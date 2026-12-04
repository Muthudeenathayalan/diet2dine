import 'package:flutter_test/flutter_test.dart';

int calculateConsecutiveStreak({
  required Set<String> activeDatesSet,
  required String todayDate,
}) {
  String getPrevDay(String dStr) {
    final d = DateTime.parse(dStr).subtract(const Duration(days: 1));
    return "${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
  }

  final yesterdayStr = getPrevDay(todayDate);
  String? anchor;

  if (activeDatesSet.contains(todayDate)) {
    anchor = todayDate;
  } else if (activeDatesSet.contains(yesterdayStr)) {
    // Preserve previous streak while today remains open
    anchor = yesterdayStr;
  }

  if (anchor == null) return 0;

  int streak = 0;
  String? curr = anchor;
  while (curr != null && activeDatesSet.contains(curr)) {
    streak++;
    curr = getPrevDay(curr);
  }
  return streak;
}

void main() {
  group('Daily Streak Rule Validation', () {
    const today = '2026-10-10';
    const yesterday = '2026-10-09';
    const twoDaysAgo = '2026-10-08';
    const threeDaysAgo = '2026-10-07';

    test('Rule 1: New accounts start at zero streak', () {
      final active = <String>{};
      expect(
        calculateConsecutiveStreak(activeDatesSet: active, todayDate: today),
        0,
      );
    });

    test('Rule 2: First qualifying check-in starts a 1-day streak', () {
      final active = {today};
      expect(
        calculateConsecutiveStreak(activeDatesSet: active, todayDate: today),
        1,
      );
    });

    test('Rule 3: Multiple meals on the same day do not duplicate streak', () {
      final active = {today}; // Set guarantees 1 unique entry
      expect(
        calculateConsecutiveStreak(activeDatesSet: active, todayDate: today),
        1,
      );
    });

    test('Rule 4: Check-in on consecutive days extends streak', () {
      final active = {twoDaysAgo, yesterday, today};
      expect(
        calculateConsecutiveStreak(activeDatesSet: active, todayDate: today),
        3,
      );
    });

    test(
      'Rule 5: If today has no check-in but yesterday qualified, preserve streak while today remains open',
      () {
        final active = {twoDaysAgo, yesterday}; // today not yet completed
        expect(
          calculateConsecutiveStreak(activeDatesSet: active, todayDate: today),
          2,
        );
      },
    );

    test('Rule 6: A missed full day breaks the streak', () {
      // Missing yesterday breaks the streak
      final active = {threeDaysAgo, twoDaysAgo}; // Missed yesterday and today
      expect(
        calculateConsecutiveStreak(activeDatesSet: active, todayDate: today),
        0,
      );
    });

    test(
      'Rule 7: After a broken streak, next check-in starts a fresh 1-day streak',
      () {
        final active = {threeDaysAgo, today}; // yesterday was missed
        expect(
          calculateConsecutiveStreak(activeDatesSet: active, todayDate: today),
          1,
        );
      },
    );

    test('Rule 8: Undoing the only meal today removes today qualification', () {
      final activeWithToday = {yesterday, today};
      expect(
        calculateConsecutiveStreak(
          activeDatesSet: activeWithToday,
          todayDate: today,
        ),
        2,
      );

      // After undo:
      final activeAfterUndo = {yesterday};
      expect(
        calculateConsecutiveStreak(
          activeDatesSet: activeAfterUndo,
          todayDate: today,
        ),
        1,
      );
    });
  });
}
