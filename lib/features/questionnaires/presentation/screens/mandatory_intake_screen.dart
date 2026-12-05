import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/nourish_text_field.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../controllers/clinical_intake_controller.dart';
import '../../models/clinical_intake_profile.dart';

/// World-Class 3-Step Clinical Health Intake & Onboarding Screen.
/// Captures physiological biometrics, clinical safety boundaries, allergen blacklists,
/// and circadian meal timing synchronization.
class MandatoryIntakeScreen extends ConsumerStatefulWidget {
  final bool isEditing;
  const MandatoryIntakeScreen({super.key, this.isEditing = false});

  @override
  ConsumerState<MandatoryIntakeScreen> createState() =>
      _MandatoryIntakeScreenState();
}

class _MandatoryIntakeScreenState extends ConsumerState<MandatoryIntakeScreen> {
  int _currentStep = 0; // 0: Biometrics, 1: Safety & Allergies, 2: Circadian Timings

  // Step 1 State
  String _gender = 'Female';
  final _ageController = TextEditingController(text: '37');
  final _heightController = TextEditingController(text: '154');
  final _weightController = TextEditingController(text: '65');
  String _primaryGoal = 'Thyroid Care & Caloric Deficit';
  String _dietPreference = 'Non-Vegetarian';

  // Step 2 State
  final Set<String> _selectedAllergies = {'None'};
  final Set<String> _selectedDislikes = {
    'Plain milk',
    'Cheese',
    'Paneer',
    'Butter',
    'Ghee',
  };
  final Set<String> _selectedConditions = {'Hypothyroidism'};
  final _customDislikeController = TextEditingController();

