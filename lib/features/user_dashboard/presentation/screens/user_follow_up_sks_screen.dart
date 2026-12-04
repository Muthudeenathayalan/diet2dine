import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/nourish_card.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../widgets/sks_habit_card.dart';

class UserFollowUpSksScreen extends ConsumerWidget {
  const UserFollowUpSksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserModelProvider).value;
    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final followUp = user.followUpPlan ?? const <String, dynamic>{};
    final sks = user.sksPrescription ?? const <String, dynamic>{};

    final nextDate = (followUp['nextDate'] as String?)?.trim() ?? '';
    final focus = (followUp['focus'] as String?)?.trim() ?? '';
    final instructions = (followUp['instructions'] as String?)?.trim() ?? '';
    final assignedBy =
        (followUp['updatedBy'] as String?)?.trim() ?? user.assignedAdminName ?? 'Your Dietitian';

    final startHabit = (sks['start'] as String?)?.trim();
    final keepHabit = (sks['keep'] as String?)?.trim();
    final stopHabit = (sks['stop'] as String?)?.trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Follow-Up & SKS Plan',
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
                // Follow-Up Plan Given by Admin
                NourishCard(
                  backgroundColor: AppColors.card,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.peachSurface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.event_repeat_rounded,
                              color: AppColors.primary,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Dietitian Follow-Up Plan',
                                  style: AppTypography.title(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Assigned by $assignedBy',
                                  style: AppTypography.caption(fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          if (nextDate.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Next: $nextDate',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (nextDate.isEmpty &&
                          focus.isEmpty &&
                          instructions.isEmpty)
                        const Text(
                          'No custom follow-up note assigned by your dietitian yet. Check back after your next review.',
                          style: TextStyle(color: AppColors.textSecondary),
                        )
                      else ...[
                        if (focus.isNotEmpty) ...[
                          const Text(
                            'Primary Focus Area',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            focus,
                            style: AppTypography.title(fontSize: 15),
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (instructions.isNotEmpty) ...[
                          const Text(
                            'Follow-Up Guidance',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            instructions,
                            style: AppTypography.bodyText(fontSize: 14.5),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Admin-prescribed SKS Card (Start • Keep • Stop)
                SksHabitCard(
                  startHabit: (startHabit != null && startHabit.isNotEmpty)
                      ? startHabit
                      : 'Warm water in morning (300 ml)',
                  keepHabit: (keepHabit != null && keepHabit.isNotEmpty)
                      ? keepHabit
                      : 'Keep walking for 40 min daily',
                  stopHabit: (stopHabit != null && stopHabit.isNotEmpty)
                      ? stopHabit
                      : 'Taking coffee or tea on empty stomach',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
