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

class StepTrackerScreen extends ConsumerWidget {
  const StepTrackerScreen({super.key});

  void _showUpdateDialog(
    BuildContext context,
    WidgetRef ref,
    int currentSteps,
  ) {
    final controller = TextEditingController(text: currentSteps.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Update Today\'s Steps',
          style: AppTypography.serifHeading(fontSize: 20),
        ),
        content: NourishTextField(
          label: 'Steps Walked',
          hintText: 'e.g. 4500',
          keyboardType: TextInputType.number,
          controller: controller,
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
              final steps = int.tryParse(controller.text.trim());
              if (steps != null) {
                final user = ref.read(currentUserModelProvider).value;
                if (user != null) {
                  final todayStr = DateFormat(
                    'yyyy-MM-dd',
                  ).format(DateTime.now());
                  await ref
                      .read(healthTrackerRepositoryProvider)
                      .updateSteps(user.uid, todayStr, steps);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                }
              }
            },
            child: const Text(
              'Save Steps',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stepsAsync = ref.watch(todayStepsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Step Tracker',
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
            stepsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (e, _) => Text('Error: $e'),
              data: (log) {
                final steps = log?.steps ?? 3420;
                final goal = log?.goalSteps ?? 6000;
                final km = (steps * 0.00075).toStringAsFixed(2);
                final cal = (steps * 0.04).toStringAsFixed(0);
                final fraction = (steps / goal).clamp(0.0, 1.0);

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
                              Icons.directions_walk_rounded,
                              size: 48,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '$steps / $goal Steps',
                            style: AppTypography.serifHeading(
                              fontSize: 32,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'Daily Walking Goal: 6,000 steps',
                            style: AppTypography.caption(fontSize: 16),
                          ),
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: fraction,
                              minHeight: 14,
                              backgroundColor: AppColors.card,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Column(
                                children: [
                                  Text(
                                    '$km km',
                                    style: AppTypography.title(
                                      fontSize: 18,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  Text(
                                    'Distance',
                                    style: AppTypography.caption(fontSize: 14),
                                  ),
                                ],
                              ),
                              Container(
                                width: 1,
                                height: 32,
                                color: AppColors.border,
                              ),
                              Column(
                                children: [
                                  Text(
                                    '$cal kcal',
                                    style: AppTypography.title(
                                      fontSize: 18,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  Text(
                                    'Calories',
                                    style: AppTypography.caption(fontSize: 14),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          NourishButton(
                            text: 'Update Step Count',
                            icon: Icons.edit,
                            onPressed: () =>
                                _showUpdateDialog(context, ref, steps),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    NourishCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.tips_and_updates_outlined,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Gentle Movement Tip',
                                style: AppTypography.title(fontSize: 18),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'A gentle 10-minute stroll after breakfast and lunch stimulates healthy digestion, regulates blood sugar, and helps reach your daily 6,000-step target with ease.',
                            style: AppTypography.body(fontSize: 15),
                          ),
                        ],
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
