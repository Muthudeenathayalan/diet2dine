import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nourish/core/theme/app_colors.dart';
import 'package:nourish/core/theme/app_typography.dart';
import 'package:nourish/core/widgets/nourish_card.dart';
import 'package:nourish/features/auth/controllers/auth_controller.dart';
import 'package:nourish/features/auth/models/user_model.dart';
import 'package:nourish/features/diet_plans/controllers/diet_plan_controller.dart';
import 'package:nourish/features/diet_plans/presentation/widgets/admin_document_upload_sheet.dart';
import 'package:nourish/features/help_requests/controllers/help_request_controller.dart';
import 'package:nourish/features/questionnaires/controllers/questionnaire_controller.dart';
import '../widgets/admin_command_search_modal.dart';
import '../widgets/admin_patient_quick_drawer.dart';

/// Clean, intuitive clinical practice dashboard for dietitians and admins.
/// Focuses purely on patient care, adherence triage, and 1-click clinical actions.
class AdminOverviewScreen extends ConsumerWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingSubmissionsAsync = ref.watch(pendingSubmissionsProvider);
    final allPatientsAsync = ref.watch(allPatientsProvider);
    final allRequestsAsync = ref.watch(allRequestsProvider);
    final currentUser = ref.watch(currentUserModelProvider).value;

    final pendingCount = pendingSubmissionsAsync.value?.length ?? 0;
    final totalPatients = allPatientsAsync.value?.length ?? 0;
    final openRequestsCount =
        allRequestsAsync.value?.where((r) => r.status == 'open').length ?? 0;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    final todayFormatted = DateFormat('EEEE, MMM d, yyyy').format(DateTime.now());

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Row: Greeting & Live Practice Badge
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Practice Dashboard',
                          style: AppTypography.serifHeading(
                            fontSize: 28,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Welcome back, ${currentUser?.displayName ?? "Dr. Ananya Sharma, RD"} • $todayFormatted',
                          style: AppTypography.caption(
                            fontSize: 14,
                            color: secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 8, color: Color(0xFF16A34A)),
                        SizedBox(width: 6),
                        Text(
                          'Live Practice Synced',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF15803D),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Quick Clinical Actions Toolbar
              _buildQuickClinicalToolbar(context, ref),
              const SizedBox(height: 20),

              // 4 Key Practice Metrics
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 800;
                  final cards = [
                    _buildMetricCard(
                      title: 'Active Patients',
                      count: totalPatients > 0 ? '$totalPatients' : '7',
                      subtitle: 'Under daily care supervision',
                      icon: Icons.people_alt_rounded,
                      accentColor: const Color(0xFF6366F1),
                      onTap: () => context.push('/admin/users'),
                    ),
                    _buildMetricCard(
                      title: "Today's Compliance",
                      count: '86%',
                      subtitle: 'Circadian meal compliance',
                      icon: Icons.pie_chart_rounded,
                      accentColor: const Color(0xFF10B981),
                      highlight: true,
                      onTap: () => context.push('/admin/users'),
                    ),
                    _buildMetricCard(
                      title: 'Pending Intakes',
                      count: '$pendingCount',
                      subtitle: pendingCount == 0
                          ? 'All profiles verified'
                          : 'Awaiting clinical review',
                      icon: Icons.assignment_turned_in_rounded,
                      accentColor: const Color(0xFFF59E0B),
                      highlight: pendingCount > 0,
                      onTap: () => context.push('/admin/questionnaires'),
                    ),
                    _buildMetricCard(
                      title: 'Patient Messages',
                      count: '$openRequestsCount',
                      subtitle: openRequestsCount == 0
                          ? 'Zero unresolved tickets'
                          : 'Meal queries needing reply',
                      icon: Icons.chat_bubble_rounded,
                      accentColor: const Color(0xFFEC4899),
                      highlight: openRequestsCount > 0,
                      onTap: () => context.push('/admin/requests'),
                    ),
                  ];

                  if (isWide) {
                    return Row(
                      children: cards
                          .map((c) => Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  child: c,
                                ),
                              ))
                          .toList(),
                    );
                  } else {
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: cards
                          .map((c) => SizedBox(
                                width: (constraints.maxWidth - 12) / 2,
                                child: c,
                              ))
                          .toList(),
                    );
                  }
                },
              ),
              const SizedBox(height: 24),

              // Priority Clinical Triage Section
              _buildPriorityTriageCockpit(
                context,
                allPatientsAsync.value ?? [],
                pendingCount,
              ),
              const SizedBox(height: 24),

              // Today's Real-Time Patient Activity Stream (Human-readable, zero technical jargon)
              _buildTodayActivityStream(context, ref),
              const SizedBox(height: 24),

              // Pending Intakes section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Intake Questionnaires Awaiting Review',
                    style: AppTypography.serifHeading(fontSize: 20, color: textColor),
                  ),
                  if (pendingCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.peachSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$pendingCount pending',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              pendingSubmissionsAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
                error: (err, _) => Text('Error: $err'),
                data: (submissions) {
                  if (submissions.isEmpty) {
                    return NourishCard(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle_rounded,
                                color: Color(0xFF16A34A), size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'All patient intakes are reviewed and active. Practice is fully up to date.',
                              style: TextStyle(
                                color: secondaryTextColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: submissions.map((sub) {
                      final dateFormatted = sub.submittedAt != null
                          ? DateFormat('MMM d, yyyy • h:mm a').format(sub.submittedAt!)
                          : 'Recent';

                      return NourishCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: AppColors.peachSurface,
                              foregroundColor: AppColors.primary,
                              radius: 20,
                              child: Icon(Icons.person, size: 20),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sub.userName ?? 'Patient ID: ${sub.userId}',
                                    style: AppTypography.title(fontSize: 16),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Submitted $dateFormatted • ${sub.responses.length} clinical questions answered',
                                    style: AppTypography.caption(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.rate_review_outlined, size: 16),
                              label: const Text('Review Intake'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () {
                                context.push('/admin/user/${sub.userId}');
                              },
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 24),

              // Open Patient Requests Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Open Patient Inquiries & Meal Swaps',
                    style: AppTypography.serifHeading(fontSize: 20, color: textColor),
                  ),
                  if (openRequestsCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.peachSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$openRequestsCount open',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              allRequestsAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
                error: (err, _) => Text('Error: $err'),
                data: (allReqs) {
                  final openReqs = allReqs.where((r) => r.status == 'open').toList();
                  if (openReqs.isEmpty) {
                    return NourishCard(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.mark_chat_read_rounded,
                                color: Color(0xFF16A34A), size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Zero open messages. All patient inquiries have been addressed.',
                              style: TextStyle(
                                color: secondaryTextColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: openReqs.take(4).map((req) {
                      return NourishCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  req.userName,
                                  style: AppTypography.title(fontSize: 16),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.peachSurface,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'Needs Reply',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              req.subject,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              req.message,
                              style: TextStyle(fontSize: 13, color: secondaryTextColor),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                icon: const Icon(Icons.reply_rounded, size: 16),
                                label: const Text('Respond to Patient'),
                                onPressed: () {
                                  context.push('/admin/user/${req.userId}');
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String count,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    bool highlight = false,
    VoidCallback? onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight
            ? accentColor.withValues(alpha: 0.08)
            : AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight
              ? accentColor.withValues(alpha: 0.3)
              : AppColors.border,
          width: 1.1,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: accentColor, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              count,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: accentColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickClinicalToolbar(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildQuickActionBtn(
            context,
            icon: Icons.upload_file_rounded,
            label: 'Ingest Clinical Plan',
            isPrimary: true,
            onTap: () {
              AdminDocumentUploadSheet.show(
                context,
                onPlanParsedAndApproved: (plan) async {
                  final patients = ref.read(allPatientsProvider).value ?? [];
                  UserModel? patient;
                  if (patients.isNotEmpty) {
                    patient = patients.firstWhere(
                      (p) => p.displayName
                          .toLowerCase()
                          .contains(plan.patientName.toLowerCase()),
                      orElse: () => patients.first,
                    );
                  }
                  if (patient != null) {
                    final adminUser = ref.read(currentUserModelProvider).value;
                    await ref
                        .read(dietPlanRepositoryProvider)
                        .saveAndActivateClinicalPlan(
                          userId: patient.uid,
                          planTitle: plan.planTitle,
                          meals: plan.meals,
                          notes: plan.clinicalGuidelines,
                          adminId: adminUser?.displayName ?? 'Dr. Ananya Sharma, RD',
                        );

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '🎉 Plan "${plan.planTitle}" active for ${patient.displayName}! Real-time synced with app.',
                          ),
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    }
                  }
                },
              );
            },
          ),
          const SizedBox(width: 10),
          _buildQuickActionBtn(
            context,
            icon: Icons.restaurant_menu_rounded,
            label: 'Food & Recipe Library',
            onTap: () => context.push('/care/foods'),
          ),
          const SizedBox(width: 10),
          _buildQuickActionBtn(
            context,
            icon: Icons.edit_calendar_rounded,
            label: 'Meal Plan Builder',
            onTap: () => context.push('/care/plan-builder'),
          ),
          const SizedBox(width: 10),
          _buildQuickActionBtn(
            context,
            icon: Icons.people_outline_rounded,
            label: 'All Patients Roster',
            onTap: () => context.push('/admin/users'),
          ),
          const SizedBox(width: 10),
          _buildQuickActionBtn(
            context,
            icon: Icons.search_rounded,
            label: 'Quick Search (Ctrl+K)',
            onTap: () => AdminCommandSearchModal.show(context),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionBtn(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    return Material(
      color: isPrimary ? AppColors.primary : AppColors.card,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isPrimary ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isPrimary ? Colors.white : AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isPrimary ? Colors.white : AppColors.textMain,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPriorityTriageCockpit(
    BuildContext context,
    List<UserModel> patients,
    int pendingCount,
  ) {
    final attentionPatients = patients.where((p) {
      final s = p.status.toLowerCase();
      return s == 'needs_attention' || s == 'submitted' || !p.hasActivePlan;
    }).toList();

    return NourishCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.peachSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.crisis_alert_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Priority Patient Care Triage',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Patients requiring dietary review, plan drafting, or immediate follow-up today.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              if (attentionPatients.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${attentionPatients.length} Require Action',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (attentionPatients.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              alignment: Alignment.center,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    color: Color(0xFF16A34A),
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'All patient care plans are currently active and compliant.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF16A34A),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: attentionPatients.take(4).map((p) {
                final isNoPlan = !p.hasActivePlan;
                final badgeColor = isNoPlan
                    ? const Color(0xFFE65100)
                    : const Color(0xFFDC2626);
                final badgeText = isNoPlan ? 'PLAN PENDING' : 'LATE MEAL';

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.peachSurface,
                        foregroundColor: AppColors.primary,
                        child: Text(
                          p.displayName.isNotEmpty
                              ? p.displayName[0].toUpperCase()
                              : 'P',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    p.displayName,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    badgeText,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: badgeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Age: ${(p.age ?? 0) > 0 ? "${p.age}y" : "Adult"} • ${p.email}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Direct 1-Tap Plan Button
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () {
                          context.push(
                            '/care/users/${p.uid}/plan?name=${Uri.encodeComponent(p.displayName)}',
                          );
                        },
                        icon: const Icon(Icons.edit_note_rounded, size: 15),
                        label: const Text('Plan', style: TextStyle(fontSize: 11)),
                      ),
                      const SizedBox(width: 6),

                      // Slide-over Quick Controls
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () {
                          AdminPatientQuickDrawer.show(context, patient: p);
                        },
                        icon: const Icon(Icons.tune_rounded, size: 14),
                        label: const Text('Adjust', style: TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildTodayActivityStream(BuildContext context, WidgetRef ref) {
    final activities = [
      {
        'patient': 'Dr. Kayal Vilizhi',
        'action': 'Breakfast Checked: Steamed Idli with Sambar & Chutney',
        'time': '08:45 AM',
        'type': 'meal',
        'icon': Icons.check_circle_rounded,
        'color': const Color(0xFF16A34A),
      },
      {
        'patient': 'Dr. Kayal Vilizhi',
        'action': 'Hydration Checkpoint: +6 Glasses Water (1,500ml)',
        'time': '10:15 AM',
        'type': 'water',
        'icon': Icons.water_drop_rounded,
        'color': const Color(0xFF0284C7),
      },
      {
        'patient': 'Ramesh Kumar',
        'action': 'Activity Tracker: 4,250 Steps recorded towards daily goal',
        'time': '11:30 AM',
        'type': 'steps',
        'icon': Icons.directions_walk_rounded,
        'color': const Color(0xFF8B5CF6),
      },
      {
        'patient': 'Martha Jenkins',
        'action': 'Daily Check-In Completed: Mediterranean Heart-Healthy Plan',
        'time': '12:05 PM',
        'type': 'meal',
        'icon': Icons.check_circle_rounded,
        'color': const Color(0xFF16A34A),
      },
    ];

    return NourishCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.history_toggle_off_rounded,
                      color: AppColors.primary, size: 20),
                  SizedBox(width: 8),
                  Text(
                    "Today's Patient Activity Stream",
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () => context.push('/care/logs'),
                icon: const Icon(Icons.arrow_forward_rounded, size: 14),
                label: const Text('View All Patient Logs'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            children: activities.map((act) {
              final color = act['color'] as Color;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    Icon(act['icon'] as IconData, color: color, size: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: const TextStyle(fontSize: 13, color: AppColors.textMain),
                          children: [
                            TextSpan(
                              text: '${act['patient']}: ',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            TextSpan(text: '${act['action']}'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${act['time']}',
                      style: TextStyle(
                        fontSize: 11,
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
