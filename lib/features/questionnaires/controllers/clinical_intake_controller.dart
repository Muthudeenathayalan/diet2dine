import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../diet_plans/controllers/patient_schedule_controller.dart';
import '../models/clinical_intake_profile.dart';

final clinicalIntakeProvider =
    NotifierProvider<ClinicalIntakeController, ClinicalIntakeProfile>(
  ClinicalIntakeController.new,
);

/// Controller managing the patient's clinical intake state,
/// first-time onboarding requirements, edit-mode change requests,
/// dietitian review & approval workflow, and synchronization with circadian meal timing.
class ClinicalIntakeController extends Notifier<ClinicalIntakeProfile> {
  static const String _prefKeyPrefix = 'diet2dine_clinical_intake_';
  static final Map<String, ClinicalIntakeProfile> _cachedProfiles = {};
  StreamSubscription<DocumentSnapshot>? _firestoreSub;
  String? _listeningUid;

  /// Clears in-memory cached clinical intake profiles (used on sign-out / deletion).
  static void clearMemoryCache() => _cachedProfiles.clear();

  @override
  ClinicalIntakeProfile build() {
    final uid =
        ref.watch(currentUserModelProvider.select((u) => u.value?.uid)) ??
        'guest_patient';
    final user = ref.read(currentUserModelProvider).value;

    ref.onDispose(() {
      _firestoreSub?.cancel();
      _listeningUid = null;
    });

    // Clear stale profiles belonging to previously signed-in accounts
    _cachedProfiles.removeWhere((k, _) => k != uid);

    if (_cachedProfiles.containsKey(uid)) {
      final cached = _cachedProfiles[uid]!;
      Future.microtask(() {
        if (!ref.mounted) return;
        _listenToFirestore(uid);
      });
      return cached;
    }

    // Default clean patient onboarding profile (never leaks prior patient biometrics).
    // IMPORTANT: A newly signed-up or guest user must see clean blank fields until
    // clinicalIntake is explicitly submitted; only staff/admin bypasses onboarding.
    final isAdminAccount = user?.isAdmin ?? false;
    final cloudIntakeMap = user?.clinicalIntake;
    final hasSubmittedCloudIntake = cloudIntakeMap != null &&
        (cloudIntakeMap['isCompleted'] == true ||
         cloudIntakeMap['status'] == 'approved' ||
         cloudIntakeMap['status'] == 'pending_approval');
    final hasCloudIntake =
        user != null &&
        (user.hasActivePlan || hasSubmittedCloudIntake);

    final initialProfile = user?.clinicalIntake != null
        ? ClinicalIntakeProfile.fromMap(user!.clinicalIntake!, uid)
        : ClinicalIntakeProfile(
            userId: uid,
            gender: '',
            age: user?.age ?? 0,
            heightCm: 0.0,
            weightKg: 0.0,
            primaryGoal: '',
            primaryGoals: const [],
            dietPreference: '',
            allergies: const [],
            dislikes: const [],
            medicalConditions: const [],
            wakeUpTime: '06:30 AM',
            bedTime: '10:30 PM',
            breakfastTime: '08:30 AM',
            lunchTime: '01:00 PM',
            dinnerTime: '08:00 PM',
            isCompleted: isAdminAccount || hasCloudIntake,
            status: isAdminAccount
                ? 'approved'
                : (hasSubmittedCloudIntake
                    ? (cloudIntakeMap['status'] as String? ?? 'pending_approval')
                    : 'incomplete'),
          );

    // Load persisted state asynchronously
    Future.microtask(() {
      if (!ref.mounted) return;
      _loadProfile(uid, initialProfile);
      _listenToFirestore(uid);
    });

    return initialProfile;
  }

  String _getPrefKey(String uid) => '$_prefKeyPrefix$uid';

  String _profileSignature(ClinicalIntakeProfile p) => jsonEncode(p.toMap());

