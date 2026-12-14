import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/motion_helpers.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import '../../../auth/services/account_deletion_service.dart';
import '../../../diet_plans/controllers/diet_plan_controller.dart';
import '../../../diet_plans/controllers/patient_schedule_controller.dart';
import '../../../diet_plans/models/meal_model.dart';
import '../../../diet_plans/presentation/widgets/printable_diet_sheet_modal.dart';
import '../../../diet_plans/presentation/widgets/serving_measurements_chart_sheet.dart';
import '../../../diet_plans/presentation/widgets/smart_grocery_list_modal.dart';
import '../../../health_trackers/controllers/health_tracker_controllers.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';
import '../widgets/profile_edit_request_sheet.dart';

/// Unified Settings & Profile screen containing full identity, BMI/BMR/Ideal Weight
/// KPIs, Personal & Body Metrics, Diet & Clinical tags, Daily Routine & Editable Meal
/// Schedule Timings, Plan Tools, Sign Out, and Account Deletion cleanly aligned.
class UserProfileSettingsScreen extends ConsumerWidget {
  const UserProfileSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserModelProvider).value;
    final intake = ref.watch(clinicalIntakeProvider);
    final schedule = ref.watch(patientScheduleProvider);
    final weightLogs = ref.watch(weightLogsProvider).value;
    final double effWeightKg = (weightLogs != null && weightLogs.isNotEmpty)
        ? weightLogs.first.weightKg
        : intake.weightKg;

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

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final assignedMeals = ref
            .watch(
              userActivePlanProvider(
                ActivePlanParams(
                  userId: effectiveUser.uid,
                  localDate: todayStr,
                ),
              ),
            )
            .value
            ?.meals ??
        const <MealModel>[];

    final isApproved = intake.status == 'approved' ||
        (effectiveUser.status == 'approved' && !intake.hasPendingApproval) ||
        effectiveUser.clinicalIntake?['status'] == 'approved';
    final isPending = !isApproved &&
        (intake.hasPendingApproval || intake.status == 'pending_approval');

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
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Identity + Status + Body KPIs Hero Card
                  GentleReveal(
                    child: Container(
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
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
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
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.caption(
                                          fontSize: 13.5,
                                          color: secondaryTextColor,
                                        ),
                                      ),
                                    ],
                                    if (effectiveUser.phone != null &&
                                        effectiveUser.phone!
                                            .trim()
                                            .isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        effectiveUser.phone!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.caption(
                                          fontSize: 12.5,
                                          color: secondaryTextColor,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: isPending
                                      ? const Color(0xFFFEF3C7)
                                      : isApproved
                                          ? const Color(0xFFDCFCE7)
                                          : primaryColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  isPending
                                      ? 'Edit Pending'
                                      : isApproved
                                          ? 'Approved'
                                          : 'Active',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: isPending
                                        ? const Color(0xFFB45309)
                                        : isApproved
                                            ? const Color(0xFF15803D)
                                            : primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (intake.hasPendingApproval) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: const Color(0xFFFDE68A)),
                              ),
                              child: const Text(
                                'Your edit request is with the Admin team and will update automatically once approved.',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _kpiTile(
                                    'BMI',
                                    intake.bmi.toStringAsFixed(1),
                                    intake.bmiCategory,
                                    primaryColor,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 3,
                                  child: _kpiTile(
                                    'Est. BMR',
                                    '${intake.estimatedBmr}',
                                    'kcal/day',
                                    const Color(0xFFB45309),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 4,
                                  child: _kpiTile(
                                    'Ideal Weight',
                                    intake.idealWeightRange,
                                    'Target range',
                                    const Color(0xFF059669),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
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
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Personal & Body Metrics Card (2-column aligned grid)
                  GentleReveal(
                    delayMs: 40,
                    child: _sectionCard(
                      surfaceColor: surfaceColor,
                      borderColor: borderColor,
                      icon: Icons.person_outline_rounded,
                      title: 'Personal & Body Metrics',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _metricTile('Gender', intake.gender),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _metricTile('Age', '${intake.age} yrs'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _metricTile(
                                    'Height',
                                    '${intake.heightCm.toStringAsFixed(0)} cm',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _metricTile(
                                    'Weight',
                                    '${effWeightKg.toStringAsFixed(1)} kg',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          _metricTile(
                            'Primary Goal',
                            intake.primaryGoal.isNotEmpty
                                ? intake.primaryGoal
                                : 'Weight loss',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. Diet & Clinical Profile Card
                  GentleReveal(
                    delayMs: 70,
                    child: _sectionCard(
                      surfaceColor: surfaceColor,
                      borderColor: borderColor,
                      icon: Icons.health_and_safety_outlined,
                      title: 'Diet & Clinical Profile',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _tagGroup(
                            'Diet Preference',
                            [
                              intake.dietPreference.isNotEmpty
                                  ? intake.dietPreference
                                  : 'Vegetarian',
                            ],
                            primaryColor,
                          ),
                          const SizedBox(height: 12),
                          _tagGroup(
                            'Allergies',
                            intake.allergies.isNotEmpty
                                ? intake.allergies
                                : const ['None'],
                            const Color(0xFFD97706),
                          ),
                          const SizedBox(height: 12),
                          _tagGroup(
                            'Medical Conditions',
                            intake.medicalConditions.isNotEmpty
                                ? intake.medicalConditions
                                : const ['None reported'],
                            const Color(0xFF0369A1),
                          ),
                          if (intake.dislikes.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _tagGroup(
                              'Dislikes',
                              intake.dislikes,
                              secondaryTextColor,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Unified Daily Routine & Editable Meal Schedule Timings
                  GentleReveal(
                    delayMs: 100,
                    child: _sectionCard(
                      surfaceColor: surfaceColor,
                      borderColor: borderColor,
                      icon: Icons.schedule_rounded,
                      title: 'Meal Schedule & Routine',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: AppColors.selectedSurfaceLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Wake Up Time',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: textColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    intake.wakeUpTime,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...['breakfast', 'lunch', 'dinner', 'bed_time'].map(
                            (slotId) {
                              final slot = schedule.getSlot(slotId);
                              if (slot == null) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        slot.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                          color: textColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minWidth: 108,
                                        maxWidth: 132,
                                      ),
                                      child: SizedBox(
                                        height: 38,
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                            side: const BorderSide(
                                              color: borderColor,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                            ),
                                          ),
                                          onPressed: () async {
                                            final picked = await showTimePicker(
                                              context: context,
                                              initialTime: slot.toTimeOfDay(),
                                            );
                                            if (picked != null && context.mounted) {
                                              await ref
                                                  .read(
                                                    patientScheduleProvider
                                                        .notifier,
                                                  )
                                                  .updateSlotTime(
                                                    slot.slotId,
                                                    picked,
                                                  );
                                            }
                                          },
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.access_time_rounded,
                                                size: 14,
                                                color: primaryColor,
                                              ),
                                              const SizedBox(width: 5),
                                              Flexible(
                                                child: Text(
                                                  slot.targetTime,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: primaryColor,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 5. Plan Tools & Support (Uniform card alignment)
                  Container(
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      children: [
                        if (assignedMeals.isNotEmpty) ...[
                          _buildAlignedToolRow(
                            icon: Icons.shopping_bag_outlined,
                            title: 'Smart Grocery List',
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(20),
                            ),
                            onTap: () => SmartGroceryListModal.show(
                              context,
                              assignedMeals: assignedMeals,
                            ),
                          ),
                          Divider(
                            height: 1,
                            indent: 72,
                            endIndent: 18,
                            color: borderColor.withValues(alpha: 0.75),
                          ),
                        ],
                        _buildAlignedToolRow(
                          icon: Icons.print_outlined,
                          title: 'Printable Diet Sheet',
                          borderRadius: assignedMeals.isEmpty
                              ? const BorderRadius.vertical(
                                  top: Radius.circular(20),
                                )
                              : null,
                          onTap: () => PrintableDietSheetModal.show(
                            context,
                            patientName: effectiveUser.displayName,
                          ),
                        ),
                        Divider(
                          height: 1,
                          indent: 72,
                          endIndent: 18,
                          color: borderColor.withValues(alpha: 0.75),
                        ),
                        _buildAlignedToolRow(
                          icon: Icons.straighten_rounded,
                          title: 'Serving Measurements Chart',
                          onTap: () => ServingMeasurementsChartSheet.show(context),
                        ),
                        Divider(
                          height: 1,
                          indent: 72,
                          endIndent: 18,
                          color: borderColor.withValues(alpha: 0.75),
                        ),
                        _buildAlignedToolRow(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: 'Chat with Nutritionist',
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(20),
                          ),
                          onTap: () => context.push('/app/help'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 6. Sign Out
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
                      onPressed: () async {
                        await ref.read(authControllerProvider.notifier).signOut();
                        if (context.mounted) context.go('/login');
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

                  // 7. Permanent Account & Data Deletion (hidden for guest mode)
                  if (user != null)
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
                        onPressed: () => _confirmAndDeleteAccount(
                          context,
                          ref,
                          effectiveUser.uid,
                        ),
                        icon: const Icon(Icons.delete_forever_rounded, size: 20),
                        label: const Text(
                          'Delete Account & All Data',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  if (effectiveUser.isStaff) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/care/overview'),
                      icon: const Icon(Icons.admin_panel_settings_outlined),
                      label: const Text('Return to Care Portal'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _kpiTile(String label, String value, String sub, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textLight,
                ),
              ),
            ),
          ),
          Text(
            sub,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.secondaryTextLight,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required Color surfaceColor,
    required Color borderColor,
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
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
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.selectedSurfaceLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primaryLight, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.serifHeading(
                    fontSize: 18,
                    color: AppColors.textLight,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          child,
        ],
      ),
    );
  }

  Widget _metricTile(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.secondaryTextLight,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tagGroup(String label, List<String> tags, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.secondaryTextLight,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: tags
              .map(
                (t) => Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: color.withValues(alpha: 0.25)),
                  ),
                  child: Text(
                    t,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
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
    final authNotifier = ref.read(authControllerProvider.notifier);

    Future<bool> handleReauth(List<String> providerIds) async {
      if (!context.mounted) return false;
      if (providerIds.contains('password')) {
        final pwdCtrl = TextEditingController();
        try {
          final entered = await showDialog<String?>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Confirm Your Password'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'For your security, please re-enter your password to permanently delete your account.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pwdCtrl,
                    obscureText: true,
                    autofillHints: const [],
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(null),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.of(ctx).pop(pwdCtrl.text),
                  child: const Text('Verify & Delete'),
                ),
              ],
            ),
          );
          if (entered == null || entered.isEmpty) return false;
          await AccountDeletionService.reauthenticateWithPassword(entered);
          return true;
        } finally {
          pwdCtrl.dispose();
        }
      }
      if (providerIds.contains('google.com')) {
        await AccountDeletionService.reauthenticateWithGoogle();
        return true;
      }
      return false;
    }

    try {
      await AccountDeletionService.deleteCurrentUserAccount(
        userId: uid,
        onRequiresRecentLogin: handleReauth,
      );
      try {
        await authNotifier.signOut();
      } catch (_) {}
      if (context.mounted) {
        context.go('/login');
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Your account deleted successfully in diet2dine'),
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

  Widget _buildAlignedToolRow({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    BorderRadius? borderRadius,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: borderRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.selectedSurfaceLight,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: AppColors.primaryLight, size: 19),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textLight,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.secondaryTextLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
