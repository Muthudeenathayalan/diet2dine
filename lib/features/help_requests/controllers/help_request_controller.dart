import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/controllers/auth_controller.dart';
import '../models/help_request_model.dart';
import '../repositories/help_request_repository.dart';

final helpRequestRepositoryProvider = Provider<HelpRequestRepository>((ref) {
  return HelpRequestRepository();
});

final userRequestsProvider =
    StreamProvider.family<List<HelpRequestModel>, String>((ref, userId) {
      return ref
          .watch(helpRequestRepositoryProvider)
          .getUserRequestsStream(userId)
          .handleError((_) => <HelpRequestModel>[]);
    });

/// Role-scoped requests stream:
/// - Super Admins see all help requests
/// - Dietitians see requests only for their assigned patients
final allRequestsProvider = StreamProvider<List<HelpRequestModel>>((ref) {
  ref.watch(
    currentUserModelProvider.select(
      (u) => '${u.value?.uid ?? ''}:${u.value?.role ?? ''}',
    ),
  );
  final currentUser = ref.read(currentUserModelProvider).value;
  if (currentUser == null || !currentUser.isStaff) {
    return Stream.value(const []);
  }
  final idsKey = ref.watch(scopedPatientIdsKeyProvider);
  final assignedIds = idsKey.isEmpty ? <String>{} : idsKey.split(',').toSet();

  return ref
      .watch(helpRequestRepositoryProvider)
      .getAllRequestsStream(
        isSuperAdmin: currentUser.isSuperAdmin,
        assignedPatientIds: assignedIds,
      )
      .handleError((_) => <HelpRequestModel>[]);
});

class HelpRequestController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() {
    return const AsyncValue.data(null);
  }

  HelpRequestRepository get _repository =>
      ref.read(helpRequestRepositoryProvider);

  Future<bool> sendRequest(HelpRequestModel request) async {
    state = const AsyncValue.loading();
    try {
      await _repository.createRequest(request);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> sendPatientReply({
    required String requestId,
    required String userId,
    required String userName,
    required String text,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.addPatientReply(
        requestId: requestId,
        userId: userId,
        userName: userName,
        text: text,
      );
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> reply({
    required String requestId,
    required String adminResponse,
    required String adminId,
    String? adminName,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.respondToRequest(
        requestId: requestId,
        adminResponse: adminResponse,
        adminId: adminId,
        adminName: adminName,
      );
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<void> markReadByAdmin(String requestId) async {
    try {
      await _repository.markReadByAdmin(requestId);
    } catch (_) {}
  }

  Future<void> markReadByPatient(String requestId) async {
    try {
      await _repository.markReadByPatient(requestId);
    } catch (_) {}
  }
}

final helpRequestControllerProvider =
    NotifierProvider<HelpRequestController, AsyncValue<void>>(
      HelpRequestController.new,
    );
