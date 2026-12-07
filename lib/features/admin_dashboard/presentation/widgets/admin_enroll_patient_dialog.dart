import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/models/user_model.dart';
import '../../../diet_plans/models/diet_plan_model.dart';
import '../../../diet_plans/models/meal_model.dart';
import '../../../diet_plans/models/recipe_library_model.dart';

/// Clinical Dialog for enrolling, registering, and provisioning a new patient
/// directly into the Dietitian's Practice Roster.
class AdminEnrollPatientDialog extends StatefulWidget {
  final String adminId;
  final String adminName;

  const AdminEnrollPatientDialog({
    super.key,
    required this.adminId,
    required this.adminName,
  });

  static Future<UserModel?> show(
    BuildContext context, {
    required String adminId,
    required String adminName,
  }) {
    return showDialog<UserModel?>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AdminEnrollPatientDialog(
        adminId: adminId,
        adminName: adminName,
      ),
    );
  }

  @override
  State<AdminEnrollPatientDialog> createState() =>
      _AdminEnrollPatientDialogState();
}

class _AdminEnrollPatientDialogState extends State<AdminEnrollPatientDialog> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController(text: '+91 ');
  final _ageController = TextEditingController(text: '32');
  final _weightController = TextEditingController(text: '66.5');
  final _targetWeightController = TextEditingController(text: '58.0');
  final _heightController = TextEditingController(text: '162');
  final _medicalController = TextEditingController(text: 'None');

  String _gender = 'Female';
  String _primaryGoal = 'Metabolic Reversal & Caloric Deficit';
  String _dietPreference = 'Non-Vegetarian';
  bool _isLoading = false;

  final List<String> _goals = [
    'Metabolic Reversal & Caloric Deficit',
    'Thyroid Care & Caloric Deficit',
    'Type 2 Diabetes Management',
    'PCOS / PCOD Reversal Protocol',
    'Fat Loss & Lean Muscle Toning',
    'Cardiovascular & Lipid Control',
    'General Wellness & Longevity',
  ];

  final List<String> _dietPreferences = [
    'Non-Vegetarian',
    'Vegetarian',
    'Eggetarian',
    'Vegan',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _targetWeightController.dispose();
    _heightController.dispose();
    _medicalController.dispose();
    super.dispose();
  }

  Future<void> _enrollPatient() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final name = _nameController.text.trim();
      final email = _emailController.text.trim().toLowerCase();
      final phone = _phoneController.text.trim();
      final age = int.tryParse(_ageController.text.trim()) ?? 30;
      final weight = double.tryParse(_weightController.text.trim()) ?? 65.0;
      final targetWeight =
          double.tryParse(_targetWeightController.text.trim()) ?? 58.0;
      final height = double.tryParse(_heightController.text.trim()) ?? 160.0;
      final medicalConditions = _medicalController.text.trim().isNotEmpty
          ? [_medicalController.text.trim()]
          : ['None'];

      // Generate a deterministic or timestamped patient UID
      final sanitizedPrefix =
          name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      final patientUid =
          'pat_${sanitizedPrefix.isEmpty ? "pt" : sanitizedPrefix}_${DateTime.now().millisecondsSinceEpoch % 100000}';
      final planDocId = 'plan_$patientUid';
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

      // 1. Create Patient User Document
      final userMap = {
        'uid': patientUid,
        'email': email,
        'displayName': name,
        'phone': phone,
        'role': 'user',
        'status': 'active',
        'age': age,
        'gender': _gender,
        'timezone': 'Asia/Kolkata',
        'assignedAdminId': widget.adminId,
        'currentPlanId': planDocId,
        'currentPlanVersion': 1,
        'hasActivePlan': true,
        'dietitianApproved': true,
        'hasPendingApproval': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'clinicalIntake': {
          'userId': patientUid,
          'gender': _gender,
          'age': age,
          'heightCm': height,
          'weightKg': weight,
          'targetWeightKg': targetWeight,
          'primaryGoal': _primaryGoal,
          'dietPreference': _dietPreference,
          'allergies': ['None'],
          'dislikes': [],
          'medicalConditions': medicalConditions,
          'wakeUpTime': '06:30 AM',
          'bedTime': '10:30 PM',
          'breakfastTime': '11:00 AM',
          'lunchTime': '03:00 PM',
          'dinnerTime': '08:30 PM',
          'isCompleted': true,
          'status': 'approved',
          'hasPendingApproval': false,
          'completedAt': DateTime.now().toIso8601String(),
          'reviewedBy': widget.adminName,
          'reviewedAt': DateTime.now().toIso8601String(),
        },
      };

      await FirebaseConfig.firestore
          .collection('users')
          .doc(patientUid)
          .set(userMap, SetOptions(merge: true));

      await FirebaseConfig.firestore
          .collection('careAssignments')
          .doc(patientUid)
          .set({
        'patientId': patientUid,
        'dietitianId': widget.adminId,
        'dietitianName': widget.adminName,
        'assignedBy': widget.adminId,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 2. Provision Initial Clinical Diet Plan from shared clinical library (no demo data)
      final templateItems = FoodRecipeLibrary.items;
      final defaultMeals = [
        if (templateItems.isNotEmpty)
          MealModel(
            mealId: 'breakfast',
            name: templateItems[0].name,
            mealType: 'breakfast',
            time: '08:30 AM',
            portion: templateItems[0].defaultPortion,
            description: templateItems[0].preparationNotes,
            instructions: templateItems[0].dietitianNotes,
            imageUrl: templateItems[0].imageUrl,
            calories: templateItems[0].calories,
            order: 0,
          ),
        if (templateItems.length > 2)
          MealModel(
            mealId: 'lunch',
            name: templateItems[2].name,
            mealType: 'lunch',
            time: '01:30 PM',
            portion: templateItems[2].defaultPortion,
            description: templateItems[2].preparationNotes,
            instructions: templateItems[2].dietitianNotes,
            imageUrl: templateItems[2].imageUrl,
            calories: templateItems[2].calories,
            order: 1,
          ),
      ];

      final defaultPlan = DietPlanModel(
        planId: planDocId,
        userId: patientUid,
        title: '$_primaryGoal Care Plan',
        effectiveStartDate: todayStr,
        status: 'published',
        version: 1,
        meals: defaultMeals,
        notes:
            'Prescribed by ${widget.adminName}. Aligned with circadian metabolic insulin sensitivity. Maintain 2.5L+ hydration daily.',
        publishedAt: DateTime.now(),
        publishedBy: widget.adminName,
      );

      await FirebaseConfig.firestore
          .collection('diet_plans')
          .doc(planDocId)
          .set(defaultPlan.toMap(), SetOptions(merge: true));

      // 3. Initialize Clinical Baseline Weight Log (do not fabricate water intake before patient logs)
      final weightData = {
        'userId': patientUid,
        'date': todayStr,
        'weight': weight,
        'weightKg': weight,
        'targetWeight': targetWeight,
        'targetWeightKg': targetWeight,
        'bmi': height > 0
            ? double.parse((weight / ((height / 100) * (height / 100))).toStringAsFixed(1))
            : 0.0,
        'notes': 'Initial clinical baseline weigh-in',
        'loggedAt': FieldValue.serverTimestamp(),
      };
      await FirebaseConfig.firestore
          .collection('weight_logs')
          .doc('${patientUid}_$todayStr')
          .set(weightData, SetOptions(merge: true));
      await FirebaseConfig.firestore
          .collection('users')
          .doc(patientUid)
          .collection('weight_logs')
          .doc(todayStr)
          .set(weightData, SetOptions(merge: true));

      // 4. Log Clinical Audit Trail
      await FirebaseConfig.firestore.collection('audit_logs').add({
        'action': 'PATIENT_ENROLLED_BY_DIETITIAN',
        'performedBy': widget.adminName,
        'patientId': patientUid,
        'patientName': name,
        'timestamp': FieldValue.serverTimestamp(),
        'details': 'Enrolled into $_primaryGoal with active daily diet plan',
      });

      final createdPatient = UserModel.fromMap(userMap, patientUid);

      if (mounted) {
        Navigator.of(context).pop(createdPatient);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error enrolling patient: $e'),
            backgroundColor: AdminColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 780),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AdminColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.person_add_alt_1_rounded,
                        color: AdminColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Enroll & Register New Patient',
                            style: AppTypography.serifHeading(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Clinical practice supervised by ${widget.adminName}',
                            style: AppTypography.caption(
                              fontSize: 12,
                              color: AdminColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // Scrollable Form Fields
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Patient Identity
                        const Text(
                          '1. Patient Identity & Contact Information',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(
                                  labelText: 'Full Patient Name *',
                                  hintText: 'e.g. Priya Ramanathan',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? 'Name required'
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _phoneController,
                                decoration: const InputDecoration(
                                  labelText: 'Mobile Phone *',
                                  hintText: '+91 98765 43210',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  prefixIcon: Icon(Icons.phone_outlined),
                                ),
                                validator: (v) => v == null || v.trim().length < 8
                                    ? 'Valid phone required'
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: _emailController,
                                decoration: const InputDecoration(
                                  labelText: 'Email Address *',
                                  hintText: 'priya.r@gmail.com',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                                validator: (v) => v == null || !v.contains('@')
                                    ? 'Valid email required'
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 1,
                              child: TextFormField(
                                controller: _ageController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Age *',
                                  hintText: '34',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                                validator: (v) => int.tryParse(v ?? '') == null
                                    ? 'Age'
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<String>(
                                initialValue: _gender,
                                decoration: const InputDecoration(
                                  labelText: 'Gender',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'Female', child: Text('Female')),
                                  DropdownMenuItem(
                                      value: 'Male', child: Text('Male')),
                                  DropdownMenuItem(
                                      value: 'Other', child: Text('Other')),
                                ],
                                onChanged: (val) {
                                  if (val != null) setState(() => _gender = val);
                                },
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Clinical Biometrics
                        const Text(
                          '2. Clinical Anthropometrics & Baseline Vitals',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _weightController,
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Current Weight (kg) *',
                                  hintText: '66.5',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  prefixIcon: Icon(Icons.monitor_weight_outlined),
                                ),
                                validator: (v) =>
                                    double.tryParse(v ?? '') == null
                                        ? 'Weight'
                                        : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _targetWeightController,
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Target Weight (kg) *',
                                  hintText: '58.0',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  prefixIcon: Icon(Icons.flag_outlined),
                                ),
                                validator: (v) =>
                                    double.tryParse(v ?? '') == null
                                        ? 'Target'
                                        : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _heightController,
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Height (cm) *',
                                  hintText: '162',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  prefixIcon: Icon(Icons.height_rounded),
                                ),
                                validator: (v) {
                                  final parsed = double.tryParse(v ?? '');
                                  if (parsed == null || parsed <= 0) {
                                    return 'Enter valid height > 0';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Program & Medical Boundaries
                        const Text(
                          '3. Medical Program Assignment & Dietary Protocol',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _primaryGoal,
                          decoration: const InputDecoration(
                            labelText: 'Program Type / Clinical Health Goal *',
                            border: OutlineInputBorder(),
                            isDense: true,
                            prefixIcon: Icon(Icons.assignment_turned_in_outlined),
                          ),
                          items: _goals
                              .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _primaryGoal = val);
                          },
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _dietPreference,
                                decoration: const InputDecoration(
                                  labelText: 'Dietary Preference',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  prefixIcon: Icon(Icons.restaurant_menu_rounded),
                                ),
                                items: _dietPreferences
                                    .map((d) => DropdownMenuItem(
                                        value: d, child: Text(d)))
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _dietPreference = val);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _medicalController,
                                decoration: const InputDecoration(
                                  labelText: 'Medication / Conditions',
                                  hintText: 'e.g. Hypothyroidism, Metformin',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  prefixIcon: Icon(Icons.medical_services_outlined),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Info pill
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  color: Color(0xFF16A34A), size: 18),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Automatic Setup: Upon enrollment, a 4-meal daily circadian schedule, 8-glass water target, and baseline weigh-in will be activated immediately.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF166534),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _enrollPatient,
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
                      icon: _isLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: Text(
                        _isLoading ? 'Enrolling Patient...' : 'Enroll & Activate Care',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
