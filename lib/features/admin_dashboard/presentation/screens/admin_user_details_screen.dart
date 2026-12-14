import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:diet2dine/core/firebase/firebase_config.dart';
import 'package:diet2dine/core/theme/admin_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/core/widgets/nourish_text_field.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:diet2dine/features/diet_plans/models/diet_plan_model.dart';
import 'package:diet2dine/features/diet_plans/models/meal_combo_models.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';
import 'package:diet2dine/features/diet_plans/presentation/widgets/admin_document_upload_sheet.dart';
import 'package:diet2dine/features/diet_plans/services/clinical_document_parser_service.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';
import 'package:diet2dine/features/meals/controllers/meal_controller.dart';
import 'package:diet2dine/features/meals/controllers/self_food_diary_controller.dart';
import 'package:diet2dine/features/meals/models/food_combination_model.dart';
import 'package:diet2dine/features/meals/models/meal_log_model.dart';
import 'package:diet2dine/features/meals/presentation/widgets/add_combo_item_modal.dart';
import 'package:diet2dine/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:diet2dine/features/questionnaires/controllers/questionnaire_controller.dart';
import 'package:diet2dine/features/questionnaires/models/clinical_intake_profile.dart';
import 'package:diet2dine/features/questionnaires/models/submission_model.dart';
import 'package:diet2dine/features/user_dashboard/controllers/sks_checkin_controller.dart';
import '../../models/dietitian_model.dart';
import '../../repositories/admin_portal_repository.dart';
import '../widgets/admin_log_patient_data_dialog.dart';
import '../widgets/admin_patient_datewise_logs_dialog.dart';
import '../widgets/clinical_intake_summary_panel.dart';
import '../widgets/patient_analytics_insights_card.dart';

class _TabDef {
  final String name;
  final int targetIndex;
  final String? badge;

  const _TabDef(this.name, this.targetIndex, {this.badge});
}

class AdminUserDetailsScreen extends ConsumerStatefulWidget {
  final String userId;

  const AdminUserDetailsScreen({super.key, required this.userId});

  @override
  ConsumerState<AdminUserDetailsScreen> createState() =>
      _AdminUserDetailsScreenState();
}

