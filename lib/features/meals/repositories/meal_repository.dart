import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../models/meal_log_model.dart';
import '../models/meal_tracking_date_policy.dart';
import '../models/streak_stats_model.dart';

class MealCompletionResult {
  final bool success;
  final bool completed;
  final String mealId;
  final int currentStreak;
  final int todayCompletedCount;
  final int totalAssignedMeals;
  final String celebrationType; // 'none', 'first_meal', 'another_meal', 'all_meals_completed'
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

  MealRepository({FirebaseFirestore? firestore, FirebaseFunctions? functions})
    : _firestore = firestore ?? FirebaseConfig.firestore,
      _functions = functions ?? FirebaseFunctions.instance;

  /// Live meal logs for a patient on a specific localDate (no demo injection).
  Stream<Map<String, MealLogModel>> getMealLogsForDateStream(
    String userId,
    String localDate,
  ) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('meal_logs')
        .where('localDate', isEqualTo: localDate)
        .snapshots()
        .map((snapshot) {
          final map = <String, MealLogModel>{};
          for (final doc in snapshot.docs) {
            final model = MealLogModel.fromMap(doc.data(), doc.id);
            map[model.mealId] = model;
          }
          return map;
        });
  }

  /// Streams full meal history for a patient (latest 60 entries) for Admin review.
  Stream<List<MealLogModel>> streamPatientMealHistory(
    String userId, {
    int limit = 60,
  }) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('meal_logs')
        .orderBy('localDate', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => MealLogModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Stream<StreakStatsModel?> getStreakStatsStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('streak_stats')
        .doc('current')
        .snapshots()
        .map((snapshot) {
          if (!snapshot.exists || snapshot.data() == null) {
            return StreakStatsModel(
              userId: userId,
              currentStreak: 0,
              longestStreak: 0,
              recentActiveDates: const [],
            );
          }
          return StreakStatsModel.fromMap(snapshot.data()!, snapshot.id);
        });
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
    String status = 'completed',
    String? actualQuantity,
    String? skipReason,
    String? photoUrl,
    String? patientNote,
    String timezone = 'Asia/Kolkata',
  }) async {
    final dateCheck = MealTrackingDatePolicy.validateString(localDate);
    if (!dateCheck.canLog) {
      throw StateError(
        dateCheck.reasonMessage ?? 'Meal logging is restricted for this date.',
      );
    }
    if (FirebaseConfig.hasCloudFunctions || FirebaseConfig.isEmulator) {
      try {
        final callable = _functions.httpsCallable('recordMealCheckIn');
        final res = await callable.call({
          'userId': userId,
          'planId': planId,
          'planVersion': planVersion,
          'slotId': mealId,
          'mealId': mealId,
          'mealName': mealName,
          'date': localDate,
          'localDate': localDate,
          'completed': completed,
          'status': status,
          if (actualQuantity != null && actualQuantity.isNotEmpty)
            'actualQuantity': actualQuantity,
          if (skipReason != null && skipReason.isNotEmpty)
            'skipReason': skipReason,
          'photoUrl': ?photoUrl,
          'patientNote': ?patientNote,
          'timezone': timezone,
        }).timeout(const Duration(seconds: 5));

        final data = Map<String, dynamic>.from(res.data as Map);
        return MealCompletionResult(
          success: true,
          completed: completed,
          mealId: mealId,
          currentStreak: (data['currentStreak'] as num?)?.toInt() ?? 0,
          todayCompletedCount: (data['todayCompletedCount'] as num?)?.toInt() ?? 0,
          totalAssignedMeals:
              (data['totalAssignedMeals'] as num?)?.toInt() ?? totalAssignedMeals,
          celebrationType: data['celebrationType'] as String? ?? 'none',
          supportiveTitle: data['supportiveTitle'] as String? ?? '',
          supportiveMessage: data['supportiveMessage'] as String? ?? '',
        );
      } catch (e) {
        debugPrint('[MealRepository] Callable note: $e');
        if (FirebaseConfig.hasCloudFunctions) rethrow;
      }
    }

    return _runLocalFirestoreCompletionTransaction(
      userId: userId,
      planId: planId,
      planVersion: planVersion,
      mealId: mealId,
      mealName: mealName,
      localDate: localDate,
      completed: completed,
      totalAssignedMeals: totalAssignedMeals,
      status: status,
      actualQuantity: actualQuantity,
      skipReason: skipReason,
      photoUrl: photoUrl,
      patientNote: patientNote,
    );
  }

  Future<void> reviewMealEntry({
    required String userId,
    required String mealLogId,
    required String feedback,
    required String reviewerUid,
    bool reviewed = true,
  }) async {
    if (FirebaseConfig.hasCloudFunctions || FirebaseConfig.isEmulator) {
      try {
        await _functions.httpsCallable('reviewMealEntry').call({
          'userId': userId,
          'mealLogId': mealLogId,
          'feedback': feedback,
          'reviewed': reviewed,
        });
        return;
      } catch (e) {
        debugPrint('[MealRepository] Callable reviewMealEntry error: $e');
        if (FirebaseConfig.hasCloudFunctions) rethrow;
      }
    }

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('meal_logs')
        .doc(mealLogId)
        .set({
          'reviewed': reviewed,
          'dietitianFeedback': feedback.trim(),
          'reviewedBy': reviewerUid,
          'reviewedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

    if (feedback.trim().isNotEmpty) {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .add({
            'title': 'Meal Feedback from Your Nutritionist',
            'body': feedback.trim(),
            'type': 'meal_feedback',
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
    }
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
    String status = 'completed',
    String? actualQuantity,
    String? skipReason,
    String? photoUrl,
    String? patientNote,
  }) async {
    final mealDocId = '${localDate}_$mealId';
    final parsedLogDate =
        MealTrackingDatePolicy.parseYmd(localDate) ?? DateTime.now();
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

    final isPartialOrSkipped = status == 'partial' || status == 'skipped';
    final existingStreakDoc = await streakRef.get();
    final logsSnapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('meal_logs')
        .where('completed', isEqualTo: true)
        .limit(365)
        .get();

    final activeDatesSet = <String>{};
    final todayCompletedMeals = <String>{};

    for (final doc in logsSnapshot.docs) {
      if (doc.id == mealDocId) continue; // Compute current doc outcome deterministically
      final rawMealId = doc.data()['mealId'] as String? ?? '';
      if (doc.id.contains('_diary_') || rawMealId.startsWith('diary_')) continue;
      final d = doc.data()['localDate'] as String?;
      if (d != null) {
        activeDatesSet.add(d);
        if (d == localDate) {
          todayCompletedMeals.add(doc.data()['mealId'] as String? ?? '');
        }
      }
    }

    if (status == 'completed' && completed) {
      activeDatesSet.add(localDate);
      todayCompletedMeals.add(mealId);
    }

    final sortedDates = activeDatesSet.toList()..sort();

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
    if (existingStreakDoc.exists) {
      final prevLongest =
          (existingStreakDoc.data()?['longestStreak'] as num?)?.toInt() ?? 0;
      if (prevLongest > longestStreak) longestStreak = prevLongest;
    }

    final batch = _firestore.batch();
    if (completed || isPartialOrSkipped) {
      batch.set(mealLogRef, {
        'id': mealDocId,
        'userId': userId,
        'planId': planId,
        'planVersion': planVersion,
        'mealId': mealId,
        'slotId': mealId,
        'mealName': mealName,
        'localDate': localDate,
        'logTimestamp': Timestamp.fromDate(parsedLogDate),
        'completed': status == 'completed' && completed,
        'status': status,
        if (actualQuantity != null && actualQuantity.isNotEmpty)
          'actualQuantity': actualQuantity,
        if (skipReason != null && skipReason.isNotEmpty)
          'skipReason': skipReason,
        'reviewed': false,
        'photoUrl': ?photoUrl,
        'patientNote': ?patientNote,
        'completedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      batch.delete(mealLogRef);
    }

    batch.set(streakRef, {
      'userId': userId,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'lastCheckInDate': sortedDates.isNotEmpty ? sortedDates.last : null,
      'recentActiveDates': sortedDates.length > 30
          ? sortedDates.sublist(sortedDates.length - 30)
          : sortedDates,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Canonical daily_logs write (atomic with meal_logs & streak_stats)
    final dailyLogRef =
        _firestore.collection('daily_logs').doc('${userId}_$localDate');
    if (completed || isPartialOrSkipped) {
      batch.set(dailyLogRef, {
        'userId': userId,
        'date': localDate,
        'completedMealCount': todayCompletedMeals.length,
        'totalMealCount': totalAssignedMeals,
        'meals': {
          mealId: {
            'mealId': mealId,
            'mealName': mealName,
            'completed': status == 'completed' && completed,
            'status': status,
            if (actualQuantity != null && actualQuantity.isNotEmpty)
              'actualQuantity': actualQuantity,
            if (skipReason != null && skipReason.isNotEmpty)
              'skipReason': skipReason,
            'isCompleted': status == 'completed' && completed,
            'photoUrl': ?photoUrl,
            'completedAt': FieldValue.serverTimestamp(),
          }
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      batch.set(dailyLogRef, {
        'userId': userId,
        'date': localDate,
        'completedMealCount': todayCompletedMeals.length,
        'meals': {mealId: FieldValue.delete()},
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    await batch.commit();

    String celebrationType = 'none';
    String supportiveTitle = '';
    String supportiveMessage = '';

    if (completed) {
      final count = todayCompletedMeals.length;
      if (count >= totalAssignedMeals || totalAssignedMeals <= 1) {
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
