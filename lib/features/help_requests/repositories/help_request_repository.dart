import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../models/help_request_model.dart';

class HelpRequestRepository {
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  HelpRequestRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseConfig.firestore,
       _functions = functions ?? FirebaseFunctions.instance;

  Stream<List<HelpRequestModel>> getUserRequestsStream(String userId) {
    return _firestore
        .collection('help_requests')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => HelpRequestModel.fromMap(doc.data(), doc.id))
              .toList();
          list.sort(
            (a, b) => (b.createdAt ?? DateTime(2000)).compareTo(
              a.createdAt ?? DateTime(2000),
            ),
          );
          return list;
        });
  }

  Stream<List<HelpRequestModel>> getAllRequestsStream({
    bool isSuperAdmin = true,
    Set<String> assignedPatientIds = const {},
  }) {
    if (!isSuperAdmin && assignedPatientIds.isEmpty) {
      return Stream.value(const []);
    }
    return _firestore.collection('help_requests').snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => HelpRequestModel.fromMap(doc.data(), doc.id))
          .where(
            (req) => isSuperAdmin || assignedPatientIds.contains(req.userId),
          )
          .toList();
      list.sort(
        (a, b) => (b.createdAt ?? DateTime(2000)).compareTo(
          a.createdAt ?? DateTime(2000),
        ),
      );
      return list;
    });
  }

  Future<void> createRequest(HelpRequestModel request) async {
    await _firestore.collection('help_requests').doc(request.id).set({
      ...request.toMap(),
      'status': 'open',
      'unreadByAdmin': true,
      'unreadByPatient': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markReadByAdmin(String requestId) async {
    await _firestore.collection('help_requests').doc(requestId).update({
      'unreadByAdmin': false,
    });
  }

  Future<void> markReadByPatient(String requestId) async {
    await _firestore.collection('help_requests').doc(requestId).update({
      'unreadByPatient': false,
    });
  }

  Future<void> respondToRequest({
    required String requestId,
    required String adminResponse,
    required String adminId,
  }) async {
    if (FirebaseConfig.hasCloudFunctions || FirebaseConfig.isEmulator) {
      try {
        final callable = _functions.httpsCallable('respondHelpRequest');
        await callable.call({
          'requestId': requestId,
          'adminResponse': adminResponse,
          'status': 'resolved',
        });
        return;
      } catch (e) {
        debugPrint('[HelpRequestRepository] Callable note: $e');
        if (FirebaseConfig.hasCloudFunctions) rethrow;
      }
    }

    final reqRef = _firestore.collection('help_requests').doc(requestId);
    final reqSnap = await reqRef.get();
    final targetUserId = reqSnap.data()?['userId'] as String?;

    await reqRef.update({
      'adminResponse': adminResponse.trim(),
      'status': 'resolved',
      'respondedAt': FieldValue.serverTimestamp(),
      'respondedBy': adminId,
      'unreadByAdmin': false,
      'unreadByPatient': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (targetUserId != null && targetUserId.isNotEmpty) {
      await _firestore
          .collection('users')
          .doc(targetUserId)
          .collection('notifications')
          .add({
            'title': 'New Dietitian Reply',
            'body': adminResponse.trim(),
            'type': 'help_response',
            'requestId': requestId,
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
    }
  }
}
