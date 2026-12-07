import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nourish/core/firebase/firebase_config.dart';
import 'package:nourish/features/auth/controllers/auth_controller.dart';
import 'package:nourish/features/health_trackers/models/health_tracker_models.dart';
import 'package:nourish/features/health_trackers/repositories/health_tracker_repository.dart';

String get _todayDateString {
  final now = DateTime.now();
  return DateFormat('yyyy-MM-dd').format(now);
}

final _demoWeightLogs = [
  WeightLog(
    id: 'w_1',
    userId: 'demo_martha_72',
    weightKg: 68.2,
    targetWeightKg: 65.0,
    date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    timestamp: DateTime.now(),
  ),
  WeightLog(
    id: 'w_2',
    userId: 'demo_martha_72',
    weightKg: 68.5,
    targetWeightKg: 65.0,
    date: DateFormat(
      'yyyy-MM-dd',
    ).format(DateTime.now().subtract(const Duration(days: 3))),
    timestamp: DateTime.now().subtract(const Duration(days: 3)),
  ),
  WeightLog(
    id: 'w_3',
    userId: 'demo_martha_72',
    weightKg: 69.1,
    targetWeightKg: 65.0,
    date: DateFormat(
      'yyyy-MM-dd',
    ).format(DateTime.now().subtract(const Duration(days: 7))),
    timestamp: DateTime.now().subtract(const Duration(days: 7)),
  ),
];

final _demoWaterLog = WaterLog(
  id: 'water_today',
  userId: 'demo_martha_72',
  date: _todayDateString,
  glasses: 5,
  targetGlasses: 8,
);

final _demoStepLog = StepLog(
  id: 'steps_today',
  userId: 'demo_martha_72',
  date: _todayDateString,
  steps: 4320,
  goalSteps: 6000,
);

final _demoSleepLog = SleepLog(
  id: 'sleep_today',
  userId: 'demo_martha_72',
  date: _todayDateString,
  hours: 7.5,
  bedtime: '10:15 PM',
  wakeTime: '06:00 AM',
  quality: 'Good',
);

final _demoBglLogs = [
  BglLog(
    id: 'bgl_1',
    userId: 'demo_martha_72',
    levelMgDl: 104.0,
    context: 'Fasting',
    date: _todayDateString,
    timestamp: DateTime.now().subtract(const Duration(hours: 5)),
  ),
  BglLog(
    id: 'bgl_2',
    userId: 'demo_martha_72',
    levelMgDl: 126.0,
    context: 'Post-Meal',
    date: _todayDateString,
    timestamp: DateTime.now().subtract(const Duration(hours: 3)),
  ),
];

final _demoMedications = [
  MedicationItem(
    id: 'med_1',
    userId: 'demo_martha_72',
    name: 'Multivitamin & Zinc Vitality',
    dosage: '1 Capsule',
    timing: 'Morning',
    isTakenToday: true,
  ),
  MedicationItem(
    id: 'med_2',
    userId: 'demo_martha_72',
    name: 'Calcium & Vitamin D3 Care',
    dosage: '1 Tablet',
    timing: 'Afternoon',
    isTakenToday: false,
  ),
];

String? _resolvedUserId(Ref ref) {
  final profileUid = ref.watch(currentUserModelProvider).value?.uid;
  if (profileUid != null && profileUid.isNotEmpty) return profileUid;
  final authUid = ref.watch(authStateProvider).value?.uid;
  if (authUid != null && authUid.isNotEmpty) return authUid;
  return null;
}

bool _isDemoSession(Ref ref, String? uid) {
  if (uid == null) return false;
  return uid.startsWith('demo_');
}

// Weight Stream
final weightLogsProvider = StreamProvider<List<WeightLog>>((ref) {
  final uid = _resolvedUserId(ref);
  if (uid == null) return Stream.value(const <WeightLog>[]);
  final isDemo = _isDemoSession(ref, uid);
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamWeightLogs(uid)
      .map((list) => list.isNotEmpty ? list : (isDemo ? _demoWeightLogs : const <WeightLog>[]))
      .handleError((_) => isDemo ? _demoWeightLogs : const <WeightLog>[]);
});

