import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:diet2dine/core/firebase/firebase_config.dart';
import 'package:diet2dine/core/utils/firestore_stream_helpers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';

final healthTrackerRepositoryProvider = Provider<HealthTrackerRepository>((
  ref,
) {
  return HealthTrackerRepository(FirebaseConfig.firestore);
});

class HealthTrackerRepository {
  final FirebaseFirestore _firestore;

  HealthTrackerRepository(this._firestore);

  // Weight
  Stream<List<WeightLog>> streamWeightLogs(String userId, {int limit = 365}) {
    return _firestore
        .collection('weight_logs')
        .where('userId', isEqualTo: userId)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final list =
              snap.docs.map((doc) => WeightLog.fromFirestore(doc)).toList();
          list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return list;
        });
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

  Future<void> updateWeightLog(String logId, double weightKg) async {
    await _firestore.collection('weight_logs').doc(logId).update({
      'weightKg': weightKg,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteWeightLog(String logId, {String? userId}) async {
    await _firestore.collection('weight_logs').doc(logId).delete();
    if (userId != null && userId.isNotEmpty) {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('weight_logs')
          .doc(logId)
          .delete()
          .catchError((_) {});
    }
  }

  // Water (index-free userId query + local date match so missing day docs return null cleanly)
  Stream<WaterLog?> streamTodayWater(String userId, String date) {
    return _firestore
        .collection('water_logs')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
          for (final doc in snap.docs) {
            final log = WaterLog.fromFirestore(doc);
            if (log.date == date) return log;
          }
          return null;
        });
  }

  Stream<List<WaterLog>> streamWaterHistory(String userId, {int limit = 365}) {
    return _firestore
        .collection('water_logs')
        .where('userId', isEqualTo: userId)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final list =
              snap.docs.map((doc) => WaterLog.fromFirestore(doc)).toList();
          list.sort((a, b) => b.date.compareTo(a.date));
          return list;
        });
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
    try {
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
    } catch (_) {
      // Fallback for offline / transient transaction failures using atomic merge write
      await docRef.set({
        'userId': userId,
        'date': date,
        'glasses': FieldValue.increment(deltaGlasses),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  // Steps
  Stream<StepLog?> streamTodaySteps(String userId, String date) {
    return _firestore
        .collection('step_logs')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
          for (final doc in snap.docs) {
            final log = StepLog.fromFirestore(doc);
            if (log.date == date) return log;
          }
          return null;
        });
  }

  Stream<List<StepLog>> streamStepHistory(String userId, {int limit = 365}) {
    return _firestore
        .collection('step_logs')
        .where('userId', isEqualTo: userId)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final list =
              snap.docs.map((doc) => StepLog.fromFirestore(doc)).toList();
          list.sort((a, b) => b.date.compareTo(a.date));
          return list;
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

  Future<void> updateSteps(
    String userId,
    String date,
    int steps, {
    int? goalSteps,
  }) async {
    final docId = '${userId}_$date';
    final docRef = _firestore.collection('step_logs').doc(docId);
    final payload = <String, dynamic>{
      'userId': userId,
      'date': date,
      'steps': steps,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (goalSteps != null && goalSteps > 0) {
      payload['goalSteps'] = goalSteps;
    }
    await docRef.set(payload, SetOptions(merge: true));
  }

  // Sleep
  Stream<SleepLog?> streamTodaySleep(String userId, String date) {
    return _firestore
        .collection('sleep_logs')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
          for (final doc in snap.docs) {
            final log = SleepLog.fromFirestore(doc);
            if (log.date == date) return log;
          }
          return null;
        });
  }

  Stream<List<SleepLog>> streamSleepHistory(String userId, {int limit = 365}) {
    return _firestore
        .collection('sleep_logs')
        .where('userId', isEqualTo: userId)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final list =
              snap.docs.map((doc) => SleepLog.fromFirestore(doc)).toList();
          list.sort((a, b) => b.date.compareTo(a.date));
          return list;
        });
  }

  Future<void> logSleep(SleepLog log) async {
    final docId = '${log.userId}_${log.date}';
    await _firestore
        .collection('sleep_logs')
        .doc(docId)
        .set(log.toMap(), SetOptions(merge: true));
  }

  Future<void> deleteSleepLog({
    required String logId,
    required String userId,
    required String date,
  }) async {
    final docId = logId.isNotEmpty ? logId : '${userId}_$date';
    await _firestore.collection('sleep_logs').doc(docId).delete();
  }

  // BGL (Blood Glucose Level)
  Stream<List<BglLog>> streamBglLogs(String userId, {int limit = 365}) {
    return _firestore
        .collection('bgl_logs')
        .where('userId', isEqualTo: userId)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final list =
              snap.docs.map((doc) => BglLog.fromFirestore(doc)).toList();
          list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return list;
        });
  }

  Future<void> logBgl(BglLog log) async {
    await _firestore.collection('bgl_logs').add(log.toMap());
  }

  // Medications
  Stream<List<MedicationItem>> streamMedications(String userId, {int limit = 60}) {
    return _firestore
        .collection('medications')
        .where('userId', isEqualTo: userId)
        .limit(limit)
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
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await _firestore.collection('medications').doc(medId).update({
      'isTakenToday': isTaken,
      'lastTakenDate': isTaken ? today : null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Consultation Bookings
  Future<void> bookConsultation(ConsultationBooking booking) async {
    await _firestore.collection('consultation_bookings').add(booking.toMap());
    await _firestore.collection('users').doc(booking.userId).set({
      'hasPendingConsultation': true,
      'consultationRequestedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<List<ConsultationBooking>> streamUserBookings(String userId, {int limit = 60}) {
    return _firestore
        .collection('consultation_bookings')
        .where('userId', isEqualTo: userId)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((doc) => ConsultationBooking.fromFirestore(doc))
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Stream<List<ConsultationBooking>> streamStaffBookings({
    required bool isSuperAdmin,
    required Set<String> assignedPatientIds,
    int limit = 150,
  }) {
    if (!isSuperAdmin) {
      return combinePatientStreams<ConsultationBooking>(
        patientIds: assignedPatientIds,
        streamForPatient: (pid) => _firestore
            .collection('consultation_bookings')
            .where('userId', isEqualTo: pid)
            .limit(30)
            .snapshots()
            .map(
              (snap) => snap.docs
                  .map((doc) => ConsultationBooking.fromFirestore(doc))
                  .toList(),
            ),
        sortBy: (a, b) => b.createdAt.compareTo(a.createdAt),
      );
    }
    return _firestore
        .collection('consultation_bookings')
        .limit(limit)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => ConsultationBooking.fromFirestore(doc))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> updateConsultationBooking({
    required String bookingId,
    required String status,
    String? userId,
    String? preferredDate,
    String? preferredTimeSlot,
    String? dietitianNotes,
    String? staffUid,
    String? staffName,
  }) async {
    await _firestore.collection('consultation_bookings').doc(bookingId).update({
      'status': status,
      'preferredDate': ?preferredDate,
      'preferredTimeSlot': ?preferredTimeSlot,
      'dietitianNotes': ?dietitianNotes,
      'assignedDietitianId': ?staffUid,
      'assignedDietitianName': ?staffName,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (userId != null && userId.isNotEmpty) {
      bool stillPending = status == 'Pending';
      if (!stillPending) {
        try {
          final remainingPending = await _firestore
              .collection('consultation_bookings')
              .where('userId', isEqualTo: userId)
              .where('status', isEqualTo: 'Pending')
              .limit(1)
              .get();
          stillPending = remainingPending.docs.isNotEmpty;
        } catch (_) {}
      }
      await _firestore.collection('users').doc(userId).set({
        'hasPendingConsultation': stillPending,
        'preferredCallTime': ?preferredTimeSlot,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (status == 'Confirmed' && preferredTimeSlot != null) {
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('notifications')
            .add({
          'title': 'Call Timing Assigned',
          'body':
              '${staffName ?? "Your Nutritionist"} confirmed your call on ${preferredDate ?? "upcoming date"} at $preferredTimeSlot.',
          'type': 'consultation_confirmed',
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    }
  }

  /// Admin/Dietitian-only follow-up tracking (never shown or pushed to user mobile app).
  Future<void> saveAdminFollowUp({
    required String userId,
    required String followUpDate,
    required String followUpFocus,
    required String followUpInstructions,
    required String staffName,
  }) async {
    final followUpData = {
      'nextDate': followUpDate,
      'focus': followUpFocus,
      'instructions': followUpInstructions,
      'status': 'scheduled',
      'adminOnly': true,
      'updatedBy': staffName,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('admin_notes')
        .doc('follow_up')
        .set(followUpData, SetOptions(merge: true));

    await _firestore.collection('users').doc(userId).set({
      'followUpPlan': followUpData,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Sends Start•Keep•Stop habit prescription to the patient's mobile app.
  Future<void> sendSksToUser({
    required String userId,
    required String startHabit,
    required String keepHabit,
    required String stopHabit,
    required String staffName,
  }) async {
    await _firestore.collection('users').doc(userId).set({
      'sksPrescription': {
        'start': startHabit,
        'keep': keepHabit,
        'stop': stopHabit,
        'updatedBy': staffName,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .add({
      'title': 'Updated SKS Habit Plan',
      'body': '$staffName updated your Start•Keep•Stop daily habits.',
      'type': 'sks_prescription',
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> assignSksAndFollowUp({
    required String userId,
    required String startHabit,
    required String keepHabit,
    required String stopHabit,
    required String followUpDate,
    required String followUpFocus,
    required String followUpInstructions,
    required String staffName,
  }) async {
    await _firestore.collection('users').doc(userId).set({
      'sksPrescription': {
        'start': startHabit,
        'keep': keepHabit,
        'stop': stopHabit,
        'updatedBy': staffName,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      'followUpPlan': {
        'nextDate': followUpDate,
        'focus': followUpFocus,
        'instructions': followUpInstructions,
        'status': 'scheduled',
        'updatedBy': staffName,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .add({
      'title': 'Updated Follow-Up & SKS Plan',
      'body':
          '$staffName updated your Start•Keep•Stop habits and follow-up plan ($followUpDate).',
      'type': 'sks_follow_up',
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Medical Reports (Storage + Firestore Metadata)
  Stream<List<MedicalReportItem>> streamMedicalReports(String userId) {
    return _firestore
        .collection('medical_reports')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((doc) => MedicalReportItem.fromFirestore(doc))
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Stream<List<MedicalReportItem>> streamAllMedicalReports({
    bool isSuperAdmin = true,
    Set<String> assignedPatientIds = const {},
    int limit = 150,
  }) {
    if (!isSuperAdmin) {
      return combinePatientStreams<MedicalReportItem>(
        patientIds: assignedPatientIds,
        streamForPatient: (pid) => _firestore
            .collection('medical_reports')
            .where('userId', isEqualTo: pid)
            .limit(40)
            .snapshots()
            .map(
              (snap) => snap.docs
                  .map((doc) => MedicalReportItem.fromFirestore(doc))
                  .toList(),
            ),
        sortBy: (a, b) => b.createdAt.compareTo(a.createdAt),
      );
    }
    return _firestore
        .collection('medical_reports')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => MedicalReportItem.fromFirestore(doc))
              .toList(),
        );
  }

  Future<void> createMedicalReport(MedicalReportItem report) async {
    await _firestore.collection('medical_reports').add(report.toMap());
  }

  Future<void> reviewMedicalReport({
    required String reportId,
    required String status,
    String? clinicalNotes,
  }) async {
    await _firestore.collection('medical_reports').doc(reportId).update({
      'status': status,
      'clinicalNotes': ?clinicalNotes,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Deletes a diagnostic report from Firestore and cleans up any attached Cloud Storage object.
  Future<void> deleteMedicalReport({
    required String reportId,
    String? storagePath,
  }) async {
    if (storagePath != null &&
        storagePath.isNotEmpty &&
        storagePath != 'inline_firestore' &&
        !storagePath.startsWith('data:')) {
      try {
        await FirebaseStorage.instance.ref().child(storagePath).delete();
      } on FirebaseException catch (e) {
        if (e.code != 'object-not-found') {
          debugPrint('[HealthTrackerRepository] Storage delete note: ${e.code}');
        }
      }
    }
    await _firestore.collection('medical_reports').doc(reportId).delete();
  }

  // Invoices & Billing
  Stream<List<InvoiceItem>> streamUserInvoices(String userId, {int limit = 60}) {
    return _firestore
        .collection('invoices')
        .where('userId', isEqualTo: userId)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final list =
              snap.docs.map((doc) => InvoiceItem.fromFirestore(doc)).toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Stream<List<InvoiceItem>> streamAllInvoices({
    bool isSuperAdmin = true,
    Set<String> assignedPatientIds = const {},
    int limit = 150,
  }) {
    if (!isSuperAdmin) {
      return combinePatientStreams<InvoiceItem>(
        patientIds: assignedPatientIds,
        streamForPatient: (pid) => _firestore
            .collection('invoices')
            .where('userId', isEqualTo: pid)
            .limit(60)
            .snapshots()
            .map(
              (snap) => snap.docs
                  .map((doc) => InvoiceItem.fromFirestore(doc))
                  .toList(),
            ),
        sortBy: (a, b) => b.createdAt.compareTo(a.createdAt),
      );
    }
    return _firestore
        .collection('invoices')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) {
      final list =
          snap.docs.map((doc) => InvoiceItem.fromFirestore(doc)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> createInvoice(InvoiceItem invoice) async {
    await _firestore.collection('invoices').add(invoice.toMap());
  }

  Future<void> updateInvoiceStatus(String invoiceId, String status) async {
    await _firestore.collection('invoices').doc(invoiceId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteInvoice(String invoiceId) async {
    await _firestore.collection('invoices').doc(invoiceId).delete();
  }

  // Workout Activity Logs
  Stream<List<WorkoutLogEntry>> streamWorkoutLogs(String userId, {int limit = 365}) {
    return _firestore
        .collection('workout_logs')
        .where('userId', isEqualTo: userId)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((doc) => WorkoutLogEntry.fromFirestore(doc))
              .toList();
          list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return list;
        });
  }

  Future<void> logWorkoutCompletion({
    required String userId,
    required String workoutId,
    required String title,
    required String duration,
    required String intensity,
    required String date,
    required bool completed,
  }) async {
    final docId = '${userId}_${date}_$workoutId';
    await _firestore.collection('workout_logs').doc(docId).set({
      'userId': userId,
      'workoutId': workoutId,
      'title': title,
      'duration': duration,
      'intensity': intensity,
      'date': date,
      'completed': completed,
      'timestamp': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
