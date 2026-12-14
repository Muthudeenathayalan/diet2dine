import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_button.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/core/widgets/nourish_text_field.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';

class MedicationsScreen extends ConsumerWidget {
  const MedicationsScreen({super.key});

  void _showAddDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final dosageController = TextEditingController();
    String timing = 'Morning';
    bool isSaving = false;
    String? errorText;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Add Medication / Supplement',
            style: AppTypography.serifHeading(fontSize: 20),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NourishTextField(
                  label: 'Name',
                  hintText: 'e.g. Vitamin D3 / Calcium',
                  controller: nameController,
                  onChanged: (_) => setState(() => errorText = null),
                ),
                const SizedBox(height: 14),
                NourishTextField(
                  label: 'Dosage',
                  hintText: 'e.g. 1 Tablet (after breakfast)',
                  controller: dosageController,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: timing,
                  decoration: const InputDecoration(
                    labelText: 'Schedule Timing',
                    border: OutlineInputBorder(),
                  ),
                  items: ['Morning', 'Afternoon', 'Night']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => timing = v);
                  },
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errorText!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              onPressed: isSaving
                  ? null
                  : () async {
                      final name = nameController.text.trim();
                      final dosage = dosageController.text.trim();
                      if (name.isEmpty) {
                        setState(() => errorText = 'Please enter a medication name.');
                        return;
                      }
                      final uid =
                          ref.read(currentUserModelProvider).value?.uid ??
                          ref.read(authStateProvider).value?.uid;
                      if (uid == null || uid.isEmpty) {
                        setState(() => errorText = 'Please sign in before adding medications.');
                        return;
                      }
                      setState(() => isSaving = true);
                      try {
                        final item = MedicationItem(
                          id: '',
                          userId: uid,
                          name: name,
                          dosage: dosage.isEmpty ? '1 unit' : dosage,
                          timing: timing,
                          isTakenToday: false,
                        );
                        await ref
                            .read(healthTrackerRepositoryProvider)
                            .addMedication(item);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      } catch (e) {
                        if (ctx.mounted) {
                          setState(() {
                            isSaving = false;
                            errorText = 'Could not save medication: $e';
                          });
                        }
                      }
                    },
              child: Text(
                isSaving ? 'Saving...' : 'Add to Schedule',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    ).then((_) {
      nameController.dispose();
      dosageController.dispose();
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final medsAsync = ref.watch(medicationsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Medications & Supplements',
          style: AppTypography.serifHeading(fontSize: 22),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            NourishCard(
              backgroundColor: AppColors.peachSurface,
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(
                      Icons.medication_liquid_outlined,
                      color: AppColors.primary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily Care Schedule',
                          style: AppTypography.title(
                            fontSize: 17,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          'Track prescribed medicines and nutritional supplements with your meals.',
                          style: AppTypography.caption(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            NourishButton(
              text: 'Add Medication / Supplement',
              icon: Icons.add,
              onPressed: () => _showAddDialog(context, ref),
            ),
            const SizedBox(height: 28),

            Text(
              'Today\'s Routine',
              style: AppTypography.serifHeading(fontSize: 20),
            ),
            const SizedBox(height: 12),

            medsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (e, _) => Text('Error: $e'),
              data: (meds) {
                if (meds.isEmpty) {
                  return NourishCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.medical_information_outlined,
                          size: 48,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No medications logged yet',
                          style: AppTypography.title(fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tap above to add your daily vitamins or prescriptions.',
                          style: AppTypography.caption(fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: meds.map((med) {
                    final takenToday = med.effectiveTakenToday;
                    return NourishCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Checkbox(
                            activeColor: AppColors.primary,
                            value: takenToday,
                            onChanged: (val) async {
                              if (val == null || med.userId == 'demo_martha_72') {
                                return;
                              }
                              try {
                                await ref
                                    .read(healthTrackerRepositoryProvider)
                                    .toggleMedicationTaken(med.id, val);
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Could not update medication: $e'),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                                }
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  med.name,
                                  style: AppTypography.title(
                                    fontSize: 16,
                                    decoration: takenToday
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                Text(
                                  '${med.timing} • ${med.dosage}',
                                  style: AppTypography.caption(fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: takenToday
                                  ? AppColors.streakCard
                                  : AppColors.card,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              takenToday ? 'Taken' : 'Pending',
                              style: TextStyle(
                                fontSize: 12,
                                color: takenToday
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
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
}
