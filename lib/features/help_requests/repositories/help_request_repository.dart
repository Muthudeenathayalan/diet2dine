import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/utils/firestore_stream_helpers.dart';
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
    if (userId.trim().isEmpty) return Stream.value(const []);
    return _firestore
        .collection('help_requests')
        .where('userId', isEqualTo: userId)
        .limit(100)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => HelpRequestModel.fromMap(doc.data(), doc.id))
              .toList();
          list.sort((a, b) => b.latestActivityAt.compareTo(a.latestActivityAt));
          return list;
        });
  }

  Stream<List<HelpRequestModel>> getAllRequestsStream({
    bool isSuperAdmin = true,
    Set<String> assignedPatientIds = const {},
  }) {
    int sortRequests(HelpRequestModel a, HelpRequestModel b) {
      if (a.unreadByAdmin != b.unreadByAdmin) {
        return a.unreadByAdmin ? -1 : 1;
      }
      return b.latestActivityAt.compareTo(a.latestActivityAt);
    }

    if (!isSuperAdmin) {
      return combinePatientStreams<HelpRequestModel>(
        patientIds: assignedPatientIds,
        streamForPatient: (pid) => _firestore
            .collection('help_requests')
            .where('userId', isEqualTo: pid)
            .limit(50)
            .snapshots()
            .map(
              (snapshot) => snapshot.docs
                  .map((doc) => HelpRequestModel.fromMap(doc.data(), doc.id))
                  .toList(),
            ),
        sortBy: sortRequests,
      );
    }
    return _firestore
        .collection('help_requests')
        .limit(150)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => HelpRequestModel.fromMap(doc.data(), doc.id))
          .toList();
      list.sort(sortRequests);
      return list;
    });
  }

  Future<void> createRequest(HelpRequestModel request) async {
    final now = DateTime.now();
    final initialMessages = request.messages.isNotEmpty
        ? request.messages
        : [
            HelpRequestMessage(
              id: 'msg_${now.microsecondsSinceEpoch}',
              senderId: request.userId,
              senderName: request.userName,
              senderRole: 'patient',
              text: request.message.trim(),
              sentAt: now,
            ),
          ];

    await _firestore.collection('help_requests').doc(request.id).set({
      ...request.toMap(),
      'messages': initialMessages.map((m) => m.toMap()).toList(),
      'status': 'open',
      'unreadByAdmin': true,
      'unreadByPatient': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> addPatientReply({
    required String requestId,
    required String userId,
    required String userName,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final reqRef = _firestore.collection('help_requests').doc(requestId);
    final newMsg = HelpRequestMessage(
      id: 'msg_${DateTime.now().microsecondsSinceEpoch}',
      senderId: userId,
      senderName: userName,
      senderRole: 'patient',
      text: trimmed,
      sentAt: DateTime.now(),
    );

    // Offline-safe update: avoid server-dependent runTransaction so queued writes
    // succeed seamlessly even while disconnected.
    await reqRef.update({
      'messages': FieldValue.arrayUnion([newMsg.toMap()]),
      'status': 'open',
      'unreadByAdmin': true,
      'unreadByPatient': false,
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
    String? adminName,
  }) async {
    final trimmed = adminResponse.trim();
    if (trimmed.isEmpty) return;

    if (FirebaseConfig.hasCloudFunctions || FirebaseConfig.isEmulator) {
      try {
        final callable = _functions.httpsCallable('respondHelpRequest');
        await callable.call({
          'requestId': requestId,
          'adminResponse': trimmed,
          'status': 'resolved',
        });
        return;
      } catch (e) {
        debugPrint('[HelpRequestRepository] Callable note: $e');
        if (FirebaseConfig.hasCloudFunctions) rethrow;
      }
    }

    final reqRef = _firestore.collection('help_requests').doc(requestId);
    String? targetUserId;
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(reqRef);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Request document not found.');
      }
      final existing = HelpRequestModel.fromMap(snap.data()!, snap.id);
      targetUserId = existing.userId;

      final nextThread = List<HelpRequestMessage>.from(existing.effectiveThread)
        ..add(
          HelpRequestMessage(
            id: 'msg_${DateTime.now().microsecondsSinceEpoch}',
            senderId: adminId,
            senderName: (adminName != null && adminName.trim().isNotEmpty)
                ? adminName.trim()
                : 'Nutritionist',
            senderRole: 'admin',
            text: trimmed,
            sentAt: DateTime.now(),
          ),
        );

      tx.update(reqRef, {
        'adminResponse': trimmed,
        'messages': nextThread.map((m) => m.toMap()).toList(),
        'status': 'resolved',
        'respondedAt': FieldValue.serverTimestamp(),
        'respondedBy': adminId,
        'respondedByName': (adminName != null && adminName.trim().isNotEmpty)
            ? adminName.trim()
            : 'Nutritionist',
        'unreadByAdmin': false,
        'unreadByPatient': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    if (targetUserId != null && targetUserId!.isNotEmpty) {
      await _firestore
          .collection('users')
          .doc(targetUserId)
          .collection('notifications')
          .add({
            'title': 'New Nutritionist Reply',
            'body': trimmed,
            'type': 'help_response',
            'requestId': requestId,
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
    }
  }
}
