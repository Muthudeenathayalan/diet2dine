import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/demo/demo_data.dart';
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
             clientId:
                 '948573777227-lmpaleg2ldsgcsg9ienq6jpct75qb0m2.apps.googleusercontent.com',
             serverClientId:
                 '948573777227-lmpaleg2ldsgcsg9ienq6jpct75qb0m2.apps.googleusercontent.com',
           );

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Stream<UserModel?> userModelStream(String uid) async* {
    UserModel? initial;
    final user = _auth.currentUser;
    final emailLower = (user?.email ?? '').toLowerCase().trim();
    final isAdmin = emailLower.contains('admin') ||
        emailLower.contains('dietitian') ||
        emailLower.contains('ananya');

    String displayName = 'Dr. Kayal Vilizhi';
    if (user != null && user.displayName != null && user.displayName!.trim().isNotEmpty) {
      displayName = user.displayName!.trim();
    } else if (isAdmin) {
      displayName = 'Dr. Ananya Sharma (Lead Dietitian & Admin)';
    }

    initial = UserModel(
      uid: uid,
      email: user?.email ?? 'kayal.vilizhi@diet2dine.app',
      displayName: displayName,
      role: isAdmin ? 'admin' : 'user',
      status: 'active',
      hasActivePlan: true,
      age: 37,
    );

    yield initial;

    yield* _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snapshot) {
          if (!snapshot.exists || snapshot.data() == null) {
            return initial;
          }
          final loaded = UserModel.fromMap(snapshot.data()!, snapshot.id);
          return loaded.copyWith(
            displayName: loaded.displayName.isNotEmpty ? loaded.displayName : displayName,
          );
        })
        .handleError((_) => initial);
  }

  Stream<List<UserModel>> getAllUsersStream() async* {
    yield demoPatientsList;
    try {
      await for (final snapshot in _firestore.collection('users').snapshots()) {
        final list = <UserModel>[];
        for (final doc in snapshot.docs) {
          try {
            final u = UserModel.fromMap(doc.data(), doc.id);
            if (u.role != 'admin') {
              list.add(u);
            }
          } catch (_) {}
        }
        if (list.isEmpty) {
          yield demoPatientsList;
        } else {
          final merged = List<UserModel>.from(list);
          for (final demo in demoPatientsList) {
            if (!merged.any((u) => u.uid == demo.uid || u.email == demo.email)) {
              merged.add(demo);
            }
          }
          yield merged;
        }
      }
    } catch (_) {
      yield demoPatientsList;
    }
  }

  Future<UserModel?> getUserModel(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!, doc.id);
      }
    } catch (_) {}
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
      try {
        final docRef = _firestore.collection('users').doc(user.uid);
        final doc = await docRef.get();
        if (!doc.exists) {
          final emailLower = (user.email ?? email).toLowerCase().trim();
          final isAdmin = emailLower.contains('admin') ||
              emailLower.contains('dietitian') ||
              emailLower.contains('ananya');
          final newUser = UserModel(
            uid: user.uid,
            email: user.email ?? email.trim(),
            displayName: (user.displayName != null && user.displayName!.trim().isNotEmpty)
                ? user.displayName!.trim()
                : (isAdmin ? 'Dr. Ananya Sharma, RD' : 'Patient'),
            role: isAdmin ? 'admin' : 'user',
            timezone: 'Asia/Kolkata',
            status: isAdmin ? 'active' : 'pending_approval',
            hasActivePlan: false,
          );
          await docRef.set({
            ...newUser.toMap(),
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      } catch (_) {}
    }

    // Refresh token in background without blocking immediate login navigation
    credential.user?.getIdTokenResult(false).ignore();
    return credential;
  }

  /// 1-Tap Fast Login: signs in immediately or auto-provisions a demo account if not created yet.
  Future<UserCredential> fastSignIn({
    String email = 'martha@diet2dine.app',
    String password = 'MarthaPassword123!',
    String displayName = 'Martha Jenkins',
    String role = 'user',
    int? age = 72,
  }) async {
    UserCredential credential;
    try {
      credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } catch (_) {
      try {
        credential = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      } catch (_) {
        credential = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      }
    }

    final user = credential.user;
    if (user != null) {
      if (user.displayName == null || user.displayName!.isEmpty) {
        await user.updateDisplayName(displayName);
      }

      try {
        final doc = await _firestore.collection('users').doc(user.uid).get();
        if (!doc.exists) {
          final newUser = UserModel(
            uid: user.uid,
            email: email.trim(),
            displayName: displayName,
            role: role,
            timezone: 'Asia/Kolkata',
            age: age,
            status: 'active',
            hasActivePlan: role == 'user',
          );
          await _firestore.collection('users').doc(user.uid).set({
            ...newUser.toMap(),
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      } catch (_) {}
      await user.getIdTokenResult();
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

    // Public registration creates user account ONLY with role: 'user'
    final newUser = UserModel(
      uid: credential.user!.uid,
      email: email.trim(),
      displayName: displayName.trim(),
      role: 'user', // Enforced client-side and in security rules
      timezone: 'Asia/Kolkata',
      age: age,
      status: 'active',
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
      // Check if user record exists in Firestore, otherwise create one
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) {
        final finalDisplayName =
            (displayName != null && displayName.trim().isNotEmpty)
                ? displayName.trim()
                : ((user.displayName != null && user.displayName!.trim().isNotEmpty)
                    ? user.displayName!.trim()
                    : 'diet2dine Member');
        final newUser = UserModel(
          uid: user.uid,
          email: user.email ?? '',
          displayName: finalDisplayName,
          role: 'user',
          timezone: 'Asia/Kolkata',
          age: age,
          status: 'active',
          hasActivePlan: false,
        );
        await _firestore.collection('users').doc(user.uid).set({
          ...newUser.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else if (age != null || (displayName != null && displayName.trim().isNotEmpty)) {
        final updateMap = <String, dynamic>{};
        if (age != null) updateMap['age'] = age;
        if (displayName != null && displayName.trim().isNotEmpty) {
          updateMap['displayName'] = displayName.trim();
        }
        await _firestore.collection('users').doc(user.uid).set(
          updateMap,
          SetOptions(merge: true),
        );
      }
      await user.getIdTokenResult();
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
    } catch (_) {}
    await _auth.signOut();
  }

  Future<bool> verifyAdminClaim(User user) async {
    final idTokenResult = await user.getIdTokenResult(true);
    final claims = idTokenResult.claims;
    if (claims != null &&
        (claims['admin'] == true || claims['role'] == 'admin')) {
      return true;
    }

    // Also check Firestore profile
    final doc = await _firestore.collection('users').doc(user.uid).get();
    return doc.exists && doc.data()?['role'] == 'admin';
  }
}
