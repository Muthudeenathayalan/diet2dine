import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/nourish_card.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import '../widgets/admin_log_patient_data_dialog.dart';

/// Clinical audit model representing any telemetry or check-in entry
/// logged by a patient with millisecond-exact date & time stamp.
class PatientAuditLogEntry {
  final String id;
  final String category; // 'meal_checkin', 'meal_swap', 'water', 'steps', 'weight', 'sleep', 'intake', 'help_request'
  final String title;
  final String details;
  final DateTime timestamp;
  final IconData icon;
  final Color accentColor;
  final Map<String, dynamic> rawData;

  const PatientAuditLogEntry({
    required this.id,
    required this.category,
    required this.title,
    required this.details,
    required this.timestamp,
    required this.icon,
    required this.accentColor,
    this.rawData = const {},
  });
}

/// Clinical Practice Panel for Admins & Dietitians.
/// Lists all registered users and streams every patient check-in log,
/// meal swap, hydration entry, and clinical submission with exact time and date.
class AdminPatientAuditLogsScreen extends ConsumerStatefulWidget {
  final String? initialUserId;

  const AdminPatientAuditLogsScreen({super.key, this.initialUserId});

  @override
  ConsumerState<AdminPatientAuditLogsScreen> createState() =>
      _AdminPatientAuditLogsScreenState();
}

