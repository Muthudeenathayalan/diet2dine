import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';

class UserDetailsScreen extends ConsumerStatefulWidget {
  const UserDetailsScreen({super.key});

  @override
  ConsumerState<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends ConsumerState<UserDetailsScreen> {
  @override
  Widget build(BuildContext context) {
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
                    : 'Friend',
                role: 'user',
                hasActivePlan: true,
              )
            : null);

    final intake = ref.watch(clinicalIntakeProvider);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    if (user == null) {
      return Scaffold(
        backgroundColor: isDark
            ? AppColors.backgroundDark
            : AppColors.backgroundLight,
        body: Center(child: CircularProgressIndicator(color: primaryColor)),
      );
    }

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'My Details & Clinical Intake',
          style: AppTypography.serifHeading(fontSize: 22, color: textColor),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/mandatory-intake?mode=edit'),
            icon: Icon(
              Icons.edit_note_rounded,
              size: 20,
              color: primaryColor,
            ),
            label: Text(
              'Edit Intake',
              style: AppTypography.button(
                fontSize: 15,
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
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Profile Banner Card
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDark
                                ? AppColors.selectedSurfaceDark
                                : AppColors.selectedSurfaceLight,
                          ),
                          child: Center(
                            child: Text(
                              user.displayName.isNotEmpty
                                  ? user.displayName
                                        .substring(0, 1)
                                        .toUpperCase()
                                  : 'U',
                              style: AppTypography.serifHeading(
                                fontSize: 28,
                                color: primaryColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.displayName,
                                style: AppTypography.title(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.email,
                                style: AppTypography.caption(
                                  fontSize: 14,
                                  color: secondaryTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: intake.hasPendingApproval
                                ? const Color(0xFFD97706).withValues(alpha: 0.12)
                                : (isDark
                                    ? AppColors.selectedSurfaceDark
                                    : AppColors.selectedSurfaceLight),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            intake.hasPendingApproval
                                ? 'Changes Pending Review'
                                : (user.hasActivePlan ? 'Active Plan' : 'Awaiting Review'),
                            style: AppTypography.caption(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: intake.hasPendingApproval
                                  ? const Color(0xFFD97706)
                                  : primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Current Intake Summary
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Clinical Intake Summary',
                              style: AppTypography.serifHeading(
                                fontSize: 20,
                                color: textColor,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'BMI: ${intake.bmi.toStringAsFixed(1)} (${intake.bmiCategory})',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Your dietitian prepares your Focus Plate and Circadian Schedule based on this record.',
                          style: AppTypography.body(
                            fontSize: 14,
                            color: secondaryTextColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Divider(color: borderColor, height: 1),
                        const SizedBox(height: 16),

                        _buildDetailRow(
                          'Physical Metrics',
                          '${intake.heightCm.toStringAsFixed(0)} cm • ${intake.weightKg.toStringAsFixed(1)} kg (${intake.gender}, ${intake.age} yrs)',
                          textColor,
                          secondaryTextColor,
                        ),
                        _buildDetailRow(
                          'Estimated BMR',
                          '${intake.estimatedBmr} kcal / day (Mifflin-St Jeor)',
                          textColor,
                          secondaryTextColor,
                        ),
                        _buildDetailRow(
                          'Ideal Weight Range',
                          intake.idealWeightRange,
                          textColor,
                          secondaryTextColor,
                        ),
                        _buildDetailRow(
                          'Primary Goal',
                          intake.primaryGoal.isNotEmpty ? intake.primaryGoal : 'Caloric Deficit & Longevity',
                          textColor,
                          secondaryTextColor,
                        ),
                        _buildDetailRow(
                          'Dietary Preference',
                          intake.dietPreference.isNotEmpty ? intake.dietPreference : 'Vegetarian',
                          textColor,
                          secondaryTextColor,
                        ),
                        _buildDetailRow(
                          'Food Allergies',
                          intake.allergies.isNotEmpty ? intake.allergies.join(', ') : 'None / No known allergies',
                          textColor,
                          secondaryTextColor,
                        ),
                        _buildDetailRow(
                          'Food Dislikes',
                          intake.dislikes.isNotEmpty ? intake.dislikes.join(', ') : 'None specified',
                          textColor,
                          secondaryTextColor,
                        ),
                        _buildDetailRow(
                          'Medical Conditions',
                          intake.medicalConditions.isNotEmpty ? intake.medicalConditions.join(', ') : 'None reported',
                          textColor,
                          secondaryTextColor,
                        ),
                        _buildDetailRow(
                          'Circadian Meal Times',
                          'B: ${intake.breakfastTime} | L: ${intake.lunchTime} | D: ${intake.dinnerTime}',
                          textColor,
                          secondaryTextColor,
                        ),
                        _buildDetailRow(
                          'Sleep Schedule',
                          'Wake: ${intake.wakeUpTime} | Bed: ${intake.bedTime}',
                          textColor,
                          secondaryTextColor,
                        ),
                        _buildDetailRow(
                          'Approval Status',
                          intake.hasPendingApproval ? 'Pending Dietitian Review' : 'Approved & Active',
                          textColor,
                          secondaryTextColor,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () => context.push('/mandatory-intake?mode=edit'),
                      icon: const Icon(Icons.edit_note_rounded, size: 22),
                      label: const Text('Edit Clinical Health Intake'),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Switch to Dietitian Portal Button
                  SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: Color(0xFFDFBA63),
                          width: 1.5,
                        ),
                      ),
                      onPressed: () => context.go('/care/overview'),
                      icon: const Icon(
                        Icons.admin_panel_settings_outlined,
                        color: Color(0xFFDFBA63),
                      ),
                      label: const Text(
                        'Switch to Dietitian Care Portal',
                        style: TextStyle(
                          color: Color(0xFFDFBA63),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value,
    Color textColor,
    Color secondaryTextColor, {
    String? note,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 140,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: secondaryTextColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.only(left: 140),
              child: Text(
                note,
                style: TextStyle(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: secondaryTextColor.withValues(alpha: 0.8),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
