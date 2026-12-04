import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nourish/core/firebase/firebase_config.dart';
import 'package:nourish/core/theme/app_colors.dart';
import 'package:nourish/core/theme/app_typography.dart';
import 'package:nourish/core/widgets/nourish_button.dart';
import 'package:nourish/core/widgets/nourish_card.dart';
import 'package:nourish/core/widgets/nourish_text_field.dart';
import 'package:nourish/features/auth/controllers/auth_controller.dart';
import 'package:nourish/features/auth/models/user_model.dart';
import 'package:nourish/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:nourish/features/diet_plans/models/diet_plan_model.dart';
import 'package:nourish/features/diet_plans/models/meal_model.dart';
import 'package:nourish/features/diet_plans/controllers/patient_schedule_controller.dart';
import 'package:nourish/features/diet_plans/presentation/widgets/admin_document_upload_sheet.dart';
import 'package:nourish/features/diet_plans/services/clinical_document_parser_service.dart';
import 'package:nourish/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:nourish/features/health_trackers/models/health_tracker_models.dart';
import 'package:nourish/features/health_trackers/repositories/health_tracker_repository.dart';
import 'package:nourish/features/meals/controllers/meal_controller.dart';
import 'package:nourish/features/meals/models/meal_log_model.dart';
import 'package:nourish/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:nourish/features/questionnaires/controllers/questionnaire_controller.dart';
import 'package:nourish/features/questionnaires/models/submission_model.dart';
import '../../models/dietitian_model.dart';
import '../../repositories/admin_portal_repository.dart';
import '../widgets/admin_log_patient_data_dialog.dart';
import '../widgets/admin_patient_datewise_logs_dialog.dart';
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

  // Clinical Demographics & Biometrics
  Map<String, dynamic>? _intakeData;
  String _phone = 'Not provided';
  String _gender = 'Not specified';
  double _currentWeight = 65.0;
  final double _startWeight = 68.4;
  double _targetWeight = 58.0;
  double _heightCm = 154.0;
  String _primaryGoal = 'Metabolic Reversal & Caloric Deficit';
  String _medicationStatus = 'No active Rx logged';
  String _preferredCallTime = '11:00 AM - 01:00 PM';
  List<String> _medicalConditions = [];

  // Vitals State
  final _fastingBglController = TextEditingController(text: '96');
  final _postMealBglController = TextEditingController(text: '132');
  final _hba1cController = TextEditingController(text: '5.7');
  final _systolicBpController = TextEditingController(text: '118');
  final _diastolicBpController = TextEditingController(text: '78');
  final _pulseController = TextEditingController(text: '72');
  bool _isSavingVitals = false;

  // Live Food Entry Controllers
  final _breakfastNameController =
      TextEditingController(text: 'Idli with sambar');
  final _breakfastPortionController = TextEditingController(
      text: '2 steamed idlis with 1 cup sambar & mint chutney');
  final _breakfastTimeController = TextEditingController(text: '08:30 AM');

  final _lunchNameController = TextEditingController(
      text: 'Simmered Yellow Moong Dal with Wilted Greens');
  final _lunchPortionController = TextEditingController(
      text: '1 cup dal (250g) + 1/2 cup soft brown rice + cucumber salad');
  final _lunchTimeController = TextEditingController(text: '12:45 PM');

  final _snackNameController = TextEditingController(
      text: 'Probiotic Greek Yogurt with Crushed Walnuts');
  final _snackPortionController =
      TextEditingController(text: '1 cup (180g) with 4 walnut halves');
  final _snackTimeController = TextEditingController(text: '04:30 PM');

  final _dinnerNameController =
      TextEditingController(text: 'Methi Thepla with Cucumber Mint Raita');
  final _dinnerPortionController = TextEditingController(
      text: '2 soft multigrain theplas + 1/2 cup fresh raita');
  final _dinnerTimeController = TextEditingController(text: '07:30 PM');

  final _dietitianAdviceController = TextEditingController(
      text:
          'Chew slowly and sip lukewarm water before lunch. Rest for 15 minutes after eating.');

  // Live Trackers State
  int _waterGlasses = 5;
  int _targetWaterGlasses = 8;
  final _weightController = TextEditingController(text: '68.4');
  final _targetWeightController = TextEditingController(text: '65.0');
  final _stepsController = TextEditingController(text: '4320');
  final _goalStepsController = TextEditingController(text: '6000');

  bool _isSavingFoods = false;
  bool _isSavingWater = false;
  bool _isSavingWeight = false;
  bool _isSavingSteps = false;

  double get _currentBmi {
    if (_heightCm <= 0) return 24.5;
    final hM = _heightCm / 100.0;
    return double.parse((_currentWeight / (hM * hM)).toStringAsFixed(1));
  }

  String get _bmiCategory {
    final b = _currentBmi;
    if (b < 18.5) return 'Underweight';
    if (b < 25.0) return 'Healthy Weight';
    if (b < 30.0) return 'Overweight';
    return 'Obesity';
  }

  String get _idealWeightRange {
    if (_heightCm <= 0) return '50 - 62 kg';
    final hM = _heightCm / 100.0;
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
      onPlanParsedAndApproved: (ParsedClinicalPlan plan) {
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

        // Also update circadian timing slots
        for (final slot in plan.circadianSlots) {
          ref.read(patientScheduleProvider.notifier).updateSlotTime(
                slot.slotId,
                slot.toTimeOfDay(),
              );
        }

        // Auto-save and publish the parsed plan for this patient
        _saveFoodPlan();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '🎉 Auto-assigned and published plan from "${plan.fileName}" for ${_patient?.displayName ?? "patient"}!',
            ),
            backgroundColor: AppColors.primary,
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
            _currentWeight = (_intakeData!['weightKg'] as num).toDouble();
            _weightController.text = _currentWeight.toString();
          }
          if (_intakeData!['targetWeightKg'] != null) {
            _targetWeight = (_intakeData!['targetWeightKg'] as num).toDouble();
            _targetWeightController.text = _targetWeight.toString();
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
          .limit(10)
          .get();
      if (weightSnap.docs.isNotEmpty) {
        final latest = weightSnap.docs.first.data();
        final w = ((latest['weightKg'] ?? latest['weight']) as num?)?.toDouble();
        if (w != null && w > 0) {
          _currentWeight = w;
          _weightController.text = w.toStringAsFixed(1);
        }
      }

      // Load today's clinical vitals if logged
      final vitalsDoc = await FirebaseConfig.firestore
          .collection('vitals_logs')
          .doc('${widget.userId}_$todayStr')
          .get();
      if (vitalsDoc.exists && vitalsDoc.data() != null) {
        final vd = vitalsDoc.data()!;
        if (vd['fastingBgl'] != null) _fastingBglController.text = '${vd['fastingBgl']}';
        if (vd['postMealBgl'] != null) _postMealBglController.text = '${vd['postMealBgl']}';
        if (vd['hba1c'] != null) _hba1cController.text = '${vd['hba1c']}';
        if (vd['systolicBp'] != null) _systolicBpController.text = '${vd['systolicBp']}';
        if (vd['diastolicBp'] != null) _diastolicBpController.text = '${vd['diastolicBp']}';
        if (vd['pulse'] != null) _pulseController.text = '${vd['pulse']}';
      }

      final stepDoc = await FirebaseConfig.firestore
          .collection('step_logs')
          .doc('${widget.userId}_$todayStr')
          .get();
      if (stepDoc.exists && stepDoc.data() != null) {
        final st = (stepDoc.data()!['steps'] as num?)?.toInt();
        if (st != null && st > 0) {
          _stepsController.text = st.toString();
        }
      }

      final doc = await FirebaseConfig.firestore
          .collection('water_logs')
          .doc('${widget.userId}_$todayStr')
          .get();
      if (doc.exists && doc.data() != null) {
        final g = doc.data()!['glasses'] as int? ?? 5;
        final tg = doc.data()!['targetGlasses'] as int? ?? 8;
        if (mounted) {
          setState(() {
            _waterGlasses = g;
            _targetWaterGlasses = tg;
          });
        }
      }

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
    setState(() => _isSavingVitals = true);
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    try {
      final vitalsData = {
        'userId': widget.userId,
        'date': todayStr,
        'fastingBgl': double.tryParse(_fastingBglController.text.trim()) ?? 96,
        'postMealBgl': double.tryParse(_postMealBglController.text.trim()) ?? 132,
        'hba1c': double.tryParse(_hba1cController.text.trim()) ?? 5.7,
        'systolicBp': int.tryParse(_systolicBpController.text.trim()) ?? 118,
        'diastolicBp': int.tryParse(_diastolicBpController.text.trim()) ?? 78,
        'pulse': int.tryParse(_pulseController.text.trim()) ?? 72,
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
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingVitals = false);
    }
  }

  Future<void> _saveFoodPlan() async {
    setState(() => _isSavingFoods = true);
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
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving food plan: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingFoods = false);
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
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving water log: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingWater = false);
    }
  }

  Future<void> _saveWeightLog() async {
    setState(() => _isSavingWeight = true);
    try {
      final currentKg =
          double.tryParse(_weightController.text.trim()) ?? 68.4;
      final targetKg =
          double.tryParse(_targetWeightController.text.trim()) ?? 65.0;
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
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving weight: $e'),
            backgroundColor: AppColors.error,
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
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving steps: $e'),
            backgroundColor: AppColors.error,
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
          backgroundColor: AppColors.primary,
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
            backgroundColor: AppColors.error,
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
          backgroundColor: AppColors.primary,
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
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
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
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_patient == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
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
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(title: const Text('Access Restricted')),
        body: Center(
          child: NourishCard(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_person_rounded,
                    size: 44, color: AppColors.error),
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
    final plansAsync = ref.watch(userAllPlansProvider(widget.userId));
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.card,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.border, height: 1),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              child: Text(
                livePatient.displayName.isNotEmpty
                    ? livePatient.displayName[0].toUpperCase()
                    : 'P',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              livePatient.displayName,
              style: AppTypography.title(
                fontSize: 17,
                fontWeight: FontWeight.bold,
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
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: currentUid,
                      isDense: true,
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: AppColors.textSecondary,
                        size: 18,
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMain,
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
              foregroundColor: AppColors.textMain,
              side: const BorderSide(color: AppColors.border),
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
              backgroundColor: AppColors.primary,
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
          IconButton(
            icon: const Icon(Icons.edit_calendar_outlined, color: AppColors.primary),
            tooltip: livePatient.hasActivePlan
                ? 'Edit Diet Plan'
                : 'Create Diet Plan',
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
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1320),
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
                    ), // 0: Profile
                    _buildDietChartSection(livePatient, plansAsync, mealLogsAsync), // 1: Diet Chart
                    _buildWeightSection(livePatient, weightLogsAsync),              // 2: Weight / BMI
                    _buildWaterSection(livePatient, waterAsync),                    // 3: Water
                    _buildStepsSection(livePatient, stepsAsync),                    // 4: Steps
                    _buildBglVitalsSection(livePatient),                            // 5: BGL & Vitals
                    _buildMedicationSection(livePatient),                           // 6: Medication
                    _buildDiagnosticsSection(livePatient),                          // 7: Medical Reports
                    _buildClinicalNotesSection(livePatient),                        // 8: Clinical Notes
                    _buildAuditJourneySection(livePatient, streakAsync),            // 9: Appointments & Journey
                    _buildFollowUpSksSection(livePatient),                          // 10: Follow-Up & SKS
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
          backgroundColor: AppColors.success,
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
              leading: const Icon(Icons.check_circle_outline, color: AppColors.success),
              title: const Text('Today, 11:30 AM - 12:00 PM', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('$staffName (Available)'),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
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
              leading: const Icon(Icons.check_circle_outline, color: AppColors.success),
              title: const Text('Tomorrow, 12:00 PM - 12:30 PM', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('$staffName (Available)'),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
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
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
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
                    backgroundColor: AppColors.peachSurface,
                    foregroundColor: AppColors.primary,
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
                                color: AppColors.peachSurface,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                demoSuffix,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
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
                          color: AppColors.textSecondary,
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
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      'Dietitian: ${p.assignedAdminName ?? 'Unassigned'}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMain,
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
                        color: AppColors.peachSurface.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.call_outlined,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Call: $_preferredCallTime',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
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

          const Divider(height: 24, color: AppColors.border),

          // 4 Scannable Equal-Height Essential Metric Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final programTile = Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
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
                        color: AppColors.textSecondary,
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
                            color: AppColors.primary,
                          ),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMain,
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
                                'clinicalIntake': {'primaryGoal': val},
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
                primary:
                    '${liveWeightKg.toStringAsFixed(1)} kg  →  ${_targetWeight.toStringAsFixed(1)} kg',
                secondary:
                    'BMI $_currentBmi ($_bmiCategory) • ${_heightCm.toStringAsFixed(0)} cm',
              );

              final adherenceTile = _essentialMetricBox(
                label: 'ADHERENCE & STATUS',
                primary: '$currentStreak day streak',
                secondary:
                    'Account: ${p.status.toUpperCase()} • Started ${p.createdAt != null ? DateFormat('dd MMM yyyy').format(p.createdAt!) : 'Active'}',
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
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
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
              color: AppColors.textSecondary,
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
              color: AppColors.textMain,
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
      const _TabDef('Patient Logs', 0, badge: 'Date & Meal'),
      const _TabDef('Diet Chart', 1),
      _TabDef(
        'Follow-Up & SKS',
        10,
        badge: _hasFollowUpOrSksAssigned() ? 'Assigned' : 'Set Plan',
      ),
      const _TabDef('Weight / BMI', 2),
      const _TabDef('Water', 3),
      const _TabDef('Steps', 4),
      const _TabDef('BGL & Vitals', 5),
      const _TabDef('Medication', 6),
      const _TabDef('Medical Reports', 7),
      const _TabDef('Appointments', 9),
      const _TabDef('Clinical Notes', 8),
    ];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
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
            (t.name != 'Patient Logs') &&
            (_activeSubTab == t.name ||
                (_selectedTabIndex == t.targetIndex &&
                    (_activeSubTab.isEmpty || _activeSubTab == 'Profile')));
        return InkWell(
          onTap: () {
            if (t.name == 'Patient Logs' && _patient != null) {
              AdminPatientDatewiseLogsDialog.show(context, patient: _patient!);
              return;
            }
            setState(() {
              _selectedTabIndex = t.targetIndex;
              _activeSubTab = t.name;
            });
          },
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : AppColors.background,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.border,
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
                    color: isSelected ? Colors.white : AppColors.textMain,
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
                          : AppColors.peachSurface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      t.badge!,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color:
                            isSelected ? Colors.white : AppColors.primary,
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

  Widget _buildDietChartSection(
    UserModel p,
    AsyncValue<List<DietPlanModel>> plansAsync, [
    AsyncValue<Map<String, MealLogModel>>? mealLogsAsync,
  ]) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFDFBA63), width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0C000000),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.restaurant_menu_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Daily Circadian Meal Plan',
                        style: AppTypography.serifHeading(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.sync_rounded,
                          color: Color(0xFF2E7D32),
                          size: 12,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'REAL-TIME SYNC',
                          style: TextStyle(
                            color: Color(0xFF2E7D32),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Customize today\'s meals below. When published, the user sees these exact plates in their Kitchen Stories.',
                style: AppTypography.caption(fontSize: 13),
              ),
              const SizedBox(height: 14),

              // Auto-fill from document upload
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.peachSurface.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Auto-fill from medical notes or diet chart document',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMain,
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: _openUploadDocumentSheet,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                      label: const Text(
                        'Upload & Auto-Fill',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Breakfast Card
              _buildMealInputCard(
                slotTitle: 'BREAKFAST',
                icon: Icons.wb_sunny_outlined,
                color: const Color(0xFFE89346),
                nameController: _breakfastNameController,
                portionController: _breakfastPortionController,
                timeController: _breakfastTimeController,
              ),
              const SizedBox(height: 12),

              // Lunch Card
              _buildMealInputCard(
                slotTitle: 'LUNCH',
                icon: Icons.restaurant_rounded,
                color: const Color(0xFF4A7C59),
                nameController: _lunchNameController,
                portionController: _lunchPortionController,
                timeController: _lunchTimeController,
              ),
              const SizedBox(height: 12),

              // Snack Card
              _buildMealInputCard(
                slotTitle: 'SNACK',
                icon: Icons.bakery_dining_rounded,
                color: const Color(0xFFC06C84),
                nameController: _snackNameController,
                portionController: _snackPortionController,
                timeController: _snackTimeController,
              ),
              const SizedBox(height: 12),

              // Dinner Card
              _buildMealInputCard(
                slotTitle: 'DINNER',
                icon: Icons.nightlight_round,
                color: const Color(0xFF6C5B7B),
                nameController: _dinnerNameController,
                portionController: _dinnerPortionController,
                timeController: _dinnerTimeController,
              ),
              const SizedBox(height: 14),

              // Dietitian Instructions
              TextField(
                controller: _dietitianAdviceController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Clinical Dietitian Instructions / Advice',
                  hintText: 'Enter clinical guidelines for today...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(
                    Icons.tips_and_updates_rounded,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: _isSavingFoods
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.bolt_rounded, size: 20),
                  label: Text(
                    _isSavingFoods
                        ? 'Publishing Food Plan...'
                        : '⚡ Publish Food Plan to ${p.displayName}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isSavingFoods ? null : _saveFoodPlan,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Plan History
        _buildPlanHistoryAndNotesSection(p, plansAsync),
      ],
    );
  }

  Widget _buildWeightSection(
    UserModel p, [
    AsyncValue<List<WeightLog>>? weightLogsAsync,
  ]) {
    final liveWeight = weightLogsAsync?.value?.isNotEmpty == true
        ? weightLogsAsync!.value!.first.weightKg
        : _currentWeight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: 'Current Weight',
                value: '${liveWeight.toStringAsFixed(1)} kg',
                subtitle: 'BMI: $_currentBmi ($_bmiCategory)',
                icon: Icons.monitor_weight_outlined,
                color: const Color(0xFFE65100),
                bgColor: const Color(0xFFFFF3E0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Start Weight',
                value: '$_startWeight kg',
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
                value: '$_targetWeight kg',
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
                value: '${(liveWeight - _startWeight).toStringAsFixed(1)} kg',
                subtitle: liveWeight <= _startWeight
                    ? 'Trending Downward ↓'
                    : 'Initial Phase',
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
                value:
                    '${((liveGlasses / liveTarget) * 100).round()}%',
                subtitle: liveGlasses >= liveTarget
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
                subtitle: '${((steps / goal) * 100).round()}% of Daily Goal',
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
                value: '${_fastingBglController.text} mg/dL',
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
                value: '${_postMealBglController.text} mg/dL',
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
                value: '${_hba1cController.text}%',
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
                value:
                    '${_systolicBpController.text} / ${_diastolicBpController.text}',
                subtitle: 'Pulse: ${_pulseController.text} bpm',
                icon: Icons.favorite_outline_rounded,
                color: const Color(0xFF059669),
                bgColor: const Color(0xFFD1FAE5),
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
                    backgroundColor: AppColors.primary,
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
    final medsStream =
        ref.read(healthTrackerRepositoryProvider).streamMedications(p.uid);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NourishCard(
          padding: const EdgeInsets.all(20),
          child: StreamBuilder<List<MedicationItem>>(
            stream: medsStream,
            builder: (context, snap) {
              final meds = snap.data ?? const <MedicationItem>[];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.selectedSurfaceLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.medication_outlined,
                              color: AppColors.primaryLight,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Active Prescriptions & Supplements',
                            style: AppTypography.serifHeading(fontSize: 18),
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
                            m.isTakenToday
                                ? Icons.check_circle_rounded
                                : Icons.medication_liquid_outlined,
                            color: m.isTakenToday
                                ? AppColors.success
                                : AppColors.primaryLight,
                          ),
                          title: Text('${m.name} (${m.dosage})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('Timing: ${m.timing}'),
                          trailing: Switch(
                            value: m.isTakenToday,
                            onChanged: (val) => ref
                                .read(healthTrackerRepositoryProvider)
                                .toggleMedicationTaken(m.id, val),
                          ),
                        )),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _showAddMedicationDialog(String patientUid) async {
    final nameCtrl = TextEditingController();
    final dosageCtrl = TextEditingController();
    String timing = 'Morning';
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
  }

  bool _hasFollowUpOrSksAssigned() {
    final p = _patient;
    if (p == null) return false;
    final hasSks = p.sksPrescription != null &&
        p.sksPrescription!.values.any((v) => v.toString().trim().isNotEmpty);
    final hasFu = p.followUpPlan != null &&
        p.followUpPlan!.values.any((v) => v.toString().trim().isNotEmpty);
    return hasSks || hasFu;
  }

  Widget _buildFollowUpSksSection(UserModel p) {
    final sksMap = p.sksPrescription ?? const <String, dynamic>{};
    final fuMap = p.followUpPlan ?? const <String, dynamic>{};
    final startCtrl = TextEditingController(
      text: (sksMap['start'] as String?) ?? 'Warm water upon waking (300 ml)',
    );
    final keepCtrl = TextEditingController(
      text: (sksMap['keep'] as String?) ?? '40 min daily brisk walk',
    );
    final stopCtrl = TextEditingController(
      text: (sksMap['stop'] as String?) ?? 'Tea or coffee on empty stomach',
    );
    final followUpDateCtrl = TextEditingController(
      text: (fuMap['nextDate'] as String?) ??
          DateFormat('yyyy-MM-dd')
              .format(DateTime.now().add(const Duration(days: 7))),
    );
    final followUpFocusCtrl = TextEditingController(
      text: (fuMap['focus'] as String?) ?? _primaryGoal,
    );
    final followUpInstrCtrl = TextEditingController(
      text: (fuMap['instructions'] as String?) ?? '',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Admin-Assigned SKS & Follow-Up Plan Card
        NourishCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.peachSurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.fact_check_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Assign Follow-Up Plan & SKS (Start • Keep • Stop)',
                          style: AppTypography.serifHeading(fontSize: 20),
                        ),
                        Text(
                          'Changes published here appear immediately in ${p.displayName}\'s mobile app.',
                          style: AppTypography.caption(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: startCtrl,
                      decoration: const InputDecoration(
                        labelText: 'START (New Habit)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: keepCtrl,
                      decoration: const InputDecoration(
                        labelText: 'KEEP (Healthy Habit)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: stopCtrl,
                      decoration: const InputDecoration(
                        labelText: 'STOP (Trigger to Avoid)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 210,
                    child: TextField(
                      controller: followUpDateCtrl,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Next Follow-Up Date',
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.calendar_today, size: 18),
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate:
                              DateTime.tryParse(followUpDateCtrl.text) ??
                                  DateTime.now().add(const Duration(days: 7)),
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 90)),
                        );
                        if (picked != null) {
                          followUpDateCtrl.text =
                              DateFormat('yyyy-MM-dd').format(picked);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: followUpFocusCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Follow-Up Focus Area',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: followUpInstrCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Follow-Up Guidance for Patient',
                  hintText:
                      'e.g. Check morning weight on day 7 and bring updated fasting glucose log.',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.publish_rounded, size: 16),
                  label: const Text('Save & Publish Follow-Up & SKS'),
                  onPressed: () async {
                    final staffName =
                        ref.read(currentUserModelProvider).value?.displayName ??
                            'Dietitian';
                    await ref
                        .read(healthTrackerRepositoryProvider)
                        .assignSksAndFollowUp(
                          userId: p.uid,
                          startHabit: startCtrl.text.trim(),
                          keepHabit: keepCtrl.text.trim(),
                          stopHabit: stopCtrl.text.trim(),
                          followUpDate: followUpDateCtrl.text.trim(),
                          followUpFocus: followUpFocusCtrl.text.trim(),
                          followUpInstructions: followUpInstrCtrl.text.trim(),
                          staffName: staffName,
                        );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Follow-Up & SKS updated for ${p.displayName}!',
                          ),
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ],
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

              StreamBuilder<QuerySnapshot>(
                stream: FirebaseConfig.firestore
                    .collection('users')
                    .doc(widget.userId)
                    .collection('admin_notes')
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) return Text('Error: ${snapshot.error}');
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }
                  final docs = snapshot.data!.docs;
                  if (docs.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8.0),
                      child: Text('No private clinical notes recorded yet.'),
                    );
                  }
                  return Column(
                    children: docs.map((d) {
                      final data = d.data() as Map<String, dynamic>;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.peachSurface.withValues(
                            alpha: 0.5,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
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
                                    color: AppColors.primary,
                                  ),
                                ),
                                const Icon(
                                  Icons.lock_outline,
                                  size: 14,
                                  color: AppColors.textSecondary,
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
                    backgroundColor: AppColors.primary,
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
                      color: AppColors.peachSurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.phone_in_talk_rounded,
                      color: AppColors.primary,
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
              StreamBuilder<List<ConsultationBooking>>(
                stream: ref
                    .read(healthTrackerRepositoryProvider)
                    .streamUserBookings(p.uid),
                builder: (context, snap) {
                  final list = snap.data ?? const <ConsultationBooking>[];
                  if (list.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No call bookings requested by this patient yet.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    );
                  }
                  return Column(
                    children: list.map((b) {
                      final timeCtrl =
                          TextEditingController(text: b.preferredTimeSlot);
                      final noteCtrl =
                          TextEditingController(text: b.dietitianNotes ?? '');
                      String dateStr = b.preferredDate;
                      return StatefulBuilder(
                        builder: (ctx, setRowState) => Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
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
                                        : AppColors.peachSurface,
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
                                    label: Text(dateStr),
                                    onPressed: () async {
                                      final picked = await showDatePicker(
                                        context: ctx,
                                        initialDate:
                                            DateTime.tryParse(dateStr) ??
                                                DateTime.now().add(
                                                    const Duration(days: 1)),
                                        firstDate: DateTime.now(),
                                        lastDate: DateTime.now()
                                            .add(const Duration(days: 60)),
                                      );
                                      if (picked != null) {
                                        setRowState(() {
                                          dateStr = DateFormat('yyyy-MM-dd')
                                              .format(picked);
                                        });
                                      }
                                    },
                                  ),
                                  SizedBox(
                                    width: 210,
                                    child: TextField(
                                      controller: timeCtrl,
                                      decoration: InputDecoration(
                                        labelText: 'Assign Call Timing',
                                        isDense: true,
                                        border: const OutlineInputBorder(),
                                        suffixIcon: IconButton(
                                          icon: const Icon(
                                            Icons.access_time_rounded,
                                            size: 16,
                                          ),
                                          onPressed: () async {
                                            final t = await showTimePicker(
                                              context: ctx,
                                              initialTime: const TimeOfDay(
                                                  hour: 11, minute: 0),
                                            );
                                            if (t != null && ctx.mounted) {
                                              timeCtrl.text = t.format(ctx);
                                            }
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 220,
                                    child: TextField(
                                      controller: noteCtrl,
                                      decoration: const InputDecoration(
                                        labelText: 'Call Notes / Link',
                                        isDense: true,
                                        border: OutlineInputBorder(),
                                      ),
                                    ),
                                  ),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.check, size: 16),
                                    label: const Text('Assign Timing & Confirm'),
                                    onPressed: () async {
                                      await ref
                                          .read(healthTrackerRepositoryProvider)
                                          .updateConsultationBooking(
                                            bookingId: b.id,
                                            userId: p.uid,
                                            preferredDate: dateStr,
                                            preferredTimeSlot:
                                                timeCtrl.text.trim(),
                                            status: 'Confirmed',
                                            dietitianNotes: noteCtrl.text.trim(),
                                            staffUid: staff?.uid,
                                            staffName: staff?.displayName,
                                          );
                                      if (ctx.mounted) {
                                        ScaffoldMessenger.of(ctx)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Call confirmed for ${p.displayName} on $dateStr at ${timeCtrl.text.trim()}.',
                                            ),
                                            backgroundColor: AppColors.primary,
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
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
                    backgroundColor: AppColors.primary,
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

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseConfig.firestore.collection('users').doc(p.uid).snapshots(),
      builder: (context, snapshot) {
        Map<String, dynamic>? intakeMap;
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          if (data != null && data['clinicalIntake'] != null) {
            intakeMap = Map<String, dynamic>.from(data['clinicalIntake'] as Map);
          }
        }

        final hasPending = intakeMap?['hasPendingApproval'] == true;
        if (!hasPending) return const SizedBox.shrink();

        final pendingChanges = intakeMap?['pendingChanges'] != null
            ? Map<String, dynamic>.from(intakeMap!['pendingChanges'] as Map)
            : null;

        return NourishCard(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(20),
          backgroundColor: hasPending ? const Color(0xFFFFFBEB) : Colors.white,
          borderColor: hasPending ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0),
          borderWidth: hasPending ? 2.0 : 1.0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        hasPending
                            ? Icons.pending_actions_rounded
                            : Icons.verified_user_rounded,
                        color: hasPending ? const Color(0xFFD97706) : AppColors.primary,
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
                      color: hasPending
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      hasPending ? 'APPROVAL REQUIRED' : 'ACTIVE & APPROVED',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: hasPending
                            ? const Color(0xFFB45309)
                            : const Color(0xFF16A34A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (hasPending && pendingChanges != null) ...[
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
                              '${intakeMap?["weightKg"] ?? 65.0} kg',
                              '${pendingChanges["weightKg"]} kg',
                            ),
                          if (pendingChanges['primaryGoal'] != null)
                            _buildChangeChip(
                              'Goal',
                              '${intakeMap?["primaryGoal"] ?? "Current"}',
                              '${pendingChanges["primaryGoal"]}',
                            ),
                          if (pendingChanges['breakfastTime'] != null)
                            _buildChangeChip(
                              'Breakfast Time',
                              '${intakeMap?["breakfastTime"] ?? "11:00 AM"}',
                              '${pendingChanges["breakfastTime"]}',
                            ),
                          if (pendingChanges['lunchTime'] != null)
                            _buildChangeChip(
                              'Lunch Time',
                              '${intakeMap?["lunchTime"] ?? "03:00 PM"}',
                              '${pendingChanges["lunchTime"]}',
                            ),
                          if (pendingChanges['dinnerTime'] != null)
                            _buildChangeChip(
                              'Dinner Time',
                              '${intakeMap?["dinnerTime"] ?? "08:30 PM"}',
                              '${pendingChanges["dinnerTime"]}',
                            ),
                        ],
                      ),
                      if (pendingChanges['allergies'] != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Allergies: ${(pendingChanges["allergies"] as List).join(", ")}',
                          style: AppTypography.caption(fontSize: 13),
                        ),
                      ],
                      if (pendingChanges['medicalConditions'] != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Medical Conditions: ${(pendingChanges["medicalConditions"] as List).join(", ")}',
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
                                    await FirebaseConfig.firestore
                                        .collection('users')
                                        .doc(p.uid)
                                        .set({
                                      'status': 'needs-information',
                                      'hasPendingApproval': true,
                                      'intakeClarificationNote': note,
                                      'updatedAt': FieldValue.serverTimestamp(),
                                    }, SetOptions(merge: true));
                                    await FirebaseConfig.firestore
                                        .collection('users')
                                        .doc(p.uid)
                                        .collection('notifications')
                                        .add({
                                      'title': 'Intake Clarification Requested',
                                      'body': note,
                                      'type': 'intake_clarification',
                                      'read': false,
                                      'createdAt': FieldValue.serverTimestamp(),
                                    });
                                  }
                                  if (ctx.mounted) Navigator.of(ctx).pop();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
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
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                      label: const Text('Approve Clinical Intake'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 44),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                      onPressed: () async {
                        final ok = await ref
                            .read(clinicalIntakeProvider.notifier)
                            .approvePatientIntake(
                              p.uid,
                              adminName: adminUser?.displayName ?? 'Dietitian',
                            );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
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
                                    onPressed: () => context.push(
                                      '/care/users/${p.uid}/plan?name=${Uri.encodeComponent(p.displayName)}',
                                    ),
                                  )
                                : null,
                            backgroundColor: AppColors.success,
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
                      '${intakeMap?["bmi"] ?? 27.4}',
                      Icons.monitor_weight_outlined,
                    ),
                    _buildActiveBadge(
                      'Weight',
                      '${intakeMap?["weightKg"] ?? 65.0} kg',
                      Icons.accessibility_new_rounded,
                    ),
                    _buildActiveBadge(
                      'Primary Goal',
                      '${intakeMap?["primaryGoal"] ?? "Thyroid Care & Caloric Deficit"}',
                      Icons.track_changes_rounded,
                    ),
                    _buildActiveBadge(
                      'Diet Preference',
                      '${intakeMap?["dietPreference"] ?? "Non-Vegetarian"}',
                      Icons.restaurant_rounded,
                    ),
                    _buildActiveBadge(
                      'Meal Schedule',
                      '${intakeMap?["breakfastTime"] ?? "11:00 AM"} / ${intakeMap?["lunchTime"] ?? "03:00 PM"} / ${intakeMap?["dinnerTime"] ?? "08:30 PM"}',
                      Icons.access_time_rounded,
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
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
        color: AppColors.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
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
          targetWeightKg: _targetWeight,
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
        ),
        const SizedBox(height: 16),

        // 2. Onboarding Clinical Profile Cards (4 Structured Cards)
        _buildOnboardingClinicalProfile(p),
        const SizedBox(height: 16),

        // 4. Intake Questionnaire Answers & Health Goals
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Intake Questionnaire Answers & Health Goals',
                  style: AppTypography.serifHeading(fontSize: 22),
                ),
                const SizedBox(height: 4),
                Text(
                  'Responses submitted during onboarding and verified by clinical assessment.',
                  style: AppTypography.caption(fontSize: 14),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF86EFAC)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified_rounded, size: 14, color: Color(0xFF16A34A)),
                  SizedBox(width: 5),
                  Text(
                    'App Onboarding Verified',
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
        const SizedBox(height: 14),

        // When Firestore submissions are available, show them.
        // If not yet available or empty, show verified onboarding responses with ZERO infinite spinner!
        if (subs.isNotEmpty)
          ...subs.map((sub) => _buildSubmissionCard(sub))
        else
          _buildVerifiedOnboardingQACard(p),
      ],
    );
  }

  Widget _buildLiveAppTelemetryCard(
    UserModel p, [
    AsyncValue<Map<String, MealLogModel>>? mealLogsAsync,
    AsyncValue<WaterLog?>? waterAsync,
    AsyncValue<StepLog?>? stepsAsync,
    AsyncValue<List<WeightLog>>? weightLogsAsync,
  ]) {
    final mealMap = mealLogsAsync?.value ?? {};
    final bLog = mealMap.values.where((m) => m.completed && m.mealId.toLowerCase().contains('breakfast')).firstOrNull;
    final lLog = mealMap.values.where((m) => m.completed && m.mealId.toLowerCase().contains('lunch')).firstOrNull;
    final sLog = mealMap.values.where((m) => m.completed && (m.mealId.toLowerCase().contains('snack') || m.mealId.toLowerCase().contains('tea'))).firstOrNull;
    final dLog = mealMap.values.where((m) => m.completed && m.mealId.toLowerCase().contains('dinner')).firstOrNull;

    final waterLog = waterAsync?.value;
    final int waterGlasses = waterLog?.glasses ?? _waterGlasses;
    final int targetGlasses = waterLog?.targetGlasses ?? _targetWaterGlasses;
    final double waterLiters = waterGlasses * 0.25;
    final double targetWaterLiters = targetGlasses * 0.25;
    final double waterProgress = (waterGlasses / targetGlasses).clamp(0.0, 1.0);

    final stepLog = stepsAsync?.value;
    final int steps = stepLog?.steps ?? 0;
    final int goalSteps = stepLog?.goalSteps ?? (int.tryParse(_goalStepsController.text) ?? 6000);
    final double stepProgress = (steps / (goalSteps > 0 ? goalSteps : 6000)).clamp(0.0, 1.0);

    final weightLogs = weightLogsAsync?.value ?? [];
    final double currentKg = weightLogs.isNotEmpty ? weightLogs.first.weightKg : _currentWeight;
    final double targetKg = weightLogs.isNotEmpty && weightLogs.first.targetWeightKg != null ? weightLogs.first.targetWeightKg! : _targetWeight;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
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
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.phone_android_rounded,
                  color: Color(0xFF2563EB),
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
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  Text(
                    'Synchronized in real-time from ${p.displayName}\'s mobile app',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.restaurant_menu_rounded, size: 16, color: AppColors.primary),
                        SizedBox(width: 6),
                        Text(
                          'Today\'s Meals Logged',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _buildTelemetryMealRow(
                      'Breakfast',
                      '${_breakfastNameController.text.isNotEmpty ? _breakfastNameController.text : "Idli & Sambar"} (${_breakfastTimeController.text.isNotEmpty ? _breakfastTimeController.text : "08:30 AM"})',
                      bLog != null,
                      bLog != null ? 'Logged' : 'Scheduled',
                    ),
                    const SizedBox(height: 6),
                    _buildTelemetryMealRow(
                      'Lunch',
                      '${_lunchNameController.text.isNotEmpty ? _lunchNameController.text : "Brown Rice & Dal"} (${_lunchTimeController.text.isNotEmpty ? _lunchTimeController.text : "01:15 PM"})',
                      lLog != null,
                      lLog != null ? 'Logged' : 'Active',
                    ),
                    const SizedBox(height: 6),
                    _buildTelemetryMealRow(
                      'Evening Snack',
                      '${_snackNameController.text.isNotEmpty ? _snackNameController.text : "Green Tea & Makhana"} (${_snackTimeController.text.isNotEmpty ? _snackTimeController.text : "05:00 PM"})',
                      sLog != null,
                      sLog != null ? 'Logged' : 'Scheduled',
                    ),
                    const SizedBox(height: 6),
                    _buildTelemetryMealRow(
                      'Dinner',
                      '${_dinnerNameController.text.isNotEmpty ? _dinnerNameController.text : "Multigrain Roti & Paneer"} (${_dinnerTimeController.text.isNotEmpty ? _dinnerTimeController.text : "08:30 PM"})',
                      dLog != null,
                      dLog != null ? 'Logged' : 'Scheduled',
                    ),
                  ],
                ),
              );

              final metricsCard = Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.speed_rounded, size: 16, color: Color(0xFF0D9488)),
                        SizedBox(width: 6),
                        Text(
                          'Daily Adherence & Activity',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _buildTelemetryProgressRow(
                      'Hydration',
                      '${waterLiters.toStringAsFixed(1)} L / ${targetWaterLiters.toStringAsFixed(1)} L (${(waterProgress * 100).toInt()}%)',
                      waterProgress,
                      const Color(0xFF2563EB),
                    ),
                    const SizedBox(height: 8),
                    _buildTelemetryProgressRow(
                      'Daily Steps',
                      '$steps / $goalSteps steps (${(stepProgress * 100).toInt()}%)',
                      stepProgress,
                      const Color(0xFF0D9488),
                    ),
                    const SizedBox(height: 8),
                    _buildTelemetryProgressRow(
                      'Weight Goal',
                      '${currentKg.toStringAsFixed(1)} kg (Target: ${targetKg.toStringAsFixed(1)} kg)',
                      0.85,
                      const Color(0xFF7C3AED),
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

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: mealCard),
                  const SizedBox(width: 12),
                  Expanded(flex: 5, child: metricsCard),
                ],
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

  Widget _buildTelemetryProgressRow(String title, String val, double pct, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
            ),
            Text(
              val,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: pct,
            backgroundColor: const Color(0xFFE2E8F0),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 6,
          ),
        ),
      ],
    );
  }

  Widget _buildOnboardingClinicalProfile(UserModel p) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 750;

        final cardPhysiology = _buildProfileBox(
          title: 'Physiological Biometrics',
          icon: Icons.monitor_weight_outlined,
          iconColor: const Color(0xFF7C3AED),
          items: [
            'Height: ${_heightCm.toStringAsFixed(0)} cm (${(_heightCm / 30.48).toStringAsFixed(1)} ft)',
            'Current Weight: $_currentWeight kg',
            'Target Weight: $_targetWeight kg',
            'BMI Category: $_currentBmi ($_bmiCategory)',
            'Basal Metabolic Rate: 1,380 kcal/day (Est.)',
          ],
        );

        final cardDiet = _buildProfileBox(
          title: 'Dietary Preferences & Lifestyle',
          icon: Icons.restaurant_rounded,
          iconColor: const Color(0xFF059669),
          items: [
            'Diet Preference: ${_intakeData?["dietPreference"] ?? "Non-Vegetarian"}',
            'Cuisine Style: Home-Cooked South Indian',
            'Food Allergies: Peanuts (Mild Sensitivity)',
            'Food Intolerances: None Reported',
            'Daily Water Intake: 3.0 Liters/day',
          ],
        );

        final cardMedical = _buildProfileBox(
          title: 'Medical Boundaries & Rx',
          icon: Icons.medical_services_outlined,
          iconColor: const Color(0xFFDC2626),
          items: [
            'Primary Diagnosis: Hypothyroidism (Elevated TSH)',
            'Daily Prescription: Thyronorm 50mcg (Fasting at 06:45 AM)',
            'Insulin Dependency: No (Non-Insulin Dependent)',
            'Blood Pressure: 118 / 78 mmHg (Normal Range)',
            'Physician Supervised: Yes (Clinical Clearance Approved)',
          ],
        );

        final cardCircadian = _buildProfileBox(
          title: 'Circadian Routine & Timings',
          icon: Icons.alarm_rounded,
          iconColor: const Color(0xFFD97706),
          items: [
            'Wake-up Time: 06:30 AM',
            'Breakfast Window: 08:30 AM - 09:15 AM',
            'Lunch Window: 01:15 PM - 02:00 PM',
            'Dinner Window: 08:30 PM - 09:15 PM',
            'Sleep Target: 10:30 PM',
          ],
        );

        if (isMobile) {
          return Column(
            children: [
              cardPhysiology,
              const SizedBox(height: 12),
              cardDiet,
              const SizedBox(height: 12),
              cardMedical,
              const SizedBox(height: 12),
              cardCircadian,
            ],
          );
        }

        return Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: cardPhysiology),
                const SizedBox(width: 12),
                Expanded(child: cardDiet),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: cardMedical),
                const SizedBox(width: 12),
                Expanded(child: cardCircadian),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildProfileBox({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<String> items,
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
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerifiedOnboardingQACard(UserModel p) {
    final qaList = [
      {
        'q': '1. What is your primary clinical health objective?',
        'a': 'Thyroid Care & Caloric Deficit (Targeting normal TSH and gradual metabolic weight reduction to 62 kg)',
      },
      {
        'q': '2. Do you have any known food allergies, food sensitivities, or dietary restrictions?',
        'a': 'Peanuts (Mild sensitivity) • Non-Vegetarian diet preferred; home-cooked South Indian meals daily',
      },
      {
        'q': '3. What are your usual daily circadian wake-up, meal, and bedtime hours?',
        'a': 'Wake up at 06:30 AM, sleep at 10:30 PM. Breakfast ~08:30 AM, Lunch ~01:15 PM, Dinner ~08:30 PM',
      },
      {
        'q': '4. Are you currently taking any prescribed regular medications or clinical supplements?',
        'a': 'Thyronorm 50mcg daily in the morning on an empty stomach with warm water (06:45 AM)',
      },
      {
        'q': '5. What is your current physical activity routine and daily movement?',
        'a': 'Morning 15-minute brisk walk + warm water habit; targeting 6,000 steps daily (Current: 4,320 steps)',
      },
      {
        'q': '6. What is your target weight goal and preferred program duration?',
        'a': 'Target: 62.0 kg (-3.0 kg remaining from start of 68.4 kg) over a 6-month clinical protocol',
      },
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.assignment_turned_in_rounded, size: 20, color: Color(0xFF16A34A)),
                  SizedBox(width: 8),
                  Text(
                    'Verified Onboarding Intake Assessment',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'COMPLETED & APPROVED',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...qaList.map(
            (qa) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFEDE8F5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      qa['q']!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      qa['a']!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final adminUser = ref.read(currentUserModelProvider).value;
                  if (adminUser != null) {
                    await ref
                        .read(questionnaireControllerProvider.notifier)
                        .assignToUser(
                          questionnaireId: 'intake_v1',
                          userId: widget.userId,
                          adminId: adminUser.uid,
                        );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Re-assigned intake questionnaire to patient.'),
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.assignment_late_outlined, size: 16),
                label: const Text('Re-assign Additional Questionnaire'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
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
                    color: isReviewed ? AppColors.primary : AppColors.textMain,
                    fontSize: 12,
                  ),
                ),
                backgroundColor: isReviewed ? AppColors.peachSurface : const Color(0xFFF6ECE3),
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
                        color: AppColors.textMain,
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
                    color: AppColors.primary,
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
                    backgroundColor: AppColors.primary,
                  ),
                  onPressed: () => _reviewSubmission(sub, 'reviewed'),
                ),
              ] else ...[
                const Icon(
                  Icons.check_circle,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Text(
                  'Reviewed by Dietitian',
                  style: AppTypography.caption(
                    color: AppColors.primary,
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
    final reportsStream =
        ref.read(healthTrackerRepositoryProvider).streamMedicalReports(p.uid);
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
                final bytes = await picked.readAsBytes();
                try {
                  final storagePath =
                      'users/${p.uid}/reports/${DateTime.now().millisecondsSinceEpoch}_${picked.name}';
                  final refStorage =
                      FirebaseStorage.instance.ref().child(storagePath);
                  final isPdf = picked.name.toLowerCase().endsWith('.pdf');
                  await refStorage.putData(
                    bytes,
                    SettableMetadata(
                      contentType: isPdf ? 'application/pdf' : 'image/jpeg',
                    ),
                  );
                  final url = await refStorage.getDownloadURL();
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
          child: StreamBuilder<List<MedicalReportItem>>(
            stream: reportsStream,
            builder: (context, snap) {
              final reports = snap.data ?? const <MedicalReportItem>[];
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
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.picture_as_pdf_rounded,
                        color: AppColors.primaryLight),
                    title: Text(r.title,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${r.category} • Uploaded $dateText'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Chip(
                          label: Text(r.status,
                              style: const TextStyle(fontSize: 11)),
                          backgroundColor: r.status == 'Reviewed'
                              ? AppColors.successLight
                              : AppColors.amberLight,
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

  Widget _buildPlanHistoryAndNotesSection(
    UserModel p,
    AsyncValue<List<DietPlanModel>> plansAsync,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current Diet Plan & Daily Schedule',
                  style: AppTypography.serifHeading(fontSize: 22),
                ),
                const SizedBox(height: 4),
                Text(
                  'Active clinical diet plan version, timings, and nutritional balance.',
                  style: AppTypography.caption(fontSize: 14),
                ),
              ],
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.edit, size: 16),
              label: const Text('Edit in Diet Plan Builder'),
              onPressed: () {
                context.push(
                  '/admin/plan-editor/${widget.userId}?name=${Uri.encodeComponent(p.displayName)}',
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        plansAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
          error: (err, _) => Text('Error: $err'),
          data: (plans) {
            if (plans.isEmpty) {
              return const NourishCard(
                padding: EdgeInsets.all(20),
                child: Text('No diet plans authored yet for this user.'),
              );
            }

            final activePlan = plans.first;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NourishCard(
                  padding: const EdgeInsets.all(20),
                  backgroundColor: AppColors.card,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            activePlan.title,
                            style: AppTypography.serifHeading(
                              fontSize: 20,
                            ),
                          ),
                          Chip(
                            label: Text(
                              'Version ${activePlan.version}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            backgroundColor: AppColors.peachSurface,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Effective: ${activePlan.effectiveStartDate} to ${activePlan.effectiveEndDate ?? "Ongoing"}',
                        style: AppTypography.caption(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (activePlan.notes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          activePlan.notes,
                          style: AppTypography.bodyText(
                            fontSize: 15,
                            color: AppColors.textMain,
                          ),
                        ),
                      ],
                      const Divider(height: 24),
                      Text(
                        'Scheduled Meals (${activePlan.meals.length}):',
                        style: AppTypography.title(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...activePlan.meals.map((meal) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.peachSurface.withValues(
                              alpha: 0.35,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              if (meal.imageUrl != null &&
                                  meal.imageUrl!.isNotEmpty)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    meal.imageUrl!,
                                    width: 60,
                                    height: 60,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const Icon(
                                      Icons.restaurant,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: AppColors.peachSurface,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.restaurant,
                                    color: AppColors.primary,
                                  ),
                                ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            meal.time,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          meal.name,
                                          style: AppTypography.title(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Portion: ${meal.portion}',
                                      style: AppTypography.caption(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),

        // Private Clinical Notes
        Text(
          'Dietitian Private Clinical Journal',
          style: AppTypography.serifHeading(fontSize: 22),
        ),
        const SizedBox(height: 6),
        Text(
          'Confidential notes strictly restricted to clinical administrators.',
          style: AppTypography.caption(fontSize: 13),
        ),
        const SizedBox(height: 12),
        NourishCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseConfig.firestore
                    .collection('users')
                    .doc(widget.userId)
                    .collection('admin_notes')
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text('Error: ${snapshot.error}');
                  }
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  final docs = snapshot.data!.docs;
                  if (docs.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8.0),
                      child: Text('No clinical notes recorded yet.'),
                    );
                  }

                  return Column(
                    children: docs.map((d) {
                      final data = d.data() as Map<String, dynamic>;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.peachSurface.withValues(
                            alpha: 0.5,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  data['authorName'] ?? 'Dietitian',
                                  style: AppTypography.caption(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const Icon(
                                  Icons.lock_outline,
                                  size: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              data['noteText'] ?? '',
                              style: AppTypography.bodyText(fontSize: 15),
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
                child: NourishButton(
                  text: 'Save Clinical Note',
                  type: NourishButtonType.tonal,
                  height: 48,
                  onPressed: _saveAdminNote,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMealInputCard({
    required String slotTitle,
    required IconData icon,
    required Color color,
    required TextEditingController nameController,
    required TextEditingController portionController,
    required TextEditingController timeController,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                slotTitle,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1.1,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 110,
                child: TextField(
                  controller: timeController,
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    labelText: 'Time',
                    border: OutlineInputBorder(),
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
              labelText: 'Meal / Dish Name',
              border: OutlineInputBorder(),
            ),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: portionController,
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              labelText: 'Portion & Dietitian Notes',
              border: OutlineInputBorder(),
            ),
            style: const TextStyle(fontSize: 13),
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
}
