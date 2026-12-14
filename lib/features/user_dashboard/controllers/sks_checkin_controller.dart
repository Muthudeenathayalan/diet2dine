import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_config.dart';
import '../../meals/models/meal_tracking_date_policy.dart';

/// Daily Start • Keep • Stop habit check-in state persisted per patient & date.
class SksDailyCheckIn {
  final bool startChecked;
  final bool keepChecked;
  final bool stopChecked;
  final String date;
  final DateTime? updatedAt;

  const SksDailyCheckIn({
    this.startChecked = false,
    this.keepChecked = false,
    this.stopChecked = true,
    this.date = '',
    this.updatedAt,
  });

  factory SksDailyCheckIn.fromMap(Map<String, dynamic> map, {String date = ''}) {
    final ts = map['updatedAt'];
    DateTime? parsedUpdatedAt;
    if (ts is Timestamp) {
      parsedUpdatedAt = ts.toDate();
    } else if (ts is String) {
      parsedUpdatedAt = DateTime.tryParse(ts);
    }
    return SksDailyCheckIn(
      startChecked: map['start'] == true,
      keepChecked: map['keep'] == true,
      stopChecked: map.containsKey('stop') ? map['stop'] == true : true,
      date: date,
      updatedAt: parsedUpdatedAt,
    );
  }
}

String _clinicTodayYmd() =>
    MealTrackingDatePolicy.formatYmd(MealTrackingDatePolicy.clinicToday());

/// Live Firestore stream of today's Start/Keep/Stop habit check-ins for [userId].
final sksDailyCheckInStreamProvider =
    StreamProvider.family<SksDailyCheckIn, String>((ref, userId) {
  final todayStr = _clinicTodayYmd();
  if (!FirebaseConfig.isFirebaseInitialized ||
      userId.isEmpty ||
      userId == 'guest') {
    return Stream.value(SksDailyCheckIn(date: todayStr));
  }
  return FirebaseConfig.firestore
      .collection('users')
      .doc(userId)
      .collection('daily_logs')
      .doc(todayStr)
      .snapshots()
      .map((doc) {
        final data = doc.data();
        final raw = data?['sksCheckIns'];
        if (raw is Map<String, dynamic>) {
          return SksDailyCheckIn.fromMap(raw, date: todayStr);
        }
        if (raw is Map) {
          return SksDailyCheckIn.fromMap(
            Map<String, dynamic>.from(raw),
            date: todayStr,
          );
        }
        return SksDailyCheckIn(date: todayStr);
      });
});

/// Persists today's Start/Keep/Stop check-in state to `users/{uid}/daily_logs/{todayStr}`.
Future<void> saveSksDailyCheckIn({
  required String userId,
  required bool startChecked,
  required bool keepChecked,
  required bool stopChecked,
}) async {
  if (!FirebaseConfig.isFirebaseInitialized ||
      userId.isEmpty ||
      userId == 'guest') {
    return;
  }
  final todayStr = _clinicTodayYmd();
  try {
    await FirebaseConfig.firestore
        .collection('users')
        .doc(userId)
        .collection('daily_logs')
        .doc(todayStr)
        .set({
      'userId': userId,
      'date': todayStr,
      'sksCheckIns': {
        'start': startChecked,
        'keep': keepChecked,
        'stop': stopChecked,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  } catch (e) {
    debugPrint('[SksCheckIn] save error note: $e');
  }
}
