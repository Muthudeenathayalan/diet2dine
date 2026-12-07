import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/firebase/firebase_config.dart';

/// Shared service to delete a patient's entire Firestore footprint (profile,
/// clinical intake, diet plans, meal combos, health/meal logs, messages, and
/// assignments) and Auth record when deleting an account or removing a user.
class AccountDeletionService {
  static const List<String> _userSubcollections = [
    'clinical_intake',
    'meal_logs',
    'daily_logs',
    'streak_stats',
    'water_logs',
    'step_logs',
    'weight_logs',
    'sleep_logs',
    'bgl_logs',
    'vitals_logs',
    'audit_logs',
    'notifications',
    'admin_notes',
    'medications',
  ];

  static const List<String> _userScopedTopCollections = [
    'diet_plans',
    'meal_combos',
    'daily_logs',
    'meal_swaps',
    'consultation_bookings',
    'help_requests',
    'water_logs',
    'weight_logs',
    'step_logs',
    'sleep_logs',
    'bgl_logs',
    'medications',
    'workout_logs',
    'medical_reports',
    'questionnaire_submissions',
    'questionnaire_assignments',
    'vitals_logs',
    'invoices',
  ];

  static const List<String> _patientMirrorSubcollections = [
    'circadianSchedule',
    'clinicalIntakes',
    'planDays',
    'careThread',
  ];

  static Future<void> _deleteCollectionDocs(
    FirebaseFirestore firestore,
    Query<Map<String, dynamic>> query,
  ) async {
    final snap = await query.get();
    if (snap.docs.isEmpty) return;
    const chunkSize = 350;
    for (var i = 0; i < snap.docs.length; i += chunkSize) {
      final batch = firestore.batch();
      final end = (i + chunkSize < snap.docs.length)
          ? i + chunkSize
          : snap.docs.length;
      for (var j = i; j < end; j++) {
        batch.delete(snap.docs[j].reference);
      }
      await batch.commit();
    }
  }

  /// Deletes all Firestore records belonging to [userId].
  static Future<void> deleteUserFirestoreData({
    required String userId,
    FirebaseFirestore? firestore,
  }) async {
    final db = firestore ?? FirebaseConfig.firestore;
    final userDoc = db.collection('users').doc(userId);

    for (final sub in _userSubcollections) {
      try {
        await _deleteCollectionDocs(db, userDoc.collection(sub));
      } catch (e) {
        debugPrint('[AccountDeletionService] Subcollection $sub skipped: $e');
      }
    }

    for (final top in _userScopedTopCollections) {
      try {
        await _deleteCollectionDocs(
          db,
          db.collection(top).where('userId', isEqualTo: userId),
        );
      } catch (e) {
        debugPrint('[AccountDeletionService] Collection $top skipped: $e');
      }
    }

    try {
      await db.collection('careAssignments').doc(userId).delete();
    } catch (_) {}

    final patientDoc = db.collection('patients').doc(userId);
    for (final sub in _patientMirrorSubcollections) {
      try {
        await _deleteCollectionDocs(db, patientDoc.collection(sub));
      } catch (e) {
        debugPrint('[AccountDeletionService] Patient mirror $sub skipped: $e');
      }
    }
    try {
      await patientDoc.delete();
    } catch (_) {}

    await userDoc.delete();
  }

  /// Self-service deletion from the Mobile App: deletes all user Firestore
  /// data, clears local cached preferences, and removes the Firebase Auth user.
  static Future<void> deleteCurrentUserAccount({
    required String userId,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseFunctions? functions,
  }) async {
    final fa = auth ?? FirebaseAuth.instance;
    if (FirebaseConfig.hasCloudFunctions || FirebaseConfig.isEmulator) {
      try {
        final fn = functions ?? FirebaseFunctions.instance;
        await fn.httpsCallable('deletePatientAccount').call({'userId': userId});
      } catch (e) {
        debugPrint('[AccountDeletionService] Callable fallback note: $e');
      }
    }

    await deleteUserFirestoreData(userId: userId, firestore: firestore);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (_) {}

    final current = fa.currentUser;
    if (current != null && current.uid == userId) {
      await current.delete();
    }
  }

  /// Admin/Staff deletion of a patient record from the Web Admin Users page.
  static Future<void> adminDeleteUserAccount({
    required String userId,
    required String performedByUid,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) async {
    if (FirebaseConfig.hasCloudFunctions || FirebaseConfig.isEmulator) {
      try {
        final fn = functions ?? FirebaseFunctions.instance;
        await fn.httpsCallable('deletePatientAccount').call({'userId': userId});
        return;
      } catch (e) {
        debugPrint('[AccountDeletionService] Admin callable fallback: $e');
        if (FirebaseConfig.hasCloudFunctions) rethrow;
      }
    }

    final db = firestore ?? FirebaseConfig.firestore;
    await deleteUserFirestoreData(userId: userId, firestore: db);

    try {
      await db.collection('audit_logs').add({
        'action': 'DELETE_PATIENT_ACCOUNT',
        'targetUserId': userId,
        'performedBy': performedByUid,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}