class _AdminPatientAuditLogsScreenState
    extends ConsumerState<AdminPatientAuditLogsScreen> {
  String? _selectedUserId;
  bool _hasAutoLoadedFirstPatient = false;
  String _searchQuery = '';
  String _activeCategoryFilter = 'all'; // 'all', 'meals', 'water', 'vitals', 'intake'
  bool _isLoadingLogs = false;
  List<PatientAuditLogEntry> _allLogs = [];

  @override
  void initState() {
    super.initState();
    _selectedUserId = widget.initialUserId;
  }

  Future<void> _fetchPatientLogs(String userId, UserModel patient) async {
    setState(() => _isLoadingLogs = true);

    final entries = <PatientAuditLogEntry>[];
    final firestore = FirebaseConfig.firestore;

    try {
      // 1. Fetch Meal Check-Ins from /users/{uid}/daily_logs & /users/{uid}/meal_logs
      try {
        final dailyLogsSnap = await firestore
            .collection('users')
            .doc(userId)
            .collection('daily_logs')
            .limit(60)
            .get();

        for (final doc in dailyLogsSnap.docs) {
          final data = doc.data();
          final dateStr = doc.id; // YYYY-MM-DD
          final mealsMap = data['meals'] as Map<String, dynamic>? ?? {};

          mealsMap.forEach((slot, val) {
            if (val is Map) {
              final isCompleted = val['completed'] as bool? ?? false;
              final mealName = val['name'] as String? ?? slot;
              final completedAtRaw = val['completedAt'];
              DateTime logTime;
              if (completedAtRaw != null && completedAtRaw is Timestamp) {
                logTime = completedAtRaw.toDate();
              } else if (completedAtRaw != null && completedAtRaw is String) {
                logTime = DateTime.tryParse(completedAtRaw) ?? DateTime.now();
              } else {
                logTime = DateTime.tryParse('$dateStr 12:00:00') ?? DateTime.now();
              }

              if (isCompleted) {
                entries.add(
                  PatientAuditLogEntry(
                    id: '${doc.id}_$slot',
                    category: 'meals',
                    title: 'Meal Completed: $mealName',
                    details:
                        'Slot: ${slot.toUpperCase()} • Checked as eaten for date $dateStr. Adherence verified.',
                    timestamp: logTime,
                    icon: Icons.check_circle_rounded,
                    accentColor: const Color(0xFF16A34A),
                    rawData: Map<String, dynamic>.from(val),
                  ),
                );
              }
            }
          });
        }
      } catch (e) {
        debugPrint('[AuditLogs] Error reading daily_logs: $e');
      }

      // 1b. Fetch Meal Logs from /users/{uid}/meal_logs (real-time mobile check-ins)
      try {
        final mealLogsSnap = await firestore
            .collection('users')
            .doc(userId)
            .collection('meal_logs')
            .limit(60)
            .get();

        for (final doc in mealLogsSnap.docs) {
          final data = doc.data();
          final isCompleted = data['completed'] as bool? ?? false;
          if (!isCompleted) continue;
          final slot = data['mealId'] as String? ?? 'meal';
          // Keep Self Food Diary entries strictly inside Self Food Log tab, not Track My Food logs
          if (slot.toLowerCase().startsWith('diary_')) continue;
          final dateStr = data['localDate'] as String? ?? doc.id;
          final completedAtRaw = data['completedAt'];
          DateTime logTime;
          if (completedAtRaw is Timestamp) {
            logTime = completedAtRaw.toDate();
          } else if (completedAtRaw is String) {
            logTime = DateTime.tryParse(completedAtRaw) ?? DateTime.now();
          } else {
            logTime = DateTime.tryParse('$dateStr 12:00:00') ?? DateTime.now();
          }

          final rawTitle = ((data['mealName'] as String?) ?? (data['mealTitle'] as String?))?.trim();
          final mealLabel =
              (rawTitle != null && rawTitle.isNotEmpty) ? rawTitle : slot.toUpperCase();
          final entryId = 'meal_${doc.id}';
          if (!entries.any((e) => e.id == entryId || e.id == '${dateStr}_$slot')) {
            entries.add(
              PatientAuditLogEntry(
                id: entryId,
                category: 'meals',
                title: 'Meal Completed: $mealLabel',
                details:
                    'Slot: ${slot.toUpperCase()} • Checked as eaten for date $dateStr. Adherence verified.',
                timestamp: logTime,
                icon: Icons.check_circle_rounded,
                accentColor: const Color(0xFF16A34A),
                rawData: data,
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('[AuditLogs] Error reading meal_logs: $e');
      }

      // 2. Fetch Meal Swaps from /meal_swaps
      try {
        final swapsSnap = await firestore
            .collection('meal_swaps')
            .where('userId', isEqualTo: userId)
            .limit(60)
            .get();

        for (final doc in swapsSnap.docs) {
          final data = doc.data();
          final dishName = data['dishName'] as String? ?? 'Alternative Dish';
          final slotId = data['slotId'] as String? ?? 'Meal Slot';
          final calories = data['calories'] ?? 350;
          final portion = data['portion'] ?? '1 serving';
          final tsRaw = data['timestamp'] ?? data['createdAt'];
          DateTime swapTime = DateTime.now();
          if (tsRaw is Timestamp) swapTime = tsRaw.toDate();

          entries.add(
            PatientAuditLogEntry(
              id: doc.id,
              category: 'meals',
              title: 'Meal Swapped: $dishName',
              details:
                  'Slot: ${slotId.toUpperCase()} • Prescribed swap to "$dishName" ($portion, $calories kcal).',
              timestamp: swapTime,
              icon: Icons.swap_horiz_rounded,
              accentColor: const Color(0xFFDFBA63),
              rawData: data,
            ),
          );
        }
      } catch (e) {
        debugPrint('[AuditLogs] Error reading meal_swaps: $e');
      }

      // 3. Fetch Water Logs from /users/{uid}/water_logs and top-level /water_logs
      try {
        final waterSnap = await firestore
            .collection('users')
            .doc(userId)
            .collection('water_logs')
            .limit(60)
            .get();

        for (final doc in waterSnap.docs) {
          final data = doc.data();
          final glasses = (data['glasses'] as num?)?.toInt() ?? 1;
          final target = (data['targetGlasses'] as num?)?.toInt() ?? 8;
          final volumeMl = glasses * 250;
          final dateStr = data['date'] as String? ?? doc.id;
          final tsRaw = data['updatedAt'] ?? data['timestamp'] ?? data['createdAt'];
          DateTime waterTime = DateTime.now();
          if (tsRaw is Timestamp) waterTime = tsRaw.toDate();

          entries.add(
            PatientAuditLogEntry(
              id: 'water_${doc.id}',
              category: 'water',
              title: 'Hydration Logged: +$glasses Glasses (${volumeMl}ml)',
              details:
                  'Logged for $dateStr • Daily progress: $glasses / $target glasses (${target > 0 ? (glasses / target * 100).round() : 0}% of target).',
              timestamp: waterTime,
              icon: Icons.water_drop_rounded,
              accentColor: const Color(0xFF0284C7),
              rawData: data,
            ),
          );
        }

        // Top-level water_logs stream
        final topWaterSnap = await firestore
            .collection('water_logs')
            .where('userId', isEqualTo: userId)
            .limit(60)
            .get();

        for (final doc in topWaterSnap.docs) {
          final data = doc.data();
          final glasses = (data['glasses'] as num?)?.toInt() ?? 1;
          final target = (data['targetGlasses'] as num?)?.toInt() ?? 8;
          final volumeMl = glasses * 250;
          final dateStr = data['date'] as String? ?? doc.id.split('_').last;
          final tsRaw = data['updatedAt'] ?? data['timestamp'];
          DateTime waterTime = DateTime.now();
          if (tsRaw is Timestamp) waterTime = tsRaw.toDate();

          final entryId = 'water_top_${doc.id}';
          if (!entries.any((e) => e.id == entryId || e.id == 'water_${doc.id}' || e.id == 'water_$dateStr')) {
            entries.add(
              PatientAuditLogEntry(
                id: entryId,
                category: 'water',
                title: 'Hydration Logged: +$glasses Glasses (${volumeMl}ml)',
                details:
                    'Logged for $dateStr • Daily progress: $glasses / $target glasses (${target > 0 ? (glasses / target * 100).round() : 0}% of target).',
                timestamp: waterTime,
                icon: Icons.water_drop_rounded,
                accentColor: const Color(0xFF0284C7),
                rawData: data,
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('[AuditLogs] Error reading water_logs: $e');
      }

      // 4. Fetch Step Logs from /users/{uid}/step_logs and top-level /step_logs
      try {
        final stepSnap = await firestore
            .collection('users')
            .doc(userId)
            .collection('step_logs')
            .limit(60)
            .get();

        for (final doc in stepSnap.docs) {
          final data = doc.data();
          final steps = (data['steps'] as num?)?.toInt() ?? 0;
          final dateStr = data['date'] as String? ?? doc.id;
          final tsRaw = data['updatedAt'] ?? data['timestamp'] ?? data['createdAt'];
          DateTime stepTime = DateTime.now();
          if (tsRaw is Timestamp) stepTime = tsRaw.toDate();

          entries.add(
            PatientAuditLogEntry(
              id: 'step_${doc.id}',
              category: 'vitals',
              title: 'Daily Steps: ${NumberFormat('#,###').format(steps)} Steps',
              details: 'Logged activity count for $dateStr.',
              timestamp: stepTime,
              icon: Icons.directions_walk_rounded,
              accentColor: const Color(0xFF8B5CF6),
              rawData: data,
            ),
          );
        }

        // Top-level step_logs stream
        final topStepSnap = await firestore
            .collection('step_logs')
            .where('userId', isEqualTo: userId)
            .limit(60)
            .get();

        for (final doc in topStepSnap.docs) {
          final data = doc.data();
          final steps = (data['steps'] as num?)?.toInt() ?? 0;
          final dateStr = data['date'] as String? ?? doc.id.split('_').last;
          final tsRaw = data['updatedAt'] ?? data['timestamp'];
          DateTime stepTime = DateTime.now();
          if (tsRaw is Timestamp) stepTime = tsRaw.toDate();

          final entryId = 'step_top_${doc.id}';
          if (!entries.any((e) => e.id == entryId || e.id == 'step_${doc.id}' || e.id == 'step_$dateStr')) {
            entries.add(
              PatientAuditLogEntry(
                id: entryId,
                category: 'vitals',
                title: 'Daily Steps: ${NumberFormat('#,###').format(steps)} Steps',
                details: 'Logged activity count for $dateStr.',
                timestamp: stepTime,
                icon: Icons.directions_walk_rounded,
                accentColor: const Color(0xFF8B5CF6),
                rawData: data,
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('[AuditLogs] Error reading step_logs: $e');
      }

      // 5. Fetch Weight Logs from /users/{uid}/weight_logs and top-level /weight_logs
      try {
        final weightSnap = await firestore
            .collection('users')
            .doc(userId)
            .collection('weight_logs')
            .limit(60)
            .get();

        for (final doc in weightSnap.docs) {
          final data = doc.data();
          final weightKg = (data['weightKg'] as num?)?.toDouble() ?? 0.0;
          final dateStr = data['date'] as String? ?? doc.id;
          final tsRaw = data['updatedAt'] ?? data['timestamp'] ?? data['createdAt'];
          DateTime wTime = DateTime.now();
          if (tsRaw is Timestamp) wTime = tsRaw.toDate();

          entries.add(
            PatientAuditLogEntry(
              id: 'weight_${doc.id}',
              category: 'vitals',
              title: 'Weight Logged: $weightKg kg',
              details: 'Logged body weight checkpoint for $dateStr.',
              timestamp: wTime,
              icon: Icons.monitor_weight_rounded,
              accentColor: const Color(0xFFEC4899),
              rawData: data,
            ),
          );
        }

        // Top-level weight_logs
        final topWeightSnap = await firestore
            .collection('weight_logs')
            .where('userId', isEqualTo: userId)
            .limit(60)
            .get();

        for (final doc in topWeightSnap.docs) {
          final data = doc.data();
          final weightKg = (data['weightKg'] as num?)?.toDouble() ?? 0.0;
          final dateStr = data['date'] as String? ?? doc.id;
          final tsRaw = data['timestamp'] ?? data['updatedAt'];
          DateTime wTime = DateTime.now();
          if (tsRaw is Timestamp) wTime = tsRaw.toDate();

          final entryId = 'weight_top_${doc.id}';
          if (!entries.any((e) =>
              e.id == entryId ||
              e.id == 'weight_${doc.id}' ||
              e.id == 'weight_$dateStr')) {
            entries.add(
              PatientAuditLogEntry(
                id: entryId,
                category: 'vitals',
                title: 'Weight Logged: $weightKg kg',
                details: 'Logged body weight checkpoint for $dateStr.',
                timestamp: wTime,
                icon: Icons.monitor_weight_rounded,
                accentColor: const Color(0xFFEC4899),
                rawData: data,
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('[AuditLogs] Error reading weight_logs: $e');
      }

      // 5b. Fetch Sleep Logs from /sleep_logs
      try {
        final sleepSnap = await firestore
            .collection('sleep_logs')
            .where('userId', isEqualTo: userId)
            .limit(45)
            .get();
        for (final doc in sleepSnap.docs) {
          final data = doc.data();
          final hrs = (data['hours'] as num?)?.toDouble() ?? 0.0;
          final quality = data['quality'] as String? ?? 'Good';
          final dateStr = data['date'] as String? ?? doc.id.split('_').last;
          final tsRaw = data['updatedAt'] ?? data['timestamp'];
          final ts = tsRaw is Timestamp
              ? tsRaw.toDate()
              : (DateTime.tryParse('$dateStr 07:30:00') ?? DateTime.now());
          entries.add(
            PatientAuditLogEntry(
              id: 'sleep_${doc.id}',
              category: 'vitals',
              title: 'Sleep Logged: ${hrs.toStringAsFixed(1)} hrs ($quality)',
              details: 'Date: $dateStr • Bed: ${data['bedtime'] ?? '--'} -> Wake: ${data['wakeTime'] ?? '--'}',
              timestamp: ts,
              icon: Icons.bedtime_rounded,
              accentColor: const Color(0xFF6366F1),
              rawData: data,
            ),
          );
        }
      } catch (e) {
        debugPrint('[AuditLogs] Error reading sleep_logs: $e');
      }

      // 5c. Fetch Blood Glucose (BGL) Logs from /bgl_logs
      try {
        final bglSnap = await firestore
            .collection('bgl_logs')
            .where('userId', isEqualTo: userId)
            .limit(45)
            .get();
        for (final doc in bglSnap.docs) {
          final data = doc.data();
          final level = (data['levelMgDl'] as num?)?.toDouble() ?? 0.0;
          final ctxLabel = data['context'] as String? ?? 'Reading';
          final tsRaw = data['timestamp'] ?? data['updatedAt'];
          final ts = tsRaw is Timestamp ? tsRaw.toDate() : DateTime.now();
          entries.add(
            PatientAuditLogEntry(
              id: 'bgl_${doc.id}',
              category: 'vitals',
              title: 'Blood Glucose: ${level.toStringAsFixed(0)} mg/dL ($ctxLabel)',
              details: 'Context: $ctxLabel${data['notes'] != null && (data['notes'] as String).isNotEmpty ? ' • ${data['notes']}' : ''}',
              timestamp: ts,
              icon: Icons.bloodtype_outlined,
              accentColor: const Color(0xFFDC2626),
              rawData: data,
            ),
          );
        }
      } catch (e) {
        debugPrint('[AuditLogs] Error reading bgl_logs: $e');
      }

      // 6. Fetch Clinical Intake Submissions from user document
      try {
        final userDoc = await firestore.collection('users').doc(userId).get();
        if (userDoc.exists && userDoc.data()?['clinicalIntake'] != null) {
          final intake = Map<String, dynamic>.from(userDoc.data()!['clinicalIntake'] as Map);
          final goal = intake['primaryGoal'] ?? 'Clinical Nutrition Care';
          final status = intake['status'] ?? 'pending_approval';
          final tsRaw = userDoc.data()?['updatedAt'] ?? userDoc.data()?['createdAt'];
          DateTime intakeTime = DateTime.now();
          if (tsRaw is Timestamp) intakeTime = tsRaw.toDate();

          entries.add(
            PatientAuditLogEntry(
              id: 'intake_submission',
              category: 'intake',
              title: 'Clinical Health Intake Submitted',
              details:
                  'Goal: $goal • Diet: ${intake["dietPreference"]} • Wake: ${intake["wakeUpTime"]} • Status: ${status.toString().toUpperCase()}',
              timestamp: intakeTime,
              icon: Icons.health_and_safety_rounded,
              accentColor: const Color(0xFF7C3AED),
              rawData: intake,
            ),
          );
        }
      } catch (e) {
        debugPrint('[AuditLogs] Error reading clinicalIntake: $e');
      }

      // 7. Fetch Help Requests from /help_requests
      try {
        final helpSnap = await firestore
            .collection('help_requests')
            .where('userId', isEqualTo: userId)
            .limit(60)
            .get();

        for (final doc in helpSnap.docs) {
          final data = doc.data();
          final subject = data['subject'] as String? ?? 'Patient Inquiry';
          final msg = data['message'] as String? ?? '';
          final status = data['status'] as String? ?? 'open';
          final tsRaw = data['createdAt'];
          DateTime helpTime = DateTime.now();
          if (tsRaw is Timestamp) helpTime = tsRaw.toDate();

          entries.add(
            PatientAuditLogEntry(
              id: 'help_${doc.id}',
              category: 'intake',
              title: 'Clinical Inquiry: $subject',
              details:
                  'Message: "$msg" • Ticket Status: ${status.toUpperCase()}',
              timestamp: helpTime,
              icon: Icons.chat_bubble_outline_rounded,
              accentColor: const Color(0xFFF59E0B),
              rawData: data,
            ),
          );
        }
      } catch (e) {
        debugPrint('[AuditLogs] Error reading help_requests: $e');
      }

      // Sort chronological descending (newest first)
      entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    } finally {
      if (mounted) {
        setState(() {
          _allLogs = entries;
          _isLoadingLogs = false;
        });
      }
    }
  }

  void _showRawPayloadModal(BuildContext context, PatientAuditLogEntry entry) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.75,
            maxWidth: 650,
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A202C) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Icon(entry.icon, color: entry.accentColor, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      entry.title,
                      style: AppTypography.serifHeading(fontSize: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Logged on: ${DateFormat("EEEE, MMM d, yyyy • h:mm:ss a").format(entry.timestamp)}',
                style: const TextStyle(fontSize: 13, color: AdminColors.textSecondary),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8F6FA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE5DAEE),
                      ),
                    ),
                    child: SelectableText(
                      _formatMapPretty(entry.rawData),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatMapPretty(Map<String, dynamic> map) {
    if (map.isEmpty) return 'No raw payload stored for this entry.';
    final buffer = StringBuffer();
    map.forEach((k, v) {
      buffer.writeln('$k: $v');
    });
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final patientsAsync = ref.watch(allPatientsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final surfaceColor = isDark ? const Color(0xFF1E2533) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2C3549) : const Color(0xFFEAE2F3);
    final textColor = isDark ? AdminColors.textDark : AdminColors.textLight;

    return Scaffold(
      backgroundColor: isDark ? AdminColors.backgroundDark : AdminColors.background,
      appBar: AppBar(
        title: Text(
          'Patient Clinical Activity & Audit Logs',
          style: AppTypography.serifHeading(fontSize: 20, color: textColor),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Exact chronological records entered by patients (Date, Exact Time, Meals, Swaps, Hydration & Vitals).',
                  style: AppTypography.caption(fontSize: 14),
                ),

                const SizedBox(height: 20),

              // Patient Selection & Search Row
              patientsAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (err, _) => Text('Error loading patients: $err'),
                data: (patients) {
                  if (patients.isEmpty) {
                    return const NourishCard(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'No registered patients found in Firestore practice directory.',
                          style: TextStyle(color: AdminColors.textSecondary),
                        ),
                      ),
                    );
                  }

                  // Default pick first patient if none selected, OR auto-load requested initialUserId (once)
                  if (!_hasAutoLoadedFirstPatient && patients.isNotEmpty) {
                    _hasAutoLoadedFirstPatient = true;
                    final target = patients.firstWhere(
                      (p) => p.uid == _selectedUserId,
                      orElse: () => patients.first,
                    );
                    _selectedUserId = target.uid;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        _fetchPatientLogs(target.uid, target);
                      }
                    });
                  }

                  final filteredPatients = patients.where((p) {
                    final q = _searchQuery.toLowerCase().trim();
                    if (q.isEmpty) return true;
                    return p.displayName.toLowerCase().contains(q) ||
                        p.email.toLowerCase().contains(q);
                  }).toList();

                  final selectedPatient = patients.firstWhere(
                    (p) => p.uid == _selectedUserId,
                    orElse: () => patients.first,
                  );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Patient Selector Strip
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 12,
                              runSpacing: 10,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.people_alt_rounded,
                                      size: 18,
                                      color: AdminColors.primary,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Select Patient to Inspect Activity Logs:',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    AdminLogPatientDataDialog.show(
                                      context,
                                      patient: selectedPatient,
                                      allPatients: patients,
                                    ).then((saved) {
                                      if (saved == true) {
                                        _fetchPatientLogs(selectedPatient.uid, selectedPatient);
                                      }
                                    });
                                  },
                                  icon: const Icon(Icons.edit_calendar_rounded, size: 16),
                                  label: const Text('Log Daily Data'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0D9488),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                                SizedBox(
                                  width: 220,
                                  height: 36,
                                  child: TextField(
                                    onChanged: (val) =>
                                        setState(() => _searchQuery = val),
                                    decoration: InputDecoration(
                                      hintText: 'Search patient...',
                                      hintStyle: const TextStyle(fontSize: 12),
                                      prefixIcon: const Icon(
                                        Icons.search_rounded,
                                        size: 16,
                                      ),
                                      contentPadding: EdgeInsets.zero,
                                      filled: true,
                                      fillColor: isDark
                                          ? const Color(0xFF141923)
                                          : const Color(0xFFF6F4F8),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide.none,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: filteredPatients.map((p) {
                                  final isSelected = p.uid == _selectedUserId;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          CircleAvatar(
                                            radius: 10,
                                            backgroundColor: isSelected
                                                ? Colors.white
                                                : AdminColors.primary,
                                            child: Text(
                                              p.displayName.isNotEmpty
                                                  ? p.displayName[0].toUpperCase()
                                                  : 'P',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: isSelected
                                                    ? AdminColors.primary
                                                    : Colors.white,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(p.displayName),
                                        ],
                                      ),
                                      selected: isSelected,
                                      selectedColor: AdminColors.primary,
                                      labelStyle: TextStyle(
                                        color: isSelected ? Colors.white : textColor,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.w500,
                                        fontSize: 12.5,
                                      ),
                                      backgroundColor: isDark
                                          ? const Color(0xFF141923)
                                          : const Color(0xFFFBF9FD),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        side: BorderSide(
                                          color: isSelected
                                              ? AdminColors.primary
                                              : borderColor,
                                        ),
                                      ),
                                      onSelected: (selected) {
                                        if (selected) {
                                          setState(() => _selectedUserId = p.uid);
                                          _fetchPatientLogs(p.uid, p);
                                        }
                                      },
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Selected Patient Overview Banner
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF141923) : const Color(0xFFFBF9FD),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AdminColors.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: AdminColors.peachSurface,
                              child: Text(
                                selectedPatient.displayName.isNotEmpty
                                    ? selectedPatient.displayName[0].toUpperCase()
                                    : 'P',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AdminColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        selectedPatient.displayName,
                                        style: AppTypography.title(fontSize: 16),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFDCFCE7),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          selectedPatient.assignedAdminName != null
                                              ? 'Assigned: ${selectedPatient.assignedAdminName}'
                                              : 'Cloud Connected',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF15803D),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${selectedPatient.email} • UID: ${selectedPatient.uid}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontFamily: 'monospace',
                                      color: AdminColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton.filledTonal(
                              onPressed: () => _fetchPatientLogs(
                                selectedPatient.uid,
                                selectedPatient,
                              ),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              tooltip: 'Refresh Log Stream',
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Category Filter Chips
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildFilterChip('all', 'All Logs (${_allLogs.length})'),
                          _buildFilterChip('meals', 'Meals & Swaps'),
                          _buildFilterChip('water', 'Hydration'),
                          _buildFilterChip('vitals', 'Steps & Weight'),
                          _buildFilterChip('intake', 'Intakes & Messages'),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // LOGS STREAM TABLE / TIMELINE
                      if (_isLoadingLogs)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(48),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else ...[
                        Builder(
                          builder: (context) {
                            final filteredLogs = _allLogs.where((l) {
                              if (_activeCategoryFilter == 'all') return true;
                              return l.category == _activeCategoryFilter;
                            }).toList();

                            if (filteredLogs.isEmpty) {
                              return NourishCard(
                                padding: const EdgeInsets.all(36),
                                child: Center(
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.event_busy_rounded,
                                        size: 40,
                                        color: AdminColors.textSecondary,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'No activity logs found under this filter for ${selectedPatient.displayName}.',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'When the patient logs meals, swaps plates, or drinks water, logs will appear here instantly.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AdminColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filteredLogs.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final log = filteredLogs[index];
                                final exactDate = DateFormat(
                                  'EEE, MMM d, yyyy',
                                ).format(log.timestamp);
                                final exactTime = DateFormat(
                                  'h:mm:ss a',
                                ).format(log.timestamp);

                                return Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: surfaceColor,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: borderColor),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Category Icon Box
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: log.accentColor
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Icon(
                                          log.icon,
                                          color: log.accentColor,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 14),

                                      // Main Log Content
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    log.title,
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: isDark
                                                        ? const Color(0xFF242E42)
                                                        : const Color(0xFFF1EDF5),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      6,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    log.category.toUpperCase(),
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: log.accentColor,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              log.details,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: isDark
                                                    ? AdminColors.textDark
                                                    : const Color(0xFF374151),
                                                height: 1.35,
                                              ),
                                            ),
                                            const SizedBox(height: 8),

                                            // Exact Date & Time Stamp Row
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.calendar_today_rounded,
                                                  size: 13,
                                                  color: AdminColors.primary,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Date: $exactDate',
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: AdminColors.primary,
                                                  ),
                                                ),
                                                const SizedBox(width: 14),
                                                const Icon(
                                                  Icons.schedule_rounded,
                                                  size: 13,
                                                  color: Color(0xFFD97706),
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Exact Time: $exactTime',
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    fontFamily: 'monospace',
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFFD97706),
                                                  ),
                                                ),
                                                const Spacer(),
                                                InkWell(
                                                  onTap: () =>
                                                      _showRawPayloadModal(
                                                    context,
                                                    log,
                                                  ),
                                                  child: const Row(
                                                    children: [
                                                      Text(
                                                        'Inspect Data Payload',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          color:
                                                              AdminColors.primary,
                                                        ),
                                                      ),
                                                      Icon(
                                                        Icons
                                                            .arrow_outward_rounded,
                                                        size: 13,
                                                        color:
                                                            AdminColors.primary,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildFilterChip(String id, String label) {
    final isSelected = _activeCategoryFilter == id;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AdminColors.primary,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected ? Colors.white : AdminColors.textMain,
      ),
      backgroundColor: isDark ? const Color(0xFF1E2533) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isSelected ? AdminColors.primary : AdminColors.border,
        ),
      ),
      onSelected: (_) => setState(() => _activeCategoryFilter = id),
    );
  }
}
