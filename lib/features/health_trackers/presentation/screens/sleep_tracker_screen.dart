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
import 'package:nourish/features/health_trackers/models/health_tracker_models.dart';
import 'package:nourish/features/health_trackers/repositories/health_tracker_repository.dart';

class SleepTrackerScreen extends ConsumerWidget {
  const SleepTrackerScreen({super.key});

  void _showLogDialog(BuildContext context, WidgetRef ref) {
    final hoursController = TextEditingController(text: '7.5');
    String quality = 'Good';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Log Last Night\'s Sleep',
            style: AppTypography.serifHeading(fontSize: 20),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NourishTextField(
                label: 'Hours Slept',
                hintText: 'e.g. 7.5',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                controller: hoursController,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: quality,
                decoration: const InputDecoration(
                  labelText: 'Sleep Quality',
                  border: OutlineInputBorder(),
                ),
                items: ['Good', 'Fair', 'Restless']
                    .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => quality = val);
                },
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
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              onPressed: () async {
                final h = double.tryParse(hoursController.text.trim());
                if (h != null) {
                  final user = ref.read(currentUserModelProvider).value;
                  if (user != null) {
                    final todayStr = DateFormat(
                      'yyyy-MM-dd',
                    ).format(DateTime.now());
                    final log = SleepLog(
                      id: '',
                      userId: user.uid,
                      date: todayStr,
                      hours: h,
                      bedtime: '10:30 PM',
                      wakeTime: '06:00 AM',
                      quality: quality,
                    );
                    await ref
                        .read(healthTrackerRepositoryProvider)
                        .logSleep(log);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  }
                }
              },
              child: const Text(
                'Save Sleep Log',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sleepAsync = ref.watch(todaySleepProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Sleep Rest',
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
            sleepAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (e, _) => Text('Error: $e'),
              data: (log) {
                final hours = log?.hours ?? 7.5;
                final quality = log?.quality ?? 'Good';
                final bedtime = log?.bedtime ?? '10:30 PM';
                final wakeTime = log?.wakeTime ?? '06:00 AM';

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
                              Icons.nightlight_round,
                              size: 48,
                              color: Colors.indigo,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '$hours Hours',
                            style: AppTypography.serifHeading(
                              fontSize: 32,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'Quality: $quality Sleep',
                            style: AppTypography.caption(fontSize: 16),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Column(
                                children: [
                                  Text(
                                    bedtime,
                                    style: AppTypography.title(
                                      fontSize: 16,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  Text(
                                    'Bedtime',
                                    style: AppTypography.caption(fontSize: 13),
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
                                    wakeTime,
                                    style: AppTypography.title(
                                      fontSize: 16,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  Text(
                                    'Wake Time',
                                    style: AppTypography.caption(fontSize: 13),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          NourishButton(
                            text: 'Log Sleep Duration',
                            icon: Icons.edit,
                            onPressed: () => _showLogDialog(context, ref),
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
                                Icons.bedtime_outlined,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Nutrition & Sleep Connection',
                                style: AppTypography.title(fontSize: 18),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Eating dinner at least 2 to 3 hours before sleeping allows your digestive system to rest, reducing acid reflux and optimizing melatonin production for restorative deep sleep.',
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
