import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_button.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/core/widgets/nourish_text_field.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';

class BglTrackerScreen extends ConsumerWidget {
  const BglTrackerScreen({super.key});

  Future<void> _showLogDialog(BuildContext context, WidgetRef ref) async {
    final readingController = TextEditingController();
    final customContextController = TextEditingController();
    const contexts = [
      'Fasting',
      'Before meal',
      'After meal',
      'Bedtime',
      'Random',
      'Custom',
    ];
    String contextType = 'Fasting';
    DateTime selectedDateTime = DateTime.now();
    String? errorText;
    bool isSaving = false;

    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Log Blood Glucose Level',
            style: AppTypography.serifHeading(fontSize: 20),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NourishTextField(
                  label: 'Reading (mg/dL)',
                  hintText: 'e.g. 98',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  controller: readingController,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: contextType,
                  decoration: const InputDecoration(
                    labelText: 'Measurement Context',
                    border: OutlineInputBorder(),
                  ),
                  items: contexts
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        contextType = val;
                        errorText = null;
                      });
                    }
                  },
                ),
                if (contextType == 'Custom') ...[
                  const SizedBox(height: 12),
                  NourishTextField(
                    label: 'Custom Measurement Context',
                    hintText: 'e.g., 2 hrs post-dinner walk, Stress spike',
                    controller: customContextController,
                  ),
                ],
                const SizedBox(height: 14),
                InkWell(
                  onTap: () async {
                    final pickedDate = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDateTime,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 365),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (pickedDate == null || !ctx.mounted) return;
                    final pickedTime = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay.fromDateTime(selectedDateTime),
                    );
                    if (pickedTime == null || !ctx.mounted) return;
                    setState(() {
                      selectedDateTime = DateTime(
                        pickedDate.year,
                        pickedDate.month,
                        pickedDate.day,
                        pickedTime.hour,
                        pickedTime.minute,
                      );
                    });
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                      color: AppColors.background,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Measurement Date & Time',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                DateFormat(
                                  'MMM d, yyyy • h:mm a',
                                ).format(selectedDateTime),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textMain,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.edit_calendar_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 8),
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
                      final reading = double.tryParse(
                        readingController.text.trim(),
                      );
                      if (reading == null || reading <= 0 || reading > 1000) {
                        setState(() {
                          errorText =
                              'Enter a valid reading between 1 and 1000 mg/dL.';
                        });
                        return;
                      }
                      final customCtx = customContextController.text.trim();
                      if (contextType == 'Custom' && customCtx.isEmpty) {
                        setState(() {
                          errorText =
                              'Please specify your custom measurement context.';
                        });
                        return;
                      }

                      final uid =
                          ref.read(currentUserModelProvider).value?.uid ??
                          ref.read(authStateProvider).value?.uid;
                      if (uid == null || uid.isEmpty) {
                        setState(() {
                          errorText =
                              'Please wait a moment or sign in again to save BGL.';
                        });
                        return;
                      }

                      setState(() {
                        isSaving = true;
                        errorText = null;
                      });
                      try {
                        final dateStr = DateFormat(
                          'yyyy-MM-dd',
                        ).format(selectedDateTime);
                        final log = BglLog(
                          id: '',
                          userId: uid,
                          date: dateStr,
                          levelMgDl: reading,
                          unit: 'mg/dL',
                          context: contextType,
                          customContext:
                              contextType == 'Custom' ? customCtx : null,
                          timestamp: selectedDateTime,
                        );
                        await ref
                            .read(healthTrackerRepositoryProvider)
                            .logBgl(log);
                        ref.invalidate(bglLogsProvider);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Saved ${reading.toStringAsFixed(0)} mg/dL ($contextType).',
                              ),
                              backgroundColor: AppColors.primary,
                            ),
                          );
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          setState(() {
                            isSaving = false;
                            errorText = 'Could not save BGL reading: $e';
                          });
                        }
                      }
                    },
              child: Text(
                isSaving ? 'Saving...' : 'Save BGL',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
    } finally {
      readingController.dispose();
      customContextController.dispose();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bglAsync = ref.watch(bglLogsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Blood Glucose (BGL)',
          style: AppTypography.serifHeading(fontSize: 22),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            bglAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (e, _) => Text('Error: $e'),
              data: (logs) {
                final latest = logs.isNotEmpty ? logs.first : null;
                final level = latest?.levelMgDl;
                final ctxType = latest?.displayContext ?? 'No Reading Logged';

                Color statusColor;
                String statusLabel;
                if (level == null) {
                  statusColor = AppColors.textSecondary;
                  statusLabel = 'Tap below to record';
                } else if (level < 70) {
                  statusColor = Colors.orange;
                  statusLabel = 'Low Glucose';
                } else if (level <= 125) {
                  statusColor = AppColors.primary;
                  statusLabel = 'Healthy Range';
                } else {
                  statusColor = Colors.deepOrange;
                  statusLabel = 'Elevated Glucose';
                }

                return Column(
                  children: [
                    NourishCard(
                      backgroundColor: AppColors.peachSurface,
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Icon(
                              Icons.monitor_heart_outlined,
                              size: 48,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            level != null ? '$level mg/dL' : '-- mg/dL',
                            style: AppTypography.serifHeading(
                              fontSize: 34,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            '$ctxType • $statusLabel',
                            style: AppTypography.caption(
                              fontSize: 16,
                              color: statusColor,
                            ),
                          ),
                          const SizedBox(height: 20),
                          NourishButton(
                            text: 'Log BGL Reading',
                            icon: Icons.add,
                            onPressed: () => _showLogDialog(context, ref),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Clinical Guidance
                    NourishCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Target Clinical Benchmarks',
                            style: AppTypography.title(fontSize: 16),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Fasting Normal:',
                                style: AppTypography.caption(fontSize: 14),
                              ),
                              Text(
                                '70 – 99 mg/dL',
                                style: AppTypography.body(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Post-Meal (2 hrs):',
                                style: AppTypography.caption(fontSize: 14),
                              ),
                              Text(
                                '< 140 mg/dL',
                                style: AppTypography.body(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Log History
                    Text(
                      'Recent Readings',
                      style: AppTypography.serifHeading(fontSize: 20),
                    ),
                    const SizedBox(height: 12),
                    if (logs.isEmpty)
                      const NourishCard(
                        padding: EdgeInsets.all(16),
                        child: Center(
                          child: Text('No blood glucose records yet.'),
                        ),
                      )
                    else
                      ...logs.map(
                        (log) => NourishCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${log.levelMgDl} ${log.unit}',
                                      style: AppTypography.title(
                                        fontSize: 17,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    Text(
                                      '${log.displayContext} • ${DateFormat('MMM d, yyyy • h:mm a').format(log.timestamp)}',
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.caption(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  log.displayContext,
                                  style: AppTypography.caption(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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
}
