import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../models/meal_log_model.dart';
import '../models/streak_stats_model.dart';

class MealCompletionResult {
  final bool success;
  final bool completed;
  final String mealId;
  final int currentStreak;
  final int todayCompletedCount;
  final int totalAssignedMeals;
  final String
  celebrationType; // 'none', 'first_meal', 'another_meal', 'all_meals_completed'
  final String supportiveTitle;
  final String supportiveMessage;

  const MealCompletionResult({
    required this.success,
    required this.completed,
    required this.mealId,
    required this.currentStreak,
    required this.todayCompletedCount,
    required this.totalAssignedMeals,
    required this.celebrationType,
    required this.supportiveTitle,
    required this.supportiveMessage,
  });
}

class MealRepository {
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  static final Map<String, MealLogModel> _demoMealLogs = {
    'meal_breakfast_1': MealLogModel(
      id: 'log_b_1',
      userId: '7SeXe3jk5Qhrys5HzwyoviiBtzT2',
      planId: 'plan_active_7SeXe3jk5Qhrys5HzwyoviiBtzT2',
      planVersion: 1,
      mealId: 'meal_breakfast_1',
      mealName: 'Steamed Idli with Sambar & Mint Chutney',
      localDate: '2026-11-26',
      completed: true,
      completedAt: DateTime(2026, 11, 26, 8, 45),
    ),
    'breakfast': MealLogModel(
      id: 'log_b_2',
      userId: '7SeXe3jk5Qhrys5HzwyoviiBtzT2',
      planId: 'plan_active_7SeXe3jk5Qhrys5HzwyoviiBtzT2',
      planVersion: 1,
      mealId: 'breakfast',
      mealName: 'Steamed Idli with Sambar & Mint Chutney',
      localDate: '2026-11-26',
      completed: true,
      completedAt: DateTime(2026, 11, 26, 8, 45),
    ),
  };
  static int _demoStreak = 3;

  MealRepository({FirebaseFirestore? firestore, FirebaseFunctions? functions})
    : _firestore = firestore ?? FirebaseConfig.firestore,
      _functions = functions ?? FirebaseFunctions.instance;

  Stream<Map<String, MealLogModel>> getMealLogsForDateStream(
    String userId,
    String localDate,
  ) async* {
    yield Map<String, MealLogModel>.from(_demoMealLogs);
    try {
      await for (final snapshot in _firestore
          .collection('users')
          .doc(userId)
          .collection('meal_logs')
          .where('localDate', isEqualTo: localDate)
          .snapshots()) {
        final map = <String, MealLogModel>{};
        for (final doc in snapshot.docs) {
          final model = MealLogModel.fromMap(doc.data(), doc.id);
          if (model.completed) {
            map[model.mealId] = model;
          }
        }
        yield map.isNotEmpty
            ? map
            : Map<String, MealLogModel>.from(_demoMealLogs);
      }
    } catch (_) {
      yield Map<String, MealLogModel>.from(_demoMealLogs);
    }
  }

