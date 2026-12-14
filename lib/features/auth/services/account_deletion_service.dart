import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/firebase/firebase_config.dart';
import '../../questionnaires/controllers/clinical_intake_controller.dart';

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
    'intakes',
    'planDays',
    'careThread',
    'careMessages',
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
    try {
      final planDaysSnap = await patientDoc.collection('planDays').get();
      for (final dayDoc in planDaysSnap.docs) {
        await _deleteCollectionDocs(db, dayDoc.reference.collection('versions'));
        await dayDoc.reference.delete();
      }
    } catch (e) {
      debugPrint('[AccountDeletionService] Patient planDays/versions skipped: $e');
    }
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

  /// Recursively deletes all Firebase Storage objects under `users/$userId/`.
  static Future<void> deleteUserStorageFiles({
    required String userId,
    FirebaseStorage? storage,
  }) async {
    if (!FirebaseConfig.hasStorage && !FirebaseConfig.isEmulator) return;
    final st = storage ?? FirebaseStorage.instance;
    Future<void> deletePrefix(Reference ref) async {
      try {
        final list = await ref.listAll();
        for (final item in list.items) {
          try {
            await item.delete();
          } catch (_) {}
        }
        for (final prefix in list.prefixes) {
          await deletePrefix(prefix);
        }
      } catch (e) {
        debugPrint('[AccountDeletionService] Storage prefix ${ref.fullPath} skipped: $e');
      }
    }

    final userRoot = st.ref().child('users').child(userId);
    await deletePrefix(userRoot.child('reports'));
    await deletePrefix(userRoot.child('meal_photos'));
  }

  /// Re-authenticates the current email/password user before account deletion.
  static Future<void> reauthenticateWithPassword(
    String password, {
    FirebaseAuth? auth,
  }) async {
    final fa = auth ?? FirebaseAuth.instance;
    final user = fa.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No signed-in email account found for re-authentication.',
      );
    }
    final cred = EmailAuthProvider.credential(email: email, password: password);
    await user.reauthenticateWithCredential(cred);
  }

  /// Re-authenticates the current Google user before account deletion.
  static Future<void> reauthenticateWithGoogle({FirebaseAuth? auth}) async {
    final fa = auth ?? FirebaseAuth.instance;
    final user = fa.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No signed-in Google account found for re-authentication.',
      );
    }
    if (kIsWeb) {
      await user.reauthenticateWithPopup(GoogleAuthProvider());
      return;
    }
    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) {
      throw FirebaseAuthException(
        code: 'cancelled',
        message: 'Google re-authentication was cancelled.',
      );
    }
    final googleAuth = await googleUser.authentication;
    final cred = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    await user.reauthenticateWithCredential(cred);
  }

  /// Self-service deletion from the Mobile App:
  /// 1. Ensures recent authentication if needed BEFORE deleting any data.
  /// 2. Deletes all Firestore & Storage data WHILE still authenticated.
  /// 3. Deletes the Firebase Auth user LAST, then clears local caches.
  static Future<void> deleteCurrentUserAccount({
    required String userId,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseStorage? storage,
    FirebaseFunctions? functions,
    Future<bool> Function(List<String> providerIds)? onRequiresRecentLogin,
  }) async {
    final fa = auth ?? FirebaseAuth.instance;
    final current = fa.currentUser;
    var callableSucceeded = false;

    if (FirebaseConfig.hasCloudFunctions || FirebaseConfig.isEmulator) {
      try {
        final fn = functions ?? FirebaseFunctions.instance;
        await fn.httpsCallable('deletePatientAccount').call({'userId': userId});
        callableSucceeded = true;
      } catch (e) {
        debugPrint('[AccountDeletionService] Callable fallback note: $e');
      }
    }

    if (!callableSucceeded) {
      if (current != null && current.uid == userId && onRequiresRecentLogin != null) {
        final lastSignIn = current.metadata.lastSignInTime;
        final isStale = lastSignIn == null ||
            DateTime.now().difference(lastSignIn).inMinutes >= 4;
        if (isStale) {
          final providerIds =
              current.providerData.map((p) => p.providerId).toList();
          final reauthed = await onRequiresRecentLogin(providerIds);
          if (!reauthed) {
            throw FirebaseAuthException(
              code: 'requires-recent-login',
              message: 'Re-authentication is required to delete your account.',
            );
          }
        }
      }

      // Delete Storage & Firestore data WHILE the user is still authenticated
      // so owner-scoped security rules succeed.
      await deleteUserStorageFiles(userId: userId, storage: storage);
      await deleteUserFirestoreData(userId: userId, firestore: firestore);

      // Delete the Firebase Auth user LAST.
      if (current != null && current.uid == userId) {
        try {
          await current.delete();
        } on FirebaseAuthException catch (e) {
          if (e.code == 'requires-recent-login') {
            if (onRequiresRecentLogin != null) {
              final providerIds =
                  current.providerData.map((p) => p.providerId).toList();
              final reauthed = await onRequiresRecentLogin(providerIds);
              if (reauthed) {
                await current.delete();
              } else {
                rethrow;
              }
            } else {
              throw FirebaseAuthException(
                code: 'requires-recent-login',
                message:
                    'For security, please sign out and sign back in right before deleting your account.',
              );
            }
          } else {
            rethrow;
          }
        }
      }
    }

    ClinicalIntakeController.clearMemoryCache();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (_) {}
  }

  /// Admin/Staff deletion of a patient record from the Web Admin Users page.
  /// Also removes any duplicate user documents sharing [userEmail].
  static Future<void> adminDeleteUserAccount({
    required String userId,
    required String performedByUid,
    String? userEmail,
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
    final targetIds = <String>{userId};

    final trimmedEmail = userEmail?.trim() ?? '';
    if (trimmedEmail.isNotEmpty) {
      try {
        final variants = <String>{trimmedEmail, trimmedEmail.toLowerCase()};
        for (final em in variants) {
          final dupSnap = await db
              .collection('users')
              .where('email', isEqualTo: em)
              .get();
          for (final doc in dupSnap.docs) {
            if ((doc.data()['role'] as String?)?.toLowerCase() == 'user' ||
                doc.data()['role'] == null) {
              targetIds.add(doc.id);
            }
          }
        }
      } catch (e) {
        debugPrint('[AccountDeletionService] Duplicate lookup note: $e');
      }
    }

    for (final targetUid in targetIds) {
      await deleteUserFirestoreData(userId: targetUid, firestore: db);
    }

    try {
      await db.collection('audit_logs').add({
        'action': 'DELETE_PATIENT_ACCOUNT',
        'targetUserId': userId,
        'deletedIds': targetIds.toList(),
        'performedBy': performedByUid,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}
