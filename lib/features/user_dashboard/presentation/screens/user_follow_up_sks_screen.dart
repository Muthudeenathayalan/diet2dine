import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../controllers/sks_checkin_controller.dart';
import '../widgets/sks_habit_card.dart';

/// Patient-facing SKS Habit Prescription screen (Admin internal Follow-Up stays private in Admin Portal).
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

    final sks = user.sksPrescription ?? const <String, dynamic>{};
    final startHabit = (sks['start'] as String?)?.trim();
    final keepHabit = (sks['keep'] as String?)?.trim();
    final stopHabit = (sks['stop'] as String?)?.trim();
    final sksCheckIn =
        ref.watch(sksDailyCheckInStreamProvider(user.uid)).value ??
        const SksDailyCheckIn();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'SKS Habit Prescription',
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
                  initialStartChecked: sksCheckIn.startChecked,
                  initialKeepChecked: sksCheckIn.keepChecked,
                  initialStopChecked: sksCheckIn.stopChecked,
                  onCheckChanged: ({
                    required bool startChecked,
                    required bool keepChecked,
                    required bool stopChecked,
                  }) {
                    saveSksDailyCheckIn(
                      userId: user.uid,
                      startChecked: startChecked,
                      keepChecked: keepChecked,
                      stopChecked: stopChecked,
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