class _AdminUserDetailsScreenState
    extends ConsumerState<AdminUserDetailsScreen> {
  final _adminNoteController = TextEditingController();
  final _clarificationController = TextEditingController();
  UserModel? _patient;
  bool _isLoading = true;
  int _selectedTabIndex = 0;
  String _activeSubTab = 'Profile';
  String _selectedSelfLogDateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

  // Clinical Demographics & Biometrics (null until loaded from patient profile/logs)
  Map<String, dynamic>? _intakeData;
  String _phone = 'Not provided';
  String _gender = 'Not specified';
  double? _currentWeight;
  double? _startWeight;
  double? _targetWeight;
  double? _heightCm;
  String _primaryGoal = 'Not specified';
  String _medicationStatus = 'No active Rx logged';
  String _preferredCallTime = 'Not set';
  List<String> _medicalConditions = [];

  // Vitals State (empty until loaded from patient's vitals logs)
  final _fastingBglController = TextEditingController();
  final _postMealBglController = TextEditingController();
  final _hba1cController = TextEditingController();
  final _systolicBpController = TextEditingController();
  final _diastolicBpController = TextEditingController();
  final _pulseController = TextEditingController();
  bool _isSavingVitals = false;

  // Live Food Entry Controllers (empty until loaded from patient's active plan)
  final _breakfastNameController = TextEditingController();
  final _breakfastPortionController = TextEditingController();
  final _breakfastTimeController = TextEditingController();

  final _lunchNameController = TextEditingController();
  final _lunchPortionController = TextEditingController();
  final _lunchTimeController = TextEditingController();

  final _snackNameController = TextEditingController();
  final _snackPortionController = TextEditingController();
  final _snackTimeController = TextEditingController();

  final _dinnerNameController = TextEditingController();
  final _dinnerPortionController = TextEditingController();
  final _dinnerTimeController = TextEditingController();

  final _dietitianAdviceController = TextEditingController();

  // Live Trackers State
  int _waterGlasses = 0;
  int _targetWaterGlasses = 8;
  final _weightController = TextEditingController();
  final _targetWeightController = TextEditingController();
  final _stepsController = TextEditingController();
  final _goalStepsController = TextEditingController(text: '6000');

  bool _isSavingWater = false;
  bool _isSavingWeight = false;
  bool _isSavingSteps = false;

  double? get _currentBmi {
    final w = _currentWeight;
    final h = _heightCm;
    if (w == null || w <= 0 || h == null || h <= 0) return null;
    final hM = h / 100.0;
    return double.parse((w / (hM * hM)).toStringAsFixed(1));
  }

  String get _bmiCategory {
    final b = _currentBmi;
    if (b == null) return 'Not calculated';
    if (b < 18.5) return 'Underweight';
    if (b < 25.0) return 'Healthy Weight';
    if (b < 30.0) return 'Overweight';
    return 'Obesity';
  }

  String get _idealWeightRange {
    final h = _heightCm;
    if (h == null || h <= 0) return 'Requires height';
    final hM = h / 100.0;
    final minW = (18.5 * hM * hM).toStringAsFixed(1);
    final maxW = (24.9 * hM * hM).toStringAsFixed(1);
    return '$minW - $maxW kg';
  }

  @override
  void initState() {
    super.initState();
    _loadPatient();
  }

  void _openUploadDocumentSheet() {
    AdminDocumentUploadSheet.show(
      context,
      onPlanParsedAndApproved: (ParsedClinicalPlan plan) async {
        setState(() {
          for (final m in plan.meals) {
            final t = m.mealType.toLowerCase();
            if (t.contains('breakfast')) {
              _breakfastNameController.text = m.name;
              _breakfastPortionController.text = m.portion;
              _breakfastTimeController.text = m.time;
            } else if (t.contains('lunch')) {
              _lunchNameController.text = m.name;
              _lunchPortionController.text = m.portion;
              _lunchTimeController.text = m.time;
            } else if (t.contains('snack') ||
                t.contains('tea') ||
                t.contains('pre_workout')) {
              _snackNameController.text = m.name;
              _snackPortionController.text = m.portion;
              _snackTimeController.text = m.time;
            } else if (t.contains('dinner')) {
              _dinnerNameController.text = m.name;
              _dinnerPortionController.text = m.portion;
              _dinnerTimeController.text = m.time;
            }
          }
          if (plan.clinicalGuidelines.isNotEmpty) {
            _dietitianAdviceController.text = plan.clinicalGuidelines;
          }
          if (plan.weightKg != null) {
            _weightController.text = plan.weightKg.toString();
          }
        });

        // Also update target patient's circadian timing slots in Firestore
        if (plan.circadianSlots.isNotEmpty) {
          final circadianUpdates = <String, String>{
            for (final slot in plan.circadianSlots)
              slot.slotId: slot.targetTime,
          };
          try {
            await FirebaseConfig.firestore
                .collection('patients')
                .doc(_patient?.uid ?? widget.userId)
                .set({
              'circadianSchedule': circadianUpdates,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          } catch (_) {}
        }

        // Auto-save and publish the parsed plan for this patient
        await _saveFoodPlan();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '🎉 Auto-assigned and published plan from "${plan.fileName}" for ${_patient?.displayName ?? "patient"}!',
            ),
            backgroundColor: AdminColors.primary,
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _adminNoteController.dispose();
    _clarificationController.dispose();
    _breakfastNameController.dispose();
    _breakfastPortionController.dispose();
    _breakfastTimeController.dispose();
    _lunchNameController.dispose();
    _lunchPortionController.dispose();
    _lunchTimeController.dispose();
    _snackNameController.dispose();
    _snackPortionController.dispose();
    _snackTimeController.dispose();
    _dinnerNameController.dispose();
    _dinnerPortionController.dispose();
    _dinnerTimeController.dispose();
    _dietitianAdviceController.dispose();
    _weightController.dispose();
    _targetWeightController.dispose();
    _stepsController.dispose();
    _goalStepsController.dispose();
    _fastingBglController.dispose();
    _postMealBglController.dispose();
    _hba1cController.dispose();
    _systolicBpController.dispose();
    _diastolicBpController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadPatient() async {
    final repo = ref.read(authRepositoryProvider);
    final p = await repo.getUserModel(widget.userId);
    if (mounted) {
      setState(() {
        _patient = p;
        _isLoading = false;
      });
      _loadExistingCareData();
    }
  }

  Future<void> _loadExistingCareData() async {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    try {
      final userDoc = await FirebaseConfig.firestore
          .collection('users')
          .doc(widget.userId)
          .get();
      if (userDoc.exists && userDoc.data() != null) {
        final data = userDoc.data()!;
        if (data['phone'] != null && (data['phone'] as String).isNotEmpty) {
          _phone = data['phone'] as String;
        }
        if (data['gender'] != null && (data['gender'] as String).isNotEmpty) {
          _gender = data['gender'] as String;
        }
        if (data['clinicalIntake'] != null) {
          _intakeData = Map<String, dynamic>.from(data['clinicalIntake'] as Map);
          if (_intakeData!['weightKg'] != null) {
            final iw = (_intakeData!['weightKg'] as num).toDouble();
            _currentWeight = iw;
            _startWeight ??= iw;
            _weightController.text = iw.toString();
          }
          if (_intakeData!['targetWeightKg'] != null) {
            _targetWeight = (_intakeData!['targetWeightKg'] as num).toDouble();
            _targetWeightController.text = _targetWeight!.toString();
          }
          if (_intakeData!['heightCm'] != null) {
            _heightCm = (_intakeData!['heightCm'] as num).toDouble();
          }
          if (_intakeData!['primaryGoal'] != null) {
            _primaryGoal = _intakeData!['primaryGoal'] as String;
          }
          if (_intakeData!['gender'] != null) {
            _gender = _intakeData!['gender'] as String;
          }
          if (_intakeData!['medicalConditions'] != null) {
            _medicalConditions =
                List<String>.from(_intakeData!['medicalConditions'] as List);
            if (_medicalConditions.isNotEmpty && _medicalConditions.first != 'None') {
              _medicationStatus = '${_medicalConditions.first} Rx';
            }
          }
        }
      }

      // Load latest weight_logs across both canonical and legacy fields
      final weightSnap = await FirebaseConfig.firestore
          .collection('weight_logs')
          .where('userId', isEqualTo: widget.userId)
          .limit(20)
          .get();
      if (weightSnap.docs.isNotEmpty) {
        final sortedWeights = [...weightSnap.docs]..sort((a, b) {
            final ta = (a.data()['timestamp'] ?? a.data()['loggedAt']) as Timestamp?;
            final tb = (b.data()['timestamp'] ?? b.data()['loggedAt']) as Timestamp?;
            return (tb?.millisecondsSinceEpoch ?? 0)
                .compareTo(ta?.millisecondsSinceEpoch ?? 0);
          });
        final latest = sortedWeights.first.data();
        final w = ((latest['weightKg'] ?? latest['weight']) as num?)?.toDouble();
        if (w != null && w > 0) {
          _currentWeight = w;
          _weightController.text = w.toStringAsFixed(1);
        }
      }

      // Load today's clinical vitals if logged (query-based so missing docs never trigger PERMISSION_DENIED)
      try {
        final vitalsSnap = await FirebaseConfig.firestore
            .collection('vitals_logs')
            .where('userId', isEqualTo: widget.userId)
            .where('date', isEqualTo: todayStr)
            .limit(1)
            .get();
        if (vitalsSnap.docs.isNotEmpty) {
          final vd = vitalsSnap.docs.first.data();
          if (vd['fastingBgl'] != null) _fastingBglController.text = '${vd['fastingBgl']}';
          if (vd['postMealBgl'] != null) _postMealBglController.text = '${vd['postMealBgl']}';
          if (vd['hba1c'] != null) _hba1cController.text = '${vd['hba1c']}';
          if (vd['systolicBp'] != null) _systolicBpController.text = '${vd['systolicBp']}';
          if (vd['diastolicBp'] != null) _diastolicBpController.text = '${vd['diastolicBp']}';
          if (vd['pulse'] != null) _pulseController.text = '${vd['pulse']}';
        }
      } catch (_) {}

      try {
        final stepSnap = await FirebaseConfig.firestore
            .collection('step_logs')
            .where('userId', isEqualTo: widget.userId)
            .where('date', isEqualTo: todayStr)
            .limit(1)
            .get();
        if (stepSnap.docs.isNotEmpty) {
          final st = (stepSnap.docs.first.data()['steps'] as num?)?.toInt();
          if (st != null && st > 0) {
            _stepsController.text = st.toString();
          }
        }
      } catch (_) {}

      try {
        final waterSnap = await FirebaseConfig.firestore
            .collection('water_logs')
            .where('userId', isEqualTo: widget.userId)
            .where('date', isEqualTo: todayStr)
            .limit(1)
            .get();
        if (waterSnap.docs.isNotEmpty) {
          final wd = waterSnap.docs.first.data();
          final g = (wd['glasses'] as num?)?.toInt() ?? 5;
          final tg = (wd['targetGlasses'] as num?)?.toInt() ?? 8;
          if (mounted) {
            setState(() {
              _waterGlasses = g;
              _targetWaterGlasses = tg;
            });
          }
        }
      } catch (_) {}

      // Load patient's existing diet plan so admin doesn't overwrite it with defaults
      final planQuery = await FirebaseConfig.firestore
          .collection('diet_plans')
          .where('userId', isEqualTo: widget.userId)
          .get();

      if (planQuery.docs.isNotEmpty) {
        final plans = planQuery.docs
            .map((d) => DietPlanModel.fromMap(d.data(), d.id))
            .toList();
        plans.sort((a, b) => b.version.compareTo(a.version));
        final activePlan = plans.firstWhere(
          (p) => p.status == 'published',
          orElse: () => plans.first,
        );

        if (mounted) {
          setState(() {
            for (final m in activePlan.meals) {
              final t = m.mealType.toLowerCase();
              if (t.contains('breakfast')) {
                _breakfastNameController.text = m.name;
                _breakfastPortionController.text = m.portion;
                _breakfastTimeController.text = m.time;
              } else if (t.contains('lunch')) {
                _lunchNameController.text = m.name;
                _lunchPortionController.text = m.portion;
                _lunchTimeController.text = m.time;
              } else if (t.contains('snack') ||
                  t.contains('tea') ||
                  t.contains('pre_workout')) {
                _snackNameController.text = m.name;
                _snackPortionController.text = m.portion;
                _snackTimeController.text = m.time;
              } else if (t.contains('dinner')) {
                _dinnerNameController.text = m.name;
                _dinnerPortionController.text = m.portion;
                _dinnerTimeController.text = m.time;
              }
            }
            if (activePlan.notes.trim().isNotEmpty) {
              _dietitianAdviceController.text = activePlan.notes.trim();
            }
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _saveVitalsLog() async {
    final fasting = double.tryParse(_fastingBglController.text.trim());
    final postMeal = double.tryParse(_postMealBglController.text.trim());
    final hba1c = double.tryParse(_hba1cController.text.trim());
    final sys = int.tryParse(_systolicBpController.text.trim());
    final dia = int.tryParse(_diastolicBpController.text.trim());
    final pulse = int.tryParse(_pulseController.text.trim());
    if (fasting == null &&
        postMeal == null &&
        hba1c == null &&
        sys == null &&
        dia == null &&
        pulse == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter at least one vital sign before saving.'),
        ),
      );
      return;
    }
    setState(() => _isSavingVitals = true);
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    try {
      final vitalsData = <String, dynamic>{
        'userId': widget.userId,
        'date': todayStr,
        'fastingBgl': ?fasting,
        'postMealBgl': ?postMeal,
        'hba1c': ?hba1c,
        'systolicBp': ?sys,
        'diastolicBp': ?dia,
        'pulse': ?pulse,
        'loggedBy':
            ref.read(authStateProvider).value?.displayName ?? 'Dietitian',
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await FirebaseConfig.firestore
          .collection('vitals_logs')
          .doc('${widget.userId}_$todayStr')
          .set(vitalsData, SetOptions(merge: true));

      await FirebaseConfig.firestore
          .collection('users')
          .doc(widget.userId)
          .collection('vitals_logs')
          .doc(todayStr)
          .set(vitalsData, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Clinical vitals saved & synchronized to patient profile!'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving vitals: $e'),
            backgroundColor: AdminColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingVitals = false);
    }
  }

  Future<void> _saveFoodPlan() async {
    try {
      final now = DateTime.now();
      final dateStr = DateFormat('yyyy-MM-dd').format(now);
      final adminUser = ref.read(currentUserModelProvider).value;

      final meals = [
        MealModel(
          mealId: 'breakfast',
          name: _breakfastNameController.text.trim(),
          mealType: 'breakfast',
          time: _breakfastTimeController.text.trim(),
          portion: _breakfastPortionController.text.trim(),
          description: _dietitianAdviceController.text.trim(),
          instructions: _dietitianAdviceController.text.trim(),
          imageUrl: 'assets/images/idli.jpg',
          order: 0,
        ),
        MealModel(
          mealId: 'lunch',
          name: _lunchNameController.text.trim(),
          mealType: 'lunch',
          time: _lunchTimeController.text.trim(),
          portion: _lunchPortionController.text.trim(),
          description: _dietitianAdviceController.text.trim(),
          instructions: _dietitianAdviceController.text.trim(),
          imageUrl: 'assets/images/rice_dal.jpg',
          order: 1,
        ),
        MealModel(
          mealId: 'snack',
          name: _snackNameController.text.trim(),
          mealType: 'snack',
          time: _snackTimeController.text.trim(),
          portion: _snackPortionController.text.trim(),
          description: _dietitianAdviceController.text.trim(),
          instructions: _dietitianAdviceController.text.trim(),
          imageUrl: 'assets/images/rice_dal.jpg',
          order: 2,
        ),
        MealModel(
          mealId: 'dinner',
          name: _dinnerNameController.text.trim(),
          mealType: 'dinner',
          time: _dinnerTimeController.text.trim(),
          portion: _dinnerPortionController.text.trim(),
          description: _dietitianAdviceController.text.trim(),
          instructions: _dietitianAdviceController.text.trim(),
          imageUrl: 'assets/images/chapati.jpg',
          order: 3,
        ),
      ];

      final plan = DietPlanModel(
        planId: '${widget.userId}_$dateStr',
        userId: widget.userId,
        title: 'Clinical Care Plan for $dateStr',
        notes: _dietitianAdviceController.text.trim(),
        effectiveStartDate: dateStr,
        effectiveEndDate: dateStr,
        meals: meals,
        status: 'published',
        version: 1,
      );

      await ref.read(dietPlanRepositoryProvider).publishPlan(
            plan: plan,
            adminId: adminUser?.uid ?? 'dietitian_primary',
          );

      // Persist circadian slots in Firestore so patient receives updated timings
      final circadianUpdates = <String, String>{
        'breakfast': _breakfastTimeController.text.trim(),
        'lunch': _lunchTimeController.text.trim(),
        'snack': _snackTimeController.text.trim(),
        'dinner': _dinnerTimeController.text.trim(),
      };
      await FirebaseConfig.firestore
          .collection('patients')
          .doc(widget.userId)
          .set({'circadianSchedule': circadianUpdates}, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Food plan published for ${_patient?.displayName ?? "patient"}! Reflected in user dashboard & Kitchen Stories.',
            ),
            backgroundColor: AdminColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving food plan: $e'),
            backgroundColor: AdminColors.error,
          ),
        );
      }
    }
  }

  Future<void> _saveWaterLog() async {
    setState(() => _isSavingWater = true);
    try {
      final now = DateTime.now();
      final dateStr = DateFormat('yyyy-MM-dd').format(now);
      await ref.read(healthTrackerRepositoryProvider).setWater(
            widget.userId,
            dateStr,
            _waterGlasses,
            targetGlasses: _targetWaterGlasses,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Water updated to $_waterGlasses/$_targetWaterGlasses glasses for ${_patient?.displayName ?? "patient"}.',
            ),
            backgroundColor: AdminColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving water log: $e'),
            backgroundColor: AdminColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingWater = false);
    }
  }

  Future<void> _saveWeightLog() async {
    final currentKg = double.tryParse(_weightController.text.trim());
    if (currentKg == null || currentKg <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid weight in kg before saving.'),
        ),
      );
      return;
    }
    setState(() => _isSavingWeight = true);
    try {
      final targetKg =
          double.tryParse(_targetWeightController.text.trim()) ?? _targetWeight;
      await ref.read(healthTrackerRepositoryProvider).logWeight(
            widget.userId,
            currentKg,
            targetWeightKg: targetKg,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Weight log saved at $currentKg kg for ${_patient?.displayName ?? "patient"}.',
            ),
            backgroundColor: AdminColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving weight: $e'),
            backgroundColor: AdminColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingWeight = false);
    }
  }

  Future<void> _saveStepsLog() async {
    setState(() => _isSavingSteps = true);
    try {
      final now = DateTime.now();
      final dateStr = DateFormat('yyyy-MM-dd').format(now);
      final steps = int.tryParse(_stepsController.text.trim()) ?? 4320;
      final goal = int.tryParse(_goalStepsController.text.trim()) ?? 6000;
      await ref.read(healthTrackerRepositoryProvider).setSteps(
            widget.userId,
            dateStr,
            steps,
            goalSteps: goal,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Steps updated to $steps / $goal steps for ${_patient?.displayName ?? "patient"}.',
            ),
            backgroundColor: AdminColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving steps: $e'),
            backgroundColor: AdminColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingSteps = false);
    }
  }

  Future<void> _saveAdminNote() async {
    final noteText = _adminNoteController.text.trim();
    if (noteText.isEmpty) return;
    final adminUser = ref.read(currentUserModelProvider).value;

    await FirebaseConfig.firestore
        .collection('users')
        .doc(widget.userId)
        .collection('admin_notes')
        .add({
          'authorId': adminUser?.uid ?? 'admin',
          'authorName': adminUser?.displayName ?? 'Dietitian',
          'noteText': noteText,
          'createdAt': FieldValue.serverTimestamp(),
        });

    _adminNoteController.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Private clinical note saved securely.'),
          backgroundColor: AdminColors.primary,
        ),
      );
    }
  }

  Future<void> _reviewSubmission(
    QuestionnaireSubmission sub,
    String status,
  ) async {
    final adminUser = ref.read(currentUserModelProvider).value;
    if (adminUser == null) return;

    String? clarification;
    if (status == 'needs-information') {
      clarification = _clarificationController.text.trim();
      if (clarification.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please enter a note explaining what information is needed.',
            ),
            backgroundColor: AdminColors.error,
          ),
        );
        return;
      }
    }

    final success = await ref
        .read(questionnaireControllerProvider.notifier)
        .review(
          submissionId: sub.id,
          userId: widget.userId,
          adminId: adminUser.uid,
          status: status,
          clarificationRequest: clarification,
        );

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'reviewed'
                ? 'Questionnaire marked as reviewed!'
                : 'Clarification requested from patient.',
          ),
          backgroundColor: AdminColors.primary,
        ),
      );
      _clarificationController.clear();
      _loadPatient();
    }
  }

  void _showClarificationDialog(QuestionnaireSubmission sub) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request Information from Patient'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Specify what additional details or corrections the patient should provide:',
              style: TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 12),
            NourishTextField(
              label: '',
              hint:
                  'e.g. Please clarify your specific medication timings and preferred breakfast hour.',
              controller: _clarificationController,
              minLines: 3,
              maxLines: 4,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _reviewSubmission(sub, 'needs-information');
            },
            style: ElevatedButton.styleFrom(backgroundColor: AdminColors.primary),
            child: const Text(
              'Send Request',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AdminColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AdminColors.primary),
        ),
      );
    }

    if (_patient == null) {
      return Scaffold(
        backgroundColor: AdminColors.background,
        appBar: AppBar(title: const Text('Patient Record')),
        body: const Center(child: Text('Patient not found.')),
      );
    }

    final p = _patient!;
    final currentUser = ref.watch(currentUserModelProvider).value;
    if (currentUser != null &&
        currentUser.isDietitian &&
        !currentUser.isSuperAdmin &&
        p.assignedAdminId != currentUser.uid) {
      return Scaffold(
        backgroundColor: AdminColors.backgroundLight,
        appBar: AppBar(title: const Text('Access Restricted')),
        body: Center(
          child: NourishCard(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_person_rounded,
                    size: 44, color: AdminColors.error),
                const SizedBox(height: 12),
                Text(
                  'Patient Assigned to Another Dietitian',
                  style: AppTypography.serifHeading(fontSize: 20),
                ),
                const SizedBox(height: 8),
                Text(
                  'You can only view and manage patients assigned to your care roster.',
                  style: AppTypography.caption(fontSize: 14),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => context.go('/care/users'),
                  child: const Text('Back to My Roster'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final submissionsAsync = ref.watch(userSubmissionsProvider(widget.userId));
    final streakAsync = ref.watch(streakStatsProvider(widget.userId));
    final allPatientsAsync = ref.watch(allPatientsProvider);

    // Live Real-Time Firestore Stream Listeners (Dual Web & App Sync)
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final mealLogsAsync = ref.watch(
      todayMealLogsProvider(
        MealLogParams(userId: widget.userId, localDate: todayStr),
      ),
    );
    final waterAsync = ref.watch(patientTodayWaterProvider(widget.userId));
    final stepsAsync = ref.watch(patientTodayStepsProvider(widget.userId));
    final weightLogsAsync = ref.watch(patientWeightLogsProvider(widget.userId));
    final patientUserAsync = ref.watch(patientUserModelProvider(widget.userId));
    final livePatient = patientUserAsync.value ?? p;

    final pendingSubmissionsCount = submissionsAsync.value
            ?.where((s) => s.status == 'submitted')
            .length ??
        0;

    return Scaffold(
      backgroundColor: AdminColors.background,
      appBar: AppBar(
        backgroundColor: AdminColors.card,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AdminColors.border, height: 1),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
              child: Text(
                livePatient.displayName.isNotEmpty
                    ? livePatient.displayName[0].toUpperCase()
                    : 'P',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                livePatient.displayName,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            allPatientsAsync.when(
              data: (patients) {
                if (patients.isEmpty) return const SizedBox.shrink();
                final currentUid = patients.any((pt) => pt.uid == widget.userId)
                    ? widget.userId
                    : patients.first.uid;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AdminColors.background,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AdminColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: currentUid,
                      isDense: true,
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: AdminColors.textSecondary,
                        size: 18,
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AdminColors.textMain,
                      ),
                      items: patients.map((pt) {
                        return DropdownMenuItem<String>(
                          value: pt.uid,
                          child: Text(pt.displayName),
                        );
                      }).toList(),
                      onChanged: (newUid) {
                        if (newUid != null && newUid != widget.userId) {
                          context.pushReplacement('/admin/user/$newUid');
                        }
                      },
                    ),
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (error, stack) => const SizedBox.shrink(),
            ),
          ],
        ),
        actions: [
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AdminColors.textMain,
              side: const BorderSide(color: AdminColors.border),
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            icon: const Icon(Icons.manage_history_rounded, size: 16),
            label: const Text(
              'Patient Logs',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
            ),
            onPressed: () =>
                AdminPatientDatewiseLogsDialog.show(context, patient: livePatient),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            icon: const Icon(Icons.upload_file_rounded, size: 16),
            label: const Text(
              'Upload & Auto-Plan',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
            ),
            onPressed: _openUploadDocumentSheet,
          ),
          const SizedBox(width: 6),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            icon: const Icon(Icons.restaurant_menu_rounded, size: 16),
            label: Text(
              livePatient.hasActivePlan ? 'Edit Diet Plan' : 'Assign Diet Plan',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
            ),
            onPressed: () {
              context.push(
                '/admin/plan-editor/${widget.userId}?name=${Uri.encodeComponent(livePatient.displayName)}',
              );
            },
          ),
          const SizedBox(width: 12),
        ],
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
                // 1. Clean Essential Patient Summary Card
                _buildPatientClinicalBanner(livePatient, streakAsync, weightLogsAsync),
                const SizedBox(height: 14),

                // 2. Single-Row Essential EHR Tabs
                _buildClinicalTabBar(pendingSubmissionsCount),
                const SizedBox(height: 16),

                // 4. Active Clinical Tab Body with Real-Time Stream Synchronization
                IndexedStack(
                  index: _selectedTabIndex,
                  children: [
                    _buildIntakeSection(
                      livePatient,
                      submissionsAsync,
                      mealLogsAsync,
                      waterAsync,
                      stepsAsync,
                      weightLogsAsync,
                    ), // 0: Overview
                    _buildSksUserSection(livePatient), // 1: SKS (Sent to User)
                    _buildWeightSection(livePatient, weightLogsAsync), // 2: Weight / BMI
                    _buildWaterSection(livePatient, waterAsync), // 3: Water
                    _buildStepsSection(livePatient, stepsAsync), // 4: Steps
                    _buildBglVitalsSection(livePatient), // 5: BGL & Vitals
                    _buildMedicationSection(livePatient), // 6: Medication
                    _buildDiagnosticsSection(livePatient), // 7: Medical Reports
                    _buildClinicalNotesSection(livePatient), // 8: Clinical Notes
                    _buildAuditJourneySection(livePatient, streakAsync), // 9: Appointments & Journey
                    _buildFollowUpAdminSection(livePatient), // 10: Follow-Up (Admin Only)
                    _buildSelfFoodLogSection(livePatient), // 11: Self Food Log
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmAndPersistCallSlot(
    BuildContext ctx,
    String dateLabel,
    String timeSlot,
  ) async {
    final staff = ref.read(currentUserModelProvider).value;
    final p = _patient;
    if (p != null) {
      await FirebaseConfig.firestore.collection('consultation_bookings').add({
        'userId': p.uid,
        'patientName': p.displayName,
        'phone': _phone,
        'age': '${p.age ?? ""}',
        'healthGoals': _primaryGoal,
        'medicalNotes': 'Scheduled directly by dietitian via EHR',
        'preferredDate': dateLabel,
        'preferredTimeSlot': timeSlot,
        'status': 'Confirmed',
        'assignedDietitianId': staff?.uid ?? '',
        'assignedDietitianName': staff?.displayName ?? 'Clinical Dietitian',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await FirebaseConfig.firestore.collection('users').doc(p.uid).set({
        'preferredCallTime': timeSlot,
        'hasPendingConsultation': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted) {
        setState(() => _preferredCallTime = timeSlot);
      }
    }
    if (ctx.mounted) Navigator.pop(ctx);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Consultation confirmed for $dateLabel at $timeSlot.'),
          backgroundColor: AdminColors.success,
        ),
      );
    }
  }

  void _showScheduleDialog() {
    final staff = ref.read(currentUserModelProvider).value;
    final staffName = staff?.displayName ?? 'Assigned Dietitian';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.schedule_rounded, color: Color(0xFF0284C7)),
            const SizedBox(width: 8),
            Text(
              'Consultation Slots for ${_patient?.displayName ?? "Patient"}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Preferred Patient Time: $_preferredCallTime (IST)',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
            ),
            const SizedBox(height: 12),
            const Text(
              'Available Dietitian & Doctor Slots:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 8),
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.check_circle_outline, color: AdminColors.success),
              title: const Text('Today, 11:30 AM - 12:00 PM', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('$staffName (Available)'),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primaryLight,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: const Size(0, 32),
                ),
                onPressed: () => _confirmAndPersistCallSlot(
                  ctx,
                  DateFormat('yyyy-MM-dd').format(DateTime.now()),
                  '11:30 AM - 12:00 PM',
                ),
                child: const Text('Book Slot', style: TextStyle(fontSize: 11)),
              ),
            ),
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.check_circle_outline, color: AdminColors.success),
              title: const Text('Tomorrow, 12:00 PM - 12:30 PM', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('$staffName (Available)'),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primaryLight,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: const Size(0, 32),
                ),
                onPressed: () => _confirmAndPersistCallSlot(
                  ctx,
                  DateFormat('yyyy-MM-dd').format(DateTime.now().add(const Duration(days: 1))),
                  '12:00 PM - 12:30 PM',
                ),
                child: const Text('Book Slot', style: TextStyle(fontSize: 11)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildPatientClinicalBanner(
    UserModel p,
    AsyncValue<dynamic> streakAsync, [
    AsyncValue<List<WeightLog>>? weightLogsAsync,
  ]) {
    final currentStreak = streakAsync.value?.currentStreak ?? 0;
    final liveWeightKg = weightLogsAsync?.value?.isNotEmpty == true
        ? weightLogsAsync!.value!.first.weightKg
        : _currentWeight;

    final ageLabel = (p.age ?? 0) > 0 ? '${p.age} yrs' : null;
    final genderLabel =
        (_gender != 'Not specified' && _gender.isNotEmpty) ? _gender : null;
    final demoSuffix = [ageLabel, genderLabel]
        .whereType<String>()
        .join(' • ');

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AdminColors.border),
        boxShadow: AdminColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Essential Identity & Status Row
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AdminColors.peachSurface,
                    foregroundColor: AdminColors.primary,
                    child: Text(
                      p.displayName.isNotEmpty
                          ? p.displayName[0].toUpperCase()
                          : 'P',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            p.displayName,
                            style: AppTypography.serifHeading(fontSize: 21),
                          ),
                          if (demoSuffix.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AdminColors.peachSurface,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                demoSuffix,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: AdminColors.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${p.email}${_phone != 'Not provided' && _phone.isNotEmpty ? ' • $_phone' : ''}',
                        style: AppTypography.caption(
                          fontSize: 13,
                          color: AdminColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: p.hasActivePlan
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      p.hasActivePlan
                          ? 'Active Plan v${p.currentPlanVersion ?? 1}'
                          : 'Plan Pending',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: p.hasActivePlan
                            ? const Color(0xFF15803D)
                            : const Color(0xFFB45309),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AdminColors.background,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AdminColors.border),
                    ),
                    child: Text(
                      'Dietitian: ${p.assignedAdminName ?? 'Unassigned'}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AdminColors.textMain,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: _showScheduleDialog,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AdminColors.peachSurface.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AdminColors.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.call_outlined,
                            size: 14,
                            color: AdminColors.primary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Call: $_preferredCallTime',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AdminColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const Divider(height: 24, color: AdminColors.border),

          // 4 Scannable Equal-Height Essential Metric Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final programTile = Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AdminColors.background,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AdminColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'PROGRAM TYPE',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: AdminColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Builder(builder: (context) {
                      const basePrograms = [
                        'Weight loss',
                        'Weight gain',
                        'Body recom',
                        'Muscle building',
                        'Sports',
                        'Thyroid Care & Caloric Deficit',
                        'Metabolic Reversal & Caloric Deficit',
                        'PCOS Management & Hormonal Balance',
                        'Type 2 Diabetes Reversal',
                        'Cardiovascular Wellness',
                      ];
                      final dropdownItems = [
                        if (_primaryGoal.isNotEmpty &&
                            !basePrograms.contains(_primaryGoal))
                          _primaryGoal,
                        ...basePrograms,
                      ];
                      final activeVal = dropdownItems.contains(_primaryGoal)
                          ? _primaryGoal
                          : 'Weight loss';
                      return DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          isDense: true,
                          value: activeVal,
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            size: 18,
                            color: AdminColors.primary,
                          ),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.textMain,
                          ),
                          items: dropdownItems
                              .map(
                                (v) => DropdownMenuItem(
                                  value: v,
                                  child: Text(v, overflow: TextOverflow.ellipsis),
                                ),
                              )
                              .toList(),
                          onChanged: (val) async {
                            if (val != null) {
                              setState(() => _primaryGoal = val);
                                await FirebaseConfig.firestore
                                  .collection('users')
                                  .doc(p.uid)
                                  .set({
                                'primaryGoal': val,
                                'clinicalIntake': {
                                  'primaryGoal': val,
                                  'primaryGoals': [val],
                                },
                                'updatedAt': FieldValue.serverTimestamp(),
                              }, SetOptions(merge: true));
                            }
                          },
                        ),
                      );
                    }),
                    const SizedBox(height: 6),
                    Text(
                      _medicalConditions.isNotEmpty
                          ? 'Conditions: ${_medicalConditions.join(', ')}'
                          : 'No conditions reported',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(fontSize: 12),
                    ),
                  ],
                ),
              );

              final weightTile = _essentialMetricBox(
                label: 'WEIGHT & BMI',
                primary: liveWeightKg != null && _targetWeight != null
                    ? '${liveWeightKg.toStringAsFixed(1)} kg  →  ${_targetWeight!.toStringAsFixed(1)} kg'
                    : liveWeightKg != null
                        ? '${liveWeightKg.toStringAsFixed(1)} kg'
                        : 'Not logged yet',
                secondary: _currentBmi != null && _heightCm != null
                    ? 'BMI $_currentBmi ($_bmiCategory) • ${_heightCm!.toStringAsFixed(0)} cm'
                    : (_heightCm != null
                        ? '${_heightCm!.toStringAsFixed(0)} cm height'
                        : 'Awaiting weight/height intake'),
              );

              final rawEnd = _intakeData?['programEndDate']?.toString() ??
                  p.clinicalIntake?['programEndDate']?.toString();
              final rawStart = _intakeData?['programStartDate']?.toString() ??
                  p.clinicalIntake?['programStartDate']?.toString();
              final daysLeftStr =
                  ClinicalIntakeProfile.formatDaysLeftLabel(rawEnd);
              final adherenceTile = _essentialMetricBox(
                label: 'ADHERENCE & PROGRAM WINDOW',
                primary: daysLeftStr != 'Not provided'
                    ? '$daysLeftStr ($currentStreak d streak)'
                    : '$currentStreak day streak',
                secondary: (rawStart != null &&
                        rawStart.trim().isNotEmpty &&
                        rawEnd != null &&
                        rawEnd.trim().isNotEmpty)
                    ? '$rawStart to $rawEnd • ${p.status.toUpperCase()}'
                    : 'Account: ${p.status.toUpperCase()} • Started ${p.createdAt != null ? DateFormat('dd MMM yyyy').format(p.createdAt!) : 'Active'}',
              );

              final medicationTile = _essentialMetricBox(
                label: 'MEDICATIONS',
                primary: _medicationStatus,
                secondary: 'Open Medication or Reports tab to update',
              );

              if (constraints.maxWidth >= 960) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: programTile),
                      const SizedBox(width: 12),
                      Expanded(child: weightTile),
                      const SizedBox(width: 12),
                      Expanded(child: adherenceTile),
                      const SizedBox(width: 12),
                      Expanded(child: medicationTile),
                    ],
                  ),
                );
              }

              final tileWidth = constraints.maxWidth >= 560
                  ? (constraints.maxWidth - 12) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(width: tileWidth, child: programTile),
                  SizedBox(width: tileWidth, child: weightTile),
                  SizedBox(width: tileWidth, child: adherenceTile),
                  SizedBox(width: tileWidth, child: medicationTile),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _essentialMetricBox({
    required String label,
    required String primary,
    required String secondary,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: AdminColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            primary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: AdminColors.textMain,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            secondary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildClinicalTabBar(int pendingIntakeCount) {
    final tabs = [
      _TabDef(
        'Overview',
        0,
        badge: pendingIntakeCount > 0 ? '$pendingIntakeCount' : null,
      ),
      _TabDef(
        'Follow-Up (Admin Only)',
        10,
        badge: _hasFollowUpLogged() ? 'Admin Only' : 'Set Note',
      ),
      _TabDef(
        'SKS (Send to User)',
        1,
        badge: _hasSksAssigned() ? 'Sent' : 'Send SKS',
      ),
      const _TabDef('Weight / BMI', 2),
      const _TabDef('Water', 3),
      const _TabDef('Steps', 4),
      const _TabDef('BGL & Vitals', 5),
      const _TabDef('Medication', 6),
      const _TabDef('Medical Reports', 7),
      const _TabDef('Appointments', 9),
      const _TabDef('Clinical Notes', 8),
      const _TabDef('Self Food Log', 11),
    ];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AdminColors.border),
        boxShadow: AdminColors.cardShadow,
      ),
      child: _buildTabPillRow(tabs),
    );
  }

  Widget _buildTabPillRow(List<_TabDef> tabs) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tabs.map((t) {
        final isSelected = _selectedTabIndex == t.targetIndex &&
            (_activeSubTab == t.name ||
                (_selectedTabIndex == t.targetIndex &&
                    (_activeSubTab.isEmpty || _activeSubTab == 'Profile')));
        return InkWell(
          onTap: () {
            setState(() {
              _selectedTabIndex = t.targetIndex;
              _activeSubTab = t.name;
            });
          },
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? AdminColors.primary : AdminColors.background,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isSelected ? AdminColors.primary : AdminColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t.name,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.w600,
                    color: isSelected ? Colors.white : AdminColors.textMain,
                  ),
                ),
                if (t.badge != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.25)
                          : AdminColors.peachSurface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      t.badge!,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color:
                            isSelected ? Colors.white : AdminColors.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildWeightSection(
    UserModel p, [
    AsyncValue<List<WeightLog>>? weightLogsAsync,
  ]) {
    final logs = weightLogsAsync?.value ?? const <WeightLog>[];
    final double? liveWeight =
        logs.isNotEmpty ? logs.first.weightKg : _currentWeight;
    final double? startW = logs.isNotEmpty
        ? logs.last.weightKg
        : _startWeight;
    final double? targetW = _targetWeight;
    final double? weightDelta = (liveWeight != null && startW != null)
        ? (liveWeight - startW)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: 'Current Weight',
                value: liveWeight != null
                    ? '${liveWeight.toStringAsFixed(1)} kg'
                    : 'Not logged',
                subtitle: _currentBmi != null
                    ? 'BMI: $_currentBmi ($_bmiCategory)'
                    : 'BMI: Pending intake',
                icon: Icons.monitor_weight_outlined,
                color: const Color(0xFFE65100),
                bgColor: const Color(0xFFFFF3E0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Start Weight',
                value: startW != null ? '${startW.toStringAsFixed(1)} kg' : '—',
                subtitle: 'Baseline Weigh-in',
                icon: Icons.history_rounded,
                color: const Color(0xFF1565C0),
                bgColor: const Color(0xFFE3F2FD),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Target Goal',
                value: targetW != null ? '${targetW.toStringAsFixed(1)} kg' : 'Not set',
                subtitle: 'Ideal: $_idealWeightRange',
                icon: Icons.flag_rounded,
                color: const Color(0xFF2E7D32),
                bgColor: const Color(0xFFE8F5E9),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Weight Change',
                value: weightDelta != null
                    ? '${weightDelta.toStringAsFixed(1)} kg'
                    : '—',
                subtitle: weightDelta == null
                    ? 'Awaiting weigh-ins'
                    : (weightDelta <= 0 ? 'Trending Downward ↓' : 'Initial Phase'),
                icon: Icons.trending_down_rounded,
                color: const Color(0xFF0D9488),
                bgColor: const Color(0xFFCCFBF1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        NourishCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Weight & BMI Clinical Workstation',
                    style: AppTypography.serifHeading(fontSize: 18),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      final patients =
                          ref.read(allPatientsProvider).value ?? [];
                      AdminLogPatientDataDialog.show(
                        context,
                        patient: p,
                        allPatients: patients,
                      );
                    },
                    icon: const Icon(Icons.calendar_month_rounded, size: 16),
                    label: const Text('Log Weigh-in for Any Date'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0D9488),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildWeightTrackerBox(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWaterSection(UserModel p, [AsyncValue<WaterLog?>? waterAsync]) {
    final liveGlasses = waterAsync?.value?.glasses ?? _waterGlasses;
    final liveTarget = waterAsync?.value?.targetGlasses ?? _targetWaterGlasses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: 'Daily Water Intake',
                value: '$liveGlasses / $liveTarget glasses',
                subtitle:
                    '${(liveGlasses * 0.25).toStringAsFixed(1)} L / ${(liveTarget * 0.25).toStringAsFixed(1)} L Goal',
                icon: Icons.water_drop_rounded,
                color: const Color(0xFF1976D2),
                bgColor: const Color(0xFFE3F2FD),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Hydration Compliance',
                value: liveTarget > 0
                    ? '${((liveGlasses / liveTarget) * 100).round()}%'
                    : '0%',
                subtitle: liveTarget > 0 && liveGlasses >= liveTarget
                    ? 'Daily Target Achieved 🎉'
                    : 'In Progress',
                icon: Icons.check_circle_outline_rounded,
                color: const Color(0xFF16A34A),
                bgColor: const Color(0xFFDCFCE7),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Target Glasses',
                value: '$liveTarget glasses',
                subtitle: '2.0 Liters Minimum',
                icon: Icons.track_changes_rounded,
                color: const Color(0xFF7C3AED),
                bgColor: const Color(0xFFEDE9FE),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        NourishCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hydration Management & Adherence',
                style: AppTypography.serifHeading(fontSize: 18),
              ),
              const SizedBox(height: 16),
              _buildWaterTrackerBox(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepsSection(UserModel p, [AsyncValue<StepLog?>? stepsAsync]) {
    final steps = stepsAsync?.value?.steps ?? (int.tryParse(_stepsController.text) ?? 4320);
    final goal = stepsAsync?.value?.goalSteps ?? (int.tryParse(_goalStepsController.text) ?? 6000);
    final calories = (steps * 0.04).round();
    final distanceKm = (steps * 0.00075).toStringAsFixed(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: 'Steps Today',
                value: '$steps / $goal',
                subtitle: goal > 0
                    ? '${((steps / goal) * 100).round()}% of Daily Goal'
                    : 'No step target set',
                icon: Icons.directions_walk_rounded,
                color: const Color(0xFF7B1FA2),
                bgColor: const Color(0xFFF3E5F5),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Calories Burnt',
                value: '~$calories kcal',
                subtitle: 'Physical Movement Active',
                icon: Icons.local_fire_department_rounded,
                color: const Color(0xFFEA580C),
                bgColor: const Color(0xFFFFEDD5),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Distance Walked',
                value: '~$distanceKm km',
                subtitle: 'Estimated ~45 mins activity',
                icon: Icons.route_rounded,
                color: const Color(0xFF0284C7),
                bgColor: const Color(0xFFE0F2FE),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        NourishCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Physical Activity & Step Tracker',
                style: AppTypography.serifHeading(fontSize: 18),
              ),
              const SizedBox(height: 16),
              _buildStepsTrackerBox(),
            ],
          ),
        ),
        const SizedBox(height: 16),

        NourishCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Workout Activity Logs',
                style: AppTypography.serifHeading(fontSize: 18),
              ),
              const SizedBox(height: 4),
              Text(
                'Live exercise routines synced from ${p.displayName}\'s mobile app.',
                style: AppTypography.caption(fontSize: 13),
              ),
              const SizedBox(height: 12),
              Builder(
                builder: (context) {
                  final workoutAsync = ref.watch(patientWorkoutLogsProvider(p.uid));
                  if (!workoutAsync.hasValue && workoutAsync.isLoading) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final entries = workoutAsync.value ?? const <WorkoutLogEntry>[];
                  if (entries.isEmpty) {
                    return Text(
                      'No workouts logged by ${p.displayName} yet.',
                      style: AppTypography.caption(fontSize: 13),
                    );
                  }
                  return Column(
                    children: entries.take(10).map((w) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: w.completed
                              ? const Color(0xFFDCFCE7)
                              : AdminColors.peachSurface,
                          child: Icon(
                            w.completed
                                ? Icons.check_circle_rounded
                                : Icons.fitness_center_rounded,
                            color: w.completed
                                ? const Color(0xFF15803D)
                                : AdminColors.primary,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          w.title,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        subtitle: Text(
                          '${w.date} • ${w.duration} • ${w.intensity}',
                          style: AppTypography.caption(fontSize: 12),
                        ),
                        trailing: Chip(
                          label: Text(
                            w.completed ? 'Completed' : 'Pending',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: w.completed
                                  ? const Color(0xFF15803D)
                                  : AdminColors.primary,
                            ),
                          ),
                          backgroundColor: w.completed
                              ? const Color(0xFFDCFCE7)
                              : AdminColors.peachSurface,
                          shape: const StadiumBorder(side: BorderSide.none),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBglVitalsSection(UserModel p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: 'Fasting BGL',
                value: _fastingBglController.text.trim().isNotEmpty
                    ? '${_fastingBglController.text.trim()} mg/dL'
                    : 'Not logged',
                subtitle: 'Target: 70 - 99 mg/dL (Normal)',
                icon: Icons.bloodtype_outlined,
                color: const Color(0xFFDC2626),
                bgColor: const Color(0xFFFEE2E2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Post-Meal BGL (2h)',
                value: _postMealBglController.text.trim().isNotEmpty
                    ? '${_postMealBglController.text.trim()} mg/dL'
                    : 'Not logged',
                subtitle: 'Target: < 140 mg/dL (Normal)',
                icon: Icons.water_drop_outlined,
                color: const Color(0xFFD97706),
                bgColor: const Color(0xFFFEF3C7),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'HbA1c Level',
                value: _hba1cController.text.trim().isNotEmpty
                    ? '${_hba1cController.text.trim()}%'
                    : 'Not logged',
                subtitle: 'Target: < 6.0% (Controlled)',
                icon: Icons.science_outlined,
                color: const Color(0xFF7C3AED),
                bgColor: const Color(0xFFEDE9FE),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Blood Pressure',
                value: (_systolicBpController.text.trim().isNotEmpty &&
                        _diastolicBpController.text.trim().isNotEmpty)
                    ? '${_systolicBpController.text.trim()} / ${_diastolicBpController.text.trim()}'
                    : 'Not logged',
                subtitle: _pulseController.text.trim().isNotEmpty
                    ? 'Pulse: ${_pulseController.text.trim()} bpm'
                    : 'Pulse: Not logged',
                icon: Icons.favorite_outline_rounded,
                color: const Color(0xFF059669),
                bgColor: const Color(0xFFD1FAE5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildAdminBglTrendCard(p),
        const SizedBox(height: 16),

        NourishCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Clinical Vitals & Glycemic Management',
                style: AppTypography.serifHeading(fontSize: 18),
              ),
              const SizedBox(height: 6),
              Text(
                'Log blood chemistry checkpoints, continuous glucose readings, and circulatory markers.',
                style: AppTypography.caption(fontSize: 13),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _fastingBglController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Fasting BGL (mg/dL)',
                        border: OutlineInputBorder(),
                        isDense: true,
                        prefixIcon: Icon(Icons.bloodtype_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _postMealBglController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Post-Prandial BGL (mg/dL)',
                        border: OutlineInputBorder(),
                        isDense: true,
                        prefixIcon: Icon(Icons.water_drop_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _hba1cController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'HbA1c (%)',
                        border: OutlineInputBorder(),
                        isDense: true,
                        prefixIcon: Icon(Icons.science_outlined),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _systolicBpController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Systolic BP (mmHg)',
                        border: OutlineInputBorder(),
                        isDense: true,
                        prefixIcon: Icon(Icons.favorite_outline_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _diastolicBpController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Diastolic BP (mmHg)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _pulseController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Pulse (bpm)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: _isSavingVitals ? null : _saveVitalsLog,
                  icon: _isSavingVitals
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 16),
                  label: const Text('Save Clinical Vitals'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMedicationSection(UserModel p) {
    final meds = ref.watch(patientMedicationsProvider(p.uid)).value ?? const <MedicationItem>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NourishCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AdminColors.selectedSurfaceLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.medication_outlined,
                          color: AdminColors.primaryLight,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          'Active Prescriptions & Supplements',
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.serifHeading(fontSize: 18),
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                    onPressed: () => _showAddMedicationDialog(p.uid),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Medication',
                        style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (meds.isEmpty)
                Text(
                  'No medications or supplements logged by ${p.displayName} yet.',
                  style: AppTypography.caption(fontSize: 13.5),
                )
              else
                ...meds.map((m) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        m.effectiveTakenToday
                            ? Icons.check_circle_rounded
                            : Icons.medication_liquid_outlined,
                        color: m.effectiveTakenToday
                            ? AdminColors.success
                            : AdminColors.primaryLight,
                      ),
                      title: Text('${m.name} (${m.dosage})',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Timing: ${m.timing}'),
                      trailing: Switch(
                        value: m.effectiveTakenToday,
                        onChanged: (val) => ref
                            .read(healthTrackerRepositoryProvider)
                            .toggleMedicationTaken(m.id, val),
                      ),
                    )),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showAddMedicationDialog(String patientUid) async {
    final nameCtrl = TextEditingController();
    final dosageCtrl = TextEditingController();
    String timing = 'Morning';
    try {
      await showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Prescribe / Log Medication'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration:
                    const InputDecoration(labelText: 'Medication / Supplement'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: dosageCtrl,
                decoration: const InputDecoration(labelText: 'Dosage'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: timing,
                decoration: const InputDecoration(labelText: 'Timing'),
                items: const ['Morning', 'Afternoon', 'Night']
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setLocal(() => timing = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await ref.read(healthTrackerRepositoryProvider).addMedication(
                      MedicationItem(
                        id: '',
                        userId: patientUid,
                        name: nameCtrl.text.trim(),
                        dosage: dosageCtrl.text.trim(),
                        timing: timing,
                      ),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    } finally {
      nameCtrl.dispose();
      dosageCtrl.dispose();
    }
  }

  bool _hasSksAssigned() {
    final p = _patient;
    if (p == null) return false;
    return p.sksPrescription != null &&
        p.sksPrescription!.values.any((v) => v.toString().trim().isNotEmpty);
  }

  bool _hasFollowUpLogged() {
    final p = _patient;
    if (p == null) return false;
    return p.followUpPlan != null &&
        p.followUpPlan!.values.any((v) => v.toString().trim().isNotEmpty);
  }

  Widget _buildFollowUpAdminSection(UserModel p) {
    return _FollowUpAdminEditorCard(
      key: ValueKey('followup_admin_${p.uid}'),
      patient: p,
      defaultFocus: _primaryGoal,
    );
  }

  Widget _buildSksUserSection(UserModel p) {
    return _SksUserEditorCard(
      key: ValueKey('sks_user_${p.uid}'),
      patient: p,
    );
  }

  Widget _buildClinicalNotesSection(UserModel p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NourishCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Dietitian Private Clinical Journal',
                style: AppTypography.serifHeading(fontSize: 20),
              ),
              const SizedBox(height: 4),
              Text(
                'Confidential clinical observations, consultation summaries, and directives.',
                style: AppTypography.caption(fontSize: 13),
              ),
              const SizedBox(height: 16),

              Builder(
                builder: (context) {
                  final notesAsync = ref.watch(patientAdminNotesProvider(widget.userId));
                  if (notesAsync.hasError && !notesAsync.hasValue) {
                    return Text('Error: ${notesAsync.error}');
                  }
                  if (!notesAsync.hasValue && notesAsync.isLoading) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AdminColors.primary,
                      ),
                    );
                  }
                  final docs = notesAsync.value ?? const [];
                  if (docs.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8.0),
                      child: Text('No private clinical notes recorded yet.'),
                    );
                  }
                  return Column(
                    children: docs.map((data) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AdminColors.peachSurface.withValues(
                            alpha: 0.5,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AdminColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  data['authorName'] ?? 'Dietitian',
                                  style: AppTypography.caption(
                                    fontWeight: FontWeight.bold,
                                    color: AdminColors.primary,
                                  ),
                                ),
                                const Icon(
                                  Icons.lock_outline,
                                  size: 14,
                                  color: AdminColors.textSecondary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              data['noteText'] ?? '',
                              style: AppTypography.bodyText(fontSize: 14),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 14),
              NourishTextField(
                label: 'Add Confidential Clinical Observation',
                hint:
                    'Record observations on digestion, electrolyte balance, or blood pressure targets...',
                controller: _adminNoteController,
                minLines: 2,
                maxLines: 4,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: _saveAdminNote,
                  icon: const Icon(Icons.lock_rounded, size: 15),
                  label: const Text('Save Confidential Note'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAuditJourneySection(
    UserModel p,
    AsyncValue<dynamic> streakAsync,
  ) {
    final staff = ref.watch(currentUserModelProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Book a Call & Consultation Requests from Patient
        NourishCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AdminColors.peachSurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.phone_in_talk_rounded,
                      color: AdminColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Book a Call Requests & Assigned Timing',
                          style: AppTypography.serifHeading(fontSize: 20),
                        ),
                        Text(
                          'Review call requests from ${p.displayName} and assign their call date & time.',
                          style: AppTypography.caption(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Builder(
                builder: (context) {
                  final list = ref.watch(patientBookingsProvider(p.uid)).value ?? const <ConsultationBooking>[];
                  if (list.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No call bookings requested by this patient yet.',
                        style: TextStyle(color: AdminColors.textSecondary),
                      ),
                    );
                  }
                  return Column(
                    children: list.map((b) {
                      return _BookingReviewCard(
                        key: ValueKey(b.id),
                        booking: b,
                        patient: p,
                        staff: staff,
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => context.push('/care/logs?userId=${p.uid}'),
                  icon: const Icon(Icons.manage_history_rounded, size: 18),
                  label: const Text('Open Full Timestamped Activity Audit Log'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildClinicalIntakeApprovalCard(UserModel p) {
    final adminUser = ref.read(currentUserModelProvider).value;
    final livePatient = ref.watch(patientUserModelProvider(p.uid)).value ?? p;
    final intakeMap = ref.watch(patientIntakeMapProvider(p.uid)).value;

    final hasPending = intakeMap?['hasPendingApproval'] == true ||
        livePatient.hasPendingApproval;
    if (!hasPending) return const SizedBox.shrink();

    final pendingChanges = intakeMap?['pendingChanges'] != null
        ? Map<String, dynamic>.from(intakeMap!['pendingChanges'] as Map)
        : null;

    return NourishCard(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      backgroundColor: const Color(0xFFFFFBEB),
      borderColor: const Color(0xFFF59E0B),
      borderWidth: 2.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.pending_actions_rounded,
                    color: Color(0xFFD97706),
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Clinical Health Intake & Biometrics',
                    style: AppTypography.title(fontSize: 18),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'APPROVAL REQUIRED',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (pendingChanges != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Requested Changes by Patient for Dietitian Review:',
                    style: AppTypography.title(
                      fontSize: 14,
                      color: const Color(0xFF92400E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      if (pendingChanges['weightKg'] != null)
                        _buildChangeChip(
                          'Weight',
                          intakeMap?['weightKg'] != null
                              ? '${intakeMap!["weightKg"]} kg'
                              : 'Not provided',
                          '${pendingChanges["weightKg"]} kg',
                        ),
                      if (pendingChanges['primaryGoal'] != null)
                        _buildChangeChip(
                          'Goal',
                          intakeMap?['primaryGoal']?.toString() ?? 'Not provided',
                          '${pendingChanges["primaryGoal"]}',
                        ),
                      if (pendingChanges['breakfastTime'] != null)
                        _buildChangeChip(
                          'Breakfast Time',
                          intakeMap?['breakfastTime']?.toString() ?? 'Not provided',
                          '${pendingChanges["breakfastTime"]}',
                        ),
                      if (pendingChanges['lunchTime'] != null)
                        _buildChangeChip(
                          'Lunch Time',
                          intakeMap?['lunchTime']?.toString() ?? 'Not provided',
                          '${pendingChanges["lunchTime"]}',
                        ),
                      if (pendingChanges['dinnerTime'] != null)
                        _buildChangeChip(
                          'Dinner Time',
                          intakeMap?['dinnerTime']?.toString() ?? 'Not provided',
                          '${pendingChanges["dinnerTime"]}',
                        ),
                    ],
                  ),
                  if (pendingChanges['allergies'] != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Allergies: ${pendingChanges["allergies"] is List ? (pendingChanges["allergies"] as List).join(", ") : pendingChanges["allergies"]}',
                      style: AppTypography.caption(fontSize: 13),
                    ),
                  ],
                  if (pendingChanges['medicalConditions'] != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Medical Conditions: ${pendingChanges["medicalConditions"] is List ? (pendingChanges["medicalConditions"] as List).join(", ") : pendingChanges["medicalConditions"]}',
                      style: AppTypography.caption(fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    ),
                    icon: const Icon(Icons.help_outline_rounded, size: 18),
                    label: const Text('Request Clarification'),
                    onPressed: () {
                      final outerMessenger = ScaffoldMessenger.of(context);
                      _clarificationController.text =
                          'Please clarify your updated weight/schedule before we approve the clinical plan.';
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Request Information from Patient'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(
                                controller: _clarificationController,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  labelText: 'Note for Patient',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              onPressed: () async {
                                final note = _clarificationController.text.trim();
                                if (note.isNotEmpty) {
                                  await ref
                                      .read(clinicalIntakeProvider.notifier)
                                      .requestIntakeRevision(
                                        p.uid,
                                        reason: note,
                                        adminName: adminUser?.displayName,
                                      );
                                }
                                if (ctx.mounted) Navigator.of(ctx).pop();
                                if (mounted) {
                                  outerMessenger.showSnackBar(
                                    const SnackBar(
                                      content: Text('Clarification note saved and sent to patient.'),
                                    ),
                                  );
                                }
                              },
                              child: const Text('Send'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                    label: const Text('Approve Clinical Intake'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.success,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 44),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final router = GoRouter.of(context);
                      final ok = await ref
                          .read(clinicalIntakeProvider.notifier)
                          .approvePatientIntake(
                            p.uid,
                            adminName: adminUser?.displayName ?? 'Dietitian',
                          );
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'Clinical intake approved for ${p.displayName}.'
                                : 'Approval updated.',
                          ),
                          action: !p.hasActivePlan
                              ? SnackBarAction(
                                  label: 'BUILD PLAN',
                                  textColor: Colors.white,
                                  onPressed: () => router.push(
                                    '/care/users/${p.uid}/plan?name=${Uri.encodeComponent(p.displayName)}',
                                  ),
                                )
                              : null,
                          backgroundColor: AdminColors.success,
                        ),
                      );
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),
          ] else ...[
            // Display active intake details
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _buildActiveBadge(
                  'BMI',
                  intakeMap?["bmi"] != null
                      ? '${intakeMap!["bmi"]}'
                      : 'Not provided',
                  Icons.monitor_weight_outlined,
                ),
                _buildActiveBadge(
                  'Weight',
                  intakeMap?["weightKg"] != null
                      ? '${intakeMap!["weightKg"]} kg'
                      : 'Not provided',
                  Icons.accessibility_new_rounded,
                ),
                _buildActiveBadge(
                  'Primary Goal',
                  (intakeMap?["primaryGoal"] as String?)?.trim().isNotEmpty ==
                          true
                      ? '${intakeMap!["primaryGoal"]}'
                      : 'Not specified',
                  Icons.track_changes_rounded,
                ),
                _buildActiveBadge(
                  'Diet Preference',
                  (intakeMap?["dietPreference"] as String?)
                              ?.trim()
                              .isNotEmpty ==
                          true
                      ? '${intakeMap!["dietPreference"]}'
                      : 'Not specified',
                  Icons.restaurant_rounded,
                ),
                _buildActiveBadge(
                  'Meal Schedule',
                  (intakeMap?["breakfastTime"] != null ||
                          intakeMap?["lunchTime"] != null ||
                          intakeMap?["dinnerTime"] != null)
                      ? '${intakeMap?["breakfastTime"] ?? "--"} / ${intakeMap?["lunchTime"] ?? "--"} / ${intakeMap?["dinnerTime"] ?? "--"}'
                      : 'Not set',
                  Icons.access_time_rounded,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChangeChip(String label, String oldVal, String newVal) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Text(
        '$label: $oldVal -> $newVal',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Color(0xFF92400E),
        ),
      ),
    );
  }

  Widget _buildActiveBadge(String label, String val, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AdminColors.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AdminColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AdminColors.primary),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          Text(
            val,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildIntakeSection(
    UserModel p,
    AsyncValue<List<QuestionnaireSubmission>> submissionsAsync, [
    AsyncValue<Map<String, MealLogModel>>? mealLogsAsync,
    AsyncValue<WaterLog?>? waterAsync,
    AsyncValue<StepLog?>? stepsAsync,
    AsyncValue<List<WeightLog>>? weightLogsAsync,
  ]) {
    final subs = submissionsAsync.value ?? [];
    final allPlans = ref.watch(userAllPlansProvider(widget.userId)).value ?? [];
    final activePlan = allPlans.where((pl) => pl.isPublished).firstOrNull;
    final allRecentLogs =
        ref.watch(scopedRecentDailyLogsProvider).value ?? const <DailyLogSummary>[];
    final patientDailyLogs =
        allRecentLogs.where((l) => l.userId == p.uid).toList();
    final bglLogs = ref.watch(patientBglLogsProvider(widget.userId)).value ?? const <BglLog>[];
    final sleepLog = ref.watch(patientTodaySleepProvider(widget.userId)).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildClinicalIntakeApprovalCard(p),
        PatientAnalyticsInsightsCard(
          patient: p,
          activePlan: activePlan,
          todayMealLogs: mealLogsAsync?.value ?? const {},
          recentDailyLogs: patientDailyLogs,
          todayWater: waterAsync?.value,
          todaySteps: stepsAsync?.value,
          todaySleep: sleepLog,
          weightLogs: weightLogsAsync?.value ?? const [],
          targetWeightKg: _targetWeight ?? 0,
          bglLogs: bglLogs,
          onOpenPatientLogs: () =>
              AdminPatientDatewiseLogsDialog.show(context, patient: p),
          onOpenDietEditor: () => context.push(
            '/admin/plan-editor/${p.uid}?name=${Uri.encodeComponent(p.displayName)}',
          ),
          onLogVitalsOrData: () => AdminLogPatientDataDialog.show(
            context,
            patient: p,
          ),
        ),
        const SizedBox(height: 16),
        // 1. Live Mobile App Telemetry & Daily Adherence (Real-time synchronization from patient device)
        _buildLiveAppTelemetryCard(
          p,
          mealLogsAsync,
          waterAsync,
          stepsAsync,
          weightLogsAsync,
          activePlan,
        ),
        const SizedBox(height: 16),

        // 1B. Prescribed Combos vs Daily Patient Meal Tracking (Separate layers)
        _buildPrescribedVsDailyTrackingCard(p, activePlan),
        const SizedBox(height: 16),

        // 2. Exact Clinical Health Intake (10 Structured Sections, No Fake Defaults)
        Builder(
          builder: (context) {
            final livePatient =
                ref.watch(patientUserModelProvider(p.uid)).value ?? p;
            final liveIntakeMap =
                ref.watch(patientIntakeMapProvider(p.uid)).value ??
                livePatient.clinicalIntake ??
                _intakeData;
            final adminUser = ref.read(currentUserModelProvider).value;
            return ClinicalIntakeSummaryPanel(
              patient: livePatient,
              intakeMap: liveIntakeMap,
              latestSleep: sleepLog,
              bglLogs: bglLogs,
              questionnaireSubmissionsCount: subs.length,
              onReassignQuestionnaire: adminUser == null
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await ref
                          .read(questionnaireControllerProvider.notifier)
                          .assignToUser(
                            questionnaireId: 'intake_v1',
                            userId: widget.userId,
                            adminId: adminUser.uid,
                          );
                      if (mounted) {
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Re-assigned intake questionnaire to patient.',
                            ),
                            backgroundColor: AdminColors.primary,
                          ),
                        );
                      }
                    },
            );
          },
        ),
        if (subs.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Additional Clinical Questionnaire Submissions',
            style: AppTypography.serifHeading(fontSize: 20),
          ),
          const SizedBox(height: 10),
          ...subs.map((sub) => _buildSubmissionCard(sub)),
        ],
      ],
    );
  }

  Widget _buildPrescribedVsDailyTrackingCard(
    UserModel p,
    DietPlanModel? activePlan,
  ) {
    final mealHistoryAsync = ref.watch(patientMealHistoryProvider(p.uid));
    final dailySummary = ref.watch(patientTodayDailySummaryProvider(p.uid)).value;
    final goalSettings = ref.watch(patientSelfGoalSettingsProvider(p.uid)).value;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AdminColors.border),
        boxShadow: AdminColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AdminColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.fact_check_rounded,
                      color: AdminColors.primary,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Prescribed Meal Combos vs Daily Patient Activity',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AdminColors.textMain,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activePlan == null || activePlan.meals.isEmpty
                            ? 'Regimen assignment & adherence tracking for ${p.displayName}'
                            : '${activePlan.title} • ${activePlan.durationDays}-Day Regimen (${activePlan.effectiveStartDate}${activePlan.effectiveEndDate != null ? ' to ${activePlan.effectiveEndDate}' : ''})',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AdminColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: () => context.push(
                  '/admin/plan-editor/${p.uid}?name=${Uri.encodeComponent(p.displayName)}',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                ),
                icon: Icon(
                  activePlan == null
                      ? Icons.add_circle_outline_rounded
                      : Icons.edit_note_rounded,
                  size: 17,
                ),
                label: Text(
                  activePlan == null ? 'Assign Plan' : 'Edit Assigned Plan',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (activePlan == null || activePlan.meals.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AdminColors.primary.withValues(alpha: 0.045),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AdminColors.primary.withValues(alpha: 0.18),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.restaurant_menu_rounded,
                    size: 18,
                    color: AdminColors.primary,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No active diet plan assigned yet. Click "Assign Plan" to prescribe Breakfast, Lunch & Dinner combos.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AdminColors.textMain,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: activePlan.meals.map((m) {
                return Container(
                  width: 280,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AdminColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AdminColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AdminColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              m.mealType.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AdminColors.primary,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            m.time,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AdminColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        m.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: AdminColors.textMain,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        m.portion,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AdminColors.textSecondary,
                        ),
                      ),
                      if ((m.effectiveCalories ?? 0) > 0) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AdminColors.card,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AdminColors.borderLight),
                          ),
                          child: Text(
                            '${m.effectiveCalories} kcal • P ${(m.effectiveProtein ?? 0).toStringAsFixed(1)}g  C ${(m.effectiveCarbs ?? 0).toStringAsFixed(1)}g  F ${(m.effectiveFats ?? 0).toStringAsFixed(1)}g',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AdminColors.textMain,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AdminColors.borderLight),
          const SizedBox(height: 14),
          Builder(
            builder: (context) {
              final logs = (mealHistoryAsync.value ?? const <MealLogModel>[])
                  .where((l) => !l.mealId.startsWith('diary_'))
                  .toList();
              final completedCount = logs.where((l) => l.isCompleted).length;
              final adherencePct = logs.isEmpty
                  ? 0
                  : ((completedCount / logs.length) * 100).round();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (dailySummary != null || goalSettings != null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFF10B981).withValues(alpha: 0.35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.sync_rounded,
                                size: 16,
                                color: Color(0xFF047857),
                              ),
                              const SizedBox(width: 6),
                              const Expanded(
                                child: Text(
                                  'Live Patient Self Food Log & Nutrient Goals (Today)',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF065F46),
                                  ),
                                ),
                              ),
                              if (goalSettings?['goalLabel'] != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF10B981)
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${goalSettings!['goalLabel']}',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF047857),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (dailySummary != null)
                            Text(
                              'Logged Today: ${(dailySummary['totalCalories'] as num?)?.toInt() ?? 0} kcal • P ${(dailySummary['totalProtein'] as num?)?.toStringAsFixed(1) ?? '0.0'}g • C ${(dailySummary['totalCarbs'] as num?)?.toStringAsFixed(1) ?? '0.0'}g • F ${(dailySummary['totalFats'] as num?)?.toStringAsFixed(1) ?? '0.0'}g',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AdminColors.textMain,
                              ),
                            ),
                          if (goalSettings != null &&
                              goalSettings['targetCalories'] != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              'Patient Target (${goalSettings['contextSummary'] ?? 'Auto'}): ${goalSettings['targetCalories']} kcal • P ${goalSettings['targetProtein']}g • C ${goalSettings['targetCarbs']}g • F ${goalSettings['targetFats']}g',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AdminColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Daily Patient Meal Tracking (${logs.length} logs)',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: AdminColors.textMain,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: adherencePct >= 70
                              ? const Color(0xFFECFDF5)
                              : AdminColors.background,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: adherencePct >= 70
                                ? const Color(0xFFA7F3D0)
                                : AdminColors.border,
                          ),
                        ),
                        child: Text(
                          'Adherence: $adherencePct%',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: adherencePct >= 70
                                ? const Color(0xFF047857)
                                : AdminColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (logs.isEmpty)
                    const Text(
                      'No daily meal activity logged by the patient yet.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AdminColors.textSecondary,
                      ),
                    )
                  else
                    ...logs.take(10).map((log) {
                      final statusColor = log.isSkipped
                          ? const Color(0xFFDC2626)
                          : log.isPartial
                              ? const Color(0xFFD97706)
                              : const Color(0xFF059669);
                      final statusLabel = log.isSkipped
                          ? 'SKIPPED'
                          : log.isPartial
                              ? 'PARTIAL'
                              : 'COMPLETED';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AdminColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AdminColors.borderLight),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                statusLabel,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: statusColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${log.localDate} • ${log.mealName}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12.5,
                                      color: AdminColors.textMain,
                                    ),
                                  ),
                                  if ((log.actualQuantity ?? '').isNotEmpty)
                                    Text(
                                      'Actual eaten: ${log.actualQuantity}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  if ((log.skipReason ?? '').isNotEmpty)
                                    Text(
                                      'Skip reason: ${log.skipReason}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFF991B1B),
                                      ),
                                    ),
                                  if ((log.patientNote ?? '').isNotEmpty)
                                    Text(
                                      'Patient feedback: ${log.patientNote}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AdminColors.textSecondary,
                                      ),
                                    ),
                                  if ((log.dietitianFeedback ?? '').isNotEmpty)
                                    Text(
                                      'Clinician feedback: ${log.dietitianFeedback}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AdminColors.primary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  _promptDietitianFeedback(p.uid, log),
                              child: Text(
                                (log.dietitianFeedback ?? '').isEmpty
                                    ? 'Reply'
                                    : 'Edit Note',
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _promptDietitianFeedback(String userId, MealLogModel log) async {
    final ctrl = TextEditingController(text: log.dietitianFeedback ?? '');
    final String? submitted;
    try {
      submitted = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Feedback for ${log.localDate} (${log.mealId})'),
          content: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Clinician Feedback',
              hintText: 'Add encouraging or corrective note for the patient...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
              child: const Text('Save Feedback'),
            ),
          ],
        ),
      );
    } finally {
      ctrl.dispose();
    }
    if (submitted == null || !mounted) return;
    final reviewerUid = ref.read(authStateProvider).value?.uid ?? 'admin';
    await ref.read(mealRepositoryProvider).reviewMealEntry(
          userId: userId,
          mealLogId: log.id,
          feedback: submitted,
          reviewerUid: reviewerUid,
        );
  }

  Widget _buildLiveAppTelemetryCard(
    UserModel p, [
    AsyncValue<Map<String, MealLogModel>>? mealLogsAsync,
    AsyncValue<WaterLog?>? waterAsync,
    AsyncValue<StepLog?>? stepsAsync,
    AsyncValue<List<WeightLog>>? weightLogsAsync,
    DietPlanModel? activePlan,
  ]) {
    final mealMap = mealLogsAsync?.value ?? {};

    final waterLog = waterAsync?.value;
    final int waterGlasses = waterLog?.glasses ?? _waterGlasses;
    final int targetGlasses = waterLog?.targetGlasses ?? _targetWaterGlasses;
    final double waterLiters = waterGlasses * 0.25;
    final double targetWaterLiters = targetGlasses * 0.25;
    final double waterProgress =
        (targetGlasses > 0 ? waterGlasses / targetGlasses : 0.0).clamp(0.0, 1.0);

    final stepLog = stepsAsync?.value;
    final int steps = stepLog?.steps ?? 0;
    final int goalSteps =
        stepLog?.goalSteps ?? (int.tryParse(_goalStepsController.text) ?? 6000);
    final double stepProgress =
        (steps / (goalSteps > 0 ? goalSteps : 6000)).clamp(0.0, 1.0);

    final weightLogs = weightLogsAsync?.value ?? [];
    final double currentKg =
        weightLogs.isNotEmpty ? weightLogs.first.weightKg : (_currentWeight ?? 0);
    final double targetKg =
        weightLogs.isNotEmpty && weightLogs.first.targetWeightKg != null
            ? weightLogs.first.targetWeightKg!
            : (_targetWeight ?? 0);
    final double weightProgress = (currentKg > 0 && targetKg > 0)
        ? (weightLogs.length >= 2 &&
                (weightLogs.last.weightKg - targetKg).abs() > 0.1
            ? ((weightLogs.last.weightKg - currentKg).abs() /
                    (weightLogs.last.weightKg - targetKg).abs())
                .clamp(0.0, 1.0)
            : (currentKg == targetKg ? 1.0 : 0.0))
        : 0.0;

    // Build real meal telemetry strictly from published plan or today's actual logs
    final List<({String type, String desc, bool done, String status})>
        mealRows = [];
    if (activePlan != null && activePlan.meals.isNotEmpty) {
      for (final meal in activePlan.meals) {
        final key = meal.mealType.toLowerCase();
        final matched = mealMap.values
            .where(
              (m) =>
                  m.mealId.toLowerCase() == meal.mealId.toLowerCase() ||
                  m.mealId.toLowerCase() == key ||
                  m.mealId.toLowerCase().contains(key),
            )
            .firstOrNull;
        final isDone = matched != null && matched.completed;
        final timeSuffix = matched?.completedAt != null
            ? DateFormat('h:mm a').format(matched!.completedAt!)
            : meal.time;
        mealRows.add((
          type: MealCategories.label(meal.mealType),
          desc: '${meal.name} ($timeSuffix)',
          done: isDone,
          status: isDone ? 'Logged' : 'Scheduled',
        ));
      }
    } else if (mealMap.isNotEmpty) {
      for (final entry in mealMap.values) {
        final timeSuffix = entry.completedAt != null
            ? DateFormat('h:mm a').format(entry.completedAt!)
            : 'Today';
        mealRows.add((
          type: MealCategories.label(entry.mealId),
          desc: '${entry.mealName} ($timeSuffix)',
          done: entry.completed,
          status: entry.completed ? 'Logged' : entry.status.toUpperCase(),
        ));
      }
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border),
        boxShadow: AdminColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AdminColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.phone_android_rounded,
                      color: AdminColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Live Patient App Telemetry',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AdminColors.textMain,
                        ),
                      ),
                      Text(
                        'Synchronized in real-time from ${p.displayName}\'s mobile app',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AdminColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF86EFAC)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 7, color: Color(0xFF16A34A)),
                    SizedBox(width: 5),
                    Text(
                      'Live Cloud Synced',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = constraints.maxWidth < 750;
              final mealCard = Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AdminColors.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AdminColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AdminColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.restaurant_rounded,
                            size: 15,
                            color: AdminColors.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Today\'s Meals Logged',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.textMain,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${mealRows.where((r) => r.done).length}/${mealRows.length}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (mealRows.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AdminColors.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AdminColors.borderLight),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 18,
                              color: AdminColors.primary,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'No meals prescribed or logged for today yet.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AdminColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...mealRows.asMap().entries.map((e) {
                        final row = e.value;
                        return Container(
                          margin: EdgeInsets.only(
                            bottom: e.key < mealRows.length - 1 ? 8 : 0,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: AdminColors.card,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AdminColors.borderLight),
                          ),
                          child: _buildTelemetryMealRow(
                            row.type,
                            row.desc,
                            row.done,
                            row.status,
                          ),
                        );
                      }),
                  ],
                ),
              );

              final metricsCard = Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AdminColors.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AdminColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0E7490).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.monitor_heart_rounded,
                            size: 15,
                            color: Color(0xFF0E7490),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Daily Adherence & Activity',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.textMain,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildTelemetryProgressRow(
                      'Hydration',
                      '${waterLiters.toStringAsFixed(1)} L / ${targetWaterLiters.toStringAsFixed(1)} L (${(waterProgress * 100).toInt()}%)',
                      waterProgress,
                      const Color(0xFF0E7490),
                    ),
                    const SizedBox(height: 10),
                    _buildTelemetryProgressRow(
                      'Daily Steps',
                      '$steps / $goalSteps steps (${(stepProgress * 100).toInt()}%)',
                      stepProgress,
                      AdminColors.primary,
                    ),
                    const SizedBox(height: 10),
                    _buildTelemetryProgressRow(
                      'Weight Goal',
                      '${currentKg.toStringAsFixed(1)} kg (Target: ${targetKg.toStringAsFixed(1)} kg)',
                      weightProgress,
                      const Color(0xFFB45309),
                    ),
                  ],
                ),
              );

              if (isMobile) {
                return Column(
                  children: [
                    mealCard,
                    const SizedBox(height: 12),
                    metricsCard,
                  ],
                );
              }

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 5, child: mealCard),
                    const SizedBox(width: 14),
                    Expanded(flex: 5, child: metricsCard),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetryMealRow(String type, String desc, bool isDone, String status) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: isDone ? const Color(0xFF16A34A) : const Color(0xFF94A3B8),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$type: ',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
        ),
        Expanded(
          child: Text(
            desc,
            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: isDone ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            status,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isDone ? const Color(0xFF15803D) : const Color(0xFF64748B),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTelemetryProgressRow(
    String title,
    String val,
    double pct,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AdminColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AdminColors.textSecondary,
                  ),
                ),
              ),
              Text(
                val,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AdminColors.textMain,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: pct,
              backgroundColor: color.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmissionCard(QuestionnaireSubmission sub) {
    final isReviewed = sub.status == 'reviewed';
    final isPending = sub.status == 'submitted';

    return NourishCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Chip(
                label: Text(
                  sub.status.toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isReviewed ? AdminColors.primary : AdminColors.textMain,
                    fontSize: 12,
                  ),
                ),
                backgroundColor: isReviewed ? AdminColors.peachSurface : const Color(0xFFF6ECE3),
              ),
              if (sub.submittedAt != null)
                Text(
                  'Submitted: ${DateFormat("MMM d, yyyy • h:mm a").format(sub.submittedAt!)}',
                  style: AppTypography.caption(fontSize: 13),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Intake Answers (v${sub.questionnaireVersion}):',
            style: AppTypography.title(fontSize: 16),
          ),
          const SizedBox(height: 8),
          ...sub.responses.entries.map((entry) {
            final resp = entry.value;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      resp.label,
                      style: AppTypography.caption(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AdminColors.textMain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: Text(
                      resp.value is List ? (resp.value as List).join(', ') : resp.value.toString(),
                      style: AppTypography.bodyText(fontSize: 15),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (isPending || !isReviewed) ...[
                OutlinedButton.icon(
                  icon: const Icon(
                    Icons.help_outline,
                    color: AdminColors.primary,
                  ),
                  label: const Text('Request Clarification'),
                  onPressed: () => _showClarificationDialog(sub),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  icon: const Icon(
                    Icons.check,
                    color: Colors.white,
                  ),
                  label: const Text('Mark as Reviewed'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminColors.primary,
                  ),
                  onPressed: () => _reviewSubmission(sub, 'reviewed'),
                ),
              ] else ...[
                const Icon(
                  Icons.check_circle,
                  color: AdminColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Text(
                  'Reviewed by Dietitian',
                  style: AppTypography.caption(
                    color: AdminColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDiagnosticsSection(UserModel p) {
    final staff = ref.read(currentUserModelProvider).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Diagnostic Reports & Lab Submissions',
                  style: AppTypography.serifHeading(fontSize: 22),
                ),
                const SizedBox(height: 4),
                Text(
                  'Secure blood chemistry, prescriptions, and lab uploads stored in Firebase Storage.',
                  style: AppTypography.caption(fontSize: 14),
                ),
              ],
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.upload_file_rounded, size: 16),
              label: const Text('Upload Lab Report (PDF/Image)'),
              onPressed: () async {
                final picked = await FilePicker.pickFile(
                  type: FileType.custom,
                  allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
                );
                if (picked == null) return;
                final Uint8List bytes = await picked.readAsBytes();
                final lower = picked.name.toLowerCase();
                final mimeType = lower.endsWith('.pdf')
                    ? 'application/pdf'
                    : (lower.endsWith('.png') ? 'image/png' : 'image/jpeg');
                try {
                  String url = '';
                  String storagePath =
                      'users/${p.uid}/reports/${DateTime.now().millisecondsSinceEpoch}_${picked.name}';
                  if (FirebaseConfig.canUseCloudStorage) {
                    try {
                      final refStorage =
                          FirebaseStorage.instance.ref().child(storagePath);
                      await refStorage.putData(
                        bytes,
                        SettableMetadata(contentType: mimeType),
                      );
                      url = await refStorage.getDownloadURL();
                    } catch (_) {
                      if (bytes.length <= 600 * 1024) {
                        storagePath = 'inline_firestore';
                        url = 'data:$mimeType;base64,${base64Encode(bytes)}';
                      } else {
                        rethrow;
                      }
                    }
                  } else if (bytes.length <= 600 * 1024) {
                    storagePath = 'inline_firestore';
                    url = 'data:$mimeType;base64,${base64Encode(bytes)}';
                  } else {
                    throw Exception(
                      'File exceeds 600 KB inline limit while Cloud Storage is disabled.',
                    );
                  }
                  await ref
                      .read(healthTrackerRepositoryProvider)
                      .createMedicalReport(
                        MedicalReportItem(
                          id: '',
                          userId: p.uid,
                          title: picked.name,
                          category: 'Lab Report',
                          fileName: picked.name,
                          fileUrl: url,
                          storagePath: storagePath,
                          uploadedBy: staff?.uid ?? '',
                          uploadedByName: staff?.displayName ?? 'Clinical Staff',
                          patientName: p.displayName,
                          status: 'Reviewed',
                          createdAt: DateTime.now(),
                        ),
                      );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('Uploaded ${picked.name} securely.')),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Upload error: $e')),
                    );
                  }
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        NourishCard(
          padding: const EdgeInsets.all(20),
          child: Builder(
            builder: (context) {
              final reportsAsync =
                  ref.watch(patientMedicalReportsProvider(p.uid));
              if (reportsAsync.hasError) {
                return Text(
                  'Unable to load medical reports: ${reportsAsync.error}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFFDC2626),
                  ),
                );
              }
              final reports = reportsAsync.value ?? const <MedicalReportItem>[];
              if (reports.isEmpty) {
                return Text(
                  'No medical reports uploaded for ${p.displayName} yet.',
                  style: AppTypography.caption(fontSize: 13.5),
                );
              }
              return Column(
                children: reports.map((r) {
                  final dateText =
                      DateFormat('MMM d, yyyy').format(r.createdAt);
                  final isImage = r.fileName.toLowerCase().endsWith('.jpg') ||
                      r.fileName.toLowerCase().endsWith('.jpeg') ||
                      r.fileName.toLowerCase().endsWith('.png') ||
                      r.fileUrl.startsWith('data:image/');
                  final canDelete =
                      (staff?.isStaff ?? false) || r.uploadedBy == staff?.uid;
                    final uploaderLabel =
                        (r.uploadedByName?.trim().isNotEmpty == true)
                            ? r.uploadedByName!.trim()
                            : (r.uploadedBy == p.uid
                                  ? p.displayName
                                  : (r.uploadedBy.isNotEmpty
                                        ? r.uploadedBy
                                        : 'Patient'));
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        isImage
                            ? Icons.image_outlined
                            : Icons.picture_as_pdf_rounded,
                        color: AdminColors.primary,
                      ),
                      title: Text(r.title,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        '${r.category} • ${r.fileName} • Uploaded by $uploaderLabel • $dateText',
                      ),
                    trailing: Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _showAdminReportViewer(context, r),
                          icon: const Icon(Icons.visibility_outlined, size: 15),
                          label: const Text('View File'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(r.status,
                              style: const TextStyle(fontSize: 11)),
                          backgroundColor: r.status == 'Reviewed'
                              ? AdminColors.successLight
                              : AdminColors.amberLight,
                        ),
                        if (r.status != 'Reviewed')
                          TextButton(
                            onPressed: () => ref
                                .read(healthTrackerRepositoryProvider)
                                .reviewMedicalReport(
                                  reportId: r.id,
                                  status: 'Reviewed',
                                ),
                            child: const Text('Mark Reviewed'),
                          ),
                        if (canDelete)
                          IconButton(
                            tooltip: 'Delete Report',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Color(0xFFDC2626),
                              size: 20,
                            ),
                            onPressed: () => _confirmAndDeleteAdminReport(
                              context,
                              p,
                              r,
                              isAuthorized: canDelete,
                            ),
                          ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showAdminReportViewer(BuildContext context, MedicalReportItem report) {
    final lower = report.fileName.toLowerCase();
    final isImage = lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        report.fileUrl.startsWith('data:image/');
    Uint8List? inlineBytes;
    if (report.fileUrl.startsWith('data:') &&
        report.fileUrl.contains('base64,')) {
      try {
        final b64 = report.fileUrl.split('base64,').last;
        inlineBytes = base64Decode(b64);
      } catch (_) {}
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(report.title),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${report.category} • ${report.fileName} • Status: ${report.status}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AdminColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                if (isImage && inlineBytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      inlineBytes,
                      fit: BoxFit.contain,
                    ),
                  )
                else if (isImage && report.fileUrl.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      report.fileUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Text(
                        'Unable to load image preview. Open the file link below.',
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AdminColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AdminColors.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Document URL / Attachment:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          report.fileUrl.isNotEmpty
                              ? (report.fileUrl.startsWith('data:')
                                    ? 'Embedded PDF attachment (${report.fileName}) ready for clinical review.'
                                    : report.fileUrl)
                              : 'No file URL available.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AdminColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          if (report.status != 'Reviewed')
            ElevatedButton.icon(
              onPressed: () async {
                await ref
                    .read(healthTrackerRepositoryProvider)
                    .reviewMedicalReport(
                      reportId: report.id,
                      status: 'Reviewed',
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              icon: const Icon(Icons.check_circle_outline, size: 16),
              label: const Text('Mark Reviewed'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildWaterTrackerBox() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F7FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF90CAF9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.water_drop_rounded,
                color: Color(0xFF1976D2),
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Water Intake',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF0D47A1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Current: $_waterGlasses / $_targetWaterGlasses glasses',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.remove_circle_outline_rounded,
                  color: Color(0xFF1976D2),
                ),
                onPressed: () {
                  if (_waterGlasses > 0) {
                    setState(() => _waterGlasses--);
                  }
                },
              ),
              Text(
                '$_waterGlasses',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.add_circle_outline_rounded,
                  color: Color(0xFF1976D2),
                ),
                onPressed: () {
                  if (_waterGlasses < 30) {
                    setState(() => _waterGlasses++);
                  }
                },
              ),
              const Spacer(),
              TextButton(
                onPressed: () => setState(() => _waterGlasses = 8),
                child: const Text('Reset to 8'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: _isSavingWater
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded, size: 16),
              label: const Text('Save Water'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1976D2),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _isSavingWater ? null : _saveWaterLog,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightTrackerBox() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFBF4E8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFCC80)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.monitor_weight_outlined,
                color: Color(0xFFE65100),
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Weight & Goal',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFFE65100),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _weightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              labelText: 'Current Weight (kg)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _targetWeightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              labelText: 'Target Goal (kg)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: _isSavingWeight
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded, size: 16),
              label: const Text('Save Weight'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE65100),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _isSavingWeight ? null : _saveWeightLog,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepsTrackerBox() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E5F5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCE93D8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.directions_walk_rounded,
                color: Color(0xFF7B1FA2),
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Step Tracker',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF4A148C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _stepsController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              labelText: 'Steps Logged Today',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _goalStepsController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              labelText: 'Target Steps Goal',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: _isSavingSteps
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded, size: 16),
              label: const Text('Save Steps Goal'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7B1FA2),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _isSavingSteps ? null : _saveStepsLog,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminBglTrendCard(UserModel p) {
    final bglAsync = ref.watch(patientBglLogsProvider(p.uid));

    return NourishCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: Color(0xFFDC2626),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Blood Glucose (BGL) Bar Chart',
                      style: AppTypography.serifHeading(fontSize: 18),
                    ),
                    Text(
                      'Real-time patient glucose readings synced from mobile & web logs (Target: 70–140 mg/dL)',
                      style: AppTypography.caption(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Target 70–140 mg/dL',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          bglAsync.when(
            loading: () => const SizedBox(
              height: 190,
              child: Center(
                child: CircularProgressIndicator(color: AdminColors.primary),
              ),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Unable to load BGL history: $e',
                style: const TextStyle(color: Color(0xFFDC2626), fontSize: 13),
              ),
            ),
            data: (logs) {
              if (logs.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AdminColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdminColors.border),
                  ),
                  child: Text(
                    'No BGL readings logged yet for ${p.displayName}. Readings saved in the app or via Log Patient Data appear on this graph automatically.',
                    style: AppTypography.caption(fontSize: 13),
                  ),
                );
              }

              final sorted = List<BglLog>.from(logs)
                ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
              final chartLogs = sorted.length > 20
                  ? sorted.sublist(sorted.length - 20)
                  : sorted;
              final values = chartLogs.map((e) => e.levelMgDl).toList();
              final latest = chartLogs.last;
              final avg = values.reduce((a, b) => a + b) / values.length;
              final minVal = values.reduce(math.min);
              final maxVal = values.reduce(math.max);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _bglStatChip(
                        'Latest',
                        '${latest.levelMgDl.toStringAsFixed(0)} mg/dL (${latest.displayContext})',
                        const Color(0xFFDC2626),
                      ),
                      _bglStatChip(
                        'Average',
                        '${avg.toStringAsFixed(0)} mg/dL',
                        AdminColors.primary,
                      ),
                      _bglStatChip(
                        'Range',
                        '${minVal.toStringAsFixed(0)}–${maxVal.toStringAsFixed(0)} mg/dL',
                        const Color(0xFFD97706),
                      ),
                      _bglStatChip(
                        'Entries',
                        '${logs.length} total',
                        AdminColors.textSecondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 220,
                    child: CustomPaint(
                      painter: _AdminBglTrendPainter(chartLogs),
                      child: const SizedBox.expand(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        DateFormat('MMM d').format(chartLogs.first.timestamp),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AdminColors.textSecondary,
                        ),
                      ),
                      if (chartLogs.length >= 3)
                        Text(
                          DateFormat('MMM d').format(
                            chartLogs[chartLogs.length ~/ 2].timestamp,
                          ),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AdminColors.textSecondary,
                          ),
                        ),
                      Text(
                        DateFormat('MMM d').format(chartLogs.last.timestamp),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AdminColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: chartLogs.reversed.take(6).map((entry) {
                      final color = entry.levelMgDl > 180
                          ? const Color(0xFFDC2626)
                          : (entry.levelMgDl > 140
                              ? const Color(0xFFD97706)
                              : (entry.levelMgDl < 70
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF15803D)));
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: color.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Text(
                          '${entry.levelMgDl.toStringAsFixed(0)} mg/dL • ${entry.displayContext} • ${DateFormat('MMM d, h:mm a').format(entry.timestamp)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _bglStatChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Future<void> _confirmAndDeleteAdminReport(
    BuildContext context,
    UserModel patient,
    MedicalReportItem report, {
    required bool isAuthorized,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!isAuthorized) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Only authorized clinical staff can delete this report.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete Medical Report?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Permanently delete "${report.title}" for ${patient.displayName}? This removes the diagnostic file from both the patient app and clinical portal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.delete_outline_rounded, size: 17),
            label: const Text('Delete Report'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(healthTrackerRepositoryProvider).deleteMedicalReport(
            reportId: report.id,
            storagePath: report.storagePath,
          );
      ref.invalidate(patientMedicalReportsProvider(patient.uid));
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Deleted report "${report.title}".'),
            backgroundColor: AdminColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Failed to delete report: $e'),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  Widget _buildSelfFoodLogSection(UserModel p) {
    final logsAsync = ref.watch(_patientSelfDiaryLogsProvider(p.uid));

    return logsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(color: AdminColors.primary),
        ),
      ),
      error: (err, _) => NourishCard(
        padding: const EdgeInsets.all(20),
        child: Text(
          'Unable to load Self Food Log: $err',
          style: const TextStyle(color: Color(0xFFDC2626), fontSize: 13.5),
        ),
      ),
      data: (docsMap) {
        final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
        final allDates = <String>{todayStr, ...docsMap.keys}.toList()
          ..sort((a, b) => b.compareTo(a));
        if (!allDates.contains(_selectedSelfLogDateStr)) {
          _selectedSelfLogDateStr = allDates.first;
        }
        final activeDate = _selectedSelfLogDateStr;
        final dayData = docsMap[activeDate] ?? const <String, dynamic>{};
        final rawSlots = (dayData['selfDiarySlots'] as Map?)
                ?.cast<String, dynamic>() ??
            const <String, dynamic>{};

        final slotItems = <String, List<ComboFoodItem>>{};
        int dayKcal = 0;
        double dayProtein = 0;
        double dayCarbs = 0;
        double dayFats = 0;
        double dayFiber = 0;
        double dayIron = 0;
        double dayCalcium = 0;
        double dayVitC = 0;
        double dayPotassium = 0;
        double dayFolate = 0;
        int totalLoggedItems = 0;
        for (final slot in selfFoodDiarySlots) {
          final listRaw = rawSlots[slot.id];
          final items = <ComboFoodItem>[];
          if (listRaw is List) {
            for (final entry in listRaw) {
              if (entry is Map) {
                final item = ComboFoodItem.fromMap(
                  Map<String, dynamic>.from(entry),
                );
                items.add(item);
                totalLoggedItems++;
                dayKcal += item.calories;
                dayProtein += item.proteinGrams;
                dayCarbs += item.carbsGrams;
                dayFats += item.fatsGrams;
                dayFiber += item.fibreGrams;
                dayIron += item.ironMg;
                dayCalcium += item.calciumMg;
                dayVitC += item.vitaminCMg;
                dayPotassium += item.potassiumMg;
                dayFolate += item.folateMcg;
              }
            }
          }
          slotItems[slot.id] = items;
        }
        final storedMicros = dayData['micronutrients'] as Map? ?? const {};
        if (dayFiber == 0 && (dayData['totalFiber'] as num?) != null) {
          dayFiber = (dayData['totalFiber'] as num).toDouble();
        }
        if (dayIron == 0 && (storedMicros['ironMg'] as num?) != null) {
          dayIron = (storedMicros['ironMg'] as num).toDouble();
        }
        if (dayCalcium == 0 && (storedMicros['calciumMg'] as num?) != null) {
          dayCalcium = (storedMicros['calciumMg'] as num).toDouble();
        }
        if (dayVitC == 0 && (storedMicros['vitaminCMg'] as num?) != null) {
          dayVitC = (storedMicros['vitaminCMg'] as num).toDouble();
        }
        if (dayPotassium == 0 &&
            (storedMicros['potassiumMg'] as num?) != null) {
          dayPotassium = (storedMicros['potassiumMg'] as num).toDouble();
        }
        if (dayFolate == 0 && (storedMicros['folateMcg'] as num?) != null) {
          dayFolate = (storedMicros['folateMcg'] as num).toDouble();
        }
        final isVerifiedDay = dayData['adminVerified'] == true;
        final verifiedBy =
            (dayData['verifiedByAdminName'] as String? ?? '').trim();
        final verificationNote =
            (dayData['verificationNote'] as String? ?? '').trim();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NourishCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F4EA),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.restaurant_menu_rounded,
                          color: AdminColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Self Food Log (${p.displayName})',
                              style: AppTypography.serifHeading(fontSize: 18),
                            ),
                            Text(
                              'Patient-logged daily food diary synced live — dietitians can also log or adjust items per meal slot.',
                              style: AppTypography.caption(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final initial =
                              DateTime.tryParse(activeDate) ?? DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: DateTime(2024),
                            lastDate: DateTime.now().add(
                              const Duration(days: 30),
                            ),
                          );
                          if (picked != null && mounted) {
                            setState(() {
                              _selectedSelfLogDateStr =
                                  DateFormat('yyyy-MM-dd').format(picked);
                            });
                          }
                        },
                        icon: const Icon(
                          Icons.calendar_month_rounded,
                          size: 16,
                        ),
                        label: Text(activeDate == todayStr
                            ? 'Today ($activeDate)'
                            : activeDate),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: allDates.take(10).map((d) {
                        final isSel = d == activeDate;
                        final dSlots = docsMap[d]?['selfDiarySlots'];
                        final hasEntries = dSlots is Map &&
                            dSlots.values.any((v) => v is List && v.isNotEmpty);
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              d == todayStr
                                  ? 'Today'
                                  : DateFormat('MMM d').format(
                                      DateTime.tryParse(d) ?? DateTime.now(),
                                    ),
                            ),
                            selected: isSel,
                            avatar: hasEntries
                                ? const Icon(
                                    Icons.check_circle,
                                    size: 14,
                                    color: Color(0xFF16A34A),
                                  )
                                : null,
                            onSelected: (_) {
                              setState(() => _selectedSelfLogDateStr = d);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _bglStatChip(
                        'Calories',
                        '$dayKcal kcal',
                        AdminColors.primary,
                      ),
                      _bglStatChip(
                        'Protein',
                        '${dayProtein.toStringAsFixed(1)} g',
                        const Color(0xFF0284C7),
                      ),
                      _bglStatChip(
                        'Carbs',
                        '${dayCarbs.toStringAsFixed(1)} g',
                        const Color(0xFFD97706),
                      ),
                      _bglStatChip(
                        'Fats',
                        '${dayFats.toStringAsFixed(1)} g',
                        const Color(0xFF7C3AED),
                      ),
                      _bglStatChip(
                        'Fiber',
                        '${dayFiber.toStringAsFixed(1)} g',
                        const Color(0xFF059669),
                      ),
                      if (dayIron > 0)
                        _bglStatChip(
                          'Iron',
                          '${dayIron.toStringAsFixed(1)} mg',
                          const Color(0xFFB45309),
                        ),
                      if (dayCalcium > 0)
                        _bglStatChip(
                          'Calcium',
                          '${dayCalcium.round()} mg',
                          const Color(0xFF0284C7),
                        ),
                      if (dayVitC > 0)
                        _bglStatChip(
                          'Vitamin C',
                          '${dayVitC.toStringAsFixed(1)} mg',
                          const Color(0xFFEA580C),
                        ),
                      if (dayPotassium > 0)
                        _bglStatChip(
                          'Potassium',
                          '${dayPotassium.round()} mg',
                          const Color(0xFF7C3AED),
                        ),
                      if (dayFolate > 0)
                        _bglStatChip(
                          'Folate',
                          '${dayFolate.round()} mcg',
                          const Color(0xFF0D9488),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isVerifiedDay
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isVerifiedDay
                            ? const Color(0xFFA7F3D0)
                            : const Color(0xFFFDE68A),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isVerifiedDay
                              ? Icons.verified_rounded
                              : Icons.pending_actions_rounded,
                          size: 20,
                          color: isVerifiedDay
                              ? const Color(0xFF059669)
                              : const Color(0xFFD97706),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isVerifiedDay
                                    ? '1-Day Full Nutrients Verified${verifiedBy.isNotEmpty ? ' by $verifiedBy' : ''}'
                                    : totalLoggedItems > 0
                                        ? '$totalLoggedItems item(s) logged — Ready for Admin Verification'
                                        : 'No food items logged yet for $activeDate',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: isVerifiedDay
                                      ? const Color(0xFF065F46)
                                      : const Color(0xFF92400E),
                                ),
                              ),
                              if (verificationNote.isNotEmpty)
                                Text(
                                  'Note: $verificationNote',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF047857),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isVerifiedDay
                                ? const Color(0xFF059669)
                                : AdminColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          icon: Icon(
                            isVerifiedDay
                                ? Icons.edit_note_rounded
                                : Icons.verified_user_rounded,
                            size: 16,
                          ),
                          label: Text(
                            isVerifiedDay
                                ? 'Verified'
                                : "Verify Day's Log",
                          ),
                          onPressed: () => _verifySelfFoodDayDialog(
                            patient: p,
                            date: activeDate,
                            currentlyVerified: isVerifiedDay,
                            existingNote: verificationNote,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ...selfFoodDiarySlots.map((slot) {
              final items = slotItems[slot.id] ?? const <ComboFoodItem>[];
              final slotKcal = items.fold<int>(0, (s, i) => s + i.calories);
              final dummyCombo = FoodCombinationModel(
                id: 'diary_${slot.id}_$activeDate',
                comboNumber: 1,
                category: slot.id,
                title: slot.label,
                portion: 'Self Log',
                calories: 0,
                proteinGrams: 0,
                carbsGrams: 0,
                fatsGrams: 0,
                fibreGrams: 0,
                itemDetails: const [],
                clinicalTip: '',
                imageAsset: 'assets/images/rice_dal.jpg',
                tags: const [],
              );

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: NourishCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  slot.label,
                                  style: AppTypography.title(fontSize: 16),
                                ),
                                Text(
                                  items.isEmpty
                                      ? 'No entries logged for $activeDate'
                                      : '${items.length} item(s) • $slotKcal kcal',
                                  style: AppTypography.caption(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AdminColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: const Text('Log Food'),
                            onPressed: () => AddComboItemModal.show(
                              context,
                              combo: dummyCombo,
                              onSaveItem: (newItem) async {
                                final updatedSlots = <String, List<ComboFoodItem>>{
                                  for (final e in slotItems.entries)
                                    e.key: List<ComboFoodItem>.from(e.value),
                                };
                                updatedSlots[slot.id] = [
                                  ...(updatedSlots[slot.id] ?? []),
                                  newItem,
                                ];
                                await _saveAdminSelfFoodSlots(
                                  patient: p,
                                  date: activeDate,
                                  slotId: slot.id,
                                  allSlots: updatedSlots,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      if (items.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ...items.map((item) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AdminColors.background,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AdminColors.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item.quantity} ${item.unit} • ${item.calories} kcal • P ${item.proteinGrams.toStringAsFixed(1)}g • C ${item.carbsGrams.toStringAsFixed(1)}g • F ${item.fatsGrams.toStringAsFixed(1)}g • Fiber ${item.fibreGrams.toStringAsFixed(1)}g',
                                        style: AppTypography.caption(
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Remove item',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: Color(0xFFDC2626),
                                  ),
                                  onPressed: () async {
                                    final updatedSlots =
                                        <String, List<ComboFoodItem>>{
                                      for (final e in slotItems.entries)
                                        e.key: List<ComboFoodItem>.from(e.value),
                                    };
                                    updatedSlots[slot.id] = (updatedSlots[slot.id] ??
                                            const <ComboFoodItem>[])
                                        .where((x) => x.id != item.id)
                                        .toList();
                                    await _saveAdminSelfFoodSlots(
                                      patient: p,
                                      date: activeDate,
                                      slotId: slot.id,
                                      allSlots: updatedSlots,
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Future<void> _saveAdminSelfFoodSlots({
    required UserModel patient,
    required String date,
    required String slotId,
    required Map<String, List<ComboFoodItem>> allSlots,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    int dayKcal = 0;
    double dayP = 0;
    double dayC = 0;
    double dayF = 0;
    double dayFiber = 0;
    double dayIron = 0;
    double dayCalcium = 0;
    double dayVitC = 0;
    double dayPotassium = 0;
    double dayFolate = 0;
    final serializedSlots = <String, dynamic>{};
    allSlots.forEach((k, list) {
      serializedSlots[k] = list.map((e) => e.toMap()).toList();
      for (final i in list) {
        dayKcal += i.calories;
        dayP += i.proteinGrams;
        dayC += i.carbsGrams;
        dayF += i.fatsGrams;
        dayFiber += i.fibreGrams;
        dayIron += i.ironMg;
        dayCalcium += i.calciumMg;
        dayVitC += i.vitaminCMg;
        dayPotassium += i.potassiumMg;
        dayFolate += i.folateMcg;
      }
    });
    double r1(double v) => double.parse(v.toStringAsFixed(1));
    final slotList = allSlots[slotId] ?? const <ComboFoodItem>[];
    final slotKcal = slotList.fold<int>(0, (s, i) => s + i.calories);
    final slotP = slotList.fold<double>(0, (s, i) => s + i.proteinGrams);
    final slotC = slotList.fold<double>(0, (s, i) => s + i.carbsGrams);
    final slotF = slotList.fold<double>(0, (s, i) => s + i.fatsGrams);

    try {
      final db = FirebaseConfig.firestore;
      final userRef = db.collection('users').doc(patient.uid);
      final mealId = 'diary_$slotId';
      final batch = db.batch();
      batch.set(
        userRef.collection('meal_logs').doc('${date}_$mealId'),
        {
          'userId': patient.uid,
          'planId': patient.currentPlanId ?? 'self_food_diary',
          'planVersion': patient.currentPlanVersion ?? 1,
          'mealId': mealId,
          'mealName': slotList.isEmpty
              ? 'No items logged'
              : '${slotList.map((i) => i.displayText).join(', ')} • $slotKcal kcal',
          'localDate': date,
          'completed': slotList.isNotEmpty,
          'status': slotList.isNotEmpty ? 'completed' : 'skipped',
          'patientNote': slotList.isEmpty
              ? 'Cleared self-logged food entries'
              : 'Self Food Log: $slotKcal kcal (P ${slotP.toStringAsFixed(1)}g, C ${slotC.toStringAsFixed(1)}g, F ${slotF.toStringAsFixed(1)}g)',
          'logTimestamp': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      batch.set(
        userRef.collection('daily_logs').doc(date),
        {
          'userId': patient.uid,
          'date': date,
          'selfDiarySlots': serializedSlots,
          'totalCalories': dayKcal,
          'totalProtein': r1(dayP),
          'totalCarbs': r1(dayC),
          'totalFats': r1(dayF),
          'totalFiber': r1(dayFiber),
          'micronutrients': {
            'ironMg': r1(dayIron),
            'calciumMg': r1(dayCalcium),
            'vitaminCMg': r1(dayVitC),
            'potassiumMg': r1(dayPotassium),
            'folateMcg': r1(dayFolate),
          },
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      await batch.commit();
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Updated Self Food Log for ${patient.displayName} ($date).'),
            backgroundColor: AdminColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Unable to save Self Food Log: $e'),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }
  Future<void> _verifySelfFoodDayDialog({
    required UserModel patient,
    required String date,
    required bool currentlyVerified,
    required String existingNote,
  }) async {
    final noteCtrl = TextEditingController(text: existingNote);
    final messenger = ScaffoldMessenger.of(context);
    final adminName =
        ref.read(currentUserModelProvider).value?.displayName ?? 'Nutritionist';
    try {
      final result = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text("Verify $date Full Food Log"),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Confirm the logged food items and 1-day nutrient totals for ${patient.displayName}. An optional clinical verification note will be visible in the patient app.',
                  style: AppTypography.caption(fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Verification Note (Optional)',
                    hintText:
                        'e.g. Protein & fiber targets met cleanly today.',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (currentlyVerified)
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'revoke'),
                child: const Text(
                  'Unverify',
                  style: TextStyle(color: AdminColors.error),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(ctx, 'verify'),
              icon: const Icon(Icons.verified_rounded, size: 16),
              label: const Text('Confirm & Verify Day'),
            ),
          ],
        ),
      );
      if (result == null) return;
      final isVerify = result == 'verify';
      await FirebaseConfig.firestore
          .collection('users')
          .doc(patient.uid)
          .collection('daily_logs')
          .doc(date)
          .set(
        {
          'userId': patient.uid,
          'date': date,
          'adminVerified': isVerify,
          'verifiedByAdminName': isVerify ? adminName : '',
          'verificationNote': isVerify ? noteCtrl.text.trim() : '',
          'verifiedAt': isVerify ? FieldValue.serverTimestamp() : null,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isVerify
                ? 'Verified $date full food log & nutrients for ${patient.displayName}.'
                : 'Removed verification flag for $date.',
          ),
          backgroundColor: AdminColors.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Verification update failed: $e'),
          backgroundColor: AdminColors.error,
        ),
      );
    } finally {
      noteCtrl.dispose();
    }
  }
}

class _BookingReviewCard extends ConsumerStatefulWidget {
  final ConsultationBooking booking;
  final UserModel patient;
  final UserModel? staff;

  const _BookingReviewCard({
    super.key,
    required this.booking,
    required this.patient,
    required this.staff,
  });

  @override
  ConsumerState<_BookingReviewCard> createState() => _BookingReviewCardState();
}

class _BookingReviewCardState extends ConsumerState<_BookingReviewCard> {
  late TextEditingController _timeCtrl;
  late TextEditingController _noteCtrl;
  late String _dateStr;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _timeCtrl = TextEditingController(text: widget.booking.preferredTimeSlot);
    _noteCtrl = TextEditingController(text: widget.booking.dietitianNotes ?? '');
    _dateStr = widget.booking.preferredDate;
  }

  @override
  void didUpdateWidget(covariant _BookingReviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.booking.preferredTimeSlot != widget.booking.preferredTimeSlot) {
      _timeCtrl.text = widget.booking.preferredTimeSlot;
    }
    if (oldWidget.booking.preferredDate != widget.booking.preferredDate) {
      _dateStr = widget.booking.preferredDate;
    }
    if ((oldWidget.booking.dietitianNotes ?? '') !=
        (widget.booking.dietitianNotes ?? '')) {
      _noteCtrl.text = widget.booking.dietitianNotes ?? '';
    }
  }

  @override
  void dispose() {
    _timeCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final p = widget.patient;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Requested: ${b.preferredDate} • ${b.preferredTimeSlot}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Chip(
                label: Text(b.status),
                backgroundColor: b.status == 'Confirmed'
                    ? const Color(0xFFDCFCE7)
                    : AdminColors.peachSurface,
              ),
            ],
          ),
          if (b.healthGoals.isNotEmpty)
            Text(
              'Goals: ${b.healthGoals}',
              style: AppTypography.caption(fontSize: 12.5),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today, size: 15),
                label: Text(_dateStr),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.tryParse(_dateStr) ??
                        DateTime.now().add(const Duration(days: 1)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 60)),
                  );
                  if (picked != null && mounted) {
                    setState(() {
                      _dateStr = DateFormat('yyyy-MM-dd').format(picked);
                    });
                  }
                },
              ),
              SizedBox(
                width: 210,
                child: TextField(
                  controller: _timeCtrl,
                  decoration: InputDecoration(
                    labelText: 'Assign Call Timing',
                    isDense: true,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.access_time_rounded, size: 16),
                      onPressed: () async {
                        final t = await showTimePicker(
                          context: context,
                          initialTime: const TimeOfDay(hour: 11, minute: 0),
                        );
                        if (t != null && context.mounted) {
                          _timeCtrl.text = t.format(context);
                        }
                      },
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 220,
                child: TextField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Call Notes / Link',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.check, size: 16),
                label: Text(_isSaving ? 'Saving...' : 'Assign Timing & Confirm'),
                onPressed: _isSaving
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        setState(() => _isSaving = true);
                        try {
                          await ref
                              .read(healthTrackerRepositoryProvider)
                              .updateConsultationBooking(
                                bookingId: b.id,
                                userId: p.uid,
                                preferredDate: _dateStr,
                                preferredTimeSlot: _timeCtrl.text.trim(),
                                status: 'Confirmed',
                                dietitianNotes: _noteCtrl.text.trim(),
                                staffUid: widget.staff?.uid,
                                staffName: widget.staff?.displayName,
                              );
                          if (mounted) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Call confirmed for ${p.displayName} on $_dateStr at ${_timeCtrl.text.trim()}.',
                                ),
                              ),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _isSaving = false);
                        }
                      },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FollowUpAdminEditorCard extends ConsumerStatefulWidget {
  final UserModel patient;
  final String defaultFocus;

  const _FollowUpAdminEditorCard({
    super.key,
    required this.patient,
    required this.defaultFocus,
  });

  @override
  ConsumerState<_FollowUpAdminEditorCard> createState() =>
      _FollowUpAdminEditorCardState();
}

class _FollowUpAdminEditorCardState
    extends ConsumerState<_FollowUpAdminEditorCard> {
  late TextEditingController _followUpDateCtrl;
  late TextEditingController _followUpFocusCtrl;
  late TextEditingController _followUpInstrCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final fuMap = widget.patient.followUpPlan ?? const <String, dynamic>{};
    _followUpDateCtrl = TextEditingController(
      text: (fuMap['nextDate'] as String?) ??
          DateFormat('yyyy-MM-dd')
              .format(DateTime.now().add(const Duration(days: 7))),
    );
    _followUpFocusCtrl = TextEditingController(
      text: (fuMap['focus'] as String?) ?? widget.defaultFocus,
    );
    _followUpInstrCtrl = TextEditingController(
      text: (fuMap['instructions'] as String?) ?? '',
    );
  }

  @override
  void dispose() {
    _followUpDateCtrl.dispose();
    _followUpFocusCtrl.dispose();
    _followUpInstrCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;
    return NourishCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AdminColors.peachSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  color: AdminColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admin Internal Follow-Up Log',
                      style: AppTypography.serifHeading(fontSize: 20),
                    ),
                    Text(
                      'Internal Admin & Dietitian tracking only — NOT visible to ${p.displayName} on the mobile app.',
                      style: AppTypography.caption(
                        fontSize: 13,
                        color: AdminColors.primaryDeep,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 210,
                child: TextField(
                  controller: _followUpDateCtrl,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Next Internal Review Date',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today, size: 18),
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.tryParse(_followUpDateCtrl.text) ??
                          DateTime.now().add(const Duration(days: 7)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 90)),
                    );
                    if (picked != null && mounted) {
                      _followUpDateCtrl.text =
                          DateFormat('yyyy-MM-dd').format(picked);
                    }
                  },
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 220, maxWidth: 420),
                child: TextField(
                  controller: _followUpFocusCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Internal Follow-Up Focus Area',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _followUpInstrCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Admin Follow-Up Observations & Action Plan',
              hintText:
                  'e.g. Review morning weight trend and fasting glucose during next clinical review.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminColors.primary,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.save_rounded, size: 16),
              label: Text(
                _isSaving ? 'Saving...' : 'Save Admin Follow-Up',
              ),
              onPressed: _isSaving
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      setState(() => _isSaving = true);
                      try {
                        final staffName =
                            ref
                                .read(currentUserModelProvider)
                                .value
                                ?.displayName ??
                            'Dietitian';
                        await ref
                            .read(healthTrackerRepositoryProvider)
                            .saveAdminFollowUp(
                              userId: p.uid,
                              followUpDate: _followUpDateCtrl.text.trim(),
                              followUpFocus: _followUpFocusCtrl.text.trim(),
                              followUpInstructions:
                                  _followUpInstrCtrl.text.trim(),
                              staffName: staffName,
                            );
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Saved internal admin follow-up for ${p.displayName}.',
                              ),
                              backgroundColor: AdminColors.primary,
                            ),
                          );
                        }
                      } finally {
                        if (mounted) setState(() => _isSaving = false);
                      }
                    },
            ),
          ),
        ],
      ),
    );
  }
}

class _SksUserEditorCard extends ConsumerStatefulWidget {
  final UserModel patient;

  const _SksUserEditorCard({
    super.key,
    required this.patient,
  });

  @override
  ConsumerState<_SksUserEditorCard> createState() =>
      _SksUserEditorCardState();
}

class _SksUserEditorCardState extends ConsumerState<_SksUserEditorCard> {
  late TextEditingController _startCtrl;
  late TextEditingController _keepCtrl;
  late TextEditingController _stopCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final sksMap = widget.patient.sksPrescription ?? const <String, dynamic>{};
    _startCtrl = TextEditingController(
      text: (sksMap['start'] as String?) ?? 'Warm water upon waking (300 ml)',
    );
    _keepCtrl = TextEditingController(
      text: (sksMap['keep'] as String?) ?? '40 min daily brisk walk',
    );
    _stopCtrl = TextEditingController(
      text: (sksMap['stop'] as String?) ?? 'Tea or coffee on empty stomach',
    );
  }

  @override
  void dispose() {
    _startCtrl.dispose();
    _keepCtrl.dispose();
    _stopCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;
    final checkInAsync = ref.watch(sksDailyCheckInStreamProvider(p.uid));
    final checkIn = checkInAsync.value ?? const SksDailyCheckIn();
    return NourishCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AdminColors.peachSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: AdminColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Send SKS Prescription to User (Start • Keep • Stop)',
                      style: AppTypography.serifHeading(fontSize: 20),
                    ),
                    Text(
                      'Sent directly to ${p.displayName}\'s mobile app Today & SKS screens.',
                      style: AppTypography.caption(fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, bounds) {
              if (bounds.maxWidth < 680) {
                return Column(
                  children: [
                    TextField(
                      controller: _startCtrl,
                      decoration: const InputDecoration(
                        labelText: 'START (New Habit)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _keepCtrl,
                      decoration: const InputDecoration(
                        labelText: 'KEEP (Healthy Habit)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _stopCtrl,
                      decoration: const InputDecoration(
                        labelText: 'STOP (Trigger to Avoid)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _startCtrl,
                      decoration: const InputDecoration(
                        labelText: 'START (New Habit)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _keepCtrl,
                      decoration: const InputDecoration(
                        labelText: 'KEEP (Healthy Habit)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _stopCtrl,
                      decoration: const InputDecoration(
                        labelText: 'STOP (Trigger to Avoid)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          _buildTodaySksCheckInStrip(
            checkIn,
            isLoading: checkInAsync.isLoading && !checkInAsync.hasValue,
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminColors.primary,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.publish_rounded, size: 16),
              label: Text(
                _isSaving ? 'Sending...' : 'Send SKS to ${p.displayName}',
              ),
              onPressed: _isSaving
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      setState(() => _isSaving = true);
                      try {
                        final staffName =
                            ref
                                .read(currentUserModelProvider)
                                .value
                                ?.displayName ??
                            'Dietitian';
                        await ref
                            .read(healthTrackerRepositoryProvider)
                            .sendSksToUser(
                              userId: p.uid,
                              startHabit: _startCtrl.text.trim(),
                              keepHabit: _keepCtrl.text.trim(),
                              stopHabit: _stopCtrl.text.trim(),
                              staffName: staffName,
                            );
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'SKS Habit Prescription sent to ${p.displayName}\'s mobile app!',
                              ),
                              backgroundColor: AdminColors.primary,
                            ),
                          );
                        }
                      } finally {
                        if (mounted) setState(() => _isSaving = false);
                      }
                    },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaySksCheckInStrip(
    SksDailyCheckIn checkIn, {
    bool isLoading = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.border),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.fact_check_outlined,
                size: 16,
                color: AdminColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Today\'s Patient Check-In:',
                style: AppTypography.caption(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (isLoading)
            Text(
              'Syncing...',
              style: AppTypography.caption(fontSize: 12),
            )
          else ...[
            _sksStatusPill(
              label: 'START',
              done: checkIn.startChecked,
              doneLabel: 'Completed',
              pendingLabel: 'Pending',
              activeColor: const Color(0xFF059669),
            ),
            _sksStatusPill(
              label: 'KEEP',
              done: checkIn.keepChecked,
              doneLabel: 'Completed',
              pendingLabel: 'Pending',
              activeColor: const Color(0xFF2563EB),
            ),
            _sksStatusPill(
              label: 'STOP',
              done: checkIn.stopChecked,
              doneLabel: 'Avoided',
              pendingLabel: 'Triggered',
              activeColor: const Color(0xFFDC2626),
            ),
            if (checkIn.updatedAt != null)
              Text(
                'Updated ${DateFormat('h:mm a').format(checkIn.updatedAt!)}',
                style: AppTypography.caption(fontSize: 11),
              ),
          ],
        ],
      ),
    );
  }

  Widget _sksStatusPill({
    required String label,
    required bool done,
    required String doneLabel,
    required String pendingLabel,
    required Color activeColor,
  }) {
    final bg = done
        ? activeColor.withValues(alpha: 0.12)
        : AdminColors.background;
    final fg = done ? activeColor : AdminColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: done ? activeColor.withValues(alpha: 0.4) : AdminColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 13,
            color: fg,
          ),
          const SizedBox(width: 4),
          Text(
            '$label: ${done ? doneLabel : pendingLabel}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminBglTrendPainter extends CustomPainter {
  final List<BglLog> logs;
  _AdminBglTrendPainter(this.logs);

  @override
  void paint(Canvas canvas, Size size) {
    if (logs.isEmpty) return;
    const leftPad = 42.0;
    const topPad = 24.0;
    const bottomPad = 12.0;
    const rightPad = 14.0;
    final chartW = math.max(10.0, size.width - leftPad - rightPad);
    final chartH = math.max(10.0, size.height - topPad - bottomPad);

    final rawMax = logs.map((e) => e.levelMgDl).reduce(math.max);
    const yMin = 0.0;
    final yMax = math.max(180.0, (rawMax + 25).ceilToDouble());
    const spanMin = yMin;
    final span = math.max(40.0, yMax - spanMin);

    double yFor(double v) {
      final frac = ((v - spanMin) / span).clamp(0.0, 1.0);
      return topPad + chartH - frac * chartH;
    }

    // Target glycemic band (70-140 mg/dL)
    final bandTop = yFor(140);
    final bandBottom = yFor(70);
    canvas.drawRect(
      Rect.fromLTRB(leftPad, bandTop, leftPad + chartW, bandBottom),
      Paint()..color = const Color(0xFF16A34A).withValues(alpha: 0.09),
    );

    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;
    final axisPaint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1.2;
    final textPainter = TextPainter(textDirection: ui.TextDirection.ltr);

    for (final marker in [0.0, 70.0, 140.0, yMax]) {
      final y = yFor(marker);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + chartW, y),
        marker == 0.0 ? axisPaint : gridPaint,
      );
      textPainter.text = TextSpan(
        text: marker.toStringAsFixed(0),
        style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(2, y - textPainter.height / 2));
    }

    final slotW = chartW / logs.length;
    final barW = math.min(34.0, math.max(8.0, slotW * 0.56));
    final baseY = yFor(0);

    for (var i = 0; i < logs.length; i++) {
      final val = logs[i].levelMgDl;
      final barColor = val > 180
          ? const Color(0xFFDC2626)
          : (val > 140
              ? const Color(0xFFD97706)
              : (val < 70
                  ? const Color(0xFF2563EB)
                  : const Color(0xFF15803D)));

      final cx = leftPad + i * slotW + slotW / 2;
      final topY = yFor(val);
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTRB(cx - barW / 2, topY, cx + barW / 2, baseY),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      canvas.drawRRect(rect, Paint()..color = barColor);

      if (logs.length <= 14 || i == logs.length - 1) {
        textPainter.text = TextSpan(
          text: val.toStringAsFixed(0),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: barColor,
          ),
        );
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(cx - textPainter.width / 2, math.max(2.0, topY - 14)),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AdminBglTrendPainter oldDelegate) =>
      oldDelegate.logs != logs;
}

final _patientSelfDiaryLogsProvider =
    StreamProvider.family<Map<String, Map<String, dynamic>>, String>((
  ref,
  userId,
) {
  return FirebaseConfig.firestore
      .collection('users')
      .doc(userId)
      .collection('daily_logs')
      .orderBy('date', descending: true)
      .limit(45)
      .snapshots()
      .map((snap) {
        final out = <String, Map<String, dynamic>>{};
        for (final doc in snap.docs) {
          final data = doc.data();
          final dateKey = (data['date'] as String?) ?? doc.id;
          out[dateKey] = data;
        }
        return out;
      })
      .handleError((_) => const <String, Map<String, dynamic>>{});
});