  Future<void> _loadProfile(String uid, ClinicalIntakeProfile fallback) async {
    if (!ref.mounted) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      final raw = prefs.getString(_getPrefKey(uid));
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        final loaded = ClinicalIntakeProfile.fromMap(map, uid);
        if (_profileSignature(loaded) != _profileSignature(state)) {
          state = loaded;
          _syncCircadianSlots(state);
        }
        _cachedProfiles[uid] = loaded;
      }
    } catch (_) {}

    if (!ref.mounted) return;
    // Check Firestore cloud source of truth
    if (uid.isEmpty || uid == 'guest_patient') {
      if (state.userId != uid) {
        state = fallback;
        _syncCircadianSlots(fallback);
      }
      return;
    }
    try {
      final doc = await FirebaseConfig.firestore.collection('users').doc(uid).get();
      if (!ref.mounted) return;
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        if (data['clinicalIntake'] != null) {
          final intakeMap = Map<String, dynamic>.from(data['clinicalIntake'] as Map);
          if (intakeMap['isCompleted'] == true &&
              data['hasPendingApproval'] != true &&
              intakeMap['hasPendingApproval'] != true &&
              intakeMap['pendingChanges'] == null &&
              (data['status'] == 'active' || data['dietitianApproved'] == true)) {
            intakeMap['status'] = 'approved';
            intakeMap['hasPendingApproval'] = false;
            intakeMap['dietitianApproved'] = true;
          }
          final cloudLoaded = ClinicalIntakeProfile.fromMap(intakeMap, uid);
          _cachedProfiles[uid] = cloudLoaded;
          if (_profileSignature(cloudLoaded) != _profileSignature(state)) {
            state = cloudLoaded;
            _persistState(cloudLoaded);
            _syncCircadianSlots(cloudLoaded);
          }
          return;
        }
      }
    } catch (_) {}

    if (!ref.mounted) return;
    // Fallback if not loaded
    if (state.userId != uid) {
      state = fallback;
      _syncCircadianSlots(fallback);
    }
  }

  void _listenToFirestore(String uid) {
    if (uid == 'guest_patient') {
      _firestoreSub?.cancel();
      _listeningUid = null;
      return;
    }
    if (_listeningUid == uid && _firestoreSub != null) return;
    _firestoreSub?.cancel();
    _listeningUid = uid;
    try {
      _firestoreSub = FirebaseConfig.firestore
          .collection('users')
          .doc(uid)
          .snapshots()
          .listen((snapshot) {
        if (!snapshot.exists || snapshot.data() == null) return;
        final data = snapshot.data()!;
        if (data['clinicalIntake'] != null) {
          final intakeMap = Map<String, dynamic>.from(data['clinicalIntake'] as Map);
          if (intakeMap['isCompleted'] == true &&
              data['hasPendingApproval'] != true &&
              intakeMap['hasPendingApproval'] != true &&
              intakeMap['pendingChanges'] == null &&
              (data['status'] == 'active' || data['dietitianApproved'] == true)) {
            intakeMap['status'] = 'approved';
            intakeMap['hasPendingApproval'] = false;
            intakeMap['dietitianApproved'] = true;
          }
          final updated = ClinicalIntakeProfile.fromMap(intakeMap, uid);
          _cachedProfiles[uid] = updated;
          if (_profileSignature(updated) != _profileSignature(state)) {
            state = updated;
            _persistState(updated);
            _syncCircadianSlots(updated);
          }
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  /// Initial intake submission on first-time login -> Requires Dietitian Approval
  Future<void> saveProfile(ClinicalIntakeProfile profile) async {
    final updated = profile.copyWith(
      isCompleted: true,
      status: 'pending_approval',
      hasPendingApproval: true,
      completedAt: DateTime.now(),
    );
    state = updated;
    _cachedProfiles[updated.userId] = updated;
    await _persistState(updated);
    _syncCircadianSlots(updated);

    final user = ref.read(currentUserModelProvider).value;
    final targetUid = profile.userId.isNotEmpty && profile.userId != 'guest_patient'
        ? profile.userId
        : (user?.uid ?? '');

    try {
      final patientName = user?.displayName.isNotEmpty == true
          ? user!.displayName
          : 'Patient ${targetUid.length > 4 ? targetUid.substring(0, 4) : targetUid}';

      if (targetUid.isNotEmpty) {
        await FirebaseConfig.firestore.collection('users').doc(targetUid).set({
          'clinicalIntake': updated.toMap(),
          if (updated.phone != null && updated.phone!.trim().isNotEmpty)
            'phone': updated.phone!.trim(),
          'status': 'pending_approval',
          'hasPendingApproval': true,
          'hasCompletedIntake': true,
          'dietitianApproved': false,
          'hasActivePlan': false,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await FirebaseConfig.firestore.collection('help_requests').add({
        'userId': targetUid,
        'userName': patientName,
        'userEmail': user?.email ?? '',
        'category': 'clinical_intake_review',
        'subject': 'New Clinical Health Intake for Dietitian Approval',
        'message':
            'Patient submitted mandatory health intake. Goal: ${profile.primaryGoal}, BMI: ${profile.bmi}, Diet: ${profile.dietPreference}, Breakfast: ${profile.breakfastTime}. Awaiting dietitian approval.',
        'status': 'open',
        'isEmergency': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[ClinicalIntakeController] Error saving intake to Firestore: $e');
    }
  }

  /// Dietitian approves the patient's intake (initial or changes) -> Updates status to 'approved'
  Future<bool> approvePatientIntake(
    String targetUserId, {
    String? adminName,
  }) async {
    try {
      final doc = await FirebaseConfig.firestore
          .collection('users')
          .doc(targetUserId)
          .get();
      Map<String, dynamic> intakeMap = {};
      if (doc.exists && doc.data()?['clinicalIntake'] != null) {
        intakeMap =
            Map<String, dynamic>.from(doc.data()!['clinicalIntake'] as Map);
      }

      intakeMap['status'] = 'approved';
      intakeMap['hasPendingApproval'] = false;
      intakeMap['dietitianApproved'] = true;
      intakeMap['isCompleted'] = true;
      intakeMap['reviewedAt'] = DateTime.now().toIso8601String();
      intakeMap['reviewedBy'] = adminName ?? 'Your Care Team';

      String? updatedDisplayName;
      String? updatedPhone;
      if (intakeMap['pendingChanges'] != null) {
        final changes =
            Map<String, dynamic>.from(intakeMap['pendingChanges'] as Map);
        updatedDisplayName = changes['requestedDisplayName'] as String?;
        updatedPhone = changes['requestedPhone'] as String?;
        changes.remove('requestedDisplayName');
        changes.remove('requestedPhone');
        changes.forEach((key, val) => intakeMap[key] = val);
        intakeMap['pendingChanges'] = null;
      }

      final approvedProfile =
          ClinicalIntakeProfile.fromMap(intakeMap, targetUserId);

      _cachedProfiles[targetUserId] = approvedProfile;

      if (state.userId == targetUserId) {
        state = approvedProfile;
        await _persistState(approvedProfile);
        _syncCircadianSlots(approvedProfile);
      }

      final hasExistingPublishedPlan = doc.exists &&
          doc.data()?['hasActivePlan'] == true &&
          doc.data()?['currentPlanId'] != null;

      await FirebaseConfig.firestore
          .collection('users')
          .doc(targetUserId)
          .set({
            if (updatedDisplayName != null &&
                updatedDisplayName.trim().isNotEmpty)
              'displayName': updatedDisplayName.trim(),
            if (updatedPhone != null && updatedPhone.trim().isNotEmpty)
              'phone': updatedPhone.trim(),
            'age': approvedProfile.age,
            'clinicalIntake': approvedProfile.toMap(),
            'hasCompletedIntake': true,
            'dietitianApproved': true,
            'hasPendingApproval': false,
            'hasActivePlan': hasExistingPublishedPlan,
            'status': 'active',
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      await _persistTargetPatientCircadian(targetUserId, approvedProfile);

      final reqs = await FirebaseConfig.firestore
          .collection('help_requests')
          .where('userId', isEqualTo: targetUserId)
          .where('category', isEqualTo: 'clinical_intake_review')
          .where('status', isEqualTo: 'open')
          .get();

      for (final r in reqs.docs) {
        await r.reference.update({
          'status': 'resolved',
          'adminResponse':
              'Approved by ${adminName ?? "your Nutritionist"}. Health goals and circadian slots validated.',
          'resolvedAt': FieldValue.serverTimestamp(),
        });
      }

      return true;
    } catch (e) {
      debugPrint('[ClinicalIntakeController] Error approving intake: $e');
      return false;
    }
  }

  /// User submits intake/profile changes -> Sends ONE approval request to Admin
  Future<void> submitIntakeChanges(
    ClinicalIntakeProfile requested, {
    String? requestedDisplayName,
    String? requestedPhone,
    String? changeReason,
  }) async {
    final user = ref.read(currentUserModelProvider).value;
    final changesMap = Map<String, dynamic>.from(requested.toMap());
    if (requestedDisplayName != null && requestedDisplayName.trim().isNotEmpty) {
      changesMap['requestedDisplayName'] = requestedDisplayName.trim();
    }
    if (requestedPhone != null && requestedPhone.trim().isNotEmpty) {
      changesMap['requestedPhone'] = requestedPhone.trim();
    }

    final updated = state.copyWith(
      hasPendingApproval: true,
      status: 'pending_approval',
      pendingChanges: changesMap,
    );
    state = updated;

    await _persistState(updated);

    try {
      if (state.userId.isNotEmpty && state.userId != 'guest_patient') {
        await FirebaseConfig.firestore.collection('users').doc(state.userId).set({
          'clinicalIntake': updated.toMap(),
          'hasPendingApproval': true,
          'status': 'pending_approval',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      final patientName =
          (requestedDisplayName != null && requestedDisplayName.trim().isNotEmpty)
              ? requestedDisplayName.trim()
              : (user?.displayName.isNotEmpty == true
                  ? user!.displayName
                  : 'Patient');

      final reasonSuffix = (changeReason != null && changeReason.trim().isNotEmpty)
          ? ' Note: ${changeReason.trim()}'
          : '';

      await FirebaseConfig.firestore.collection('help_requests').add({
        'userId': state.userId,
        'userName': patientName,
        'userEmail': user?.email ?? '',
        'category': 'clinical_intake_review',
        'subject': 'Profile & Health Details Edit Request',
        'message':
            'Name: $patientName • Email: ${user?.email ?? ''} • Phone: ${requestedPhone?.trim().isNotEmpty == true ? requestedPhone!.trim() : (user?.phone ?? 'Not set')} • Age: ${requested.age}, ${requested.gender}, ${requested.heightCm.toInt()}cm, ${requested.weightKg}kg • Goal: ${requested.primaryGoal} • Diet: ${requested.dietPreference}.$reasonSuffix',
        'status': 'open',
        'isEmergency': false,
        'unreadByAdmin': true,
        'requestedChanges': changesMap,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  /// Dietitian approves the pending intake changes -> Now reflected in Patient Portal!
  Future<bool> approveIntakeChanges({
    required String targetUserId,
    required String adminId,
    String? adminName,
  }) async {
    try {
      final doc = await FirebaseConfig.firestore
          .collection('users')
          .doc(targetUserId)
          .get();

      Map<String, dynamic> baseIntake = {};
      if (doc.exists && doc.data()?['clinicalIntake'] is Map) {
        baseIntake = Map<String, dynamic>.from(
          doc.data()!['clinicalIntake'] as Map,
        );
      } else if (state.userId == targetUserId) {
        baseIntake = state.toMap();
      }

      Map<String, dynamic>? changes;
      if (baseIntake['pendingChanges'] is Map) {
        changes = Map<String, dynamic>.from(baseIntake['pendingChanges'] as Map);
      } else if (state.userId == targetUserId && state.pendingChanges != null) {
        changes = Map<String, dynamic>.from(state.pendingChanges!);
      }

      if (changes == null) return false;

      final mergedMap = Map<String, dynamic>.from(baseIntake);
      final updatedDisplayName = changes.remove('requestedDisplayName') as String?;
      final updatedPhone = changes.remove('requestedPhone') as String?;
      changes.forEach((key, val) => mergedMap[key] = val);
      mergedMap['userId'] = targetUserId;
      mergedMap['isCompleted'] = true;
      mergedMap['status'] = 'approved';
      mergedMap['hasPendingApproval'] = false;
      mergedMap['dietitianApproved'] = true;
      mergedMap['pendingChanges'] = null;
      mergedMap['reviewedAt'] = DateTime.now().toIso8601String();
      mergedMap['reviewedBy'] = adminName ?? 'Your Care Team';
      mergedMap['completedAt'] ??= DateTime.now().toIso8601String();

      final approvedProfile =
          ClinicalIntakeProfile.fromMap(mergedMap, targetUserId);
      _cachedProfiles[targetUserId] = approvedProfile;

      if (state.userId == targetUserId) {
        state = approvedProfile;
        await _persistState(approvedProfile);
        _syncCircadianSlots(approvedProfile);
      }

      // Write authoritatively to Firestore
      await FirebaseConfig.firestore.collection('users').doc(targetUserId).set({
        if (updatedDisplayName != null && updatedDisplayName.trim().isNotEmpty)
          'displayName': updatedDisplayName.trim(),
        if (updatedPhone != null && updatedPhone.trim().isNotEmpty)
          'phone': updatedPhone.trim(),
        'age': approvedProfile.age,
        'clinicalIntake': approvedProfile.toMap(),
        'hasCompletedIntake': true,
        'dietitianApproved': true,
        'hasPendingApproval': false,
        'status': 'active',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _persistTargetPatientCircadian(targetUserId, approvedProfile);

      // Resolve the help request notification if open
      final reqs = await FirebaseConfig.firestore
          .collection('help_requests')
          .where('userId', isEqualTo: targetUserId)
          .where('category', isEqualTo: 'clinical_intake_review')
          .where('status', isEqualTo: 'open')
          .get();

      for (final r in reqs.docs) {
        await r.reference.update({
          'status': 'resolved',
          'adminResponse':
              'Approved by ${adminName ?? "your Nutritionist"}. Active clinical profile and circadian timings updated.',
          'resolvedAt': FieldValue.serverTimestamp(),
        });
      }

      return true;
    } catch (e) {
      debugPrint('[ClinicalIntakeController] approvePatientIntake error: $e');
      return false;
    }
  }

  Future<void> _persistTargetPatientCircadian(
    String targetUserId,
    ClinicalIntakeProfile profile,
  ) async {
    final customName = (profile.customScheduleSlotName ?? '').trim();
    final customTime = (profile.customScheduleSlotTime ?? '').trim();
    await FirebaseConfig.firestore.collection('patients').doc(targetUserId).set({
      'circadianSchedule': {
        'breakfast': profile.breakfastTime,
        'lunch': profile.lunchTime,
        'dinner': profile.dinnerTime,
        'bed_time': profile.bedTime,
        if (customName.isNotEmpty && customTime.isNotEmpty)
          'custom_slot_name': customName,
        if (customName.isNotEmpty && customTime.isNotEmpty)
          'custom_slot_time': customTime,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Dietitian/Admin action: Requests clarification or revision on a submitted intake profile.
  Future<bool> requestIntakeRevision(
    String targetUserId, {
    required String reason,
    String? adminName,
  }) async {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) return false;
    try {
      final db = FirebaseConfig.firestore;
      final userSnap = await db.collection('users').doc(targetUserId).get();
      final data = userSnap.data() ?? {};
      final intakeMap = data['clinicalIntake'] is Map
          ? Map<String, dynamic>.from(data['clinicalIntake'] as Map)
          : <String, dynamic>{};

      intakeMap['status'] = 'needs-information';
      intakeMap['hasPendingApproval'] = true;
      intakeMap['reviewedBy'] = adminName ?? 'Your Care Team';
      intakeMap['reviewedAt'] = DateTime.now().toIso8601String();
      intakeMap['revisionNote'] = trimmed;

      await db.collection('users').doc(targetUserId).set({
        'clinicalIntake': intakeMap,
        'status': 'needs-information',
        'hasPendingApproval': true,
        'intakeClarificationNote': trimmed,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await db
          .collection('users')
          .doc(targetUserId)
          .collection('notifications')
          .add({
            'title': 'Intake Clarification Requested',
            'body': trimmed,
            'type': 'intake_clarification',
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });

      return true;
    } catch (e) {
      debugPrint('[ClinicalIntakeController] requestIntakeRevision error: $e');
      return false;
    }
  }

  Future<void> _persistState(ClinicalIntakeProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_getPrefKey(profile.userId), jsonEncode(profile.toMap()));
    } catch (_) {}

    try {
      if (profile.userId != 'guest_patient') {
        await FirebaseConfig.firestore.collection('users').doc(profile.userId).set({
          'clinicalIntake': profile.toMap(),
          'hasCompletedIntake': profile.isCompleted,
          'hasPendingApproval': profile.hasPendingApproval,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (_) {}
  }

  void _syncCircadianSlots(ClinicalIntakeProfile profile) {
    if (!ref.mounted) return;
    final scheduleNotifier = ref.read(patientScheduleProvider.notifier);

    final bTime = _parseTimeOfDay(profile.breakfastTime);
    if (bTime != null) {
      scheduleNotifier.updateSlotTime('breakfast', bTime);
    }

    final lTime = _parseTimeOfDay(profile.lunchTime);
    if (lTime != null) {
      scheduleNotifier.updateSlotTime('lunch', lTime);
    }

    final dTime = _parseTimeOfDay(profile.dinnerTime);
    if (dTime != null) {
      scheduleNotifier.updateSlotTime('dinner', dTime);
    }
  }

  TimeOfDay? _parseTimeOfDay(String timeStr) {
    try {
      final trimmed = timeStr.trim().toUpperCase();
      final isPm = trimmed.contains('PM');
      final clean = trimmed.replaceAll('AM', '').replaceAll('PM', '').trim();
      final parts = clean.split(':');
      var hour = int.parse(parts[0]);
      final minute = parts.length > 1 ? int.parse(parts[1]) : 0;
      if (isPm && hour < 12) hour += 12;
      if (!isPm && hour == 12) hour = 0;
      return TimeOfDay(hour: hour, minute: minute);
    } catch (_) {
      return null;
    }
  }
}
