import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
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

  Stream<List<HelpRequestModel>> getAllRequestsStream() {
    return _firestore.collection('help_requests').snapshots().map((snapshot) {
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

  Future<void> createRequest(HelpRequestModel request) async {
    await _firestore.collection('help_requests').doc(request.id).set({
      ...request.toMap(),
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> respondToRequest({
    required String requestId,
    required String adminResponse,
    required String adminId,
  }) async {
    if (FirebaseConfig.hasCloudFunctions) {
      try {
        final callable = _functions.httpsCallable('respondHelpRequest');
        await callable.call({
          'requestId': requestId,
          'adminResponse': adminResponse,
          'status': 'resolved',
        });
        return;
      } catch (_) {}
    }

    // Direct Firestore update (Spark 100% Free Tier)
    await _firestore.collection('help_requests').doc(requestId).update({
      'adminResponse': adminResponse,
      'status': 'resolved',
      'respondedAt': FieldValue.serverTimestamp(),
      'respondedBy': adminId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
