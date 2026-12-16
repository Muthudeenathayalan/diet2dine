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

class WeightTrackerScreen extends ConsumerWidget {
  const WeightTrackerScreen({super.key});

  Future<void> _showEditDialog(
    BuildContext context,
    WidgetRef ref,
    String logId,
    double currentKg,
  ) async {
    final controller = TextEditingController(
      text: currentKg.toStringAsFixed(1),
    );
    String? errorText;
    bool isSaving = false;

    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Text(
              'Edit Weight Entry',
              style: AppTypography.serifHeading(fontSize: 20),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NourishTextField(
                    label: 'Updated Weight (kg)',
                    hintText: 'e.g. 67.8',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    controller: controller,
                    onChanged: (_) => setState(() => errorText = null),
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
                        final val = double.tryParse(controller.text.trim());
                        if (val == null || val <= 20 || val >= 350) {
                          setState(() {
                            errorText =
                                'Enter a valid weight between 20 and 350 kg.';
                          });
                          return;
                        }
                        setState(() {
                          isSaving = true;
                          errorText = null;
                        });
                        try {
                          await ref
                              .read(healthTrackerRepositoryProvider)
                              .updateWeightLog(logId, val);
                          ref.invalidate(weightLogsProvider);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Updated weight to ${val.toStringAsFixed(1)} kg.',
                                ),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            setState(() {
                              isSaving = false;
                              errorText = 'Could not update weight: $e';
                            });
                          }
                        }
                      },
                child: Text(
                  isSaving ? 'Saving...' : 'Update',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _showLogDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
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
              'Log Today\'s Weight',
              style: AppTypography.serifHeading(fontSize: 20),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NourishTextField(
                    label: 'Current Weight (kg)',
                    hintText: 'e.g. 68.5',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    controller: controller,
                    onChanged: (_) => setState(() => errorText = null),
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
                        final val = double.tryParse(controller.text.trim());
                        if (val == null || val <= 20 || val >= 350) {
                          setState(() {
                            errorText =
                                'Enter a valid weight between 20 and 350 kg.';
                          });
                          return;
                        }
                        final uid =
                            ref.read(currentUserModelProvider).value?.uid ??
                            ref.read(authStateProvider).value?.uid;
                        if (uid == null || uid.isEmpty) {
                          setState(() {
                            errorText =
                                'Please wait a moment or sign in again to save weight.';
                          });
                          return;
                        }
                        setState(() {
                          isSaving = true;
                          errorText = null;
                        });
                        try {
                          await ref
                              .read(healthTrackerRepositoryProvider)
                              .logWeight(uid, val);
                          ref.invalidate(weightLogsProvider);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Logged ${val.toStringAsFixed(1)} kg.',
                                ),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            setState(() {
                              isSaving = false;
                              errorText = 'Could not save weight: $e';
                            });
                          }
                        }
                      },
                child: Text(
                  isSaving ? 'Saving...' : 'Save Log',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(weightLogsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Weight Tracker',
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
            // Current Weight Card
            logsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (e, _) => Text('Error: $e'),
              data: (logs) {
                final current = logs.isNotEmpty ? logs.first.weightKg : 0.0;
                return NourishCard(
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
                          Icons.scale_rounded,
                          size: 48,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        current > 0 ? '$current kg' : 'Not recorded today',
                        style: AppTypography.serifHeading(
                          fontSize: 36,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        'Latest Recorded Weight',
                        style: AppTypography.caption(fontSize: 16),
                      ),
                      const SizedBox(height: 20),
                      NourishButton(
                        text: 'Log Weight Now',
                        icon: Icons.add,
                        onPressed: () => _showLogDialog(context, ref),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 28),

            Text(
              'Past Weight Records',
              style: AppTypography.serifHeading(fontSize: 20),
            ),
            const SizedBox(height: 12),

            logsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (err, stack) => const SizedBox.shrink(),
              data: (logs) {
                if (logs.isEmpty) {
                  return const NourishCard(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: Text(
                        'No weight entries yet. Start by logging your current weight!',
                      ),
                    ),
                  );
                }
                return Column(
                  children: logs
                      .map(
                        (log) => NourishCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_today,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 10),
                                    Flexible(
                                      child: Text(
                                        DateFormat(
                                          'EEE, MMM d, yyyy',
                                        ).format(log.timestamp),
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.body(fontSize: 16),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${log.weightKg} kg',
                                    style: AppTypography.title(
                                      fontSize: 18,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  if (log.userId != 'demo_martha_72') ...[
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: AppColors.textSecondary,
                                      ),
                                      tooltip: 'Edit weight entry',
                                      onPressed: () => _showEditDialog(
                                        context,
                                        ref,
                                        log.id,
                                        log.weightKg,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: Colors.redAccent,
                                      ),
                                      tooltip: 'Delete weight entry',
                                      onPressed: () => _confirmDeleteWeight(
                                        context,
                                        ref,
                                        log,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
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

  Future<void> _confirmDeleteWeight(
    BuildContext context,
    WidgetRef ref,
    WeightLog log,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Weight Log'),
        content: Text(
          'Delete ${log.weightKg.toStringAsFixed(1)} kg logged on ${DateFormat('MMM d, yyyy').format(log.timestamp)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(healthTrackerRepositoryProvider).deleteWeightLog(
            log.id,
            userId: log.userId,
          );
      ref.invalidate(weightLogsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Weight entry deleted.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete weight entry: $e')),
        );
      }
    }
  }
}
