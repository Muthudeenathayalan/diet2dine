import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/models/user_model.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';
import '../../../questionnaires/models/clinical_intake_profile.dart';

/// Clean bottom sheet letting a patient edit their profile & clinical details
/// and submit a single structured approval request to the Admin.
Future<void> showProfileEditRequestSheet(
  BuildContext context, {
  required WidgetRef ref,
  required UserModel user,
  required ClinicalIntakeProfile intake,
}) async {
  final nameCtrl = TextEditingController(text: user.displayName);
  final phoneCtrl = TextEditingController(text: user.phone ?? '');
  final ageCtrl = TextEditingController(text: '${intake.age}');
  final heightCtrl =
      TextEditingController(text: intake.heightCm.toStringAsFixed(0));
  final weightCtrl =
      TextEditingController(text: intake.weightKg.toStringAsFixed(1));
  final allergiesCtrl =
      TextEditingController(text: intake.allergies.join(', '));
  final conditionsCtrl =
      TextEditingController(text: intake.medicalConditions.join(', '));
  final reasonCtrl = TextEditingController();

  String gender = ['Male', 'Female', 'Other'].contains(intake.gender)
      ? intake.gender
      : 'Female';
  String dietPref = intake.dietPreference.isNotEmpty
      ? intake.dietPreference
      : 'Vegetarian';
  final Set<String> selectedGoals = intake.effectivePrimaryGoals.isNotEmpty
      ? intake.effectivePrimaryGoals.toSet()
      : {'Weight loss'};
  bool isSubmitting = false;

  const dietOptions = [
    'Vegetarian',
    'Non-Vegetarian',
    'Eggetarian',
    'Vegan',
  ];
  final goalOptions = <String>{
    'Weight loss',
    'Weight gain',
    'Body recom',
    'Muscle gain',
    'Sports',
    'Diabetes & BGL control',
    'PCOS / Thyroid Care',
    'Healthy Maintenance',
    ...selectedGoals,
  }.toList();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        return Container(
          constraints: BoxConstraints(
            maxWidth: 620,
            maxHeight: MediaQuery.of(ctx).size.height * 0.9,
          ),
          margin: EdgeInsets.only(
            left: 12,
            right: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 12,
          ),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Edit Details & Request Approval',
                            style: AppTypography.serifHeading(fontSize: 20),
                          ),
                          Text(
                            'Updates are sent to your Admin for quick review & approval.',
                            style: AppTypography.caption(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Age (yrs)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: gender,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Gender',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: ['Male', 'Female', 'Other']
                            .map((g) =>
                                DropdownMenuItem(value: g, child: Text(g)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheetState(() => gender = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: heightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Height (cm)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Weight (kg)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Primary Health Goals (select one or more)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textLight,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: goalOptions.map((g) {
                    final isSel = selectedGoals.contains(g);
                    return FilterChip(
                      label: Text(g, style: const TextStyle(fontSize: 12)),
                      selected: isSel,
                      selectedColor: AppColors.primaryLight.withValues(alpha: 0.16),
                      checkmarkColor: AppColors.primaryLight,
                      onSelected: (checked) {
                        setSheetState(() {
                          if (checked) {
                            selectedGoals.add(g);
                          } else if (selectedGoals.length > 1) {
                            selectedGoals.remove(g);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: dietOptions.contains(dietPref)
                      ? dietPref
                      : dietOptions.first,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Dietary Preference',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: dietOptions
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => dietPref = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: allergiesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Allergies (comma separated)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: conditionsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Health Conditions (comma separated)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Note for Admin (optional)',
                    hintText: 'Why you need this update...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryLight,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          setSheetState(() => isSubmitting = true);
                          final requested = intake.copyWith(
                            gender: gender,
                            age: int.tryParse(ageCtrl.text.trim()) ?? intake.age,
                            heightCm:
                                double.tryParse(heightCtrl.text.trim()) ??
                                    intake.heightCm,
                            weightKg:
                                double.tryParse(weightCtrl.text.trim()) ??
                                    intake.weightKg,
                            primaryGoal: selectedGoals.join(', '),
                            primaryGoals: selectedGoals.toList(),
                            dietPreference: dietPref,
                            allergies: allergiesCtrl.text
                                .split(',')
                                .map((s) => s.trim())
                                .where((s) => s.isNotEmpty)
                                .toList(),
                            medicalConditions: conditionsCtrl.text
                                .split(',')
                                .map((s) => s.trim())
                                .where((s) => s.isNotEmpty)
                                .toList(),
                          );

                          try {
                            await ref
                                .read(clinicalIntakeProvider.notifier)
                                .submitIntakeChanges(
                                  requested,
                                  requestedDisplayName: nameCtrl.text.trim(),
                                  requestedPhone: phoneCtrl.text.trim(),
                                  changeReason: reasonCtrl.text.trim(),
                                );

                            if (ctx.mounted) Navigator.pop(ctx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Edit request submitted to Admin for approval.',
                                  ),
                                  backgroundColor: AppColors.primaryLight,
                                ),
                              );
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              setSheetState(() => isSubmitting = false);
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to submit request: $e'),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          }
                        },
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    isSubmitting
                        ? 'Submitting...'
                        : 'Submit Request to Admin',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  nameCtrl.dispose();
  phoneCtrl.dispose();
  ageCtrl.dispose();
  heightCtrl.dispose();
  weightCtrl.dispose();
  allergiesCtrl.dispose();
  conditionsCtrl.dispose();
  reasonCtrl.dispose();
}
