import 'package:flutter/material.dart';
import 'package:nourish/core/theme/app_colors.dart';
import 'package:nourish/core/theme/app_typography.dart';
import 'package:nourish/core/widgets/nourish_card.dart';
import 'package:nourish/features/health_trackers/models/health_tracker_models.dart';

class WorkoutsScreen extends StatefulWidget {
  const WorkoutsScreen({super.key});

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  final List<WorkoutItem> _workouts = [
    WorkoutItem(
      id: 'w1',
      title: 'Gentle Morning Joint Mobility',
      duration: '10 Mins',
      intensity: 'Low',
      description:
          'Neck rolls, shoulder circles, ankle flexion, and seated torso twists to relieve stiffness.',
      isCompleted: true,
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

            ...List.generate(_workouts.length, (index) {
              final w = _workouts[index];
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
                          value: w.isCompleted,
                          onChanged: (val) {
                            setState(() {
                              _workouts[index] = WorkoutItem(
                                id: w.id,
                                title: w.title,
                                duration: w.duration,
                                intensity: w.intensity,
                                description: w.description,
                                isCompleted: val ?? false,
                              );
                            });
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
