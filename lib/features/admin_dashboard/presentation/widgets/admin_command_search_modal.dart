import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import '../../../diet_plans/controllers/diet_plan_controller.dart';
import '../../../diet_plans/presentation/widgets/admin_document_upload_sheet.dart';
import 'admin_patient_quick_drawer.dart';

/// Universal Quick Search & Command Palette for the Admin / Dietitian Workspace.
/// Allows rapid patient lookups, 1-tap quick control, and direct navigation
/// from anywhere in the admin dashboard.
class AdminCommandSearchModal extends ConsumerStatefulWidget {
  const AdminCommandSearchModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => const AdminCommandSearchModal(),
    );
  }

  @override
  ConsumerState<AdminCommandSearchModal> createState() =>
      _AdminCommandSearchModalState();
}

class _AdminCommandSearchModalState
    extends ConsumerState<AdminCommandSearchModal> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AdminColors.surfaceDark : AdminColors.surfaceLight;
    final borderColor = isDark ? AdminColors.borderDark : AdminColors.borderLight;
    final textColor = isDark ? AdminColors.textDark : AdminColors.textLight;
    final secondaryTextColor =
        isDark ? AdminColors.secondaryTextDark : AdminColors.secondaryTextLight;
    final primaryColor =
        isDark ? AdminColors.primaryDark : AdminColors.primaryLight;

    final patientsAsync = ref.watch(allPatientsProvider);
    final allPatients = patientsAsync.value ?? [];

    final filteredPatients = allPatients.where((p) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      final name = p.displayName.toLowerCase();
      final email = p.email.toLowerCase();
      final status = p.status.toLowerCase();
      return name.contains(q) || email.contains(q) || status.contains(q);
    }).toList();

    return Dialog(
      backgroundColor: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor, width: 1.2),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 600),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Search Input Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: borderColor)),
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: primaryColor, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      style: TextStyle(
                        fontSize: 16,
                        color: textColor,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search patients, emails, or status...',
                        hintStyle: TextStyle(
                          color: secondaryTextColor,
                          fontSize: 15,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                      onChanged: (val) {
                        setState(() => _query = val.trim());
                      },
                    ),
                  ),
                  if (_query.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      color: secondaryTextColor,
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white10
                          : Colors.black.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'ESC to close',
                      style: TextStyle(fontSize: 11, color: secondaryTextColor),
                    ),
                  ),
                ],
              ),
            ),

            // Quick Workspace Jump Links
            if (_query.isEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Text(
                  'QUICK JUMP',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: secondaryTextColor,
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    _buildJumpChip(
                      icon: Icons.upload_file_rounded,
                      label: 'Upload Clinical PDF',
                      color: primaryColor,
                      onTap: () {
                        final container = ProviderScope.containerOf(
                          context,
                          listen: false,
                        );
                        final hostContext = Navigator.of(
                          context,
                          rootNavigator: true,
                        ).context;
                        Navigator.of(context).pop();
                        AdminDocumentUploadSheet.show(
                          hostContext,
                          onPlanParsedAndApproved: (plan) async {
                            final patients = container.read(allPatientsProvider).value ?? [];
                            UserModel? patient;
                            if (patients.isNotEmpty) {
                              patient = patients.firstWhere(
                                (p) => p.displayName.toLowerCase().contains(plan.patientName.toLowerCase()),
                                orElse: () => patients.first,
                              );
                            }
                            if (patient != null) {
                              final adminUser = container.read(currentUserModelProvider).value;
                              await container.read(dietPlanRepositoryProvider).saveAndActivateClinicalPlan(
                                    userId: patient.uid,
                                    planTitle: plan.planTitle,
                                    meals: plan.meals,
                                    notes: plan.clinicalGuidelines,
                                    adminId: adminUser?.displayName ?? 'Dietitian',
                                  );

                              if (hostContext.mounted) {
                                ScaffoldMessenger.of(hostContext).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '🎉 Clinical file "${plan.fileName}" parsed & active for ${patient.displayName}! Real-time sync complete.',
                                    ),
                                    backgroundColor: AdminColors.primary,
                                  ),
                                );
                              }
                            } else {
                              if (hostContext.mounted) {
                                ScaffoldMessenger.of(hostContext).showSnackBar(
                                  SnackBar(
                                    content: Text('Parsed plan from ${plan.fileName}'),
                                    backgroundColor: AdminColors.primary,
                                  ),
                                );
                              }
                            }
                          },
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildJumpChip(
                      icon: Icons.restaurant_menu_rounded,
                      label: 'Food Library',
                      color: const Color(0xFF10B981),
                      onTap: () {
                        Navigator.of(context).pop();
                        context.push('/care/foods');
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildJumpChip(
                      icon: Icons.edit_calendar_rounded,
                      label: 'Plan Builder',
                      color: const Color(0xFF6366F1),
                      onTap: () {
                        Navigator.of(context).pop();
                        context.push('/care/plan-builder');
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildJumpChip(
                      icon: Icons.pending_actions_rounded,
                      label: 'Pending Intakes',
                      color: const Color(0xFFF59E0B),
                      onTap: () {
                        Navigator.of(context).pop();
                        context.push('/care/requests');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Divider(height: 1, color: borderColor),
            ],

            // Patient Results List
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _query.isEmpty ? 'ACTIVE PATIENT DIRECTORY' : 'SEARCH RESULTS (${filteredPatients.length})',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: secondaryTextColor,
                    ),
                  ),
                  Text(
                    '${allPatients.length} total patients',
                    style: TextStyle(fontSize: 11, color: secondaryTextColor),
                  ),
                ],
              ),
            ),

            Expanded(
              child: filteredPatients.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.person_search_rounded,
                            size: 48,
                            color: secondaryTextColor.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No patients found matching "$_query"',
                            style: TextStyle(
                              color: secondaryTextColor,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      itemCount: filteredPatients.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, idx) {
                        final p = filteredPatients[idx];
                        final isNeedsAttention =
                            p.status == 'needs_attention';
                        final isSubmitted = p.status == 'submitted';

                        Color badgeBg;
                        Color badgeColor;
                        String badgeText;

                        if (isNeedsAttention) {
                          badgeBg = const Color(0xFFFEE2E2);
                          badgeColor = const Color(0xFFDC2626);
                          badgeText = 'Needs Attention';
                        } else if (isSubmitted) {
                          badgeBg = const Color(0xFFFEF3C7);
                          badgeColor = const Color(0xFFD97706);
                          badgeText = 'Intake Due';
                        } else {
                          badgeBg = const Color(0xFFDCFCE7);
                          badgeColor = const Color(0xFF16A34A);
                          badgeText = 'On Track';
                        }

                        return InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                            context.push('/admin/user/${p.uid}');
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: borderColor.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor:
                                      primaryColor.withValues(alpha: 0.12),
                                  foregroundColor: primaryColor,
                                  child: Text(
                                    p.displayName.isNotEmpty
                                        ? p.displayName[0].toUpperCase()
                                        : 'P',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              p.displayName,
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                                color: textColor,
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
                                              color: badgeBg,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              badgeText,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: badgeColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${p.email} • Age: ${p.age ?? "--"} • ${p.hasActivePlan ? "Plan Active" : "No Plan"}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: secondaryTextColor,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  tooltip: 'Quick Control Drawer',
                                  icon: const Icon(
                                    Icons.tune_rounded,
                                    size: 18,
                                  ),
                                  color: primaryColor,
                                  onPressed: () {
                                    final rootNavigator =
                                        Navigator.of(context, rootNavigator: true);
                                    Navigator.of(context).pop();
                                    AdminPatientQuickDrawer.show(
                                      rootNavigator.context,
                                      patient: p,
                                    );
                                  },
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 20,
                                  color: Colors.grey,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJumpChip({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
