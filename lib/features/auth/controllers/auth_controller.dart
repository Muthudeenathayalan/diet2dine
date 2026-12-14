import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../questionnaires/controllers/clinical_intake_controller.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

/// Authoritative custom-claims role extracted strictly from Firebase Auth ID token,
/// keyed per UID so signing in as a new user always awaits their fresh claims.
final authTokenRoleForUidProvider =
    FutureProvider.family<String, String>((ref, uid) async {
      final user = ref.read(authStateProvider).value;
      if (user == null || user.uid != uid) return AppConstants.roleUser;
      return ref.watch(authRepositoryProvider).fetchAuthoritativeRole(user);
    });

final authTokenRoleProvider = FutureProvider<String>((ref) async {
  final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
  if (uid == null) return AppConstants.roleUser;
  return ref.watch(authTokenRoleForUidProvider(uid).future);
});

final currentUserModelProvider = StreamProvider<UserModel?>((ref) {
  final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
  if (uid == null) {
    return Stream.value(null);
  }
  final user = ref.read(authStateProvider).value;
  if (user == null) {
    return Stream.value(null);
  }

  final claimRoleAsync = ref.watch(authTokenRoleForUidProvider(uid));
  // Wait for this specific UID's initial claim lookup; never drop back on refresh
  if (!claimRoleAsync.hasValue && claimRoleAsync.isLoading) {
    return const Stream.empty();
  }
  final claimRole = claimRoleAsync.value ?? AppConstants.roleUser;

  final emailLower = user.email?.toLowerCase().trim() ?? '';
  String defaultDisplayName;
  if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
    defaultDisplayName = user.displayName!.trim();
  } else if (emailLower.isNotEmpty) {
    final prefix = emailLower.split('@').first;
    defaultDisplayName = prefix.isNotEmpty
        ? prefix[0].toUpperCase() + prefix.substring(1)
        : 'Member';
  } else {
    defaultDisplayName = 'Member';
  }

  final fallback = UserModel(
    uid: user.uid,
    email: user.email ?? '',
    displayName: defaultDisplayName,
    role: claimRole,
    hasActivePlan: false,
  );

  return ref
      .watch(authRepositoryProvider)
      .userModelStream(user.uid)
      .map((u) {
        if (u == null) return fallback;
        // Authoritative role comes from Firebase Auth custom claims, not client Firestore tampering.
        final effectiveRole = claimRole != AppConstants.roleUser
            ? claimRole
            : AppConstants.roleUser;
        return u.copyWith(role: effectiveRole);
      })
      .transform(
        StreamTransformer<UserModel, UserModel>.fromHandlers(
          handleError: (err, _, sink) {
            debugPrint('[AuthController] userModelStream fallback: $err');
            sink.add(fallback);
          },
        ),
      );
});

/// Automatically scoped patient list:
/// - Super Admins see all registered patients
/// - Dietitians see only patients assigned to their UID
final allPatientsProvider = StreamProvider<List<UserModel>>((ref) {
  ref.watch(
    currentUserModelProvider.select(
      (u) => '${u.value?.uid ?? ''}:${u.value?.role ?? ''}',
    ),
  );
  final currentUser = ref.read(currentUserModelProvider).value;
  if (currentUser == null || !currentUser.isStaff) {
    return Stream.value(const []);
  }
  return ref.watch(authRepositoryProvider).getPatientsStream(
        isSuperAdmin: currentUser.isSuperAdmin,
        staffUid: currentUser.uid,
      );
});

/// Stable sorted comma-joined UID key so downstream Admin streams only
/// re-subscribe when the set of assigned patients changes, not on field edits.
final scopedPatientIdsKeyProvider = Provider<String>((ref) {
  final patients = ref.watch(allPatientsProvider).value ?? const <UserModel>[];
  if (patients.isEmpty) return '';
  final ids = patients.map((p) => p.uid).toList()..sort();
  return ids.join(',');
});

final patientUserModelProvider =
    StreamProvider.family<UserModel?, String>((ref, userId) {
      return ref.watch(authRepositoryProvider).userModelStream(userId);
    });

class AuthController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() {
    return const AsyncValue.data(null);
  }

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  Future<bool> signIn(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      await _repository.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      ref.invalidate(authTokenRoleProvider);
      ref.invalidate(authTokenRoleForUidProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> signInWithGoogle({String? displayName, int? age}) async {
    state = const AsyncValue.loading();
    try {
      final credential = await _repository.signInWithGoogle(
        displayName: displayName,
        age: age,
      );
      if (credential == null) {
        state = const AsyncValue.data(null);
        return false;
      }
      ref.invalidate(authTokenRoleProvider);
      ref.invalidate(authTokenRoleForUidProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String displayName,
    int? age,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.registerUser(
        email: email,
        password: password,
        displayName: displayName,
        age: age,
      );
      ref.invalidate(authTokenRoleProvider);
      ref.invalidate(authTokenRoleForUidProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<void> refreshSessionClaims() async {
    final user = _repository.currentUser;
    if (user != null) {
      await _repository.fetchAuthoritativeRole(user, forceRefresh: true);
      ref.invalidate(authTokenRoleProvider);
      ref.invalidate(authTokenRoleForUidProvider);
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    state = const AsyncValue.loading();
    try {
      await _repository.sendPasswordResetEmail(email);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<void> signOut() async {
    state = const AsyncValue.loading();
    try {
      ClinicalIntakeController.clearMemoryCache();
      await _repository.signOut();
      ref.invalidate(authTokenRoleProvider);
      ref.invalidate(authTokenRoleForUidProvider);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<void>>(AuthController.new);
