import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';

class WorkoutsScreen extends ConsumerStatefulWidget {
  const WorkoutsScreen({super.key});

  @override
  ConsumerState<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends ConsumerState<WorkoutsScreen> {
  final List<WorkoutItem> _routines = [
    WorkoutItem(
      id: 'w1',
      title: 'Gentle Morning Joint Mobility',
      duration: '10 Mins',
      intensity: 'Low',
      description:
          'Neck rolls, shoulder circles, ankle flexion, and seated torso twists to relieve stiffness.',
    ),
    WorkoutItem(
      id: 'w2',
      title: 'Brisk Indoor Walking & Arm Swings',
      duration: '15 Mins',
      intensity: 'Moderate',
      description:
          'Step in place with high knees, side taps, and rhythmic breathing to energize heart health.',
    ),
    WorkoutItem(
      id: 'w3',
      title: 'Chair-Assisted Squats & Balance',
      duration: '12 Mins',
      intensity: 'Low-Moderate',
      description:
          'Sit-to-stand movements using a sturdy chair for thigh and core strength without knee strain.',
    ),
    WorkoutItem(
      id: 'w4',
      title: 'Evening Relaxing Stretch & Breathwork',
      duration: '8 Mins',
      intensity: 'Calming',
      description:
          'Deep diaphragmatic breathing, hamstring gentle stretch, and spinal alignment for sound sleep.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserModelProvider).value;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final logs = ref.watch(workoutLogsProvider).value ?? const <WorkoutLogEntry>[];
    final todayCompletedIds = {
      for (final log in logs)
        if (log.date == todayStr && log.completed) log.workoutId,
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Workouts & Exercises',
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
                      Icons.fitness_center_rounded,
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
                          'Dietitian-Approved Routines',
                          style: AppTypography.title(
                            fontSize: 17,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          'Low-impact, joint-safe workouts designed for everyday longevity and stamina.',
                          style: AppTypography.caption(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text(
              'Today\'s Movement Plan',
              style: AppTypography.serifHeading(fontSize: 20),
            ),
            const SizedBox(height: 12),

            ...List.generate(_routines.length, (index) {
              final w = _routines[index];
              final isDoneToday = todayCompletedIds.contains(w.id);
              return NourishCard(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          activeColor: AppColors.primary,
                          value: isDoneToday,
                          onChanged: user == null
                              ? null
                              : (val) async {
                                  await ref
                                      .read(healthTrackerRepositoryProvider)
                                      .logWorkoutCompletion(
                                        userId: user.uid,
                                        workoutId: w.id,
                                        title: w.title,
                                        duration: w.duration,
                                        intensity: w.intensity,
                                        date: todayStr,
                                        completed: val ?? false,
                                      );
                                },
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                w.title,
                                style: AppTypography.title(fontSize: 16),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.schedule,
                                    size: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    w.duration,
                                    style: AppTypography.caption(fontSize: 13),
                                  ),
                                  const SizedBox(width: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.peachSurface,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      w.intensity,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.only(left: 48),
                      child: Text(
                        w.description,
                        style: AppTypography.body(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    ),
  ),
);
  }
}
