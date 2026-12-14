import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/firebase/firebase_config.dart';
import '../../../core/utils/firestore_stream_helpers.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/services/account_deletion_service.dart';
import '../../diet_plans/models/diet_plan_model.dart';
import '../../health_trackers/models/health_tracker_models.dart';
import '../../health_trackers/repositories/health_tracker_repository.dart';
import '../models/dietitian_model.dart';

final adminPortalRepositoryProvider = Provider<AdminPortalRepository>((ref) {
  return AdminPortalRepository(
    FirebaseConfig.firestore,
    FirebaseFunctions.instance,
  );
});

/// Dietitians directory (Super Admin / Staff read).
final allDietitiansProvider = StreamProvider<List<DietitianModel>>((ref) {
  ref.watch(
    currentUserModelProvider.select(
      (u) => '${u.value?.uid ?? ''}:${u.value?.role ?? ''}',
    ),
  );
  final currentUser = ref.read(currentUserModelProvider).value;
  if (currentUser == null || !currentUser.isStaff) {
    return Stream.value(const []);
  }
  return ref
      .watch(adminPortalRepositoryProvider)
      .streamDietitians()
      .handleError((_) => <DietitianModel>[]);
});

/// Active published diet plans scoped to authorized patients.
final scopedPublishedPlansProvider = StreamProvider<List<DietPlanModel>>((ref) {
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
  final patientIds = idsKey.isEmpty ? <String>{} : idsKey.split(',').toSet();

  return ref
      .watch(adminPortalRepositoryProvider)
      .streamPublishedPlans(
        isSuperAdmin: currentUser.isSuperAdmin,
        assignedPatientIds: patientIds,
      )
      .handleError((_) => <DietPlanModel>[]);
});

/// Recent 30-day meal check-in logs scoped to authorized patients.
final scopedRecentDailyLogsProvider =
    StreamProvider<List<DailyLogSummary>>((ref) {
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
      final patientIds = idsKey.isEmpty ? <String>{} : idsKey.split(',').toSet();

      return ref
          .watch(adminPortalRepositoryProvider)
          .streamRecentDailyLogs(
            isSuperAdmin: currentUser.isSuperAdmin,
            assignedPatientIds: patientIds,
          )
          .handleError((_) => <DailyLogSummary>[]);
    });

/// Consultation bookings scoped to Super Admin (all) or Dietitian (assigned patients).
final scopedConsultationsProvider =
    StreamProvider<List<ConsultationBooking>>((ref) {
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
      final patientIds = idsKey.isEmpty ? <String>{} : idsKey.split(',').toSet();

      return ref
          .watch(healthTrackerRepositoryProvider)
          .streamStaffBookings(
            isSuperAdmin: currentUser.isSuperAdmin,
            assignedPatientIds: patientIds,
          )
          .handleError((_) => <ConsultationBooking>[]);
    });

/// Billing invoices scoped cleanly.
final scopedInvoicesProvider = StreamProvider<List<InvoiceItem>>((ref) {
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
  final patientIds = idsKey.isEmpty ? <String>{} : idsKey.split(',').toSet();
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamAllInvoices(
        isSuperAdmin: currentUser.isSuperAdmin,
        assignedPatientIds: patientIds,
      )
      .handleError((_) => <InvoiceItem>[]);
});

/// Audit trail (Super Admin only).
final recentAuditLogsProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
      ref.watch(
        currentUserModelProvider.select(
          (u) => '${u.value?.uid ?? ''}:${u.value?.role ?? ''}',
        ),
      );
      final currentUser = ref.read(currentUserModelProvider).value;
      if (currentUser == null || !currentUser.isSuperAdmin) {
        return Stream.value(const []);
      }
      return ref
          .watch(adminPortalRepositoryProvider)
          .streamAuditLogs()
          .handleError((_) => <Map<String, dynamic>>[]);
    });

class AdminPortalRepository {
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  AdminPortalRepository(this._firestore, this._functions);

  Stream<List<DietitianModel>> streamDietitians({int limit = 100}) {
    return _firestore.collection('dietitians').limit(limit).snapshots().map((snap) {
      final list = snap.docs
          .map((d) => DietitianModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => a.displayName.compareTo(b.displayName));
      return list;
    });
  }

  Stream<List<DietPlanModel>> streamPublishedPlans({
    required bool isSuperAdmin,
    required Set<String> assignedPatientIds,
    int limit = 250,
  }) {
    List<DietPlanModel> latestPerPatient(Iterable<DietPlanModel> plans) {
      final byPatient = <String, DietPlanModel>{};
      for (final plan in plans) {
        final existing = byPatient[plan.userId];
        if (existing == null || plan.version >= existing.version) {
          byPatient[plan.userId] = plan;
        }
      }
      return byPatient.values.toList();
    }

    if (!isSuperAdmin) {
      return combinePatientStreams<DietPlanModel>(
        patientIds: assignedPatientIds,
        streamForPatient: (pid) => _firestore
            .collection('diet_plans')
            .where('userId', isEqualTo: pid)
            .where('status', isEqualTo: 'published')
            .limit(20)
            .snapshots()
            .map(
              (snap) => latestPerPatient(
                snap.docs.map((d) => DietPlanModel.fromMap(d.data(), d.id)),
              ),
            ),
      );
    }

    return _firestore
        .collection('diet_plans')
        .where('status', isEqualTo: 'published')
        .limit(limit)
        .snapshots()
        .map(
          (snap) => latestPerPatient(
            snap.docs.map((d) => DietPlanModel.fromMap(d.data(), d.id)),
          ),
        );
  }

