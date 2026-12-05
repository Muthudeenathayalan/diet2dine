import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nourish/core/theme/app_colors.dart';
import 'package:nourish/core/theme/app_typography.dart';
import 'package:nourish/core/widgets/nourish_button.dart';
import 'package:nourish/core/widgets/nourish_card.dart';
import 'package:nourish/core/widgets/nourish_text_field.dart';
import 'package:nourish/features/auth/controllers/auth_controller.dart';
import 'package:nourish/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:nourish/features/health_trackers/repositories/health_tracker_repository.dart';

class WeightTrackerScreen extends ConsumerWidget {
  const WeightTrackerScreen({super.key});

  void _showEditDialog(BuildContext context, WidgetRef ref, String logId, double currentKg) {
    final controller = TextEditingController(text: currentKg.toStringAsFixed(1));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Edit Weight Entry',
          style: AppTypography.serifHeading(fontSize: 20),
        ),
        content: NourishTextField(
          label: 'Updated Weight (kg)',
          hintText: 'e.g. 67.8',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          controller: controller,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              final val = double.tryParse(controller.text.trim());
              if (val != null && val > 20 && val < 350) {
                await ref.read(healthTrackerRepositoryProvider).updateWeightLog(logId, val);
                if (ctx.mounted) Navigator.of(ctx).pop();
              }
            },
            child: const Text('Update', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showLogDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Log Today\'s Weight',
          style: AppTypography.serifHeading(fontSize: 20),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NourishTextField(
              label: 'Current Weight (kg)',
              hintText: 'e.g. 68.5',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              controller: controller,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              final val = double.tryParse(controller.text.trim());
              if (val != null) {
                final user = ref.read(currentUserModelProvider).value;
                if (user != null) {
                  await ref
                      .read(healthTrackerRepositoryProvider)
                      .logWeight(user.uid, val);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                }
              }
            },
            child: const Text(
              'Save Log',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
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
                              Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_today,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    DateFormat(
                                      'EEE, MMM d, yyyy',
                                    ).format(log.timestamp),
                                    style: AppTypography.body(fontSize: 16),
                                  ),
                                ],
                              ),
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
}
