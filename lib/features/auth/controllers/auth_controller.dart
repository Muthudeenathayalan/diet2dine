import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});


final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

final currentUserModelProvider = StreamProvider<UserModel?>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.value;
  if (user == null) {
    return Stream.value(null);
  }
  final emailLower = user.email?.toLowerCase().trim() ?? '';
  final isUserAdmin = emailLower.contains('admin') ||
      emailLower.contains('dietitian') ||
      emailLower.contains('ananya') ||
      emailLower == 'sarah.patel@diet2dine.app' ||
      emailLower == 'ananya.rao@diet2dine.app' ||
      emailLower == 'ananya@diet2dine.app';

  String defaultDisplayName;
  if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
    defaultDisplayName = user.displayName!.trim();
  } else if (isUserAdmin) {
    defaultDisplayName = 'Dr. Ananya Sharma (Lead Dietitian & Admin)';
  } else if (emailLower.isNotEmpty) {
    final prefix = emailLower.split('@').first;
    defaultDisplayName = prefix.isNotEmpty
        ? prefix[0].toUpperCase() + prefix.substring(1)
        : 'Patient';
  } else {
    defaultDisplayName = 'Patient';
  }

  final fallback = UserModel(
    uid: user.uid,
    email: user.email ?? '',
    displayName: defaultDisplayName,
    role: isUserAdmin ? 'admin' : 'user',
    hasActivePlan: true,
  );
  return ref
      .watch(authRepositoryProvider)
      .userModelStream(user.uid)
      .map((u) {
        if (u == null) return fallback;
        if (isUserAdmin && u.role != 'admin') {
          return u.copyWith(role: 'admin');
        }
        return u;
      })
      .handleError((err) => fallback);
});

final allPatientsProvider = StreamProvider<List<UserModel>>((ref) {
  return ref.watch(authRepositoryProvider).getAllUsersStream();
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
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> fastSignIn({
    String email = 'martha@diet2dine.app',
    String password = 'MarthaPassword123!',
    String displayName = 'Martha Jenkins',
    String role = 'user',
    int? age = 72,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.fastSignIn(
        email: email,
        password: password,
        displayName: displayName,
        role: role,
        age: age,
      );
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
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<void> sendPasswordReset(String email) async {
    state = const AsyncValue.loading();
    try {
      await _repository.sendPasswordResetEmail(email);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> signOut() async {
    state = const AsyncValue.loading();
    try {
      await _repository.signOut();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<void>>(AuthController.new);