  Stream<List<DailyLogSummary>> streamRecentDailyLogs({
    required bool isSuperAdmin,
    required Set<String> assignedPatientIds,
    int limit = 300,
  }) {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    final cutoffStr =
        '${cutoff.year}-${cutoff.month.toString().padLeft(2, '0')}-${cutoff.day.toString().padLeft(2, '0')}';

    if (!isSuperAdmin) {
      return combinePatientStreams<DailyLogSummary>(
        patientIds: assignedPatientIds,
        streamForPatient: (pid) => _firestore
            .collection('daily_logs')
            .where('userId', isEqualTo: pid)
            .where('date', isGreaterThanOrEqualTo: cutoffStr)
            .limit(31)
            .snapshots()
            .map(
              (snap) => snap.docs
                  .map((d) => DailyLogSummary.fromMap(d.data(), d.id))
                  .toList(),
            ),
        sortBy: (a, b) => b.date.compareTo(a.date),
      );
    }

    return _firestore
        .collection('daily_logs')
        .where('date', isGreaterThanOrEqualTo: cutoffStr)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((doc) => DailyLogSummary.fromMap(doc.data(), doc.id))
              .toList();
          list.sort((a, b) => b.date.compareTo(a.date));
          return list;
        });
  }

  Stream<List<Map<String, dynamic>>> streamAuditLogs({int limit = 25}) {
    return _firestore
        .collection('audit_logs')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => {'id': d.id, ...d.data()})
              .toList(),
        );
  }

  /// Creates or updates a Dietitian / Super Admin account.
  /// Uses Cloud Functions when enabled to mint Firebase Auth custom claims;
  /// updates Firestore directory profile directly when editing metadata on Spark tier.
  Future<String> upsertStaffProfile({
    String? existingUid,
    required String email,
    String? password,
    required String displayName,
    required String role,
    required String specialization,
    required String phone,
    required String status,
    required bool isAvailable,
    required String performedByUid,
  }) async {
    if (FirebaseConfig.hasCloudFunctions || FirebaseConfig.isEmulator) {
      try {
        final res = await _functions.httpsCallable('upsertStaffAccount').call({
          'email': email.trim(),
          'password': ?password,
          'displayName': displayName.trim(),
          'role': role,
          'specialization': specialization.trim(),
          'phone': phone.trim(),
          'status': status,
          'isAvailable': isAvailable,
        });
        return (res.data as Map)['uid']?.toString() ?? (existingUid ?? '');
      } catch (e) {
        debugPrint('[AdminPortalRepository] Callable upsertStaffAccount note: $e');
        if (FirebaseConfig.hasCloudFunctions) rethrow;
      }
    }

    final docId = (existingUid != null && existingUid.isNotEmpty)
        ? existingUid
        : 'staff_${email.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}';

    final payload = {
      'uid': docId,
      'email': email.trim(),
      'displayName': displayName.trim(),
      'role': role,
      'specialization': specialization.trim(),
      'phone': phone.trim(),
      'status': status,
      'isAvailable': isAvailable,
      'updatedAt': FieldValue.serverTimestamp(),
      if (existingUid == null) 'createdAt': FieldValue.serverTimestamp(),
    };

    await _firestore
        .collection('dietitians')
        .doc(docId)
        .set(payload, SetOptions(merge: true));

    // Only update existing user doc if UID exists in Auth
    if (existingUid != null && existingUid.isNotEmpty && !existingUid.startsWith('staff_')) {
      await _firestore
          .collection('users')
          .doc(existingUid)
          .set(payload, SetOptions(merge: true));
    }

    await _firestore.collection('audit_logs').add({
      'action': existingUid == null ? 'DIETITIAN_PROFILE_CREATED' : 'DIETITIAN_PROFILE_UPDATED',
      'targetUid': docId,
      'role': role,
      'status': status,
      'performedBy': performedByUid,
      'timestamp': FieldValue.serverTimestamp(),
    });

    return docId;
  }

  /// Assigns a patient to a dietitian cleanly across careAssignments & users.
  Future<void> assignPatient({
    required String patientId,
    required String dietitianId,
    required String dietitianName,
    required String performedByUid,
  }) async {
    if (FirebaseConfig.hasCloudFunctions || FirebaseConfig.isEmulator) {
      try {
        await _functions.httpsCallable('assignPatientToDietitian').call({
          'patientId': patientId,
          'dietitianId': dietitianId,
        });
        return;
      } catch (e) {
        debugPrint('[AdminPortalRepository] Callable assignPatientToDietitian note: $e');
        if (FirebaseConfig.hasCloudFunctions) rethrow;
      }
    }

    final batch = _firestore.batch();
    batch.set(
      _firestore.collection('careAssignments').doc(patientId),
      {
        'patientId': patientId,
        'dietitianId': dietitianId,
        'dietitianName': dietitianName,
        'assignedBy': performedByUid,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    batch.set(
      _firestore.collection('users').doc(patientId),
      {
        'assignedAdminId': dietitianId,
        'assignedAdminName': dietitianName,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    await batch.commit();

    await _firestore.collection('audit_logs').add({
      'action': 'ASSIGN_PATIENT',
      'patientId': patientId,
      'dietitianId': dietitianId,
      'dietitianName': dietitianName,
      'performedBy': performedByUid,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// Permanently deletes a patient's profile and all associated clinical/tracking data.
  Future<void> deletePatientAndAllData({
    required String patientId,
    required String performedByUid,
    String? patientEmail,
  }) async {
    await AccountDeletionService.adminDeleteUserAccount(
      userId: patientId,
      performedByUid: performedByUid,
      userEmail: patientEmail,
      firestore: _firestore,
      functions: _functions,
    );
  }
}
