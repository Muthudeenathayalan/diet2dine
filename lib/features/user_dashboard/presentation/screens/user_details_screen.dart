import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';
import '../widgets/profile_edit_request_sheet.dart';

/// Neat, visual My Details screen organizing the patient's profile, body KPIs,
/// nutrition profile, and daily routine with a 1-tap Edit & Approval Request workflow.
class UserDetailsScreen extends ConsumerWidget {
  const UserDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firebaseUser = ref.watch(authStateProvider).value;
    final user =
        ref.watch(currentUserModelProvider).value ??
        (firebaseUser != null
            ? UserModel(
                uid: firebaseUser.uid,
                email: firebaseUser.email ?? '',
                displayName:
                    (firebaseUser.displayName != null &&
                        firebaseUser.displayName!.trim().isNotEmpty)
                    ? firebaseUser.displayName!
                    : 'Member',
                role: 'user',
                hasActivePlan: true,
              )
            : null);

    const primaryColor = AppColors.primaryLight;
    const surfaceColor = AppColors.surfaceLight;
    const borderColor = AppColors.borderLight;
    const textColor = AppColors.textLight;
    const secondaryTextColor = AppColors.secondaryTextLight;

    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: Center(child: CircularProgressIndicator(color: primaryColor)),
      );
    }

    final intake = ref.watch(clinicalIntakeProvider);
    final isApproved =
        intake.status == 'approved' ||
        (user.status == 'approved' && !intake.hasPendingApproval) ||
        user.clinicalIntake?['status'] == 'approved';
    final isPending = !isApproved &&
        (intake.hasPendingApproval || intake.status == 'pending_approval');

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'My Details',
          style: AppTypography.serifHeading(fontSize: 22, color: textColor),
        ),
        actions: [
          if (!isApproved && !isPending)
            TextButton.icon(
              onPressed: () => showProfileEditRequestSheet(
                context,
                ref: ref,
                user: user,
                intake: intake,
              ),
              icon: const Icon(Icons.edit_rounded, size: 18, color: primaryColor),
              label: Text(
                'Edit & Request',
                style: AppTypography.button(
                  fontSize: 14,
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Identity + Status + Body KPIs Hero Card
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
                              radius: 28,
                              backgroundColor: AppColors.selectedSurfaceLight,
                              child: Text(
                                user.displayName.isNotEmpty
                                    ? user.displayName
                                        .substring(0, 1)
                                        .toUpperCase()
                                    : 'M',
                                style: AppTypography.serifHeading(
                                  fontSize: 24,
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
                                    user.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.title(
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    user.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption(
                                      fontSize: 13.5,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                  if (user.phone != null &&
                                      user.phone!.trim().isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      user.phone!,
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
                                    ? 'Request Pending'
                                    : isApproved
                                        ? 'Approved'
                                        : 'Verified',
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
                                child: _kpiTile(
                                  'BMI',
                                  intake.bmi.toStringAsFixed(1),
                                  intake.bmiCategory,
                                  primaryColor,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _kpiTile(
                                  'Est. BMR',
                                  '${intake.estimatedBmr}',
                                  'kcal/day',
                                  const Color(0xFFB45309),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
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
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Personal & Body Metrics Card (uniform 2-column aligned grid)
                  _sectionCard(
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
                              Expanded(child: _metricTile('Gender', intake.gender)),
                              const SizedBox(width: 10),
                              Expanded(child: _metricTile('Age', '${intake.age} yrs')),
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
                                  '${intake.weightKg.toStringAsFixed(1)} kg',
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
                  const SizedBox(height: 16),

                  // 3. Diet & Health Profile Card
                  _sectionCard(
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
                          const Color(0xFF2563EB),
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
                  const SizedBox(height: 16),

                  // 4. Daily Routine Timings Card (aligned 2-column grid)
                  _sectionCard(
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    icon: Icons.schedule_rounded,
                    title: 'Daily Routine Schedule',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(child: _timePill('Wake Up', intake.wakeUpTime)),
                            const SizedBox(width: 10),
                            Expanded(child: _timePill('Breakfast', intake.breakfastTime)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(child: _timePill('Lunch', intake.lunchTime)),
                            const SizedBox(width: 10),
                            Expanded(child: _timePill('Dinner', intake.dinnerTime)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _timePill('Bedtime', intake.bedTime),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Primary CTA: Controlled Correction Request when locked/approved,
                  // otherwise direct Edit & Request submission.
                  if (isPending)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: const [
                          Icon(
                            Icons.hourglass_top_rounded,
                            color: Color(0xFFB45309),
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Your clinical update request is pending nutritionist review.',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryColor,
                          side: BorderSide(
                            color: primaryColor.withValues(alpha: 0.45),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => showProfileEditRequestSheet(
                          context,
                          ref: ref,
                          user: user,
                          intake: intake,
                        ),
                        icon: const Icon(Icons.edit_note_rounded, size: 22),
                        label: Text(
                          isApproved
                              ? 'Request Admin-Controlled Correction'
                              : 'Edit Details & Request Admin Approval',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  if (user.isStaff) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/care/overview'),
                      icon: const Icon(Icons.admin_panel_settings_outlined),
                      label: const Text('Return to Care Portal'),
                    ),
                  ],
                  const SizedBox(height: 24),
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
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textLight,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
              Icon(icon, color: AppColors.primaryLight, size: 20),
              const SizedBox(width: 8),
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

  Widget _timePill(String label, String time) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.selectedSurfaceLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.secondaryTextLight,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            time,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryLight,
            ),
          ),
        ],
      ),
    );
  }
}
