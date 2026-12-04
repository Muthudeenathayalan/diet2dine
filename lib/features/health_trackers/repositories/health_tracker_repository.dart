import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nourish/core/firebase/firebase_config.dart';
import 'package:nourish/features/health_trackers/models/health_tracker_models.dart';

final healthTrackerRepositoryProvider = Provider<HealthTrackerRepository>((
  ref,
) {
  return HealthTrackerRepository(FirebaseConfig.firestore);
});

class HealthTrackerRepository {
  final FirebaseFirestore _firestore;

  HealthTrackerRepository(this._firestore);

  // Weight
  Stream<List<WeightLog>> streamWeightLogs(String userId) {
    return _firestore
        .collection('weight_logs')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(30)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((doc) => WeightLog.fromFirestore(doc)).toList(),
        );
  }

  Future<void> logWeight(
    String userId,
    double weightKg, {
    double? targetWeightKg,
  }) async {
    final now = DateTime.now();
    final dateStr =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    final docRef = _firestore.collection('weight_logs').doc();
    final item = WeightLog(
      id: docRef.id,
      userId: userId,
      weightKg: weightKg,
      targetWeightKg: targetWeightKg,
      date: dateStr,
      timestamp: now,
    );
    await docRef.set(item.toMap());
  }

  // Water
  Stream<WaterLog?> streamTodayWater(String userId, String date) {
    final docId = '${userId}_$date';
    final fallback = WaterLog(
      id: docId,
      userId: userId,
      date: date,
      glasses: 6,
      targetGlasses: 8,
    );
    return _firestore.collection('water_logs').doc(docId).snapshots().map((
      doc,
    ) {
      if (!doc.exists) return fallback;
      return WaterLog.fromFirestore(doc);
    }).handleError((_) => fallback);
  }

  Future<void> setWater(
    String userId,
    String date,
    int glasses, {
    int targetGlasses = 8,
  }) async {
    final docId = '${userId}_$date';
    final docRef = _firestore.collection('water_logs').doc(docId);
    await docRef.set({
      'userId': userId,
      'date': date,
      'glasses': glasses.clamp(0, 30),
      'targetGlasses': targetGlasses,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> addWater(
    String userId,
    String date, {
    int deltaGlasses = 1,
  }) async {
    final docId = '${userId}_$date';
    final docRef = _firestore.collection('water_logs').doc(docId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) {
        final initialGlasses = deltaGlasses.clamp(0, 30);
        tx.set(docRef, {
          'userId': userId,
          'date': date,
          'glasses': initialGlasses,
          'targetGlasses': 8,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final current = (snap.data()?['glasses'] as num?)?.toInt() ?? 0;
        final next = (current + deltaGlasses).clamp(0, 30);
        tx.update(docRef, {
          'glasses': next,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  // Steps
  Stream<StepLog?> streamTodaySteps(String userId, String date) {
    final docId = '${userId}_$date';
    return _firestore.collection('step_logs').doc(docId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return StepLog.fromFirestore(doc);
    });
  }

  Future<void> setSteps(
    String userId,
    String date,
    int steps, {
    int goalSteps = 6000,
  }) async {
    final docId = '${userId}_$date';
    await _firestore.collection('step_logs').doc(docId).set({
      'userId': userId,
      'date': date,
      'steps': steps,
      'goalSteps': goalSteps,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateSteps(String userId, String date, int steps) async {
    final docId = '${userId}_$date';
    await _firestore.collection('step_logs').doc(docId).set({
      'userId': userId,
      'date': date,
      'steps': steps,
      'goalSteps': 6000,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Sleep
  Stream<SleepLog?> streamTodaySleep(String userId, String date) {
    final docId = '${userId}_$date';
    return _firestore.collection('sleep_logs').doc(docId).snapshots().map((
      doc,
    ) {
      if (!doc.exists) return null;
      return SleepLog.fromFirestore(doc);
    });
  }

  Future<void> logSleep(SleepLog log) async {
    final docId = '${log.userId}_${log.date}';
    await _firestore
        .collection('sleep_logs')
        .doc(docId)
        .set(log.toMap(), SetOptions(merge: true));
  }

  // BGL (Blood Glucose Level)
  Stream<List<BglLog>> streamBglLogs(String userId) {
    return _firestore
        .collection('bgl_logs')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(30)
        .snapshots()
        .map(
          (snap) => snap.docs.map((doc) => BglLog.fromFirestore(doc)).toList(),
        );
  }

  Future<void> logBgl(BglLog log) async {
    await _firestore.collection('bgl_logs').add(log.toMap());
  }

  // Medications
  Stream<List<MedicationItem>> streamMedications(String userId) {
    return _firestore
        .collection('medications')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => MedicationItem.fromFirestore(doc))
              .toList(),
        );
  }

  Future<void> addMedication(MedicationItem med) async {
    await _firestore.collection('medications').add(med.toMap());
  }

  Future<void> toggleMedicationTaken(String medId, bool isTaken) async {
    await _firestore.collection('medications').doc(medId).update({
      'isTakenToday': isTaken,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Consultation Bookings ("Consult a Nutritionist - Upload my details then give book now")
  Future<void> bookConsultation(ConsultationBooking booking) async {
    await _firestore.collection('consultation_bookings').add(booking.toMap());
    // Also record audit or notification for admin
    await _firestore.collection('users').doc(booking.userId).set({
      'hasPendingConsultation': true,
      'consultationRequestedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<List<ConsultationBooking>> streamUserBookings(String userId) {
    return _firestore
        .collection('consultation_bookings')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ConsultationBooking.fromFirestore(doc))
              .toList(),
        );
  }
}
