import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/controllers/auth_controller.dart';
import '../models/questionnaire_model.dart';
import '../models/submission_model.dart';
import '../repositories/questionnaire_repository.dart';

final questionnaireRepositoryProvider = Provider<QuestionnaireRepository>((
  ref,
) {
  return QuestionnaireRepository();
});

final questionnairesStreamProvider =
    StreamProvider<List<QuestionnaireTemplate>>((ref) {
      return ref
          .watch(questionnaireRepositoryProvider)
          .getQuestionnairesStream();
    });

final userAssignmentsProvider =
    StreamProvider.family<List<QuestionnaireAssignment>, String>((ref, userId) {
      return ref
          .watch(questionnaireRepositoryProvider)
          .getUserAssignmentsStream(userId)
          .handleError((_) => <QuestionnaireAssignment>[]);
    });

final userSubmissionsProvider =
    StreamProvider.family<List<QuestionnaireSubmission>, String>((ref, userId) {
      return ref
          .watch(questionnaireRepositoryProvider)
          .getUserSubmissionsStream(userId)
          .handleError((_) => <QuestionnaireSubmission>[]);
    });

final pendingSubmissionsProvider =
    StreamProvider<List<QuestionnaireSubmission>>((ref) {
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
          .watch(questionnaireRepositoryProvider)
          .getPendingSubmissionsStream()
          .map(
            (list) => list
                .where(
                  (sub) =>
                      currentUser.isSuperAdmin ||
                      assignedIds.contains(sub.userId),
                )
                .toList(),
          )
          .handleError((_) => <QuestionnaireSubmission>[]);
    });

class QuestionnaireController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() {
    return const AsyncValue.data(null);
  }

  QuestionnaireRepository get _repository =>
      ref.read(questionnaireRepositoryProvider);

  Future<bool> submitResponse(QuestionnaireSubmission submission) async {
    state = const AsyncValue.loading();
    try {
      await _repository.submitQuestionnaire(submission);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> saveDraft(QuestionnaireSubmission submission) async {
    try {
      await _repository.saveDraftSubmission(submission);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> review({
    required String submissionId,
    required String userId,
    required String adminId,
    required String status,
    String? clarificationRequest,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.reviewSubmission(
        submissionId: submissionId,
        userId: userId,
        adminId: adminId,
        status: status,
        clarificationRequest: clarificationRequest,
      );
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> assignToUser({
    required String questionnaireId,
    required String userId,
    required String adminId,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.assignQuestionnaireToUser(
        questionnaireId: questionnaireId,
        userId: userId,
        adminId: adminId,
      );
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> saveTemplate(QuestionnaireTemplate template) async {
    state = const AsyncValue.loading();
    try {
      await _repository.saveQuestionnaireTemplate(template);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}

final questionnaireControllerProvider =
    NotifierProvider<QuestionnaireController, AsyncValue<void>>(
      QuestionnaireController.new,
    );
