import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import '../../../diet_plans/models/diet_plan_model.dart';
import '../../../diet_plans/models/meal_model.dart';
import '../../../meals/controllers/meal_controller.dart';
import '../../../meals/models/meal_log_model.dart';

/// Live Date-wise, Day-wise & Meal-wise Patient Logs Dialog.
/// Compares prescribed meals against actual mobile check-ins, shows uploaded food photos,
/// enables dietitian meal review + feedback, and surfaces real daily health telemetry.
class AdminPatientDatewiseLogsDialog extends ConsumerStatefulWidget {
  final UserModel patient;
  final DateTime? initialDate;

  const AdminPatientDatewiseLogsDialog({
    super.key,
    required this.patient,
    this.initialDate,
  });

  static Future<void> show(
    BuildContext context, {
    required UserModel patient,
    DateTime? initialDate,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AdminPatientDatewiseLogsDialog(
        patient: patient,
        initialDate: initialDate,
      ),
    );
  }

  @override
  ConsumerState<AdminPatientDatewiseLogsDialog> createState() =>
      _AdminPatientDatewiseLogsDialogState();
}

class _AdminPatientDatewiseLogsDialogState
    extends ConsumerState<AdminPatientDatewiseLogsDialog> {
  late DateTime _selectedDate;
  bool _isLoading = false;
  bool _showMonitorTable = false;
  bool _isLoadingMonitor = false;
  int _monitorDays = 14;
  List<_DayMonitorRow> _monitorRows = const [];

  DietPlanModel? _activePlan;
  final Map<String, MealLogModel> _mealLogs = {};
  int? _waterGlasses;
  int _targetWaterGlasses = 8;
  int? _steps;
  int _goalSteps = 6000;
  double? _weightKg;
  double? _sleepHours;
  String? _sleepQuality;
  String? _sleepBedtime;
  String? _sleepWakeTime;
  double? _latestBglMgDl;
  String? _bglContext;
  DateTime? _bglTimestamp;
  final List<Map<String, dynamic>> _auditEvents = [];

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();
    _fetchLogsForDate(_selectedDate);
  }

  int _calculateDayNumber(DateTime date) {
    final startDate = widget.patient.createdAt ?? DateTime.now();
    final startMidnight =
        DateTime(startDate.year, startDate.month, startDate.day);
    final selectedMidnight = DateTime(date.year, date.month, date.day);
    final diff = selectedMidnight.difference(startMidnight).inDays;
    return diff >= 0 ? diff + 1 : 1;
  }

  String? _extractDateKey(Map<String, dynamic> data, {String? docId}) {
    final rawDate = (data['date'] ?? data['localDate']) as String?;
    if (rawDate != null && rawDate.trim().isNotEmpty) {
      return rawDate.trim();
    }
    final ts = data['timestamp'] ?? data['loggedAt'];
    if (ts != null) {
      try {
        final dt = (ts as dynamic).toDate() as DateTime;
        return DateFormat('yyyy-MM-dd').format(dt);
      } catch (_) {}
    }
    if (docId != null && docId.contains('_')) {
      final suffix = docId.split('_').last;
      if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(suffix)) {
        return suffix;
      }
    }
    return null;
  }

  Future<void> _fetchMonitorRange(int days) async {
    if (!mounted) return;
    setState(() {
      _isLoadingMonitor = true;
      _monitorDays = days;
    });

    final uid = widget.patient.uid;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final effectiveDays = days > 0 ? days : 365;
    final fetchLimit = days > 0 ? days * 2 + 10 : 500;
    final dateKeys = List.generate(
      effectiveDays,
      (i) => DateFormat('yyyy-MM-dd').format(today.subtract(Duration(days: i))),
    );
    final dateSet = days > 0 ? dateKeys.toSet() : null;

    final weightsByDate = <String, double>{};
    final waterByDate = <String, int>{};
    final stepsByDate = <String, int>{};
    final sleepByDate = <String, double>{};
    final bglByDate = <String, double>{};
    final mealsByDate = <String, int>{};
    final workoutMinsByDate = <String, int>{};

    try {
      if (FirebaseConfig.isFirebaseInitialized) {
        final db = FirebaseConfig.firestore;
        await Future.wait([
          db
              .collection('weight_logs')
              .where('userId', isEqualTo: uid)
              .limit(fetchLimit)
              .get()
              .then((snap) {
            for (final d in snap.docs) {
              final data = d.data();
              final w = ((data['weightKg'] ?? data['weight']) as num?)?.toDouble();
              final key = _extractDateKey(data, docId: d.id);
              if (w != null && key != null && (dateSet == null || dateSet.contains(key))) {
                weightsByDate[key] ??= w;
              }
            }
          }).catchError((_) {}),
          db
              .collection('users')
              .doc(uid)
              .collection('weight_logs')
              .limit(fetchLimit)
              .get()
              .then((snap) {
            for (final d in snap.docs) {
              final data = d.data();
              final w = ((data['weightKg'] ?? data['weight']) as num?)?.toDouble();
              final key = _extractDateKey(data, docId: d.id);
              if (w != null && key != null && (dateSet == null || dateSet.contains(key))) {
                weightsByDate[key] ??= w;
              }
            }
          }).catchError((_) {}),
          db
              .collection('water_logs')
              .where('userId', isEqualTo: uid)
              .limit(fetchLimit)
              .get()
              .then((snap) {
            for (final d in snap.docs) {
              final data = d.data();
              final key = _extractDateKey(data, docId: d.id);
              final g = (data['glasses'] as num?)?.toInt();
              if (key != null && g != null && (dateSet == null || dateSet.contains(key))) {
                waterByDate[key] = g;
              }
            }
          }).catchError((_) {}),
          db
              .collection('step_logs')
              .where('userId', isEqualTo: uid)
              .limit(fetchLimit)
              .get()
              .then((snap) {
            for (final d in snap.docs) {
              final data = d.data();
              final key = _extractDateKey(data, docId: d.id);
              final s = (data['steps'] as num?)?.toInt();
              if (key != null && s != null && (dateSet == null || dateSet.contains(key))) {
                stepsByDate[key] = s;
              }
            }
          }).catchError((_) {}),
          db
              .collection('sleep_logs')
              .where('userId', isEqualTo: uid)
              .limit(fetchLimit)
              .get()
              .then((snap) {
            for (final d in snap.docs) {
              final data = d.data();
              final key = _extractDateKey(data, docId: d.id);
              final h = (data['hours'] as num?)?.toDouble();
              if (key != null && h != null && (dateSet == null || dateSet.contains(key))) {
                sleepByDate[key] = h;
              }
            }
          }).catchError((_) {}),
          db
              .collection('bgl_logs')
              .where('userId', isEqualTo: uid)
              .limit(fetchLimit)
              .get()
              .then((snap) {
            for (final d in snap.docs) {
              final data = d.data();
              final mg = (data['glucoseMgDl'] as num?)?.toDouble();
              final key = _extractDateKey(data, docId: d.id);
              if (mg != null && key != null && (dateSet == null || dateSet.contains(key))) {
                bglByDate[key] ??= mg;
              }
            }
          }).catchError((_) {}),
          db
              .collection('users')
              .doc(uid)
              .collection('meal_logs')
              .limit(fetchLimit * 4)
              .get()
              .then((snap) {
            for (final d in snap.docs) {
              final data = d.data();
              final key = _extractDateKey(data, docId: d.id);
              final completed = data['completed'] == true;
              if (key != null && completed && (dateSet == null || dateSet.contains(key))) {
                mealsByDate[key] = (mealsByDate[key] ?? 0) + 1;
              }
            }
          }).catchError((_) {}),
          db
              .collection('daily_logs')
              .where('userId', isEqualTo: uid)
              .limit(fetchLimit)
              .get()
              .then((snap) {
            for (final d in snap.docs) {
              final data = d.data();
              final key = _extractDateKey(data, docId: d.id);
              if (key == null || (dateSet != null && !dateSet.contains(key))) {
                continue;
              }
              final mealsMap = data['meals'] as Map<String, dynamic>? ?? {};
              int count = 0;
              mealsMap.forEach((_, val) {
                if (val is Map &&
                    (val['completed'] == true || val['isCompleted'] == true)) {
                  count++;
                }
              });
              if (count > (mealsByDate[key] ?? 0)) {
                mealsByDate[key] = count;
              }
            }
          }).catchError((_) {}),
          db
              .collection('workout_logs')
              .where('userId', isEqualTo: uid)
              .limit(fetchLimit)
              .get()
              .then((snap) {
            for (final d in snap.docs) {
              final data = d.data();
              final key = _extractDateKey(data, docId: d.id);
              final mins = (data['durationMinutes'] as num?)?.toInt() ?? 0;
              if (key != null && (dateSet == null || dateSet.contains(key))) {
                workoutMinsByDate[key] =
                    (workoutMinsByDate[key] ?? 0) + (mins > 0 ? mins : 1);
              }
            }
          }).catchError((_) {}),
        ]);
      }
    } catch (e) {
      debugPrint('[LogsDialog] Monitor range fetch note: $e');
    }

    final activeKeys = days > 0
        ? dateKeys
        : (<String>{
            ...weightsByDate.keys,
            ...waterByDate.keys,
            ...stepsByDate.keys,
            ...sleepByDate.keys,
            ...bglByDate.keys,
            ...mealsByDate.keys,
            ...workoutMinsByDate.keys,
          }.toList()
            ..sort((a, b) => b.compareTo(a)));

    final chronological = activeKeys.reversed.toList();
    final deltaByDate = <String, double?>{};
    double? prevWeight;
    for (final k in chronological) {
      final w = weightsByDate[k];
      if (w != null && prevWeight != null) {
        deltaByDate[k] = ((w - prevWeight) * 10).round() / 10.0;
      } else {
        deltaByDate[k] = null;
      }
      if (w != null) prevWeight = w;
    }

    final rows = <_DayMonitorRow>[];
    for (final key in activeKeys) {
      final dt = DateTime.tryParse(key) ?? today;
      rows.add(
        _DayMonitorRow(
          date: dt,
          dateKey: key,
          dayNumber: _calculateDayNumber(dt),
          weightKg: weightsByDate[key],
          weightDeltaKg: deltaByDate[key],
          waterGlasses: waterByDate[key],
          steps: stepsByDate[key],
          sleepHours: sleepByDate[key],
          bglMgDl: bglByDate[key],
          completedMeals: mealsByDate[key] ?? 0,
          workoutMinutes: workoutMinsByDate[key],
        ),
      );
    }

    if (mounted) {
      setState(() {
        _monitorRows = rows;
        _isLoadingMonitor = false;
      });
    }
  }

  Widget _buildMonitorTableBody() {
    if (_isLoadingMonitor) {
      return const Center(
        child: CircularProgressIndicator(color: AdminColors.primaryLight),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Day & Date-Wise Health & Weight Monitor',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AdminColors.textLight,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [7, 14, 30, 0].map((d) {
                  final sel = _monitorDays == d;
                  return Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      label: Text(d == 0 ? 'All' : '${d}D',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: sel ? Colors.white : AdminColors.textLight,
                          )),
                      selected: sel,
                      selectedColor: AdminColors.primaryLight,
                      onSelected: (_) => _fetchMonitorRange(d),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                decoration: BoxDecoration(
                  color: AdminColors.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AdminColors.borderLight),
                ),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                    AdminColors.selectedSurfaceLight,
                  ),
                  columnSpacing: 22,
                  columns: const [
                    DataColumn(label: Text('Day')),
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Weight (kg)')),
                    DataColumn(label: Text('Water')),
                    DataColumn(label: Text('Steps')),
                    DataColumn(label: Text('Sleep')),
                    DataColumn(label: Text('BGL')),
                    DataColumn(label: Text('Workout')),
                    DataColumn(label: Text('Meals')),
                    DataColumn(label: Text('Inspect')),
                  ],
                  rows: _monitorRows.map((r) {
                    final delta = r.weightDeltaKg;
                    final deltaStr = delta == null
                        ? ''
                        : ' (${delta > 0 ? '+' : ''}${delta.toStringAsFixed(1)})';
                    return DataRow(
                      cells: [
                        DataCell(Text(
                          'Day ${r.dayNumber}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        )),
                        DataCell(Text(DateFormat('EEE, d MMM').format(r.date))),
                        DataCell(Text(
                          r.weightKg == null
                              ? '—'
                              : '${r.weightKg!.toStringAsFixed(1)}$deltaStr',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: delta == null
                                ? AdminColors.textLight
                                : (delta <= 0
                                    ? AdminColors.success
                                    : AdminColors.amber),
                          ),
                        )),
                        DataCell(Text(r.waterGlasses == null
                            ? '—'
                            : '${r.waterGlasses} gl')),
                        DataCell(Text(r.steps == null ? '—' : '${r.steps}')),
                        DataCell(Text(r.sleepHours == null
                            ? '—'
                            : '${r.sleepHours!.toStringAsFixed(1)} h')),
                        DataCell(Text(r.bglMgDl == null
                            ? '—'
                            : '${r.bglMgDl!.round()} mg/dL')),
                        DataCell(Text(r.workoutMinutes == null
                            ? '—'
                            : '${r.workoutMinutes} min')),
                        DataCell(Text('${r.completedMeals}/4')),
                        DataCell(
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _showMonitorTable = false;
                                _selectedDate = r.date;
                              });
                              _fetchLogsForDate(r.date);
                            },
                            child: const Text('Details'),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _fetchLogsForDate(DateTime date) async {
    setState(() => _isLoading = true);
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final uid = widget.patient.uid;

    _mealLogs.clear();
    _auditEvents.clear();
    _waterGlasses = null;
    _steps = null;
    _weightKg = null;
    _sleepHours = null;
    _sleepQuality = null;
    _sleepBedtime = null;
    _sleepWakeTime = null;
    _latestBglMgDl = null;
    _bglContext = null;
    _bglTimestamp = null;

    try {
      if (FirebaseConfig.isFirebaseInitialized) {
        final firestore = FirebaseConfig.firestore;

        // 0. Fetch Patient Active Diet Plan for prescribed-vs-logged comparison
        try {
          final planDoc =
              await firestore.collection('diet_plans').doc('plan_$uid').get();
          if (planDoc.exists && planDoc.data() != null) {
            _activePlan = DietPlanModel.fromMap(planDoc.data()!, planDoc.id);
          } else {
            final planSnap = await firestore
                .collection('diet_plans')
                .where('userId', isEqualTo: uid)
                .where('status', isEqualTo: 'published')
                .limit(5)
                .get();
            if (planSnap.docs.isNotEmpty) {
              final plans = planSnap.docs
                  .map((d) => DietPlanModel.fromMap(d.data(), d.id))
                  .toList()
                ..sort((a, b) => b.version.compareTo(a.version));
              _activePlan = plans.first;
            } else {
              _activePlan = null;
            }
          }
        } catch (e) {
          debugPrint('[LogsDialog] Plan fetch note: $e');
        }

        // 1. Fetch Meal Logs (users/{uid}/meal_logs)
        try {
          final mealLogsSnap = await firestore
              .collection('users')
              .doc(uid)
              .collection('meal_logs')
              .where('localDate', isEqualTo: dateStr)
              .get();

          for (final doc in mealLogsSnap.docs) {
            final log = MealLogModel.fromMap(doc.data(), doc.id);
            _mealLogs[log.mealId.toLowerCase()] = log;
            if (log.completed) {
              _auditEvents.add({
                'time': log.completedAt != null
                    ? DateFormat('hh:mm a').format(log.completedAt!)
                    : 'Logged',
                'title':
                    'Meal Logged: ${log.mealName.isNotEmpty ? log.mealName : log.mealId}',
                'icon': Icons.restaurant_rounded,
                'color': AdminColors.success,
                'desc':
                    'Slot: ${log.mealId.toUpperCase()} • ${log.reviewed ? "Reviewed by dietitian" : "Awaiting dietitian review"}',
              });
            }
          }
        } catch (e) {
          debugPrint('[LogsDialog] Meal logs fetch note: $e');
        }

        // 1b. Merge canonical top-level daily_logs/{uid}_{dateStr}
        try {
          final dailyDoc = await firestore
              .collection('daily_logs')
              .doc('${uid}_$dateStr')
              .get();
          if (dailyDoc.exists && dailyDoc.data() != null) {
            final data = dailyDoc.data()!;
            final mealsMap = data['meals'] as Map<String, dynamic>? ?? {};
            mealsMap.forEach((slot, val) {
              if (val is Map &&
                  (val['completed'] == true || val['isCompleted'] == true)) {
                final mealName =
                    (val['mealName'] ?? val['name']) as String? ?? slot;
                final key = slot.toLowerCase();
                if (!_mealLogs.containsKey(key)) {
                  _mealLogs[key] = MealLogModel(
                    id: '${dateStr}_$slot',
                    userId: uid,
                    planId: _activePlan?.planId ?? 'active_plan',
                    planVersion: _activePlan?.version ?? 1,
                    mealId: slot,
                    mealName: mealName,
                    localDate: dateStr,
                    completed: true,
                    photoUrl: val['photoUrl'] as String?,
                  );
                }
              }
            });
          }
        } catch (e) {
          debugPrint('[LogsDialog] Daily logs fetch note: $e');
        }

        // 2. Fetch Water Log
        try {
          final waterDoc = await firestore
              .collection('water_logs')
              .doc('${uid}_$dateStr')
              .get();
          if (waterDoc.exists && waterDoc.data() != null) {
            final d = waterDoc.data()!;
            _waterGlasses = (d['glasses'] as num?)?.toInt() ?? 0;
            _targetWaterGlasses = (d['targetGlasses'] as num?)?.toInt() ?? 8;
            _auditEvents.add({
              'time': dateStr,
              'title':
                  'Hydration Recorded: $_waterGlasses / $_targetWaterGlasses glasses',
              'icon': Icons.water_drop_rounded,
              'color': AdminColors.info,
              'desc':
                  '${(_waterGlasses! * 0.25).toStringAsFixed(2)} L consumed on $dateStr',
            });
          }
        } catch (e) {
          debugPrint('[LogsDialog] Water fetch note: $e');
        }

        // 3. Fetch Step Log
        try {
          final stepDoc = await firestore
              .collection('step_logs')
              .doc('${uid}_$dateStr')
              .get();
          if (stepDoc.exists && stepDoc.data() != null) {
            final d = stepDoc.data()!;
            _steps = (d['steps'] as num?)?.toInt() ?? 0;
            _goalSteps = (d['goalSteps'] as num?)?.toInt() ?? 6000;
            _auditEvents.add({
              'time': dateStr,
              'title': 'Steps Activity: $_steps steps logged',
              'icon': Icons.directions_walk_rounded,
              'color': AdminColors.success,
              'desc': 'Goal: $_goalSteps steps',
            });
          }
        } catch (e) {
          debugPrint('[LogsDialog] Steps fetch note: $e');
        }

        // 4. Fetch Sleep Log
        try {
          final sleepDoc = await firestore
              .collection('sleep_logs')
              .doc('${uid}_$dateStr')
              .get();
          if (sleepDoc.exists && sleepDoc.data() != null) {
            final d = sleepDoc.data()!;
            _sleepHours = (d['hours'] as num?)?.toDouble();
            _sleepQuality = d['quality'] as String?;
            _sleepBedtime = d['bedtime'] as String?;
            _sleepWakeTime = d['wakeTime'] as String?;
          }
        } catch (e) {
          debugPrint('[LogsDialog] Sleep fetch note: $e');
        }

        // 5. Fetch Latest Weight Log (supports timestamp or loggedAt)
        try {
          final weightSnap = await firestore
              .collection('weight_logs')
              .where('userId', isEqualTo: uid)
              .limit(20)
              .get();
          if (weightSnap.docs.isNotEmpty) {
            final docs = List.of(weightSnap.docs)
              ..sort((a, b) {
                final ad = a.data()['date'] as String? ?? '';
                final bd = b.data()['date'] as String? ?? '';
                return bd.compareTo(ad);
              });
            final matchingDate = docs.where((d) => d.data()['date'] == dateStr);
            final chosen =
                matchingDate.isNotEmpty ? matchingDate.first : docs.first;
            _weightKg =
                ((chosen.data()['weightKg'] ?? chosen.data()['weight']) as num?)
                    ?.toDouble();
          }
        } catch (e) {
          debugPrint('[LogsDialog] Weight fetch note: $e');
        }

        // 6. Fetch BGL Log for date
        try {
          final bglSnap = await firestore
              .collection('bgl_logs')
              .where('userId', isEqualTo: uid)
              .limit(20)
              .get();
          final dateMatches =
              bglSnap.docs.where((d) => d.data()['date'] == dateStr).toList();
          if (dateMatches.isNotEmpty) {
            final d = dateMatches.first.data();
            _latestBglMgDl = (d['levelMgDl'] as num?)?.toDouble();
            final customCtx = (d['customContext'] as String?)?.trim();
            _bglContext = (customCtx != null && customCtx.isNotEmpty)
                ? customCtx
                : d['context'] as String?;
            final rawTs = d['timestamp'];
            if (rawTs is DateTime) {
              _bglTimestamp = rawTs;
            } else if (rawTs is String) {
              _bglTimestamp = DateTime.tryParse(rawTs);
            } else if (rawTs != null) {
              try {
                _bglTimestamp = (rawTs as dynamic).toDate() as DateTime?;
              } catch (_) {}
            }
          }
        } catch (e) {
          debugPrint('[LogsDialog] BGL fetch note: $e');
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  MealLogModel? _matchLogForSlot(String slotKey) {
    final norm = slotKey.toLowerCase();
    for (final entry in _mealLogs.entries) {
      if (entry.key == norm ||
          entry.key.contains(norm) ||
          (norm.contains('snack') &&
              (entry.key.contains('snack') ||
                  entry.key.contains('pre_workout') ||
                  entry.key.contains('tea')))) {
        return entry.value;
      }
    }
    return null;
  }

  Future<void> _showReviewFeedbackDialog(MealLogModel log) async {
    final ctrl = TextEditingController(text: log.dietitianFeedback ?? '');
    bool reviewed = log.reviewed;
    bool saving = false;
    final staff = ref.read(currentUserModelProvider).value;

    try {
      await showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: AdminColors.surfaceLight,
          title: Text('Review Meal: ${log.mealName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Logged on ${log.localDate}${log.completedAt != null ? " at ${DateFormat('hh:mm a').format(log.completedAt!)}" : ""}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AdminColors.secondaryTextLight,
                ),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mark entry as reviewed'),
                value: reviewed,
                onChanged: (v) => setLocal(() => reviewed = v ?? true),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ctrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Dietitian Feedback for Patient',
                  hintText:
                      'e.g., Great portion balance! Keep hydration steady after lunch.',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      setLocal(() => saving = true);
                      try {
                        await ref.read(mealRepositoryProvider).reviewMealEntry(
                              userId: widget.patient.uid,
                              mealLogId: log.id,
                              feedback: ctrl.text,
                              reviewerUid: staff?.uid ?? '',
                              reviewed: reviewed,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        await _fetchLogsForDate(_selectedDate);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Meal review feedback saved.'),
                            ),
                          );
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          setLocal(() => saving = false);
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error saving review: $e')),
                          );
                        }
                      }
                    },
              child: const Text('Save Review'),
            ),
          ],
        ),
      ),
    );
    } finally {
      ctrl.dispose();
    }
  }

  void _pickCustomDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AdminColors.primaryLight,
              onPrimary: Colors.white,
              onSurface: AdminColors.textLight,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate && mounted) {
      setState(() => _selectedDate = picked);
      _fetchLogsForDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;
    final dayNum = _calculateDayNumber(_selectedDate);
    final dateFormatted = DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate);
    final isToday = DateFormat('yyyy-MM-dd').format(_selectedDate) ==
        DateFormat('yyyy-MM-dd').format(DateTime.now());

    // Build slot comparisons cleanly from published plan or canonical 4 slots
    final defaultSlots = [
      {'slot': 'BREAKFAST', 'key': 'breakfast', 'time': '08:30 AM', 'icon': Icons.wb_sunny_rounded, 'color': AdminColors.amber},
      {'slot': 'LUNCH', 'key': 'lunch', 'time': '01:00 PM', 'icon': Icons.wb_cloudy_rounded, 'color': AdminColors.success},
      {'slot': 'EVENING SNACK', 'key': 'snack', 'time': '05:00 PM', 'icon': Icons.coffee_rounded, 'color': AdminColors.primaryLight},
      {'slot': 'DINNER', 'key': 'dinner', 'time': '08:00 PM', 'icon': Icons.nightlight_round, 'color': AdminColors.textLight},
    ];

    int completedMeals = 0;
    for (final s in defaultSlots) {
      final log = _matchLogForSlot(s['key'] as String);
      if (log != null && log.completed) completedMeals++;
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: AdminColors.backgroundLight,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000, maxHeight: 850),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                color: AdminColors.surfaceLight,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                border: Border(bottom: BorderSide(color: AdminColors.borderLight)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AdminColors.primaryLight,
                    foregroundColor: Colors.white,
                    child: Text(
                      p.displayName.isNotEmpty
                          ? p.displayName[0].toUpperCase()
                          : 'P',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                '${p.displayName} • Patient Logs',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AdminColors.textLight,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: AdminColors.successLight,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Live Synced',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AdminColors.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${p.email}${p.age != null ? " • Age: ${p.age}" : ""}${p.phone != null && p.phone!.isNotEmpty ? " • ${p.phone}" : ""}',
                          style: const TextStyle(
                              fontSize: 12,
                              color: AdminColors.secondaryTextLight),
                        ),
                      ],
                    ),
                  ),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment<bool>(
                        value: false,
                        icon: Icon(Icons.today_rounded, size: 15),
                        label: Text('Single Day', style: TextStyle(fontSize: 11.5)),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        icon: Icon(Icons.table_chart_rounded, size: 15),
                        label: Text('Day & Date Monitor',
                            style: TextStyle(fontSize: 11.5)),
                      ),
                    ],
                    selected: {_showMonitorTable},
                    onSelectionChanged: (sel) {
                      final wantTable = sel.first;
                      setState(() => _showMonitorTable = wantTable);
                      if (wantTable && _monitorRows.isEmpty) {
                        _fetchMonitorRange(_monitorDays);
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: AdminColors.secondaryTextLight),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Date & Day Navigation Strip (shown in Single Day detail view)
            if (!_showMonitorTable)
              Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: const BoxDecoration(
                color: AdminColors.selectedSurfaceLight,
                border: Border(bottom: BorderSide(color: AdminColors.borderLight)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(7, (index) {
                          final date =
                              DateTime.now().subtract(Duration(days: index));
                          final isSel =
                              DateFormat('yyyy-MM-dd').format(date) ==
                                  DateFormat('yyyy-MM-dd')
                                      .format(_selectedDate);
                          final dayIndex = _calculateDayNumber(date);
                          final label = index == 0
                              ? 'Today (Day $dayIndex)'
                              : index == 1
                                  ? 'Yesterday (Day $dayIndex)'
                                  : 'Day $dayIndex (${DateFormat('E, d MMM').format(date)})';

                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              onTap: () {
                                setState(() => _selectedDate = date);
                                _fetchLogsForDate(date);
                              },
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: isSel
                                      ? AdminColors.primaryLight
                                      : AdminColors.surfaceLight,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: isSel
                                        ? AdminColors.primaryLight
                                        : AdminColors.borderLight,
                                  ),
                                ),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSel
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: isSel
                                        ? Colors.white
                                        : AdminColors.textLight,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _pickCustomDate,
                    icon: const Icon(Icons.calendar_month_rounded, size: 16),
                    label: const Text('Pick Date',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: _showMonitorTable
                  ? _buildMonitorTableBody()
                  : (_isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: AdminColors.primaryLight))
                      : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Date & Day Title Banner
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AdminColors.surfaceLight,
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: AdminColors.borderLight),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: AdminColors.selectedSurfaceLight,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          'DAY $dayNum OF 60',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: AdminColors.primaryLight,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              dateFormatted,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: AdminColors.textLight,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Text(
                                              isToday
                                                  ? "Today's Real-Time Activity"
                                                  : 'Historical Check-In Record',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AdminColors
                                                      .secondaryTextLight),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: completedMeals >= 3
                                        ? AdminColors.successLight
                                        : AdminColors.amberLight,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '$completedMeals / 4 Meals Logged',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: completedMeals >= 3
                                          ? AdminColors.success
                                          : AdminColors.amber,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          const Text(
                            'Meal-Wise Comparison (Prescribed vs Logged)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AdminColors.textLight,
                            ),
                          ),
                          const SizedBox(height: 10),

                          ...defaultSlots.map((slotDef) {
                            final key = slotDef['key'] as String;
                            final log = _matchLogForSlot(key);
                            MealModel? prescribed;
                            if (_activePlan != null) {
                              for (final m in _activePlan!.meals) {
                                final mType = m.mealType.toLowerCase();
                                final mId = m.mealId.toLowerCase();
                                if (mType.contains(key) ||
                                    mId.contains(key) ||
                                    (key == 'snack' &&
                                        (mType.contains('snack') ||
                                            mType.contains('pre_workout')))) {
                                  prescribed = m;
                                  break;
                                }
                              }
                            }

                            final mealTitle = (log?.mealName.isNotEmpty == true)
                                ? log!.mealName
                                : (prescribed?.name ??
                                    'No meal assigned for this slot');
                            final portionText = prescribed?.portion ??
                                (log != null ? 'Submitted via app' : '--');

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildMealLogCard(
                                slot: slotDef['slot'] as String,
                                scheduledTime: prescribed?.time ??
                                    (slotDef['time'] as String),
                                icon: slotDef['icon'] as IconData,
                                slotColor: slotDef['color'] as Color,
                                mealName: mealTitle,
                                portion: portionText,
                                calories: prescribed?.effectiveCalories != null
                                    ? '${prescribed!.effectiveCalories} kcal'
                                    : '--',
                                protein: prescribed?.effectiveProtein != null
                                    ? '${prescribed!.effectiveProtein!.toStringAsFixed(1)}g'
                                    : '--',
                                carbs: prescribed?.effectiveCarbs != null
                                    ? '${prescribed!.effectiveCarbs!.toStringAsFixed(1)}g'
                                    : '--',
                                fat: prescribed?.effectiveFats != null
                                    ? '${prescribed!.effectiveFats!.toStringAsFixed(1)}g'
                                    : '--',
                                log: log,
                              ),
                            );
                          }),

                          const SizedBox(height: 16),
                          const Text(
                            'Daily Telemetry & Biometrics for Selected Date',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AdminColors.textLight,
                            ),
                          ),
                          const SizedBox(height: 10),

                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _buildTelemetryMiniCard(
                                title: 'Water Intake',
                                value: _waterGlasses != null
                                    ? '$_waterGlasses / $_targetWaterGlasses Glasses'
                                    : 'No entry logged',
                                subtitle: _waterGlasses != null
                                    ? '${(_waterGlasses! * 0.25).toStringAsFixed(2)} L'
                                    : 'Pending patient log',
                                icon: Icons.water_drop_rounded,
                                color: AdminColors.info,
                              ),
                              _buildTelemetryMiniCard(
                                title: 'Steps Count',
                                value: _steps != null
                                    ? '$_steps / $_goalSteps Steps'
                                    : 'No entry logged',
                                subtitle: _steps != null
                                    ? (_goalSteps > 0
                                        ? '${((_steps! / _goalSteps) * 100).round()}% of daily goal'
                                        : 'Daily steps recorded')
                                    : 'Pending patient log',
                                icon: Icons.directions_walk_rounded,
                                color: AdminColors.success,
                              ),
                              _buildTelemetryMiniCard(
                                title: 'Body Weight',
                                value: _weightKg != null
                                    ? '${_weightKg!.toStringAsFixed(1)} kg'
                                    : 'No weight logged',
                                subtitle: _weightKg != null
                                    ? 'Synced weight entry'
                                    : 'Awaiting patient input',
                                icon: Icons.monitor_weight_outlined,
                                color: AdminColors.amber,
                              ),
                              _buildTelemetryMiniCard(
                                title: 'Sleep Duration',
                                value: _sleepHours != null
                                    ? '${_sleepHours!.toStringAsFixed(1)} Hours'
                                    : 'No sleep logged',
                                subtitle: (_sleepBedtime != null &&
                                        _sleepWakeTime != null)
                                    ? '$_sleepBedtime -> $_sleepWakeTime (${_sleepQuality ?? 'Logged'})'
                                    : (_sleepQuality ?? 'Pending log'),
                                icon: Icons.bedtime_rounded,
                                color: AdminColors.primaryLight,
                              ),
                              _buildTelemetryMiniCard(
                                title: 'Blood Glucose',
                                value: _latestBglMgDl != null
                                    ? '${_latestBglMgDl!.toStringAsFixed(0)} mg/dL'
                                    : 'No reading logged',
                                subtitle: _latestBglMgDl != null
                                    ? '${_bglContext ?? 'Reading'}${_bglTimestamp != null ? ' • ${DateFormat('h:mm a').format(_bglTimestamp!)}' : ''}'
                                    : 'Optional tracker',
                                icon: Icons.bloodtype_outlined,
                                color: AdminColors.error,
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),
                          const Text(
                            'Chronological Log Events',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AdminColors.textLight,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AdminColors.surfaceLight,
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: AdminColors.borderLight),
                            ),
                            child: _auditEvents.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No patient submissions recorded for this date.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AdminColors.secondaryTextLight,
                                      ),
                                    ),
                                  )
                                : Column(
                                    children: _auditEvents.map((evt) {
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 10),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4),
                                              decoration: BoxDecoration(
                                                color: AdminColors
                                                    .selectedSurfaceLight,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                evt['time'] as String,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: AdminColors.textLight,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Icon(evt['icon'] as IconData,
                                                size: 18,
                                                color: evt['color'] as Color),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    evt['title'] as String,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color:
                                                          AdminColors.textLight,
                                                    ),
                                                  ),
                                                  Text(
                                                    evt['desc'] as String,
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      color: AdminColors
                                                          .secondaryTextLight,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                          ),
                        ],
                      ),
                    )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMealLogCard({
    required String slot,
    required String scheduledTime,
    required IconData icon,
    required Color slotColor,
    required String mealName,
    required String portion,
    required String calories,
    required String protein,
    required String carbs,
    required String fat,
    MealLogModel? log,
  }) {
    final isCompleted = log != null && log.completed;
    final completedTime = log?.completedAt != null
        ? DateFormat('hh:mm a').format(log!.completedAt!)
        : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCompleted ? AdminColors.success : AdminColors.borderLight,
          width: isCompleted ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: slotColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(icon, size: 16, color: slotColor),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    slot,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: slotColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '• $scheduledTime',
                    style: const TextStyle(
                        fontSize: 12, color: AdminColors.secondaryTextLight),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? AdminColors.successLight
                          : AdminColors.selectedSurfaceLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isCompleted
                          ? 'Logged${completedTime != null ? " • $completedTime" : ""}'
                          : 'Missing / Pending',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isCompleted
                            ? AdminColors.success
                            : AdminColors.secondaryTextLight,
                      ),
                    ),
                  ),
                  if (log != null) ...[
                    const SizedBox(width: 8),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                      ),
                      onPressed: () => _showReviewFeedbackDialog(log),
                      icon: Icon(
                        log.reviewed
                            ? Icons.verified_rounded
                            : Icons.rate_review_outlined,
                        size: 14,
                      ),
                      label: Text(
                        log.reviewed ? 'Reviewed' : 'Review / Feedback',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            mealName,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AdminColors.textLight,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Portion: $portion',
            style: const TextStyle(
                fontSize: 12, color: AdminColors.secondaryTextLight),
          ),
          if (log?.photoUrl != null && log!.photoUrl!.isNotEmpty) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                log.photoUrl!,
                height: 110,
                width: 180,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Text(
                  'Submitted photo attachment',
                  style: TextStyle(fontSize: 11.5, color: AdminColors.info),
                ),
              ),
            ),
          ],
          if (log?.dietitianFeedback != null &&
              log!.dietitianFeedback!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AdminColors.selectedSurfaceLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Dietitian Feedback: ${log.dietitianFeedback}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AdminColors.primaryLight,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _buildMacroPill('Calories', calories, AdminColors.amber),
              _buildMacroPill('Protein', protein, AdminColors.info),
              _buildMacroPill('Carbs', carbs, AdminColors.success),
              _buildMacroPill('Fat', fat, AdminColors.primaryLight),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMacroPill(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildTelemetryMiniCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return SizedBox(
      width: 175,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AdminColors.surfaceLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AdminColors.borderLight),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AdminColors.secondaryTextLight,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: AdminColors.textLight,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                  fontSize: 11, color: color, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayMonitorRow {
  final DateTime date;
  final String dateKey;
  final int dayNumber;
  final double? weightKg;
  final double? weightDeltaKg;
  final int? waterGlasses;
  final int? steps;
  final double? sleepHours;
  final double? bglMgDl;
  final int completedMeals;
  final int? workoutMinutes;

  const _DayMonitorRow({
    required this.date,
    required this.dateKey,
    required this.dayNumber,
    required this.weightKg,
    required this.weightDeltaKg,
    required this.waterGlasses,
    required this.steps,
    required this.sleepHours,
    required this.bglMgDl,
    required this.completedMeals,
    this.workoutMinutes,
  });
}
