import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:diet2dine/core/utils/firestore_stream_helpers.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../models/questionnaire_model.dart';
import '../models/submission_model.dart';

class QuestionnaireRepository {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  QuestionnaireRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _firestore = firestore ?? FirebaseConfig.firestore,
       _storage = storage ?? FirebaseStorage.instance;

  Stream<List<QuestionnaireTemplate>> getQuestionnairesStream() {
    return _firestore
        .collection('questionnaires')
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => QuestionnaireTemplate.fromMap(doc.data(), doc.id))
              .toList();
          return list;
        })
        .handleError((_) => <QuestionnaireTemplate>[]);
  }

  Future<QuestionnaireTemplate?> getQuestionnaire(String id) async {
    try {
      final doc = await _firestore.collection('questionnaires').doc(id).get();
      if (doc.exists && doc.data() != null) {
        return QuestionnaireTemplate.fromMap(doc.data()!, doc.id);
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveQuestionnaireTemplate(QuestionnaireTemplate template) async {
    await _firestore.collection('questionnaires').doc(template.id).set({
      ...template.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> assignQuestionnaireToUser({
    required String questionnaireId,
    required String userId,
    required String adminId,
  }) async {
    final assignmentId = 'assign_${userId}_$questionnaireId';
    await _firestore
        .collection('questionnaire_assignments')
        .doc(assignmentId)
        .set({
          'id': assignmentId,
          'questionnaireId': questionnaireId,
          'userId': userId,
          'assignedBy': adminId,
          'assignedAt': FieldValue.serverTimestamp(),
          'status': 'assigned',
        });

    // Also update user status
    await _firestore.collection('users').doc(userId).set({
      'status': 'intake_assigned',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<List<QuestionnaireAssignment>> getUserAssignmentsStream(
    String userId,
  ) {
    return _firestore
        .collection('questionnaire_assignments')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => QuestionnaireAssignment.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  Stream<List<QuestionnaireSubmission>> getUserSubmissionsStream(
    String userId,
  ) {
    return _firestore
        .collection('questionnaire_submissions')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => QuestionnaireSubmission.fromMap(doc.data(), doc.id))
              .toList();
          list.sort(
            (a, b) => (b.submittedAt ?? DateTime(2000)).compareTo(
              a.submittedAt ?? DateTime(2000),
            ),
          );
          return list;
        });
  }

  Stream<List<QuestionnaireSubmission>> getPendingSubmissionsStream({
    bool isSuperAdmin = true,
    Set<String> assignedPatientIds = const {},
  }) {
    if (!isSuperAdmin) {
      return combinePatientStreams<QuestionnaireSubmission>(
        patientIds: assignedPatientIds,
        streamForPatient: (pid) => _firestore
            .collection('questionnaire_submissions')
            .where('userId', isEqualTo: pid)
            .where('status', whereIn: ['submitted', 'needs-information'])
            .snapshots()
            .map(
              (snapshot) => snapshot.docs
                  .map((doc) => QuestionnaireSubmission.fromMap(doc.data(), doc.id))
                  .toList(),
            ),
        sortBy: (a, b) => (b.submittedAt ?? DateTime(2000)).compareTo(
          a.submittedAt ?? DateTime(2000),
        ),
      );
    }
    return _firestore
        .collection('questionnaire_submissions')
        .where('status', whereIn: ['submitted', 'needs-information'])
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => QuestionnaireSubmission.fromMap(doc.data(), doc.id))
              .toList();
          list.sort(
            (a, b) => (b.submittedAt ?? DateTime(2000)).compareTo(
              a.submittedAt ?? DateTime(2000),
            ),
          );
          return list;
        });
  }

  Future<void> saveDraftSubmission(QuestionnaireSubmission submission) async {
    await _firestore
        .collection('questionnaire_submissions')
        .doc(submission.id)
        .set({
          ...submission.toMap(),
          'status': 'draft',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  Future<void> submitQuestionnaire(QuestionnaireSubmission submission) async {
    await _firestore
        .collection('questionnaire_submissions')
        .doc(submission.id)
        .set({
          ...submission.toMap(),
          'status': 'submitted',
          'submittedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

    // Update user profile status
    await _firestore.collection('users').doc(submission.userId).set({
      'status': 'submitted',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> reviewSubmission({
    required String submissionId,
    required String userId,
    required String adminId,
    required String status, // 'reviewed' or 'needs-information'
    String? clarificationRequest,
  }) async {
    await _firestore
        .collection('questionnaire_submissions')
        .doc(submissionId)
        .set({
          'status': status,
          'adminClarificationRequest': ?clarificationRequest,
          'reviewedAt': FieldValue.serverTimestamp(),
          'reviewedBy': adminId,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

    // Update user status
    await _firestore.collection('users').doc(userId).set({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String> uploadReportFile({
    required String userId,
    required String fileName,
    required List<int> bytes,
  }) async {
    final ref = _storage.ref().child('users/$userId/reports/$fileName');
    final metadata = SettableMetadata(
      contentType: fileName.endsWith('.pdf') ? 'application/pdf' : 'image/jpeg',
      customMetadata: {'uploadedBy': userId},
    );
    final task = await ref.putData(Uint8List.fromList(bytes), metadata);
    final downloadUrl = await task.ref.getDownloadURL();
    return downloadUrl;
  }
}