// Water Stream
final todayWaterProvider = StreamProvider<WaterLog?>((ref) {
  final uid = _resolvedUserId(ref);
  if (uid == null) return Stream.value(null);
  final isDemo = _isDemoSession(ref, uid);
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamTodayWater(uid, _todayDateString)
      .map((log) => log ?? (isDemo ? _demoWaterLog : null))
      .handleError((_) => isDemo ? _demoWaterLog : null);
});

final waterHistoryProvider = StreamProvider<List<WaterLog>>((ref) {
  final uid = _resolvedUserId(ref);
  if (uid == null) return Stream.value(const <WaterLog>[]);
  final isDemo = _isDemoSession(ref, uid);
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamWaterHistory(uid, limit: 30)
      .map((list) => list.isNotEmpty ? list : (isDemo ? [_demoWaterLog] : const <WaterLog>[]))
      .handleError((_) => isDemo ? [_demoWaterLog] : const <WaterLog>[]);
});

// Steps Stream
final todayStepsProvider = StreamProvider<StepLog?>((ref) {
  final uid = _resolvedUserId(ref);
  if (uid == null) return Stream.value(null);
  final isDemo = _isDemoSession(ref, uid);
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamTodaySteps(uid, _todayDateString)
      .map((log) => log ?? (isDemo ? _demoStepLog : null))
      .handleError((_) => isDemo ? _demoStepLog : null);
});

final stepHistoryProvider = StreamProvider<List<StepLog>>((ref) {
  final uid = _resolvedUserId(ref);
  if (uid == null) return Stream.value(const <StepLog>[]);
  final isDemo = _isDemoSession(ref, uid);
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamStepHistory(uid, limit: 30)
      .map((list) => list.isNotEmpty ? list : (isDemo ? [_demoStepLog] : const <StepLog>[]))
      .handleError((_) => isDemo ? [_demoStepLog] : const <StepLog>[]);
});

// Sleep Stream
final todaySleepProvider = StreamProvider<SleepLog?>((ref) {
  final uid = _resolvedUserId(ref);
  if (uid == null) return Stream.value(null);
  final isDemo = _isDemoSession(ref, uid);
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamTodaySleep(uid, _todayDateString)
      .map((log) => log ?? (isDemo ? _demoSleepLog : null))
      .handleError((_) => isDemo ? _demoSleepLog : null);
});

final sleepHistoryProvider = StreamProvider<List<SleepLog>>((ref) {
  final uid = _resolvedUserId(ref);
  if (uid == null) return Stream.value(const <SleepLog>[]);
  final isDemo = _isDemoSession(ref, uid);
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamSleepHistory(uid, limit: 30)
      .map((list) => list.isNotEmpty ? list : (isDemo ? [_demoSleepLog] : const <SleepLog>[]))
      .handleError((_) => isDemo ? [_demoSleepLog] : const <SleepLog>[]);
});

// BGL Stream
final bglLogsProvider = StreamProvider<List<BglLog>>((ref) {
  final uid = _resolvedUserId(ref);
  if (uid == null) return Stream.value(const <BglLog>[]);
  final isDemo = _isDemoSession(ref, uid);
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamBglLogs(uid)
      .map((list) => list.isNotEmpty ? list : (isDemo ? _demoBglLogs : const <BglLog>[]))
      .handleError((_) => isDemo ? _demoBglLogs : const <BglLog>[]);
});

// Medications Stream
final medicationsProvider = StreamProvider<List<MedicationItem>>((ref) {
  final uid = _resolvedUserId(ref);
  if (uid == null) return Stream.value(const <MedicationItem>[]);
  final isDemo = _isDemoSession(ref, uid);
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamMedications(uid)
      .map((list) => list.isNotEmpty ? list : (isDemo ? _demoMedications : const <MedicationItem>[]))
      .handleError((_) => isDemo ? _demoMedications : const <MedicationItem>[]);
});

// User Consultation Bookings Stream
final userConsultationsProvider = StreamProvider<List<ConsultationBooking>>((
  ref,
) {
  final uid = _resolvedUserId(ref);
  if (uid == null) return const Stream.empty();
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamUserBookings(uid)
      .handleError((_) => <ConsultationBooking>[]);
});

// Patient-Specific Stream Providers (For Clinical Admin & Real-Time Sync)
final patientTodayWaterProvider =
    StreamProvider.family<WaterLog?, String>((ref, userId) {
      return ref
          .watch(healthTrackerRepositoryProvider)
          .streamTodayWater(userId, _todayDateString)
          .handleError((_) => null);
    });

