import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import '../../../auth/services/account_deletion_service.dart';
import '../../../diet_plans/controllers/patient_schedule_controller.dart';
import '../../../diet_plans/presentation/widgets/printable_diet_sheet_modal.dart';
import '../../../diet_plans/presentation/widgets/smart_grocery_list_modal.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';
import '../widgets/profile_edit_request_sheet.dart';
import 'user_details_screen.dart';

/// Neat, minimal Settings & Profile screen containing only essential patient
/// identity, edit request workflow, meal schedule timings, utilities, and sign out.
class UserProfileSettingsScreen extends ConsumerWidget {
  const UserProfileSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserModelProvider).value;
    final intake = ref.watch(clinicalIntakeProvider);
    final schedule = ref.watch(patientScheduleProvider);

    const primaryColor = AppColors.primaryLight;
    const surfaceColor = AppColors.surfaceLight;
    const borderColor = AppColors.borderLight;
    const textColor = AppColors.textLight;
    const secondaryTextColor = AppColors.secondaryTextLight;

    final effectiveUser = user ??
        const UserModel(
          uid: 'guest_patient',
          email: '',
          displayName: 'Member',
        );

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Settings & Profile',
          style: AppTypography.serifHeading(fontSize: 22, color: textColor),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Minimal Profile Card + Direct Edit Request
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: AppColors.selectedSurfaceLight,
                              child: Text(
                                effectiveUser.displayName.isNotEmpty
                                    ? effectiveUser.displayName
                                        .substring(0, 1)
                                        .toUpperCase()
                                    : 'M',
                                style: AppTypography.serifHeading(
                                  fontSize: 26,
                                  color: primaryColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    effectiveUser.displayName,
                                    style: AppTypography.title(
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                  if (effectiveUser.email.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      effectiveUser.email,
                                      style: AppTypography.caption(
                                        fontSize: 13.5,
                                        color: secondaryTextColor,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 4),
                                  Text(
                                    'Age ${intake.age} • ${intake.dietPreference}${effectiveUser.phone != null && effectiveUser.phone!.isNotEmpty ? ' • ${effectiveUser.phone}' : ''}',
                                    style: AppTypography.caption(
                                      fontSize: 12,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: intake.hasPendingApproval
                                    ? const Color(0xFFFEF3C7)
                                    : const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                intake.hasPendingApproval
                                    ? 'Edit Pending'
                                    : 'Active',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: intake.hasPendingApproval
                                      ? const Color(0xFFB45309)
                                      : const Color(0xFF15803D),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => showProfileEditRequestSheet(
                                  context,
                                  ref: ref,
                                  user: effectiveUser,
                                  intake: intake,
                                ),
                                icon: const Icon(Icons.edit_rounded, size: 17),
                                label: const Text(
                                  'Edit Data & Request Approval',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. My Details Shortcut Card
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const UserDetailsScreen(),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.selectedSurfaceLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderColor, width: 1.2),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.assignment_outlined,
                            color: primaryColor,
                            size: 26,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'My Details & Body Metrics',
                                  style: AppTypography.title(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'BMI ${intake.bmi.toStringAsFixed(1)} • ${intake.primaryGoal}',
                                  style: AppTypography.caption(
                                    fontSize: 12.5,
                                    color: secondaryTextColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 16,
                            color: primaryColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. Meal Timing Preferences (Synced with PatientSchedule)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.schedule_rounded,
                                color: primaryColor, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Meal Schedule Timings',
                              style: AppTypography.title(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        ...['breakfast', 'lunch', 'dinner', 'bed_time'].map(
                          (slotId) {
                            final slot = schedule.getSlot(slotId);
                            if (slot == null) return const SizedBox.shrink();
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                slot.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              trailing: OutlinedButton.icon(
                                onPressed: () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: slot.toTimeOfDay(),
                                  );
                                  if (picked != null) {
                                    await ref
                                        .read(patientScheduleProvider.notifier)
                                        .updateSlotTime(slot.slotId, picked);
                                  }
                                },
                                icon: const Icon(Icons.access_time_rounded,
                                    size: 15),
                                label: Text(slot.targetTime),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Minimal Plan Tools & Support
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.shopping_bag_outlined,
                              color: primaryColor),
                          title: const Text('Smart Grocery List'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => SmartGroceryListModal.show(context),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.print_outlined,
                              color: primaryColor),
                          title: const Text('Printable Diet Sheet'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => PrintableDietSheetModal.show(
                            context,
                            patientName: effectiveUser.displayName,
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.support_agent_rounded,
                              color: primaryColor),
                          title: const Text('Ask Your Dietitian'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => context.push('/app/help'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 5. Sign Out
                  SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: AppColors.error,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        ref.read(authControllerProvider.notifier).signOut();
                        context.go('/login');
                      },
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: AppColors.error,
                      ),
                      label: const Text(
                        'Sign Out',
                        style: TextStyle(
                          color: AppColors.error,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 6. Permanent Account & Data Deletion
                  SizedBox(
                    height: 50,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.error,
                        backgroundColor: AppColors.error.withValues(alpha: 0.08),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () =>
                          _confirmAndDeleteAccount(context, ref, effectiveUser.uid),
                      icon: const Icon(Icons.delete_forever_rounded, size: 20),
                      label: const Text(
                        'Delete Account & All Data',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmAndDeleteAccount(
    BuildContext context,
    WidgetRef ref,
    String uid,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account Permanently?'),
        content: const Text(
          'This will permanently erase your profile, clinical intake, assigned diet plans, and all meal/health logs. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AccountDeletionService.deleteCurrentUserAccount(userId: uid);
      ref.read(authControllerProvider.notifier).signOut();
      if (context.mounted) {
        context.go('/login');
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Your account and all associated data have been deleted.'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Could not delete account: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}