  // Step 3 State
  String _wakeUpTime = '06:30 AM';
  String _bedTime = '10:30 PM';
  String _breakfastTime = '11:00 AM';
  String _lunchTime = '03:00 PM';
  String _dinnerTime = '08:30 PM';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final existing = ref.read(clinicalIntakeProvider);
      setState(() {
        _gender = existing.gender;
        _ageController.text = existing.age.toString();
        _heightController.text = existing.heightCm.toInt().toString();
        _weightController.text = existing.weightKg.toString();
        _primaryGoal = existing.primaryGoal;
        _dietPreference = existing.dietPreference;
        _selectedAllergies.clear();
        _selectedAllergies.addAll(existing.allergies);
        _selectedDislikes.clear();
        _selectedDislikes.addAll(existing.dislikes);
        _selectedConditions.clear();
        _selectedConditions.addAll(existing.medicalConditions);
        _wakeUpTime = existing.wakeUpTime;
        _bedTime = existing.bedTime;
        _breakfastTime = existing.breakfastTime;
        _lunchTime = existing.lunchTime;
        _dinnerTime = existing.dinnerTime;
      });
    });
  }

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _customDislikeController.dispose();
    super.dispose();
  }

  double get _currentHeight => double.tryParse(_heightController.text) ?? 154.0;
  double get _currentWeight => double.tryParse(_weightController.text) ?? 65.0;
  int get _currentAge => int.tryParse(_ageController.text) ?? 37;

  double get _computedBmi {
    if (_currentHeight <= 0) return 0.0;
    final hM = _currentHeight / 100.0;
    return double.parse((_currentWeight / (hM * hM)).toStringAsFixed(1));
  }

  String get _bmiCategory {
    final b = _computedBmi;
    if (b < 18.5) return 'Underweight';
    if (b < 25.0) return 'Healthy Weight';
    if (b < 30.0) return 'Overweight';
    return 'Obesity';
  }

  Color get _bmiCategoryColor {
    final b = _computedBmi;
    if (b < 18.5) return const Color(0xFF3B82F6); // Blue
    if (b < 25.0) return const Color(0xFF10B981); // Green
    if (b < 30.0) return const Color(0xFFF59E0B); // Amber
    return const Color(0xFFEF4444); // Red
  }

  int get _estimatedBmr {
    if (_gender.toLowerCase().contains('female')) {
      final bmr = (10 * _currentWeight) + (6.25 * _currentHeight) - (5 * _currentAge) - 161;
      return bmr.round().clamp(1000, 3000);
    } else {
      final bmr = (10 * _currentWeight) + (6.25 * _currentHeight) - (5 * _currentAge) + 5;
      return bmr.round().clamp(1200, 3500);
    }
  }

  String get _circadianFastingWindow {
    final d = _parseTimeOfDay(_dinnerTime);
    final b = _parseTimeOfDay(_breakfastTime);
    if (d == null || b == null) return '14h 30m Fasting Window';

    final dinnerMins = d.hour * 60 + d.minute;
    final bfastMins = b.hour * 60 + b.minute;

    int totalMins;
    if (bfastMins >= dinnerMins) {
      totalMins = bfastMins - dinnerMins;
    } else {
      totalMins = (24 * 60 - dinnerMins) + bfastMins;
    }

    final h = totalMins ~/ 60;
    final m = totalMins % 60;
    if (m == 0) {
      return '$h hrs Overnight Fasting Rest';
    } else {
      return '$h hrs $m mins Overnight Fasting Rest';
    }
  }

  void _loadDrKayalPreset() {
    setState(() {
      _wakeUpTime = '06:30 AM';
      _breakfastTime = '11:00 AM';
      _lunchTime = '03:00 PM';
      _dinnerTime = '08:30 PM';
      _bedTime = '10:30 PM';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Loaded Rumetha 11:00 AM late breakfast schedule!'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _loadStandardMorningPreset() {
    setState(() {
      _wakeUpTime = '06:00 AM';
      _breakfastTime = '08:30 AM';
      _lunchTime = '01:00 PM';
      _dinnerTime = '08:00 PM';
      _bedTime = '10:00 PM';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Loaded Standard 8:30 AM morning schedule!'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _submitIntake() async {
    final existing = ref.read(clinicalIntakeProvider);
    final authUser = FirebaseAuth.instance.currentUser;
    final user = ref.read(currentUserModelProvider).value;
    final alreadyApproved =
        existing.status == 'approved' ||
        (user?.dietitianApproved == true && !existing.hasPendingApproval);
    if (alreadyApproved && !widget.isEditing) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Clinical intake is already approved.'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
      return;
    }
    final patientUid = authUser?.uid ?? user?.uid ?? 'active_patient';

    final profile = ClinicalIntakeProfile(
      userId: patientUid,
      gender: _gender,
      age: _currentAge,
      heightCm: _currentHeight,
      weightKg: _currentWeight,
      primaryGoal: _primaryGoal,
      dietPreference: _dietPreference,
      allergies: _selectedAllergies.toList(),
      dislikes: _selectedDislikes.toList(),
      medicalConditions: _selectedConditions.toList(),
      wakeUpTime: _wakeUpTime,
      bedTime: _bedTime,
      breakfastTime: _breakfastTime,
      lunchTime: _lunchTime,
      dinnerTime: _dinnerTime,
      isCompleted: true,
      completedAt: DateTime.now(),
    );

    if (widget.isEditing) {
      await ref.read(clinicalIntakeProvider.notifier).submitIntakeChanges(profile);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.pending_actions_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Clinical intake updates submitted for Dietitian approval!',
                ),
              ),
            ],
          ),
          backgroundColor: Color(0xFFD97706),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      await ref.read(clinicalIntakeProvider.notifier).saveProfile(profile);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.hourglass_top_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Clinical intake submitted for Dietitian approval! Dr. Ananya Sharma is reviewing your profile.',
                ),
              ),
            ],
          ),
          backgroundColor: Color(0xFFD97706),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    if (context.mounted) {
      context.go('/app/today');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : Colors.white;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    final intake = ref.watch(clinicalIntakeProvider);
    final userModel = ref.watch(currentUserModelProvider).value;
    final hasRealProfile =
        userModel != null || intake.userId != 'guest_patient';
    final isApprovedFromFirebase =
        hasRealProfile &&
        (intake.status == 'approved' ||
            ((userModel?.dietitianApproved ?? false) &&
                !intake.hasPendingApproval));
    final isPendingFromFirebase =
        hasRealProfile &&
        !isApprovedFromFirebase &&
        (intake.hasPendingApproval || intake.status == 'pending_approval');

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          widget.isEditing
              ? 'Edit Clinical Health Intake'
              : 'Clinical Health Intake',
          style: AppTypography.serifHeading(fontSize: 20, color: textColor),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () {
            if (widget.isEditing && context.canPop()) {
              context.pop();
            } else {
              context.go('/app/today');
            }
          },
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Step ${_currentStep + 1} of 3',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Interactive 3-Stage Progress Stepper Header
            _buildInteractiveStepperHeader(isDark, borderColor),

            // Continuous Progress Bar
            LinearProgressIndicator(
              value: (_currentStep + 1) / 3.0,
              backgroundColor: isDark
                  ? const Color(0xFF2C3549)
                  : const Color(0xFFE5DAEE),
              color: AppColors.primary,
              minHeight: 3.5,
            ),

            // 2. Step Form Content Area
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isApprovedFromFirebase && !widget.isEditing)
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCEBDD),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFF10B981)
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.verified_user_rounded,
                                    color: Color(0xFF047857)),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Clinical Intake Approved. Duplicate submissions are locked; request an admin-controlled revision if corrections are needed.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF065F46),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (isPendingFromFirebase)
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8E8C9),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFF59E0B)
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.hourglass_top_rounded,
                                    color: Color(0xFFB45309)),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Clinical Intake Submitted • Awaiting Dietitian Approval.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF92400E),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (widget.isEditing) _buildDietitianNoticeBanner(),
                        _buildCurrentStepView(
                          isDark,
                          surfaceColor,
                          borderColor,
                          textColor,
                          secondaryTextColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // 3. Bottom Controls Bar
            _buildBottomControls(
              isDark,
              surfaceColor,
              borderColor,
              isApprovedLocked: isApprovedFromFirebase && !widget.isEditing,
              isPendingLocked: isPendingFromFirebase && !widget.isEditing,
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // INTERACTIVE STEPPER HEADER
  // =========================================================================
  Widget _buildInteractiveStepperHeader(bool isDark, Color borderColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border(bottom: BorderSide(color: borderColor, width: 1.0)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Row(
            children: [
              Expanded(
                child: _buildStepTab(
                  index: 0,
                  icon: Icons.tune_rounded,
                  label: 'Biometrics',
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: isDark ? Colors.white24 : Colors.black26,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStepTab(
                  index: 1,
                  icon: Icons.shield_rounded,
                  label: 'Safety',
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: isDark ? Colors.white24 : Colors.black26,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStepTab(
                  index: 2,
                  icon: Icons.access_time_filled_rounded,
                  label: 'Circadian',
                  isDark: isDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepTab({
    required int index,
    required IconData icon,
    required String label,
    required bool isDark,
  }) {
    final isSelected = _currentStep == index;
    final isCompleted = _currentStep > index;

    return InkWell(
      onTap: () => setState(() => _currentStep = index),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.12)
              : (isCompleted
                    ? (isDark
                          ? const Color(0xFF1E3A2F)
                          : const Color(0xFFDCFCE7))
                    : Colors.transparent),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : (isCompleted
                      ? const Color(0xFF16A34A)
                      : (isDark ? AppColors.borderDark : AppColors.borderLight)),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isCompleted ? Icons.check_circle_rounded : icon,
              size: 16,
              color: isSelected
                  ? AppColors.primary
                  : (isCompleted
                        ? const Color(0xFF16A34A)
                        : (isDark ? Colors.white60 : Colors.black54)),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: isSelected
                      ? AppColors.primary
                      : (isCompleted
                            ? const Color(0xFF16A34A)
                            : (isDark ? Colors.white70 : Colors.black87)),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDietitianNoticeBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF59E0B), width: 1.2),
      ),
      child: const Row(
        children: [
          Icon(Icons.pending_actions_rounded, color: Color(0xFFB45309), size: 22),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Dietitian Approval Required: Changes to your clinical biometrics, allergies, or circadian timings will be reviewed by Dietitian Ananya for medical safety before activating in your portal.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStepView(
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    Color textColor,
    Color secondaryTextColor,
  ) {
    switch (_currentStep) {
      case 0:
        return _buildStep1Biometrics(
          isDark,
          surfaceColor,
          borderColor,
          textColor,
          secondaryTextColor,
        );
      case 1:
        return _buildStep2AllergiesAndSafety(
          isDark,
          surfaceColor,
          borderColor,
          textColor,
          secondaryTextColor,
        );
      case 2:
      default:
        return _buildStep3CircadianTimings(
          isDark,
          surfaceColor,
          borderColor,
          textColor,
          secondaryTextColor,
        );
    }
  }

  // =========================================================================
  // STEP 1: BIOMETRICS & BMR ENGINE
  // =========================================================================
  Widget _buildStep1Biometrics(
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    Color textColor,
    Color secondaryTextColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '1. Physical Metrics & Health Goals',
          style: AppTypography.serifHeading(fontSize: 24, color: textColor),
        ),
        const SizedBox(height: 6),
        Text(
          'These details are mandatory to calculate your Basal Metabolic Rate (BMR) and safe caloric boundaries.',
          style: AppTypography.caption(fontSize: 14, color: secondaryTextColor),
        ),
        const SizedBox(height: 20),

        // Biological Sex Selector
        Text(
          'Biological Sex (Required for BMR formula)',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: textColor,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildGenderCard(
                label: 'Female',
                icon: Icons.female_rounded,
                selected: _gender == 'Female',
                onTap: () => setState(() => _gender = 'Female'),
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildGenderCard(
                label: 'Male',
                icon: Icons.male_rounded,
                selected: _gender == 'Male',
                onTap: () => setState(() => _gender = 'Male'),
                isDark: isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Metrics Row: Age, Height, Weight
        Row(
          children: [
            Expanded(
              child: NourishTextField(
                label: 'Age',
                hint: '37',
                controller: _ageController,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: NourishTextField(
                label: 'Height (cm)',
                hint: '154',
                controller: _heightController,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: NourishTextField(
                label: 'Weight (kg)',
                hint: '65',
                controller: _weightController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // LIVE DYNAMIC BMI & BMR PHYSIOLOGICAL GAUGE CARD
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CALCULATED BMI',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$_computedBmi',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.bold,
                              color: _bmiCategoryColor,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _bmiCategoryColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _bmiCategoryColor.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              _bmiCategory,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: _bmiCategoryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'ESTIMATED BMR',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_estimatedBmr kcal',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF16A34A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Basal burn / day',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // CONTINUOUS COLOR SPECTRUM BAR
              _buildBmiSpectrumBar(_computedBmi, isDark),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Primary Health Goal
        Text(
          'Primary Health Goal',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: textColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Dietitian Ananya designs your macronutrient ratios based on this clinical objective.',
          style: AppTypography.caption(fontSize: 12, color: secondaryTextColor),
        ),
        const SizedBox(height: 10),
        _buildGoalSelector(isDark, surfaceColor, borderColor, textColor),

        const SizedBox(height: 20),

        // Dietary Preference
        Text(
          'Dietary Preference',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: textColor,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _buildPreferenceCard(
              'Non-Vegetarian',
              Icons.restaurant_rounded,
              isDark,
            ),
            _buildPreferenceCard('Vegetarian', Icons.eco_rounded, isDark),
            _buildPreferenceCard('Eggetarian', Icons.egg_alt_rounded, isDark),
            _buildPreferenceCard('Jain / Vegan', Icons.spa_rounded, isDark),
          ],
        ),
      ],
    );
  }

  Widget _buildBmiSpectrumBar(double bmi, bool isDark) {
    // Normalization clamp 15.0 to 35.0
    final ratio = ((bmi - 15.0) / (35.0 - 15.0)).clamp(0.03, 0.97);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Live Pin Position Marker
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final leftOffset = (w * ratio) - 12;

            return SizedBox(
              height: 18,
              child: Stack(
                children: [
                  Positioned(
                    left: leftOffset.clamp(0.0, w - 24),
                    child: Column(
                      children: [
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          size: 20,
                          color: _bmiCategoryColor,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        // Continuous Gradient Spectrum
        Container(
          height: 10,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            gradient: const LinearGradient(
              colors: [
                Color(0xFF3B82F6), // Underweight (<18.5)
                Color(0xFF10B981), // Healthy (18.5-24.9)
                Color(0xFFF59E0B), // Overweight (25-29.9)
                Color(0xFFEF4444), // Obesity (30+)
              ],
              stops: [0.15, 0.45, 0.75, 1.0],
            ),
          ),
        ),

        const SizedBox(height: 6),

        // Scale Indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text(
              '<18.5',
              style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
            ),
            Text(
              '18.5 - 24.9 (Healthy)',
              style: TextStyle(
                fontSize: 10,
                color: Color(0xFF10B981),
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '25 - 29.9',
              style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
            ),
            Text(
              '30+',
              style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGoalSelector(
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    Color textColor,
  ) {
    final goals = [
      {
        'title': 'Weight loss',
        'icon': Icons.trending_down_rounded,
        'subtitle': 'Sustainable calorie deficit with high satiety',
      },
      {
        'title': 'Weight gain',
        'icon': Icons.trending_up_rounded,
        'subtitle': 'Nutrient-dense surplus for healthy weight gain',
      },
      {
        'title': 'Body recom',
        'icon': Icons.balance_rounded,
        'subtitle': 'Simultaneous fat loss and lean muscle preservation',
      },
      {
        'title': 'Muscle building',
        'icon': Icons.fitness_center_rounded,
        'subtitle': 'High-protein meals timed around strength training',
      },
      {
        'title': 'Sports',
        'icon': Icons.directions_run_rounded,
        'subtitle': 'Athletic endurance, recovery & fueling nutrition',
      },
      {
        'title': 'Thyroid Care & Caloric Deficit',
        'icon': Icons.health_and_safety_rounded,
        'subtitle': 'Endocrine metabolic pacing & iodine balance',
      },
      {
        'title': 'PCOS / PCOD Management',
        'icon': Icons.female_rounded,
        'subtitle': 'Insulin sensitivity & hormone stabilization',
      },
      {
        'title': 'Type 2 Diabetes Balance',
        'icon': Icons.bloodtype_rounded,
        'subtitle': 'Low glycemic index & postprandial control',
      },
    ];

    return Column(
      children: goals.map((g) {
        final title = g['title'] as String;
        final isSelected = _primaryGoal == title;
        final icon = g['icon'] as IconData;
        final subtitle = g['subtitle'] as String;

        return Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: InkWell(
            onTap: () => setState(() => _primaryGoal = title),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.1)
                    : surfaceColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? AppColors.primary : borderColor,
                  width: isSelected ? 1.8 : 1.0,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? AppColors.primary
                          : (isDark
                                ? AppColors.selectedSurfaceDark
                                : const Color(0xFFF1EDF7)),
                    ),
                    child: Icon(
                      icon,
                      size: 18,
                      color: isSelected ? Colors.white : AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w600,
                            color: isSelected ? AppColors.primary : textColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPreferenceCard(String text, IconData icon, bool isDark) {
    final isSelected = _dietPreference == text;

    return InkWell(
      onTap: () => setState(() => _dietPreference = text),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.12)
              : (isDark ? AppColors.surfaceDark : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected
                  ? AppColors.primary
                  : (isDark ? Colors.white60 : Colors.black54),
            ),
            const SizedBox(width: 8),
            Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected
                    ? AppColors.primary
                    : (isDark ? Colors.white : Colors.black87),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // STEP 2: ALLERGIES, SAFETY & DISLIKES
  // =========================================================================
  Widget _buildStep2AllergiesAndSafety(
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    Color textColor,
    Color secondaryTextColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '2. Medical Safety, Allergies & Dislikes',
          style: AppTypography.serifHeading(fontSize: 24, color: textColor),
        ),
        const SizedBox(height: 6),
        Text(
          'Mandatory for life safety. Ensure any adverse allergens and severe food intolerances are documented.',
          style: AppTypography.caption(fontSize: 14, color: secondaryTextColor),
        ),
        const SizedBox(height: 20),

        // Food Allergies Section (Life Safety Warning)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFDC2626).withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFDC2626).withValues(alpha: 0.25),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.shield_rounded,
                    size: 20,
                    color: Color(0xFFDC2626),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Food Allergies & Intolerances (Mandatory)',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Blacklists matching recipes and prevents high-risk food combinations in your plan.',
                style: TextStyle(fontSize: 11.5, color: Color(0xFF991B1B)),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildAllergyChip('None', Icons.check_circle_outline_rounded),
                  _buildAllergyChip(
                    'Lactose / Dairy',
                    Icons.local_cafe_rounded,
                  ),
                  _buildAllergyChip('Gluten / Wheat', Icons.grass_rounded),
                  _buildAllergyChip('Peanuts / Tree Nuts', Icons.eco_rounded),
                  _buildAllergyChip(
                    'Shellfish / Seafood',
                    Icons.set_meal_rounded,
                  ),
                  _buildAllergyChip('Eggs', Icons.egg_rounded),
                  _buildAllergyChip('Soy', Icons.spa_rounded),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Food Dislikes Section
        Text(
          'Food Dislikes & Avoidances',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: textColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Foods you dislike will never be prescribed in your meal combinations.',
          style: AppTypography.caption(fontSize: 12, color: secondaryTextColor),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildDislikeChip('Plain milk'),
            _buildDislikeChip('Cheese'),
            _buildDislikeChip('Paneer'),
            _buildDislikeChip('Butter'),
            _buildDislikeChip('Ghee'),
            _buildDislikeChip('Mutton'),
            _buildDislikeChip('Bitter gourd'),
            _buildDislikeChip('Mushroom'),
            _buildDislikeChip('Eggplant / Brinjal'),
            _buildDislikeChip('Raw onions'),
            ..._selectedDislikes
                .where(
                  (d) => ![
                    'Plain milk',
                    'Cheese',
                    'Paneer',
                    'Butter',
                    'Ghee',
                    'Mutton',
                    'Bitter gourd',
                    'Mushroom',
                    'Eggplant / Brinjal',
                    'Raw onions',
                  ].contains(d),
                )
                .map((d) => _buildDislikeChip(d, isCustom: true)),
          ],
        ),
        const SizedBox(height: 14),

        // Add Custom Dislike
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _customDislikeController,
                decoration: InputDecoration(
                  hintText: 'Add other specific dislike (e.g. Okra)...',
                  hintStyle: const TextStyle(fontSize: 12),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () {
                final txt = _customDislikeController.text.trim();
                if (txt.isNotEmpty) {
                  setState(() {
                    _selectedDislikes.add(txt);
                    _customDislikeController.clear();
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // Medical Conditions
        Text(
          'Existing Medical Conditions',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: textColor,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildConditionChip('None'),
            _buildConditionChip('Hypothyroidism'),
            _buildConditionChip('Type 2 Diabetes'),
            _buildConditionChip('Hypertension (High BP)'),
            _buildConditionChip('PCOS / PCOD'),
            _buildConditionChip('Hyperuricemia / Gout'),
          ],
        ),
      ],
    );
  }

  // =========================================================================
  // STEP 3: CIRCADIAN DAILY TIMINGS (DIET2DINE CORE)
  // =========================================================================
  Widget _buildStep3CircadianTimings(
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    Color textColor,
    Color secondaryTextColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '3. Circadian Eating Schedule',
          style: AppTypography.serifHeading(fontSize: 24, color: textColor),
        ),
        const SizedBox(height: 6),
        Text(
          'Diet2Dine aligns meals to your body clock. Select your daily wake-up and target meal hours.',
          style: AppTypography.caption(fontSize: 14, color: secondaryTextColor),
        ),
        const SizedBox(height: 18),

        // Quick Preset Buttons
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _loadDrKayalPreset,
                icon: const Icon(Icons.wb_sunny_rounded, size: 16),
                label: const Text('Rumetha 11 AM Preset'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFD97706),
                  side: BorderSide(
                    color: const Color(0xFFD97706).withValues(alpha: 0.5),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _loadStandardMorningPreset,
                icon: const Icon(Icons.alarm_rounded, size: 16),
                label: const Text('Standard 8:30 AM'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.5),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // VISUAL CIRCADIAN DAILY TIMELINE & FASTING WINDOW
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.bedtime_rounded,
                    color: Color(0xFF8B5CF6),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Circadian Fasting Balance',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _circadianFastingWindow,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF8B5CF6),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Overnight metabolic rest from dinner ($_dinnerTime) to breakfast ($_breakfastTime) allows healthy insulin sensitivity and cellular renewal.',
                style: TextStyle(fontSize: 12, color: secondaryTextColor),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Circadian Slots List
        _buildCircadianSlotTile(
          label: 'Wake-Up Time',
          time: _wakeUpTime,
          icon: Icons.wb_twilight_rounded,
          onSelected: (t) => setState(() => _wakeUpTime = t),
          isDark: isDark,
          borderColor: borderColor,
        ),
        const SizedBox(height: 10),
        _buildCircadianSlotTile(
          label: 'Breakfast Target Time',
          time: _breakfastTime,
          icon: Icons.breakfast_dining_rounded,
          onSelected: (t) => setState(() => _breakfastTime = t),
          isDark: isDark,
          borderColor: borderColor,
        ),
        const SizedBox(height: 10),
        _buildCircadianSlotTile(
          label: 'Lunch Target Time',
          time: _lunchTime,
          icon: Icons.lunch_dining_rounded,
          onSelected: (t) => setState(() => _lunchTime = t),
          isDark: isDark,
          borderColor: borderColor,
        ),
        const SizedBox(height: 10),
        _buildCircadianSlotTile(
          label: 'Dinner Target Time',
          time: _dinnerTime,
          icon: Icons.dinner_dining_rounded,
          onSelected: (t) => setState(() => _dinnerTime = t),
          isDark: isDark,
          borderColor: borderColor,
        ),
        const SizedBox(height: 10),
        _buildCircadianSlotTile(
          label: 'Bedtime',
          time: _bedTime,
          icon: Icons.bedtime_rounded,
          onSelected: (t) => setState(() => _bedTime = t),
          isDark: isDark,
          borderColor: borderColor,
        ),
      ],
    );
  }

  // =========================================================================
  // HELPER WIDGETS
  // =========================================================================
  Widget _buildGenderCard({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.12)
              : (isDark ? AppColors.surfaceDark : Colors.black.withValues(alpha: 0.03)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : (isDark ? AppColors.borderDark : Colors.black.withValues(alpha: 0.1)),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected ? AppColors.primary : AppColors.textSecondary,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                color: selected
                    ? AppColors.primary
                    : (isDark ? Colors.white70 : AppColors.textMain),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllergyChip(String text, [IconData? icon]) {
    final isSelected = _selectedAllergies.contains(text);
    return FilterChip(
      avatar: icon != null
          ? Icon(
              icon,
              size: 16,
              color: isSelected
                  ? const Color(0xFFDC2626)
                  : AppColors.textSecondary,
            )
          : null,
      label: Text(text),
      selected: isSelected,
      selectedColor: const Color(0xFFDC2626).withValues(alpha: 0.2),
      checkmarkColor: const Color(0xFFDC2626),
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xFFDC2626) : AppColors.textMain,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        fontSize: 12,
      ),
      onSelected: (val) {
        setState(() {
          if (text == 'None') {
            _selectedAllergies.clear();
            _selectedAllergies.add('None');
          } else {
            _selectedAllergies.remove('None');
            if (val) {
              _selectedAllergies.add(text);
            } else {
              _selectedAllergies.remove(text);
              if (_selectedAllergies.isEmpty) _selectedAllergies.add('None');
            }
          }
        });
      },
    );
  }

  Widget _buildDislikeChip(String text, {bool isCustom = false}) {
    final isSelected = _selectedDislikes.contains(text);
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text),
          if (isCustom) ...[
            const SizedBox(width: 4),
            const Icon(Icons.close_rounded, size: 14),
          ],
        ],
      ),
      selected: isSelected,
      selectedColor: const Color(0xFFD97706).withValues(alpha: 0.15),
      checkmarkColor: const Color(0xFFD97706),
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xFFD97706) : AppColors.textMain,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        fontSize: 12,
      ),
      onSelected: (val) {
        setState(() {
          if (isCustom && !val) {
            _selectedDislikes.remove(text);
          } else if (val) {
            _selectedDislikes.add(text);
          } else {
            _selectedDislikes.remove(text);
          }
        });
      },
    );
  }

  Widget _buildConditionChip(String text) {
    final isSelected = _selectedConditions.contains(text);
    return FilterChip(
      label: Text(text),
      selected: isSelected,
      selectedColor: AppColors.primary.withValues(alpha: 0.15),
      checkmarkColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primary : AppColors.textMain,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        fontSize: 12,
      ),
      onSelected: (val) {
        setState(() {
          if (text == 'None') {
            _selectedConditions.clear();
            _selectedConditions.add('None');
          } else {
            _selectedConditions.remove('None');
            if (val) {
              _selectedConditions.add(text);
            } else {
              _selectedConditions.remove(text);
              if (_selectedConditions.isEmpty) _selectedConditions.add('None');
            }
          }
        });
      },
    );
  }

  Widget _buildCircadianSlotTile({
    required String label,
    required String time,
    required IconData icon,
    required ValueChanged<String> onSelected,
    required bool isDark,
    required Color borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
          InkWell(
            onTap: () async {
              final tod =
                  _parseTimeOfDay(time) ?? const TimeOfDay(hour: 11, minute: 0);
              final chosen = await showTimePicker(
                context: context,
                initialTime: tod,
              );
              if (chosen != null) {
                final formatted = _formatTimeOfDay(chosen);
                onSelected(formatted);
              }
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    time,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.edit_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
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

  String _formatTimeOfDay(TimeOfDay tod) {
    final period = tod.period == DayPeriod.am ? 'AM' : 'PM';
    final hour = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
    final minute = tod.minute.toString().padLeft(2, '0');
    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  // =========================================================================
  // BOTTOM NAVIGATION BAR
  // =========================================================================
  Widget _buildBottomControls(
    bool isDark,
    Color surfaceColor,
    Color borderColor, {
    bool isApprovedLocked = false,
    bool isPendingLocked = false,
  }) {
    final hideSubmitOnFinalStep =
        _currentStep == 2 && (isApprovedLocked || isPendingLocked);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Row(
            children: [
              if (_currentStep > 0) ...[
                OutlinedButton(
                  onPressed: () => setState(() => _currentStep--),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.arrow_back_rounded, size: 16),
                      SizedBox(width: 6),
                      Text('Back', style: TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: hideSubmitOnFinalStep
                    ? Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: isApprovedLocked
                              ? const Color(0xFFDCEBDD)
                              : const Color(0xFFF8E8C9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          isApprovedLocked
                              ? 'Approved by Dietitian'
                              : 'Pending Dietitian Approval',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: isApprovedLocked
                                ? const Color(0xFF047857)
                                : const Color(0xFFB45309),
                          ),
                        ),
                      )
                    : ElevatedButton(
                  onPressed: () {
                    if (_currentStep < 2) {
                      setState(() => _currentStep++);
                    } else {
                      _submitIntake();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 1.5,
                  ),
                  child: Text(
                    _currentStep == 2
                        ? (widget.isEditing
                              ? 'Submit Changes for Dietitian Approval'
                              : 'Submit for Dietitian Approval')
                        : 'Continue to Step ${_currentStep + 2}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