final patientTodayStepsProvider =
    StreamProvider.family<StepLog?, String>((ref, userId) {
      return ref
          .watch(healthTrackerRepositoryProvider)
          .streamTodaySteps(userId, _todayDateString)
          .handleError((_) => null);
    });

final patientWeightLogsProvider =
    StreamProvider.family<List<WeightLog>, String>((ref, userId) {
      return ref
          .watch(healthTrackerRepositoryProvider)
          .streamWeightLogs(userId)
          .handleError((_) => const <WeightLog>[]);
    });

final patientBglLogsProvider =
    StreamProvider.family<List<BglLog>, String>((ref, userId) {
      return ref
          .watch(healthTrackerRepositoryProvider)
          .streamBglLogs(userId)
          .handleError((_) => const <BglLog>[]);
    });

final patientTodaySleepProvider =
    StreamProvider.family<SleepLog?, String>((ref, userId) {
      return ref
          .watch(healthTrackerRepositoryProvider)
          .streamTodaySleep(userId, _todayDateString)
          .handleError((_) => null);
    });

final patientMedicationsProvider =
    StreamProvider.family<List<MedicationItem>, String>((ref, userId) {
      return ref
          .watch(healthTrackerRepositoryProvider)
          .streamMedications(userId)
          .handleError((_) => const <MedicationItem>[]);
    });

final workoutLogsProvider = StreamProvider<List<WorkoutLogEntry>>((ref) {
  final user = ref.watch(currentUserModelProvider).value;
  if (user == null) return Stream.value(const <WorkoutLogEntry>[]);
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamWorkoutLogs(user.uid)
      .handleError((_) => const <WorkoutLogEntry>[]);
});

final patientWorkoutLogsProvider =
    StreamProvider.family<List<WorkoutLogEntry>, String>((ref, userId) {
      return ref
          .watch(healthTrackerRepositoryProvider)
          .streamWorkoutLogs(userId)
          .handleError((_) => const <WorkoutLogEntry>[]);
    });

final patientBookingsProvider =
    StreamProvider.family<List<ConsultationBooking>, String>((ref, userId) {
      return ref
          .watch(healthTrackerRepositoryProvider)
          .streamUserBookings(userId)
          .handleError((_) => const <ConsultationBooking>[]);
    });

final patientMedicalReportsProvider =
    StreamProvider.family<List<MedicalReportItem>, String>((ref, userId) {
      return ref
          .watch(healthTrackerRepositoryProvider)
          .streamMedicalReports(userId)
          .handleError((_) => const <MedicalReportItem>[]);
    });

final patientAdminNotesProvider =
    StreamProvider.family<List<Map<String, dynamic>>, String>((ref, userId) {
      return FirebaseConfig.firestore
          .collection('users')
          .doc(userId)
          .collection('admin_notes')
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots()
          .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList())
          .handleError((_) => const <Map<String, dynamic>>[]);
    });

final patientIntakeMapProvider =
    StreamProvider.family<Map<String, dynamic>?, String>((ref, userId) {
      if (!FirebaseConfig.isFirebaseInitialized) return Stream.value(null);
      return FirebaseConfig.firestore
          .collection('users')
          .doc(userId)
          .snapshots()
          .map((snap) {
            final raw = snap.data()?['clinicalIntake'];
            if (raw is Map) {
              return Map<String, dynamic>.from(raw);
            }
            return null;
          })
          .handleError((_) => null);
    });

final patientTodayDailySummaryProvider =
    StreamProvider.family<Map<String, dynamic>?, String>((ref, userId) {
      if (!FirebaseConfig.isFirebaseInitialized) return Stream.value(null);
      return FirebaseConfig.firestore
          .collection('users')
          .doc(userId)
          .collection('daily_logs')
          .doc(_todayDateString)
          .snapshots()
          .map((snap) => snap.exists ? snap.data() : null)
          .handleError((_) => null);
    });

final patientSelfGoalSettingsProvider =
    StreamProvider.family<Map<String, dynamic>?, String>((ref, userId) {
      if (!FirebaseConfig.isFirebaseInitialized) return Stream.value(null);
      return FirebaseConfig.firestore
          .collection('users')
          .doc(userId)
          .collection('daily_logs')
          .doc('self_goal_settings')
          .snapshots()
          .map((snap) => snap.exists ? snap.data() : null)
          .handleError((_) => null);
    });
