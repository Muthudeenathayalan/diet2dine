import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_button.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';

class WaterTrackerScreen extends ConsumerWidget {
  const WaterTrackerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waterAsync = ref.watch(todayWaterProvider);
    final user = ref.watch(currentUserModelProvider).value;
    final authUid = ref.watch(authStateProvider).value?.uid;
    final uid = user?.uid ?? authUid;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Water Hydration',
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
            waterAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (e, _) => Text('Error: $e'),
              data: (log) {
                final glasses = log?.glasses ?? 0;
                final rawTarget = log?.targetGlasses ?? 8;
                final target = rawTarget > 0 ? rawTarget : 8;
                final liters = (glasses * 0.25).toStringAsFixed(2);
                final targetLiters = (target * 0.25).toStringAsFixed(1);
                final fraction = (glasses / target).clamp(0.0, 1.0);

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
                              Icons.water_drop_rounded,
                              size: 48,
                              color: Colors.blueAccent,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '$glasses / $target Glasses',
                            style: AppTypography.serifHeading(
                              fontSize: 32,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            '$liters L of $targetLiters L Daily Hydration Goal',
                            style: AppTypography.caption(fontSize: 16),
                          ),
                          const SizedBox(height: 20),

                          // Animated Linear Progress
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0.0, end: fraction),
                              duration: const Duration(milliseconds: 650),
                              curve: Curves.easeOutCubic,
                              builder: (context, animatedVal, child) {
                                return LinearProgressIndicator(
                                  value: animatedVal,
                                  minHeight: 14,
                                  backgroundColor: AppColors.card,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        Colors.blueAccent,
                                      ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Controls
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton.filled(
                                iconSize: 28,
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.card,
                                ),
                                icon: const Icon(
                                  Icons.remove,
                                  color: AppColors.textMain,
                                ),
                                onPressed: glasses > 0 && uid != null && uid.isNotEmpty
                                    ? () async {
                                        try {
                                          await ref
                                              .read(
                                                healthTrackerRepositoryProvider,
                                              )
                                              .addWater(
                                                uid,
                                                todayStr,
                                                deltaGlasses: -1,
                                              );
                                          ref.invalidate(todayWaterProvider);
                                          ref.invalidate(waterHistoryProvider);
                                        } catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Unable to update water: $e',
                                                ),
                                                backgroundColor:
                                                    AppColors.error,
                                              ),
                                            );
                                          }
                                        }
                                      }
                                    : null,
                              ),
                              const SizedBox(width: 16),
                              Flexible(
                                child: NourishButton(
                                  text: '+1 Glass (250ml)',
                                  icon: Icons.local_drink_rounded,
                                onPressed: uid != null && uid.isNotEmpty
                                    ? () async {
                                        try {
                                          await ref
                                              .read(
                                                healthTrackerRepositoryProvider,
                                              )
                                              .addWater(
                                                uid,
                                                todayStr,
                                                deltaGlasses: 1,
                                              );
                                          ref.invalidate(todayWaterProvider);
                                          ref.invalidate(waterHistoryProvider);
                                        } catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Unable to log water: $e',
                                                ),
                                                backgroundColor:
                                                    AppColors.error,
                                              ),
                                            );
                                          }
                                        }
                                      }
                                    : null,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Grid of 8 Glasses
                    NourishCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Today\'s Glasses',
                            style: AppTypography.title(fontSize: 18),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 16,
                            runSpacing: 16,
                            children: List.generate(target, (index) {
                              final isFilled = index < glasses;
                              return Column(
                                children: [
                                  Icon(
                                    isFilled
                                        ? Icons.local_drink
                                        : Icons.local_drink_outlined,
                                    color: isFilled
                                        ? Colors.blueAccent
                                        : AppColors.border,
                                    size: 36,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${index + 1}',
                                    style: AppTypography.caption(fontSize: 12),
                                  ),
                                ],
                              );
                            }),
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
