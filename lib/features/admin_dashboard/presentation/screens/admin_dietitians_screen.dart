import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/nourish_card.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import '../../models/dietitian_model.dart';
import '../../repositories/admin_portal_repository.dart';

/// Super Admin module for Dietitian Management, Specialization, Availability & Patient Assignments.
class AdminDietitiansScreen extends ConsumerStatefulWidget {
  const AdminDietitiansScreen({super.key});

  @override
  ConsumerState<AdminDietitiansScreen> createState() =>
      _AdminDietitiansScreenState();
}

class _AdminDietitiansScreenState extends ConsumerState<AdminDietitiansScreen> {
  String _searchQuery = '';
  String _statusFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserModelProvider).value;
    if (currentUser == null || !currentUser.isSuperAdmin) {
      return Center(
        child: NourishCard(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline_rounded,
                  size: 44, color: AdminColors.error),
              const SizedBox(height: 12),
              Text(
                'Super Admin Access Required',
                style: AppTypography.serifHeading(fontSize: 22),
              ),
              const SizedBox(height: 8),
              Text(
                'Only platform Super Admins can manage clinical nutritionists and privileged accounts.',
                style: AppTypography.caption(fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final dietitiansAsync = ref.watch(allDietitiansProvider);
    final patients = ref.watch(allPatientsProvider).value ?? [];
    final unassignedPatients = patients
        .where((p) => p.assignedAdminId == null || p.assignedAdminId!.isEmpty)
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Wrap(
                spacing: 16,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/admin_clinical_care.jpg',
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nutritionist & Staff Management',
                              style: AppTypography.serifHeading(
                                fontSize: 26,
                                color: AdminColors.textLight,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Manage clinical nutritionists, availability, roles, and patient care assignments.',
                              style: AppTypography.caption(
                                fontSize: 13.5,
                                color: AdminColors.secondaryTextLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () =>
                        _showDietitianFormDialog(context, currentUser.uid),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: const Text('Add Nutritionist'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (!FirebaseConfig.hasCloudFunctions && !FirebaseConfig.isEmulator)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AdminColors.amberLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AdminColors.amber.withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.security_rounded,
                          color: AdminColors.amber, size: 20),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Serverless profile changes save directly to Firestore. To automatically mint new Firebase Auth logins & custom claims in production, enable Cloud Functions or run scripts/bootstrap_admin.js.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AdminColors.textLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Summary KPI strip
              dietitiansAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(color: AdminColors.primary),
                  ),
                ),
                error: (err, _) => NourishCard(
                  padding: const EdgeInsets.all(20),
                  child: Text('Failed to load nutritionists: $err'),
                ),
                data: (dietitians) {
                  final activeCount =
                      dietitians.where((d) => d.status == 'active').length;
                  final availableCount =
                      dietitians.where((d) => d.isAvailable && d.isActive).length;

                  final filtered = dietitians.where((d) {
                    if (_statusFilter != 'all' && d.status != _statusFilter) {
                      return false;
                    }
                    if (_searchQuery.isNotEmpty) {
                      final q = _searchQuery.toLowerCase();
                      return d.displayName.toLowerCase().contains(q) ||
                          d.email.toLowerCase().contains(q) ||
                          d.specialization.toLowerCase().contains(q);
                    }
                    return true;
                  }).toList();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 720;
                          final stats = [
                            _StatTile(
                              label: 'Total Staff',
                              value: '${dietitians.length}',
                              icon: Icons.medical_services_outlined,
                              color: AdminColors.primary,
                            ),
                            _StatTile(
                              label: 'Active Nutritionists',
                              value: '$activeCount',
                              icon: Icons.verified_user_outlined,
                              color: AdminColors.success,
                            ),
                            _StatTile(
                              label: 'Available Today',
                              value: '$availableCount',
                              icon: Icons.event_available_rounded,
                              color: AdminColors.info,
                            ),
                            _StatTile(
                              label: 'Unassigned Patients',
                              value: '${unassignedPatients.length}',
                              icon: Icons.person_search_rounded,
                              color: unassignedPatients.isNotEmpty
                                  ? AdminColors.amber
                                  : AdminColors.success,
                            ),
                          ];
                          if (isWide) {
                            return Row(
                              children: stats
                                  .map((tile) => Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6),
                                          child: tile,
                                        ),
                                      ))
                                  .toList(),
                            );
                          }
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: stats
                                .map((t) => SizedBox(
                                      width: (constraints.maxWidth - 12) / 2,
                                      child: t,
                                    ))
                                .toList(),
                          );
                        },
                      ),
                      const SizedBox(height: 20),

                      // Search & Filter Bar
                      NourishCard(
                        padding: const EdgeInsets.all(14),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(
                              width: 320,
                              child: TextField(
                                decoration: const InputDecoration(
                                  hintText:
                                      'Search nutritionist by name, email, or specialty...',
                                  prefixIcon: Icon(Icons.search_rounded),
                                  isDense: true,
                                ),
                                onChanged: (v) =>
                                    setState(() => _searchQuery = v.trim()),
                              ),
                            ),
                            ChoiceChip(
                              label: const Text('All'),
                              selected: _statusFilter == 'all',
                              onSelected: (_) =>
                                  setState(() => _statusFilter = 'all'),
                            ),
                            ChoiceChip(
                              label: const Text('Active'),
                              selected: _statusFilter == 'active',
                              onSelected: (_) =>
                                  setState(() => _statusFilter = 'active'),
                            ),
                            ChoiceChip(
                              label: const Text('Suspended'),
                              selected: _statusFilter == 'suspended',
                              onSelected: (_) =>
                                  setState(() => _statusFilter = 'suspended'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (filtered.isEmpty)
                        NourishCard(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.medical_information_outlined,
                                size: 40,
                                color: AdminColors.secondaryTextLight,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                dietitians.isEmpty
                                    ? 'No nutritionist profiles created yet'
                                    : 'No nutritionists match your current filter',
                                style: AppTypography.title(fontSize: 16),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Click "Add Nutritionist" to onboard a clinical nutritionist and assign patients.',
                                style: AppTypography.caption(fontSize: 13),
                              ),
                            ],
                          ),
                        )
                      else
                        ...filtered.map((d) {
                          final assignedCount = patients
                              .where((p) => p.assignedAdminId == d.uid)
                              .length;
                          return _buildDietitianCard(
                            context,
                            d,
                            assignedCount,
                            patients,
                            currentUser.uid,
                          );
                        }),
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

  Widget _buildDietitianCard(
    BuildContext context,
    DietitianModel d,
    int assignedCount,
    List<UserModel> allPatients,
    String superAdminUid,
  ) {
    final isSuspended = d.status != 'active';

    final profileHeader = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: isSuspended
              ? AdminColors.errorLight
              : AdminColors.selectedSurfaceLight,
          foregroundColor:
              isSuspended ? AdminColors.error : AdminColors.primaryLight,
          child: Text(
            d.displayName.isNotEmpty ? d.displayName[0].toUpperCase() : 'D',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    d.displayName,
                    style: AppTypography.title(fontSize: 16),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: d.isSuperAdmin
                          ? AdminColors.selectedSurfaceLight
                          : AdminColors.infoLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      d.isSuperAdmin ? 'SUPER ADMIN' : 'NUTRITIONIST',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: d.isSuperAdmin
                            ? AdminColors.primaryLight
                            : AdminColors.info,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isSuspended
                          ? AdminColors.errorLight
                          : AdminColors.successLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isSuspended ? 'SUSPENDED' : 'ACTIVE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color:
                            isSuspended ? AdminColors.error : AdminColors.success,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${d.specialization} • ${d.email}${d.phone.isNotEmpty ? " • ${d.phone}" : ""}',
                style: AppTypography.caption(fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                'Assigned Patients: $assignedCount • Availability: ${d.isAvailable ? "Available for consults" : "Busy / Off-duty"}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AdminColors.textLight,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final actionButtons = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          onPressed: () => _showAssignPatientsDialog(
            context,
            d,
            allPatients,
            superAdminUid,
          ),
          icon: const Icon(Icons.assignment_ind_outlined, size: 16),
          label: const Text('Assign Patients', style: TextStyle(fontSize: 12.5)),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
          onPressed: () => _showDietitianFormDialog(
            context,
            superAdminUid,
            existing: d,
          ),
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text('Edit', style: TextStyle(fontSize: 12.5)),
        ),
      ],
    );

    return NourishCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      child: LayoutBuilder(
        builder: (context, bounds) {
          if (bounds.maxWidth < 740) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                profileHeader,
                const SizedBox(height: 12),
                actionButtons,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: profileHeader),
              const SizedBox(width: 16),
              actionButtons,
            ],
          );
        },
      ),
    );
  }

  Future<void> _showDietitianFormDialog(
    BuildContext context,
    String superAdminUid, {
    DietitianModel? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.displayName ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final passwordCtrl = TextEditingController();
    final specCtrl = TextEditingController(
      text: existing?.specialization ?? 'Clinical Nutrition & Metabolic Care',
    );
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    String role = existing?.role ?? 'dietitian';
    String status = existing?.status ?? 'active';
    bool isAvailable = existing?.isAvailable ?? true;
    bool saving = false;

    try {
      await showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: AdminColors.surfaceLight,
          title: Text(
            existing == null ? 'Add Nutritionist / Staff' : 'Edit Staff Profile',
            style: AppTypography.serifHeading(fontSize: 20),
          ),
          content: SizedBox(
            width: 460,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Full Name'),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: emailCtrl,
                      enabled: existing == null,
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: (v) => v == null || !v.contains('@')
                          ? 'Valid email required'
                          : null,
                    ),
                    if (existing == null) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: passwordCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Temporary Password (if Cloud Functions enabled)',
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: specCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Specialization'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Contact Phone'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: role == 'super_admin' ? 'super_admin' : 'dietitian',
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: const [
                        DropdownMenuItem(
                            value: 'dietitian',
                            child: Text('Clinical Nutritionist (Assigned Patients)')),
                        DropdownMenuItem(
                            value: 'super_admin',
                            child: Text('Super Admin (Full Platform Access)')),
                      ],
                      onChanged: (v) {
                        if (v != null) setLocal(() => role = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: status == 'suspended' ? 'suspended' : 'active',
                      decoration:
                          const InputDecoration(labelText: 'Account Status'),
                      items: const [
                        DropdownMenuItem(value: 'active', child: Text('Active')),
                        DropdownMenuItem(
                            value: 'suspended', child: Text('Suspended')),
                      ],
                      onChanged: (v) {
                        if (v != null) setLocal(() => status = v);
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Available for Consultations'),
                      value: isAvailable,
                      onChanged: (v) => setLocal(() => isAvailable = v),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setLocal(() => saving = true);
                      try {
                        await ref
                            .read(adminPortalRepositoryProvider)
                            .upsertStaffProfile(
                              existingUid: existing?.uid,
                              email: emailCtrl.text,
                              password: passwordCtrl.text.trim().isNotEmpty
                                  ? passwordCtrl.text.trim()
                                  : null,
                              displayName: nameCtrl.text,
                              role: role,
                              specialization: specCtrl.text,
                              phone: phoneCtrl.text,
                              status: status,
                              isAvailable: isAvailable,
                              performedByUid: superAdminUid,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Staff profile saved.')),
                          );
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          setLocal(() => saving = false);
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error saving staff: $e')),
                          );
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
    } finally {
      nameCtrl.dispose();
      emailCtrl.dispose();
      passwordCtrl.dispose();
      specCtrl.dispose();
      phoneCtrl.dispose();
    }
  }

  Future<void> _showAssignPatientsDialog(
    BuildContext context,
    DietitianModel dietitian,
    List<UserModel> allPatients,
    String superAdminUid,
  ) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.surfaceLight,
        title: Text(
          'Assign Patients to ${dietitian.displayName}',
          style: AppTypography.serifHeading(fontSize: 20),
        ),
        content: SizedBox(
          width: 480,
          height: 420,
          child: allPatients.isEmpty
              ? const Center(child: Text('No registered patients yet.'))
              : ListView.separated(
                  itemCount: allPatients.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final p = allPatients[i];
                    final isAssignedHere = p.assignedAdminId == dietitian.uid;
                    return ListTile(
                      title: Text(
                        p.displayName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        p.assignedAdminName != null &&
                                p.assignedAdminName!.isNotEmpty
                            ? 'Current: ${p.assignedAdminName} • ${p.email}'
                            : 'Unassigned • ${p.email}',
                      ),
                      trailing: isAssignedHere
                          ? const Chip(
                              label: Text('Assigned'),
                              backgroundColor: AdminColors.selectedSurfaceLight,
                            )
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 36),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              onPressed: () async {
                                await ref
                                    .read(adminPortalRepositoryProvider)
                                    .assignPatient(
                                      patientId: p.uid,
                                      dietitianId: dietitian.uid,
                                      dietitianName: dietitian.displayName,
                                      performedByUid: superAdminUid,
                                    );
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Assigned ${p.displayName} to ${dietitian.displayName}.',
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: const Text('Assign',
                                  style: TextStyle(fontSize: 12)),
                            ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return NourishCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: AppTypography.serifHeading(
                    fontSize: 24,
                    color: AdminColors.textLight,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