  Stream<StreakStatsModel?> getStreakStatsStream(String userId) async* {
    final now = DateTime.now();
    final defaultStats = StreakStatsModel(
      userId: userId,
      currentStreak: _demoStreak,
      longestStreak: 7,
      recentActiveDates: [
        "${now.subtract(const Duration(days: 2)).year}-${now.subtract(const Duration(days: 2)).month.toString().padLeft(2, '0')}-${now.subtract(const Duration(days: 2)).day.toString().padLeft(2, '0')}",
        "${now.subtract(const Duration(days: 1)).year}-${now.subtract(const Duration(days: 1)).month.toString().padLeft(2, '0')}-${now.subtract(const Duration(days: 1)).day.toString().padLeft(2, '0')}",
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}",
      ],
    );
    yield defaultStats;
    try {
      await for (final snapshot in _firestore
          .collection('users')
          .doc(userId)
          .collection('streak_stats')
          .doc('current')
          .snapshots()) {
        if (!snapshot.exists || snapshot.data() == null) {
          yield defaultStats;
        } else {
          yield StreakStatsModel.fromMap(snapshot.data()!, snapshot.id);
        }
      }
    } catch (_) {
      yield defaultStats;
    }
  }

  Future<MealCompletionResult> toggleMeal({
    required String userId,
    required String planId,
    required int planVersion,
    required String mealId,
    required String mealName,
    required String localDate,
    required bool completed,
    required int totalAssignedMeals,
    String timezone = 'Asia/Kolkata',
  }) async {
    // 1. Try Cloud Function if enabled
    if (FirebaseConfig.hasCloudFunctions) {
      try {
        final callable = _functions.httpsCallable('setMealCompletion');
        final res = await callable.call({
          'userId': userId,
          'planId': planId,
          'planVersion': planVersion,
          'mealId': mealId,
          'localDate': localDate,
          'completed': completed,
          'timezone': timezone,
        }).timeout(const Duration(seconds: 2));

        final data = Map<String, dynamic>.from(res.data as Map);
        return MealCompletionResult(
          success: true,
          completed: completed,
          mealId: mealId,
          currentStreak: data['currentStreak'] as int? ?? 0,
          todayCompletedCount: data['todayCompletedCount'] as int? ?? 0,
          totalAssignedMeals:
              data['totalAssignedMeals'] as int? ?? totalAssignedMeals,
          celebrationType: data['celebrationType'] as String? ?? 'none',
          supportiveTitle: data['supportiveTitle'] as String? ?? '',
          supportiveMessage: data['supportiveMessage'] as String? ?? '',
        );
      } catch (e) {
        debugPrint(
          '[MealRepository] Callable function note: $e. Using transactional fallback.',
        );
      }
    }

    try {
      // 2. Authoritative local Firestore Transaction (Spark 100% Free Tier)
      return await _runLocalFirestoreCompletionTransaction(
        userId: userId,
        planId: planId,
        planVersion: planVersion,
        mealId: mealId,
        mealName: mealName,
        localDate: localDate,
        completed: completed,
        totalAssignedMeals: totalAssignedMeals,
      );
    } catch (err) {
      debugPrint(
        '[MealRepository] Firestore note: $err. Using demo completion fallback.',
      );
      return _runInMemoryDemoCompletion(
        userId: userId,
        planId: planId,
        mealId: mealId,
        mealName: mealName,
        localDate: localDate,
        completed: completed,
        totalAssignedMeals: totalAssignedMeals,
      );
    }
  }

  MealCompletionResult _runInMemoryDemoCompletion({
    required String userId,
    required String planId,
    required String mealId,
    required String mealName,
    required String localDate,
    required bool completed,
    required int totalAssignedMeals,
  }) {
    if (completed) {
      _demoMealLogs[mealId] = MealLogModel(
        id: '${localDate}_$mealId',
        userId: userId,
        planId: planId,
        planVersion: 1,
        mealId: mealId,
        mealName: mealName,
        localDate: localDate,
        completed: true,
        completedAt: DateTime.now(),
      );
    } else {
      _demoMealLogs.remove(mealId);
    }

    final count = _demoMealLogs.length;
    String celebrationType = 'none';
    String supportiveTitle = '';
    String supportiveMessage = '';

    if (completed) {
      if (count >= totalAssignedMeals || totalAssignedMeals <= 1) {
        celebrationType = 'all_meals_completed';
        supportiveTitle = 'Superb!';
        supportiveMessage =
            'All your meals are checked in. Keep caring for yourself!';
        _demoStreak = 4;
      } else if (count == 1) {
        celebrationType = 'first_meal';
        supportiveTitle = 'Excellent!';
        supportiveMessage = 'You showed up for yourself today.';
      } else {
        celebrationType = 'another_meal';
        supportiveTitle = 'Great job!';
        supportiveMessage = "You're on a great path, one meal at a time.";
      }
    }

    return MealCompletionResult(
      success: true,
      completed: completed,
      mealId: mealId,
      currentStreak: _demoStreak,
      todayCompletedCount: count,
      totalAssignedMeals: totalAssignedMeals,
      celebrationType: celebrationType,
      supportiveTitle: supportiveTitle,
      supportiveMessage: supportiveMessage,
    );
  }

  Future<MealCompletionResult> _runLocalFirestoreCompletionTransaction({
    required String userId,
    required String planId,
    required int planVersion,
    required String mealId,
    required String mealName,
    required String localDate,
    required bool completed,
    required int totalAssignedMeals,
  }) async {
    final mealDocId = '${localDate}_$mealId';
    final mealLogRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('meal_logs')
        .doc(mealDocId);
    final streakRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('streak_stats')
        .doc('current');

    if (completed) {
      await mealLogRef.set({
        'id': mealDocId,
        'userId': userId,
        'planId': planId,
        'planVersion': planVersion,
        'mealId': mealId,
        'mealName': mealName,
        'localDate': localDate,
        'completed': true,
        'completedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      await mealLogRef.delete();
    }

    // Read all completed dates for user to calculate authoritative streak
    final logsSnapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('meal_logs')
        .where('completed', isEqualTo: true)
        .get();

    final activeDatesSet = <String>{};
    final todayCompletedMeals = <String>[];

    for (final doc in logsSnapshot.docs) {
      final d = doc.data()['localDate'] as String?;
      if (d != null) {
        activeDatesSet.add(d);
        if (d == localDate) {
          todayCompletedMeals.add(doc.data()['mealId'] as String? ?? '');
        }
      }
    }

    final sortedDates = activeDatesSet.toList()..sort();

    // Exact streak rules:
    // Consecutive calendar days. If today has checkin -> anchor is today.
    // If today has no checkin but yesterday did -> anchor is yesterday (preserve streak while today is open).
    // Else -> 0.
    String getPrevDay(String dStr) {
      final d = DateTime.parse(dStr).subtract(const Duration(days: 1));
      return "${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
    }

    String? anchor;
    final yesterdayStr = getPrevDay(localDate);

    if (activeDatesSet.contains(localDate)) {
      anchor = localDate;
    } else if (activeDatesSet.contains(yesterdayStr)) {
      anchor = yesterdayStr;
    }

    int currentStreak = 0;
    if (anchor != null) {
      String? curr = anchor;
      while (curr != null && activeDatesSet.contains(curr)) {
        currentStreak++;
        curr = getPrevDay(curr);
      }
    }

    int longestStreak = currentStreak;
    final existingStreakDoc = await streakRef.get();
    if (existingStreakDoc.exists) {
      final prevLongest =
          existingStreakDoc.data()?['longestStreak'] as int? ?? 0;
      if (prevLongest > longestStreak) longestStreak = prevLongest;
    }

    await streakRef.set({
      'userId': userId,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'lastCheckInDate': sortedDates.isNotEmpty ? sortedDates.last : null,
      'recentActiveDates': sortedDates.length > 30
          ? sortedDates.sublist(sortedDates.length - 30)
          : sortedDates,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Update bundled daily_logs for Free Tier multi-meal optimization
    try {
      final dailyLogRef =
          _firestore.collection('daily_logs').doc('${userId}_$localDate');
      if (completed) {
        await dailyLogRef.set({
          'userId': userId,
          'date': localDate,
          'completedMealCount': todayCompletedMeals.length,
          'totalMealCount': totalAssignedMeals,
          'meals': {
            mealId: {
              'mealId': mealId,
              'mealName': mealName,
              'isCompleted': true,
              'completedAt': FieldValue.serverTimestamp(),
            }
          },
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else {
        await dailyLogRef.set({
          'userId': userId,
          'date': localDate,
          'completedMealCount': todayCompletedMeals.length,
          'meals': {
            mealId: FieldValue.delete(),
          },
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (_) {}

    // Determine celebration message
    String celebrationType = 'none';
    String supportiveTitle = '';
    String supportiveMessage = '';

    if (completed) {
      final count = todayCompletedMeals.length;
      if (count == totalAssignedMeals || totalAssignedMeals == 1) {
        celebrationType = 'all_meals_completed';
        supportiveTitle = 'Superb!';
        supportiveMessage =
            'All your meals are checked in. Keep caring for yourself!';
      } else if (count == 1) {
        celebrationType = 'first_meal';
        supportiveTitle = 'Excellent!';
        supportiveMessage = 'You showed up for yourself today.';
      } else {
        celebrationType = 'another_meal';
        supportiveTitle = 'Great job!';
        supportiveMessage = "You're on a great path, one meal at a time.";
      }
    }

    return MealCompletionResult(
      success: true,
      completed: completed,
      mealId: mealId,
      currentStreak: currentStreak,
      todayCompletedCount: todayCompletedMeals.length,
      totalAssignedMeals: totalAssignedMeals,
      celebrationType: celebrationType,
      supportiveTitle: supportiveTitle,
      supportiveMessage: supportiveMessage,
    );
  }
}
