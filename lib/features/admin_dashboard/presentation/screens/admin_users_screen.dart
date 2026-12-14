import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/nourish_card.dart';
import '../../../../core/widgets/nourish_text_field.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import '../../../diet_plans/controllers/diet_plan_controller.dart';
import '../../../diet_plans/presentation/widgets/admin_document_upload_sheet.dart';
import '../../../diet_plans/services/clinical_document_parser_service.dart';
import '../../../health_trackers/controllers/health_tracker_controllers.dart';
import '../../../meals/controllers/meal_controller.dart';
import '../../repositories/admin_portal_repository.dart';
import '../widgets/admin_circadian_live_board.dart';
import '../widgets/admin_patient_quick_drawer.dart';
import '../widgets/admin_log_patient_data_dialog.dart';
import '../widgets/admin_enroll_patient_dialog.dart';
import '../widgets/admin_patient_datewise_logs_dialog.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';
import '../../../questionnaires/models/clinical_intake_profile.dart';

/// Clinical Patient Triage Cockpit & Live Control Hub.
/// Provides dietitians with an urgency-based command center to monitor
/// circadian adherence, launch batch nudges, and perform 1-tap patient adjustments.
class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final _searchController = TextEditingController();
  String _selectedTriage = 'all'; // 'needs_attention', 'intake_due', 'on_track', 'all'
  String _selectedDietitianFilter = 'all';
  bool _isSquareGrid = true;
  int _currentPage = 0;
  static const int _pageSize = 9;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _sendReminderToPatients(List<UserModel> targets) async {
    if (targets.isEmpty) return;
    final staff = ref.read(currentUserModelProvider).value;
    final messenger = ScaffoldMessenger.of(context);
    int sent = 0;
    for (final p in targets.take(25)) {
      try {
        await FirebaseConfig.firestore
            .collection('users')
            .doc(p.uid)
            .collection('notifications')
            .add({
          'title': 'Daily Care Reminder',
          'body':
              'Friendly reminder from ${staff?.displayName ?? "your Nutritionist"}: please log your scheduled meal and hydration.',
          'type': 'clinical_nudge',
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
        sent++;
      } catch (_) {}
    }
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text('Sent real-time care reminders to $sent patient(s).'),
        backgroundColor: AdminColors.primaryLight,
      ),
    );
  }

  void _openUploadDocumentSheet(UserModel? targetPatient) {
    AdminDocumentUploadSheet.show(
      context,
      onPlanParsedAndApproved: (ParsedClinicalPlan plan) async {
        final patients = ref.read(allPatientsProvider).value ?? [];
        final adminUser = ref.read(currentUserModelProvider).value;
        UserModel? patient = targetPatient;

        if (patient == null && patients.isNotEmpty) {
          patient = patients.firstWhere(
            (p) => p.displayName
                .toLowerCase()
                .contains(plan.patientName.toLowerCase()),
            orElse: () => patients.first,
          );
        }

        if (patient != null) {
          try {
            await ref.read(dietPlanRepositoryProvider).saveAndActivateClinicalPlan(
                  userId: patient.uid,
                  planTitle: plan.planTitle,
                  meals: plan.meals,
                  notes: plan.clinicalGuidelines,
                  adminId: adminUser?.uid ?? '',
                );

            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Clinical file "${plan.fileName}" published for ${patient.displayName}.',
                ),
                backgroundColor: AdminColors.success,
              ),
            );
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error uploading diet plan: $e')),
            );
          }
        }
        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final patientsAsync = ref.watch(allPatientsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cockpit Header with Editorial Spot Artwork
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AdminColors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AdminColors.border),
                  boxShadow: AdminColors.cardShadow,
                ),
                child: LayoutBuilder(
                  builder: (context, headerBounds) {
                    final showArt = headerBounds.maxWidth >= 620;
                    final stacked = headerBounds.maxWidth < 560;
                    final titleBlock = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Clinical Patient Roster & Progress',
                          style: AppTypography.serifHeading(fontSize: 26),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Spot adherence gaps, review intake readiness, and open visual health charts per patient.',
                          style: AppTypography.caption(
                            fontSize: 14,
                            color: AdminColors.textSecondary,
                          ),
                        ),
                      ],
                    );
                        if (stacked) {
                          return titleBlock;
                        }
                        return Row(
                          children: [
                            if (showArt) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.asset(
                                  'assets/images/admin_clinical_care.jpg',
                                  width: 84,
                                  height: 84,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                                ),
                              ),
                              const SizedBox(width: 18),
                            ],
                            Expanded(child: titleBlock),
                          ],
                        );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Live Practice Roster Connection Banner
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AdminColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AdminColors.border),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.people_outline_rounded,
                            size: 18, color: AdminColors.primary),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Builder(builder: (context) {
                            final staff =
                                ref.watch(currentUserModelProvider).value;
                            return Text(
                              staff?.isSuperAdmin == true
                                  ? 'Clinical Practice Roster: Super Admin Directory'
                                  : 'Clinical Practice Roster: ${staff?.displayName ?? "Nutritionist"}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AdminColors.primaryLight,
                              ),
                              overflow: TextOverflow.ellipsis,
                            );
                          }),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF86EFAC)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle, size: 8, color: Color(0xFF16A34A)),
                          SizedBox(width: 4),
                          Text(
                            'Real-Time Synced',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // TRIAGE COHORT TABS (URGENCY ENGINE)
              patientsAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (err, stack) => const SizedBox.shrink(),
                data: (patients) {
                  final needsAttentionCount = patients
                      .where((p) => p.status == 'needs_attention' || !p.hasActivePlan)
                      .length;
                  final intakeCount = patients
                      .where((p) =>
                          p.status == 'submitted' ||
                          p.status == 'pending_approval' ||
                          p.hasPendingApproval)
                      .length;
                  final onTrackCount = patients
                      .where((p) => p.hasActivePlan && p.status == 'active')
                      .length;

                  return Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AdminColors.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AdminColors.border),
                    ),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildTriageTab(
                          id: 'all',
                          title: 'All Directory',
                          count: patients.length,
                          icon: Icons.people_alt_rounded,
                          activeColor: AdminColors.primary,
                        ),
                        _buildTriageTab(
                          id: 'needs_attention',
                          title: 'Needs Attention',
                          count: needsAttentionCount,
                          icon: Icons.warning_rounded,
                          activeColor: const Color(0xFFDC2626),
                          isAlert: needsAttentionCount > 0,
                        ),
                        _buildTriageTab(
                          id: 'intake_due',
                          title: 'Intake / Review Due',
                          count: intakeCount,
                          icon: Icons.assignment_late_rounded,
                          activeColor: const Color(0xFFD97706),
                        ),
                        _buildTriageTab(
                          id: 'on_track',
                          title: 'On Track',
                          count: onTrackCount,
                          icon: Icons.check_circle_rounded,
                          activeColor: const Color(0xFF16A34A),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              // BATCH OPERATIONAL ACTIONS BAR
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AdminColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AdminColors.border),
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.flash_auto_rounded,
                            size: 20, color: AdminColors.primary),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Batch Clinical Actions:',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        final patients = ref.read(allPatientsProvider).value ?? [];
                        if (patients.isNotEmpty) {
                          AdminLogPatientDataDialog.show(
                            context,
                            patient: patients.first,
                            allPatients: patients,
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('No active patients found in roster to log data.'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.edit_calendar_rounded, size: 16),
                      label: const Text('Log Patient Data'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D9488), // Teal
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        final list = (patientsAsync.value ?? [])
                            .where((p) => !p.hasActivePlan || p.hasPendingApproval)
                            .toList();
                        _sendReminderToPatients(list);
                      },
                      icon: const Icon(Icons.notifications_active_rounded,
                          size: 15, color: AdminColors.error),
                      label: const Text('Remind Pending Patients'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AdminColors.error,
                        side: BorderSide(
                          color: AdminColors.error.withValues(alpha: 0.4),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    if (ref.watch(currentUserModelProvider).value?.isSuperAdmin == true) ...[
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 210,
                        child: Builder(builder: (context) {
                          final dietitians =
                              ref.watch(allDietitiansProvider).value ?? [];
                          return DropdownButtonFormField<String>(
                            initialValue: _selectedDietitianFilter,
                            isDense: true,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              labelText: 'Nutritionist Filter',
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: 'all',
                                child: Text('All Nutritionists',
                                    style: TextStyle(fontSize: 12.5)),
                              ),
                              const DropdownMenuItem(
                                value: 'unassigned',
                                child: Text('Unassigned',
                                    style: TextStyle(fontSize: 12.5)),
                              ),
                              ...dietitians.map(
                                (d) => DropdownMenuItem(
                                  value: d.uid,
                                  child: Text(d.displayName,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5)),
                                ),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _selectedDietitianFilter = val;
                                  _currentPage = 0;
                                });
                              }
                            },
                          );
                        }),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Search Bar & Filter Row (Responsive across desktop/tablet/mobile)
              LayoutBuilder(
                builder: (context, constraints) {
                  final isSuperAdmin =
                      ref.watch(currentUserModelProvider).value?.isSuperAdmin ==
                          true;
                  final searchField = NourishTextField(
                    label: '',
                    hint: 'Search by patient name, email, or health goal...',
                    controller: _searchController,
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AdminColors.primary,
                    ),
                    onChanged: (val) => setState(() => _currentPage = 0),
                  );
                  final viewToggle = Container(
                    decoration: BoxDecoration(
                      color: AdminColors.peachSurface.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AdminColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.grid_view_rounded,
                            size: 20,
                            color: _isSquareGrid ? AdminColors.primary : Colors.grey,
                          ),
                          tooltip: 'Square Cards Grid View (Easy Multi-User View)',
                          onPressed: () => setState(() => _isSquareGrid = true),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.view_agenda_outlined,
                            size: 20,
                            color: !_isSquareGrid ? AdminColors.primary : Colors.grey,
                          ),
                          tooltip: 'Wide List View',
                          onPressed: () => setState(() => _isSquareGrid = false),
                        ),
                      ],
                    ),
                  );
                  final enrollBtn = isSuperAdmin
                      ? ElevatedButton.icon(
                          onPressed: () async {
                            final adminUser =
                                ref.read(currentUserModelProvider).value;
                            final newPatient =
                                await AdminEnrollPatientDialog.show(
                              context,
                              adminId: adminUser?.uid ?? '',
                              adminName:
                                  adminUser?.displayName ?? 'Clinical Dietitian',
                            );
                            if (newPatient != null && context.mounted) {
                              ref.invalidate(allPatientsProvider);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Row(
                                    children: [
                                      const Icon(Icons.check_circle_rounded,
                                          color: Colors.white),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                            'Enrolled ${newPatient.displayName} into clinical roster.'),
                                      ),
                                      TextButton(
                                        onPressed: () => context
                                            .push('/admin/user/${newPatient.uid}'),
                                        child: const Text(
                                          'OPEN EHR',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  backgroundColor: const Color(0xFF16A34A),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              if (mounted) {
          setState(() {});
        }
                            }
                          },
                          icon: const Icon(Icons.person_add_alt_1_rounded,
                              size: 18),
                          label: const Text(
                            'Enroll Patient',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 1,
                          ),
                        )
                      : null;

                  if (constraints.maxWidth < 600) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        searchField,
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ?enrollBtn,
                            viewToggle,
                          ],
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: searchField),
                      if (enrollBtn != null) ...[
                        const SizedBox(width: 12),
                        enrollBtn,
                      ],
                      const SizedBox(width: 8),
                      viewToggle,
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),

              // Patient Cards Stream
              patientsAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(color: AdminColors.primary),
                  ),
                ),
                error: (err, _) => Text('Error loading patients: $err'),
                data: (patients) {
                  final query = _searchController.text.trim().toLowerCase();
                  final filtered = patients.where((p) {
                    final goalText =
                        '${p.specialization ?? ''} ${p.status} ${p.assignedAdminName ?? ''}'
                            .toLowerCase();
                    final matchQuery = query.isEmpty ||
                        p.displayName.toLowerCase().contains(query) ||
                        p.email.toLowerCase().contains(query) ||
                        (p.phone ?? '').toLowerCase().contains(query) ||
                        goalText.contains(query);
                    if (!matchQuery) return false;

                    if (_selectedDietitianFilter == 'unassigned' &&
                        (p.assignedAdminId != null &&
                            p.assignedAdminId!.isNotEmpty)) {
                      return false;
                    } else if (_selectedDietitianFilter != 'all' &&
                        _selectedDietitianFilter != 'unassigned' &&
                        p.assignedAdminId != _selectedDietitianFilter) {
                      return false;
                    }

                    switch (_selectedTriage) {
                      case 'needs_attention':
                        return p.status == 'needs_attention' || !p.hasActivePlan;
                      case 'intake_due':
                        return p.status == 'submitted' ||
                            p.status == 'pending_approval' ||
                            p.hasPendingApproval;
                      case 'on_track':
                        return p.hasActivePlan && p.status == 'active';
                      default:
                        return true;
                    }
                  }).toList();

                  if (filtered.isEmpty) {
                    return NourishCard(
                      padding: const EdgeInsets.all(36),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color: AdminColors.textSecondary,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No patients found in this cohort.',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Try adjusting your search query or resetting filters.',
                              style: TextStyle(
                                color: AdminColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextButton(
                              onPressed: () => setState(() {
                                _selectedTriage = 'all';
                                _selectedDietitianFilter = 'all';
                                _currentPage = 0;
                                _searchController.clear();
                              }),
                              child: const Text('Reset Cohort Filters'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final totalPages = (filtered.length / _pageSize).ceil();
                  final safePage = _currentPage.clamp(0, totalPages - 1);
                  final startIdx = safePage * _pageSize;
                  final endIdx = (startIdx + _pageSize).clamp(0, filtered.length);
                  final pagedPatients = filtered.sublist(startIdx, endIdx);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_isSquareGrid)
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final width = constraints.maxWidth;
                            int crossAxisCount = 3;
                            double childAspectRatio = 1.05;
                            if (width < 680) {
                              crossAxisCount = 1;
                              childAspectRatio = 1.35;
                            } else if (width < 1050) {
                              crossAxisCount = 2;
                              childAspectRatio = 1.08;
                            }

                            return GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: pagedPatients.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: childAspectRatio,
                              ),
                              itemBuilder: (context, index) =>
                                  _buildSquarePatientCard(pagedPatients[index]),
                            );
                          },
                        )
                      else
                        Column(
                          children: pagedPatients
                              .map((p) => _buildCockpitPatientCard(p))
                              .toList(),
                        ),
                      if (filtered.length > _pageSize) ...[
                        const SizedBox(height: 18),
                        NourishCard(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Showing ${startIdx + 1}–$endIdx of ${filtered.length} patients',
                                style: AppTypography.caption(fontSize: 13),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: safePage > 0
                                        ? () => setState(
                                            () => _currentPage = safePage - 1)
                                        : null,
                                    icon: const Icon(Icons.chevron_left_rounded),
                                    tooltip: 'Previous Page',
                                  ),
                                  Text(
                                    'Page ${safePage + 1} of $totalPages',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: safePage < totalPages - 1
                                        ? () => setState(
                                            () => _currentPage = safePage + 1)
                                        : null,
                                    icon:
                                        const Icon(Icons.chevron_right_rounded),
                                    tooltip: 'Next Page',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTriageTab({
    required String id,
    required String title,
    required int count,
    required IconData icon,
    required Color activeColor,
    bool isAlert = false,
  }) {
    final isSelected = _selectedTriage == id;

    return InkWell(
      onTap: () => setState(() => _selectedTriage = id),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : (isAlert ? activeColor : AdminColors.textSecondary),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: isSelected ? Colors.white : AdminColors.textMain,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.25)
                    : activeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : activeColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCockpitPatientCard(UserModel p) {
    final surfaceColor = AdminColors.card;
    final borderColor = AdminColors.border;

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    // 1. LIVE FIRESTORE STREAM LISTENERS:
    final mealLogsAsync = ref.watch(todayMealLogsProvider(MealLogParams(userId: p.uid, localDate: todayStr)));
    final waterAsync = ref.watch(patientTodayWaterProvider(p.uid));
    final streakAsync = ref.watch(streakStatsProvider(p.uid));
    final weightLogsAsync = ref.watch(patientWeightLogsProvider(p.uid));

    // Dynamic extraction from live streams:
    final mealMap = mealLogsAsync.value ?? {};
    final bool bLogged = mealMap.values.any((m) => m.completed && m.mealId.toLowerCase().contains('breakfast'));
    final bool lLogged = mealMap.values.any((m) => m.completed && m.mealId.toLowerCase().contains('lunch'));
    final bool sLogged = mealMap.values.any((m) => m.completed && (m.mealId.toLowerCase().contains('snack') || m.mealId.toLowerCase().contains('tea')));
    final bool dLogged = mealMap.values.any((m) => m.completed && m.mealId.toLowerCase().contains('dinner'));

    final String breakfastStatus = bLogged ? 'logged' : 'upcoming';
    final String lunchStatus = lLogged ? 'logged' : (bLogged ? 'active' : 'upcoming');
    final String snackStatus = sLogged ? 'logged' : 'upcoming';
    final String dinnerStatus = dLogged ? 'logged' : 'upcoming';

    final double water =
        waterAsync.value != null ? (waterAsync.value!.glasses * 0.25) : 0.0;
    final int streak = streakAsync.value?.currentStreak ?? 0;

    final String weightStr = weightLogsAsync.value?.isNotEmpty == true
        ? '${weightLogsAsync.value!.first.weightKg.toStringAsFixed(1)} kg'
        : '--';
    final String biometrics =
        'Age ${p.age ?? "--"} • Weight: $weightStr';

    String conditionTag;
    Color conditionColor;
    if (p.status == 'submitted' || p.hasPendingApproval) {
      conditionTag = 'Intake Awaiting Review';
      conditionColor = AdminColors.amber;
    } else if (p.hasActivePlan) {
      conditionTag = 'Active Diet Plan';
      conditionColor = AdminColors.success;
    } else {
      conditionTag = 'Plan Pending';
      conditionColor = AdminColors.primaryLight;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Avatar, Name, Condition Badge, Quick Control
          Row(
            children: [
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => context.push('/admin/user/${p.uid}'),
                    borderRadius: BorderRadius.circular(12),
                    hoverColor: AdminColors.peachSurface.withValues(alpha: 0.35),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AdminColors.peachSurface,
                            foregroundColor: AdminColors.primary,
                            radius: 26,
                            child: Text(
                              p.displayName.isNotEmpty
                                  ? p.displayName.substring(0, 1).toUpperCase()
                                  : 'P',
                              style: AppTypography.serifHeading(fontSize: 22),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        p.displayName,
                                        style: AppTypography.title(fontSize: 17),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: conditionColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: conditionColor.withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: Text(
                                        conditionTag,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: conditionColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AdminColors.primary.withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'EHR Details',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: AdminColors.primary,
                                            ),
                                          ),
                                          SizedBox(width: 2),
                                          Icon(Icons.arrow_forward_ios_rounded, size: 8, color: AdminColors.primary),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$biometrics • ${p.email}',
                                  style: AppTypography.caption(fontSize: 12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        p.assignedAdminName != null &&
                                                p.assignedAdminName!.isNotEmpty
                                            ? 'Nutritionist: ${p.assignedAdminName}'
                                            : 'Unassigned Patient',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF15803D),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      p.hasActivePlan ? 'Active Diet Plan' : 'Plan Pending',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: p.hasActivePlan
                                            ? const Color(0xFF16A34A)
                                            : const Color(0xFFE65100),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(
                  Icons.manage_history_rounded,
                  size: 22,
                  color: AdminColors.primary,
                ),
                tooltip: 'View Patient Activity Logs & Exact Timestamps',
                onPressed: () =>
                    AdminPatientDatewiseLogsDialog.show(context, patient: p),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(
                  Icons.edit_calendar_rounded,
                  size: 22,
                  color: Color(0xFF0D9488),
                ),
                tooltip: 'Log Daily Patient Data (Date Picker)',
                onPressed: () {
                  final patients = ref.read(allPatientsProvider).value ?? [];
                  AdminLogPatientDataDialog.show(
                    context,
                    patient: p,
                    allPatients: patients,
                  );
                },
              ),
              const SizedBox(width: 6),

              // 1-Tap Diet Plan Editor Button
              ElevatedButton.icon(
                onPressed: () {
                  context.push(
                    '/care/users/${p.uid}/plan?name=${Uri.encodeComponent(p.displayName)}',
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 1,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.restaurant_menu_rounded, size: 16),
                label: const Text(
                  'Assign Diet',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 6),

              // Quick Control Button
              ElevatedButton.icon(
                onPressed: () {
                  AdminPatientQuickDrawer.show(
                    context,
                    patient: p,
                    onRefresh: () => setState(() {}),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary.withValues(alpha: 0.1),
                  foregroundColor: AdminColors.primary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: AdminColors.primary.withValues(alpha: 0.3),
                    ),
                  ),
                ),
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: const Text(
                  'Quick Control',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
              if (ref.watch(currentUserModelProvider).value?.isSuperAdmin == true) ...[
                const SizedBox(width: 6),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  tooltip: 'Delete User & All Data',
                  style: IconButton.styleFrom(
                    backgroundColor: AdminColors.errorLight,
                    foregroundColor: const Color(0xFFB42318),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.all(8),
                  ),
                  onPressed: () => _confirmDeletePatient(p),
                ),
              ],
            ],
          ),

          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),

          // Circadian Live Meal Progress Strip
          AdminCircadianLiveBoard(
            breakfastStatus: breakfastStatus,
            lunchStatus: lunchStatus,
            snackStatus: snackStatus,
            dinnerStatus: dinnerStatus,
            breakfastTime:
                (p.clinicalIntake?['breakfastTime'] as String?) ?? '08:30 AM',
            lunchTime:
                (p.clinicalIntake?['lunchTime'] as String?) ?? '01:00 PM',
            snackTime:
                (p.clinicalIntake?['customScheduleSlotTime'] as String?) ??
                    '05:00 PM',
            dinnerTime:
                (p.clinicalIntake?['dinnerTime'] as String?) ?? '08:00 PM',
            waterLiters: water,
            targetWaterLiters:
                (waterAsync.value?.targetGlasses ?? 8) * 0.25,
            streakDays: streak,
          ),

          const SizedBox(height: 14),

          // Readable Daily Progress Bar & Next Step Summary
          Builder(builder: (context) {
            final doneMeals = [bLogged, lLogged, sLogged, dLogged].where((v) => v).length;
            final mealRatio = (doneMeals / 4.0).clamp(0.0, 1.0);
            final actionHint = !p.hasActivePlan
                ? 'Next step: Publish initial diet chart'
                : (doneMeals < 2
                    ? 'Next step: Follow up on today\'s meal logs'
                    : 'Progressing well ($doneMeals/4 meals logged)');
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      actionHint,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: !p.hasActivePlan
                            ? AdminColors.primary
                            : AdminColors.textSecondary,
                      ),
                    ),
                    Text(
                      '${(mealRatio * 100).round()}% today',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AdminColors.textMain,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: mealRatio,
                    minHeight: 7,
                    backgroundColor: AdminColors.peachSurface,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      mealRatio >= 0.75
                          ? const Color(0xFF15803D)
                          : AdminColors.primary,
                    ),
                  ),
                ),
              ],
            );
          }),

          const SizedBox(height: 14),

          // Bottom Action Toolbar on each patient card
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              if (p.status == 'pending_approval' || p.status == 'submitted' || !p.hasActivePlan)
                ElevatedButton.icon(
                  onPressed: () async {
                    final adminUser = ref.read(currentUserModelProvider).value;
                    await ref
                        .read(clinicalIntakeProvider.notifier)
                        .approvePatientIntake(
                          p.uid,
                          adminName: adminUser?.displayName ?? 'Nutritionist',
                        );
                    ref.invalidate(allPatientsProvider);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Approved clinical intake for ${p.displayName}.',
                          ),
                          action: !p.hasActivePlan
                              ? SnackBarAction(
                                  label: 'CREATE PLAN',
                                  textColor: Colors.white,
                                  onPressed: () => context.push(
                                    '/care/users/${p.uid}/plan?name=${Uri.encodeComponent(p.displayName)}',
                                  ),
                                )
                              : null,
                          backgroundColor: AdminColors.success,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      if (mounted) {
          setState(() {});
        }
                    }
                  },
                  icon: const Icon(Icons.check_circle_rounded, size: 15),
                  label: const Text('Approve Intake'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () {
                  final patients = ref.read(allPatientsProvider).value ?? [];
                  AdminLogPatientDataDialog.show(
                    context,
                    patient: p,
                    allPatients: patients,
                  );
                },
                icon: const Icon(Icons.edit_calendar_rounded, size: 15),
                label: const Text('Log Daily Data'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0D9488),
                  side: const BorderSide(color: Color(0xFF0D9488)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _openUploadDocumentSheet(p),
                icon: const Icon(Icons.upload_file_rounded, size: 15),
                label: const Text('Upload Plan Document'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => AdminPatientDatewiseLogsDialog.show(context, patient: p),
                icon: const Icon(Icons.manage_history_rounded, size: 15),
                label: const Text('Patient Logs'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2563EB),
                  side: const BorderSide(color: Color(0xFF2563EB)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => context.push('/admin/user/${p.uid}'),
                icon: const Icon(Icons.assignment_ind_rounded, size: 16),
                label: const Text('View Full Details & EHR'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSquarePatientCard(UserModel p) {
    const surfaceColor = AdminColors.card;
    const borderColor = AdminColors.border;

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    // 1. LIVE FIRESTORE STREAM LISTENERS:
    final mealLogsAsync = ref.watch(todayMealLogsProvider(MealLogParams(userId: p.uid, localDate: todayStr)));
    final waterAsync = ref.watch(patientTodayWaterProvider(p.uid));
    final streakAsync = ref.watch(streakStatsProvider(p.uid));
    final weightLogsAsync = ref.watch(patientWeightLogsProvider(p.uid));

    // Dynamic extraction from live streams:
    final mealMap = mealLogsAsync.value ?? {};
    final bool bLogged = mealMap.values.any((m) => m.completed && m.mealId.toLowerCase().contains('breakfast'));
    final bool lLogged = mealMap.values.any((m) => m.completed && m.mealId.toLowerCase().contains('lunch'));
    final bool sLogged = mealMap.values.any((m) => m.completed && (m.mealId.toLowerCase().contains('snack') || m.mealId.toLowerCase().contains('tea')));
    final bool dLogged = mealMap.values.any((m) => m.completed && m.mealId.toLowerCase().contains('dinner'));

    final double water =
        waterAsync.value != null ? (waterAsync.value!.glasses * 0.25) : 0.0;

    final int streak = streakAsync.value?.currentStreak ?? 0;

    final String weightStr = weightLogsAsync.value?.isNotEmpty == true
        ? '${weightLogsAsync.value!.first.weightKg.toStringAsFixed(1)} kg'
        : '--';

    final String bmiStr = p.age != null ? '${p.age}y' : '--';

    String conditionTag;
    Color conditionColor;
    if (p.status == 'submitted' || p.hasPendingApproval) {
      conditionTag = 'Intake Awaiting Review';
      conditionColor = AdminColors.amber;
    } else if (p.hasActivePlan) {
      conditionTag = p.assignedAdminName != null && p.assignedAdminName!.isNotEmpty
          ? p.assignedAdminName!
          : 'Active Care Plan';
      conditionColor = AdminColors.success;
    } else {
      conditionTag = 'Plan Pending';
      conditionColor = AdminColors.primaryLight;
    }

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: AdminColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () => context.push('/admin/user/${p.uid}'),
          borderRadius: BorderRadius.circular(18),
          hoverColor: AdminColors.peachSurface.withValues(alpha: 0.3),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top Row: Avatar, Name & Status Dot
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AdminColors.peachSurface,
                      foregroundColor: AdminColors.primary,
                      child: Text(
                        p.displayName.isNotEmpty
                            ? p.displayName[0].toUpperCase()
                            : 'P',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.displayName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Age ${p.age ?? "--"} • ${p.email}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.hasActivePlan
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: p.hasActivePlan
                              ? const Color(0xFF86EFAC)
                              : const Color(0xFFFDE68A),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.circle,
                            size: 7,
                            color: p.hasActivePlan
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFD97706),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            p.hasActivePlan ? 'Active' : 'Pending',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: p.hasActivePlan
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFFB45309),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Health Condition Tag
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: conditionColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: conditionColor.withValues(alpha: 0.25)),
                  ),
                  child: Text(
                    conditionTag,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: conditionColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

                // 3 Mini Vitals: Age, Weight, Streak / Days Left
                Builder(
                  builder: (context) {
                    final daysLeft = ClinicalIntakeProfile.computeDaysLeft(
                      p.clinicalIntake?['programEndDate']?.toString(),
                    );
                    final thirdLabel = daysLeft != null ? 'Days Left' : 'Streak';
                    final thirdVal = daysLeft != null
                        ? (daysLeft < 0 ? 'Ended' : '${daysLeft}d')
                        : '${streak}d';
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AdminColors.backgroundLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AdminColors.borderLight),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildMiniVital('Age', bmiStr),
                          Container(
                            width: 1,
                            height: 22,
                            color: AdminColors.borderLight,
                          ),
                          _buildMiniVital('Weight', weightStr),
                          Container(
                            width: 1,
                            height: 22,
                            color: AdminColors.borderLight,
                          ),
                          _buildMiniVital(thirdLabel, thirdVal),
                        ],
                      ),
                    );
                  },
                ),

                // Real-time Meal & Hydration Tracker Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildSquareMealDot('B', bLogged),
                        const SizedBox(width: 4),
                        _buildSquareMealDot('L', lLogged),
                        const SizedBox(width: 4),
                        _buildSquareMealDot('S', sLogged),
                        const SizedBox(width: 4),
                        _buildSquareMealDot('D', dLogged),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.water_drop_rounded, size: 12, color: Color(0xFF2563EB)),
                          const SizedBox(width: 3),
                          Text(
                            '${water.toStringAsFixed(1)}L / 3L',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1D4ED8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Action Buttons Row: View EHR & Patient Logs
                Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: ElevatedButton.icon(
                        onPressed: () => context.push('/admin/user/${p.uid}'),
                        icon: const Icon(Icons.assignment_ind_rounded, size: 13),
                        label: const Text(
                          'EHR Details',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      flex: 5,
                      child: OutlinedButton.icon(
                        onPressed: () => AdminPatientDatewiseLogsDialog.show(context, patient: p),
                        icon: const Icon(Icons.manage_history_rounded, size: 13),
                        label: const Text(
                          'Patient Logs',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF2563EB),
                          side: const BorderSide(color: Color(0xFF2563EB)),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.remove_red_eye_rounded, size: 16),
                      tooltip: 'Patient Quick Drawer',
                      style: IconButton.styleFrom(
                        backgroundColor: AdminColors.peachSurface,
                        foregroundColor: AdminColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.all(7),
                      ),
                      onPressed: () => AdminPatientQuickDrawer.show(context, patient: p),
                    ),
                    if (ref.watch(currentUserModelProvider).value?.isSuperAdmin == true) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 16),
                        tooltip: 'Delete User & All Data',
                        constraints: const BoxConstraints(
                          minWidth: 30,
                          minHeight: 30,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: AdminColors.errorLight,
                          foregroundColor: const Color(0xFFB42318),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.all(6),
                        ),
                        onPressed: () => _confirmDeletePatient(p),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeletePatient(UserModel p) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Patient Account?'),
        content: Text(
          'Permanently delete ${p.displayName} (${p.email}) and all associated diet plans, clinical intake forms, meal logs, health logs, and help requests?\n\nThis action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB42318),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete User'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final adminUid =
        ref.read(currentUserModelProvider).value?.uid ?? 'admin';
    try {
      await ref.read(adminPortalRepositoryProvider).deletePatientAndAllData(
            patientId: p.uid,
            performedByUid: adminUid,
            patientEmail: p.email,
          );
      ref.invalidate(allPatientsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted ${p.displayName} and all associated records.'),
          backgroundColor: AdminColors.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete user: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Widget _buildMiniVital(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }

  Widget _buildSquareMealDot(String label, bool isLogged) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isLogged ? const Color(0xFF16A34A) : const Color(0xFFF1F5F9),
        shape: BoxShape.circle,
        border: Border.all(
          color: isLogged ? const Color(0xFF15803D) : const Color(0xFFCBD5E1),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: isLogged ? Colors.white : const Color(0xFF64748B),
        ),
      ),
    );
  }
}
