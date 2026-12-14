import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/firebase/firebase_config.dart';
import '../models/user_model.dart';

class AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;

  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseConfig.firestore,
       _googleSignIn =
           googleSignIn ??
           GoogleSignIn(
             clientId: kIsWeb
                 ? '948573777227-lmpaleg2ldsgcsg9ienq6jpct75qb0m2.apps.googleusercontent.com'
                 : null,
             serverClientId:
                 '948573777227-lmpaleg2ldsgcsg9ienq6jpct75qb0m2.apps.googleusercontent.com',
           );

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// Resolves the authoritative role purely from Firebase Auth custom claims.
  /// Never trusts client email strings, display names, or self-reported Firestore fields.
  static String resolveRoleFromClaims(Map<String, dynamic>? claims) {
    if (claims == null) return AppConstants.roleUser;
    final claimRole = (claims['role'] as String?)?.trim().toLowerCase();
    if (claims['super_admin'] == true || claimRole == 'super_admin') {
      return AppConstants.roleSuperAdmin;
    }
    if (claims['admin'] == true || claimRole == 'admin') {
      return AppConstants.roleSuperAdmin;
    }
    if (claims['dietitian'] == true || claimRole == 'dietitian') {
      return AppConstants.roleDietitian;
    }
    return AppConstants.roleUser;
  }

  Future<String> fetchAuthoritativeRole(User user, {bool forceRefresh = false}) async {
    try {
      final tokenResult = await user.getIdTokenResult(forceRefresh);
      final claimRole = resolveRoleFromClaims(tokenResult.claims);
      if (claimRole != AppConstants.roleUser) {
        return claimRole;
      }
    } catch (e) {
      debugPrint('[AuthRepository] fetchAuthoritativeRole fallback: $e');
    }
    return AppConstants.roleUser;
  }

  Stream<UserModel?> userModelStream(String uid) {
    if (uid.isEmpty || uid == 'guest_patient') {
      return Stream.value(null);
    }
    return _firestore.collection('users').doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      return UserModel.fromMap(snapshot.data()!, snapshot.id);
    });
  }

  /// Streams patients strictly from Cloud Firestore (no demo patient injection).
  /// Super Admins receive all patients; Dietitians receive only their assigned patients.
  Stream<List<UserModel>> getPatientsStream({
    required bool isSuperAdmin,
    required String staffUid,
    int limit = 250,
  }) {
    Query<Map<String, dynamic>> query = _firestore.collection('users');
    if (!isSuperAdmin) {
      query = query.where('assignedAdminId', isEqualTo: staffUid);
    }

    return query.limit(limit).snapshots().map((snapshot) {
      final raw = <UserModel>[];
      for (final doc in snapshot.docs) {
        try {
          final u = UserModel.fromMap(doc.data(), doc.id);
          final statusLower = u.status.trim().toLowerCase();
          if (u.isStaff || statusLower == 'deleted') continue;
          if (doc.data()['isDeleted'] == true) continue;
          raw.add(u);
        } catch (_) {}
      }

      // Deduplicate duplicate accounts sharing the same email, keeping the
      // highest-priority active/approved/most-recently-updated record.
      int score(UserModel u) {
        int s = 0;
        if (u.hasActivePlan) s += 8;
        if (u.dietitianApproved || u.status == 'approved' || u.status == 'active') {
          s += 4;
        }
        if ((u.clinicalIntake?['isCompleted'] == true)) s += 2;
        if (u.displayName.trim().isNotEmpty &&
            u.displayName != 'Patient' &&
            u.displayName != 'diet2dine Member') {
          s += 1;
        }
        return s;
      }

      final byKey = <String, UserModel>{};
      for (final u in raw) {
        final normEmail = u.email.trim().toLowerCase();
        final key = normEmail.isNotEmpty ? 'email:$normEmail' : 'uid:${u.uid}';
        final existing = byKey[key];
        if (existing == null) {
          byKey[key] = u;
        } else {
          final sNew = score(u);
          final sOld = score(existing);
          final tNew = u.updatedAt ?? u.createdAt ?? DateTime(2020);
          final tOld = existing.updatedAt ?? existing.createdAt ?? DateTime(2020);
          if (sNew > sOld || (sNew == sOld && tNew.isAfter(tOld))) {
            byKey[key] = u;
          }
        }
      }

      final list = byKey.values.toList()
        ..sort(
          (a, b) =>
              (b.updatedAt ?? b.createdAt ?? DateTime(2020)).compareTo(
                a.updatedAt ?? a.createdAt ?? DateTime(2020),
              ),
        );
      return list;
    });
  }

  Future<UserModel?> getUserModel(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!, doc.id);
      }
    } catch (e) {
      debugPrint('[AuthRepository] getUserModel error for $uid: $e');
    }
    return null;
  }

  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user != null) {
      // Force refresh ID token so server-issued custom claims are immediately up to date.
      try {
        await user.getIdTokenResult(true);
      } catch (e) {
        debugPrint('[AuthRepository] Token refresh note: $e');
      }

      try {
        final docRef = _firestore.collection('users').doc(user.uid);
        final doc = await docRef.get();
        if (!doc.exists) {
          // Never auto-promote a client-created profile to admin/dietitian.
          final newUser = UserModel(
            uid: user.uid,
            email: user.email ?? email.trim(),
            displayName: (user.displayName != null &&
                    user.displayName!.trim().isNotEmpty)
                ? user.displayName!.trim()
                : 'Patient',
            role: AppConstants.roleUser,
            timezone: AppConstants.defaultTimezone,
            status: 'pending_approval',
            hasActivePlan: false,
          );
          await docRef.set({
            ...newUser.toMap(),
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      } catch (e) {
        debugPrint('[AuthRepository] Profile sync on sign-in note: $e');
      }
    }

    return credential;
  }

  Future<UserCredential> registerUser({
    required String email,
    required String password,
    required String displayName,
    int? age,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await credential.user?.updateDisplayName(displayName.trim());

    // Public registration creates a patient account ONLY with role: 'user'
    final newUser = UserModel(
      uid: credential.user!.uid,
      email: email.trim(),
      displayName: displayName.trim(),
      role: AppConstants.roleUser,
      timezone: AppConstants.defaultTimezone,
      age: age,
      status: 'pending_approval',
      hasActivePlan: false,
    );

    await _firestore.collection('users').doc(credential.user!.uid).set({
      ...newUser.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return credential;
  }

  Future<UserCredential?> signInWithGoogle({
    String? displayName,
    int? age,
  }) async {
    UserCredential userCredential;

    if (kIsWeb) {
      final googleProvider = GoogleAuthProvider();
      googleProvider.addScope('email');
      googleProvider.addScope('profile');
      userCredential = await _auth.signInWithPopup(googleProvider);
    } else {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return null; // User cancelled
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      userCredential = await _auth.signInWithCredential(credential);
    }

    final user = userCredential.user;
    if (user != null) {
      try {
        await user.getIdTokenResult(true);
      } catch (_) {}

      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) {
        final finalDisplayName =
            (displayName != null && displayName.trim().isNotEmpty)
                ? displayName.trim()
                : ((user.displayName != null &&
                        user.displayName!.trim().isNotEmpty)
                    ? user.displayName!.trim()
                    : 'diet2dine Member');
        final newUser = UserModel(
          uid: user.uid,
          email: user.email ?? '',
          displayName: finalDisplayName,
          role: AppConstants.roleUser,
          timezone: AppConstants.defaultTimezone,
          age: age,
          status: 'pending_approval',
          hasActivePlan: false,
        );
        await _firestore.collection('users').doc(user.uid).set({
          ...newUser.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else if (age != null ||
          (displayName != null && displayName.trim().isNotEmpty)) {
        final updateMap = <String, dynamic>{};
        if (age != null) updateMap['age'] = age;
        if (displayName != null && displayName.trim().isNotEmpty) {
          updateMap['displayName'] = displayName.trim();
        }
        await _firestore
            .collection('users')
            .doc(user.uid)
            .set(updateMap, SetOptions(merge: true));
      }
    }

    return userCredential;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    try {
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.signOut();
      }
    } catch (e) {
      debugPrint('[AuthRepository] Google signOut note: $e');
    }
    await _auth.signOut();
  }

  /// Verifies admin/staff status strictly from Firebase Auth ID token custom claims.
  Future<bool> verifyStaffClaim(User user, {bool forceRefresh = true}) async {
    final role = await fetchAuthoritativeRole(user, forceRefresh: forceRefresh);
    return AppConstants.staffRoles.contains(role);
  }
}
