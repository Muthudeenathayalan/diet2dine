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

  @override
  ClinicalIntakeProfile build() {
    final user = ref.watch(currentUserModelProvider).value;
    final uid = user?.uid ?? 'guest_patient';

    ref.onDispose(() {
      _firestoreSub?.cancel();
    });

    if (_cachedProfiles.containsKey(uid)) {
      final cached = _cachedProfiles[uid]!;
      Future.microtask(() {
        _listenToFirestore(uid);
      });
      return cached;
    }

    // Default calibrated Dr. Kayal Vilizhi profile for demo/guest patients
    final isDemoOrAdmin = uid == 'guest_patient' || (user?.isAdmin ?? false);

    final initialProfile = ClinicalIntakeProfile(
      userId: uid,
      gender: 'Female',
      age: user?.age ?? 37,
      heightCm: 154.0, // Calibrated with Dr. Kayal clinical profile
      weightKg: 65.0,
      primaryGoal: 'Thyroid Care & Caloric Deficit',
      dietPreference: 'Non-Vegetarian',
      allergies: const ['None'],
      dislikes: const ['Plain milk', 'Cheese', 'Paneer', 'Butter', 'Ghee'],
      medicalConditions: const ['Hypothyroidism'],
      wakeUpTime: '06:30 AM',
      bedTime: '10:30 PM',
      breakfastTime: '11:00 AM',
      lunchTime: '03:00 PM',
      dinnerTime: '08:30 PM',
      isCompleted: isDemoOrAdmin || (user != null && (user.hasActivePlan || user.hasPendingApproval)),
      status: isDemoOrAdmin ? 'approved' : (user?.hasPendingApproval == true ? 'pending_approval' : 'incomplete'),
    );

    // Load persisted state asynchronously
    Future.microtask(() {
      _loadProfile(uid, initialProfile);
      _listenToFirestore(uid);
    });

    return initialProfile;
  }

  String _getPrefKey(String uid) => '$_prefKeyPrefix$uid';

  Future<void> _loadProfile(String uid, ClinicalIntakeProfile fallback) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_getPrefKey(uid)) ??
          prefs.getString('diet2dine_clinical_intake_profile');
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        final loaded = ClinicalIntakeProfile.fromMap(map, uid);
        state = loaded;
        _cachedProfiles[uid] = loaded;
        _syncCircadianSlots(state);
      }
    } catch (_) {}

    // Check Firestore cloud source of truth
    try {
      final doc = await FirebaseConfig.firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        if (data['clinicalIntake'] != null) {
          final intakeMap = Map<String, dynamic>.from(data['clinicalIntake'] as Map);
          if (data['status'] == 'active' || data['dietitianApproved'] == true || data['hasPendingApproval'] == false) {
            intakeMap['status'] = 'approved';
            intakeMap['hasPendingApproval'] = false;
            intakeMap['dietitianApproved'] = true;
          }
          final cloudLoaded = ClinicalIntakeProfile.fromMap(intakeMap, uid);
          state = cloudLoaded;
          _cachedProfiles[uid] = cloudLoaded;
          _persistState(cloudLoaded);
          _syncCircadianSlots(cloudLoaded);
          return;
        }
      }
    } catch (_) {}

    // Fallback if not loaded
    if (state.userId != uid) {
      state = fallback;
      _syncCircadianSlots(fallback);
    }
  }

  void _listenToFirestore(String uid) {
    if (uid == 'guest_patient') return;
    _firestoreSub?.cancel();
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
          if (data['status'] == 'active' || data['dietitianApproved'] == true || data['hasPendingApproval'] == false) {
            intakeMap['status'] = 'approved';
            intakeMap['hasPendingApproval'] = false;
            intakeMap['dietitianApproved'] = true;
          }
          final updated = ClinicalIntakeProfile.fromMap(intakeMap, uid);
          _cachedProfiles[uid] = updated;
          state = updated;
          _persistState(updated);
          _syncCircadianSlots(updated);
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
      intakeMap['reviewedBy'] = adminName ?? 'Dr. Ananya Sharma, RD';

      if (intakeMap['pendingChanges'] != null) {
        final changes =
            Map<String, dynamic>.from(intakeMap['pendingChanges'] as Map);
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

      await FirebaseConfig.firestore
          .collection('users')
          .doc(targetUserId)
          .set({
            'clinicalIntake': approvedProfile.toMap(),
            'hasCompletedIntake': true,
            'dietitianApproved': true,
            'hasPendingApproval': false,
            'hasActivePlan': true,
            'status': 'active',
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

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
              'Approved by ${adminName ?? "Dr. Ananya Sharma, RD"}. Health goals and circadian slots validated.',
          'resolvedAt': FieldValue.serverTimestamp(),
        });
      }

      return true;
    } catch (e) {
      debugPrint('[ClinicalIntakeController] Error approving intake: $e');
      return false;
    }
  }

  /// User submits intake changes from Account Settings -> Requires Dietitian Approval
  Future<void> submitIntakeChanges(ClinicalIntakeProfile requested) async {
    final user = ref.read(currentUserModelProvider).value;
    final changesMap = requested.toMap();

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

      final patientName = user?.displayName.isNotEmpty == true
          ? user!.displayName
          : 'Patient ${state.userId.length > 4 ? state.userId.substring(0, 4) : state.userId}';

      await FirebaseConfig.firestore.collection('help_requests').add({
        'userId': state.userId,
        'userName': patientName,
        'userEmail': user?.email ?? '',
        'category': 'clinical_intake_review',
        'subject': 'Clinical Health Intake Update Request',
        'message':
            'Patient requested updates to clinical metrics: Weight: ${requested.weightKg} kg, Goal: ${requested.primaryGoal}, Breakfast: ${requested.breakfastTime}. Awaiting dietitian approval.',
        'status': 'open',
        'isEmergency': false,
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
      Map<String, dynamic>? changes;

      if (state.userId == targetUserId && state.pendingChanges != null) {
        changes = state.pendingChanges;
      } else {
        final doc = await FirebaseConfig.firestore
            .collection('users')
            .doc(targetUserId)
            .get();
        if (doc.exists && doc.data()?['clinicalIntake'] != null) {
          final cMap = Map<String, dynamic>.from(doc.data()!['clinicalIntake'] as Map);
          if (cMap['pendingChanges'] != null) {
            changes = Map<String, dynamic>.from(cMap['pendingChanges'] as Map);
          }
        }
      }

      if (changes == null) return false;

      // Merge pending changes into newly approved active profile
      final approvedProfile = ClinicalIntakeProfile(
        userId: targetUserId,
        gender: changes['gender'] as String? ?? state.gender,
        age: changes['age'] as int? ?? state.age,
        heightCm: (changes['heightCm'] as num?)?.toDouble() ?? state.heightCm,
        weightKg: (changes['weightKg'] as num?)?.toDouble() ?? state.weightKg,
        primaryGoal: changes['primaryGoal'] as String? ?? state.primaryGoal,
        dietPreference: changes['dietPreference'] as String? ?? state.dietPreference,
        allergies: List<String>.from(changes['allergies'] as List? ?? state.allergies),
        dislikes: List<String>.from(changes['dislikes'] as List? ?? state.dislikes),
        medicalConditions: List<String>.from(changes['medicalConditions'] as List? ?? state.medicalConditions),
        wakeUpTime: changes['wakeUpTime'] as String? ?? state.wakeUpTime,
        bedTime: changes['bedTime'] as String? ?? state.bedTime,
        breakfastTime: changes['breakfastTime'] as String? ?? state.breakfastTime,
        lunchTime: changes['lunchTime'] as String? ?? state.lunchTime,
        dinnerTime: changes['dinnerTime'] as String? ?? state.dinnerTime,
        isCompleted: true,
        completedAt: state.completedAt ?? DateTime.now(),
        status: 'approved',
        hasPendingApproval: false,
        pendingChanges: null,
        reviewedAt: DateTime.now(),
        reviewedBy: adminName ?? 'Dietitian Ananya, RD',
      );

      if (state.userId == targetUserId) {
        state = approvedProfile;
        _syncCircadianSlots(approvedProfile);
      }

      // Write authoritatively to Firestore
      await FirebaseConfig.firestore.collection('users').doc(targetUserId).set({
        'clinicalIntake': approvedProfile.toMap(),
        'hasCompletedIntake': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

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
              'Approved by ${adminName ?? "Dietitian Ananya"}. Active clinical profile and circadian timings updated.',
          'resolvedAt': FieldValue.serverTimestamp(),
        });
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _persistState(ClinicalIntakeProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_getPrefKey(profile.userId), jsonEncode(profile.toMap()));
      await prefs.setString('diet2dine_clinical_intake_profile', jsonEncode(profile.toMap()));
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
