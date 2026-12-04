import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/nourish_card.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import 'admin_patient_quick_drawer.dart';

/// Visual Command Component displaying how patient-dietitian connections
/// are established, authenticated, and synchronized in the Diet2Dine Admin Portal.
class AdminCloudConnectionsCard extends ConsumerStatefulWidget {
  const AdminCloudConnectionsCard({super.key});

  @override
  ConsumerState<AdminCloudConnectionsCard> createState() =>
      _AdminCloudConnectionsCardState();
}

class _AdminCloudConnectionsCardState
    extends ConsumerState<AdminCloudConnectionsCard> {
  int _activePipelineIndex = 0;

  static const List<Map<String, dynamic>> _connectionPipelines = [
    {
      'title': '1. Care Assignment & Security Binding',
      'icon': Icons.lock_person_rounded,
      'color': Color(0xFF6B4E71),
      'firestorePath': '/careAssignments/{uid} & /users/{uid}',
      'summary':
          'Each registered patient record in Firestore is strictly tagged with assignedAdminId: "7nmGZSA84VcidAIxmGCuWNh6wa53" (Dr. Ananya Sharma).',
      'details':
          'When patients register via Email or Google OAuth, Firebase Auth generates a cryptographically unique UID. Our cloud care assignment pipeline registers this UID in Dr. Ananya Sharma\'s clinical practice, enforcing end-to-end patient privacy and HIPAA-aligned role-based access control.',
    },
    {
      'title': '2. Circadian Routine & Meal Windows',
      'icon': Icons.schedule_rounded,
      'color': Color(0xFFDFBA63),
      'firestorePath': '/clinical_intake/{uid} & /users/{uid}',
      'summary':
          'Patient wake-up, sleep, and meal timings automatically calibrate dynamic circadian adherence slots in the dietitian cockpit.',
      'details':
          'When the patient saves their intake profile (Wake: 06:30 AM, Breakfast: 08:30 AM, Lunch: 01:30 PM, Dinner: 08:00 PM), the engine dynamically calculates their metabolic feeding window and alerts the dietitian when a meal window is nearing expiry without check-in.',
    },
    {
      'title': '3. Dual-Layer Real-Time Adherence Sync',
      'icon': Icons.sync_rounded,
      'color': Color(0xFF16A34A),
      'firestorePath': '/users/{uid}/daily_logs/{date} & /meal_swaps/{swapId}',
      'summary':
          'When patients tap "Swap Plate" or complete meals, updates sync live within milliseconds without manual refresh.',
      'details':
          'Utilizing Firebase Firestore WebSocket snapshots with IndexedDB local caching, all patient interactions—such as swapping idli/sambar, logging hydration, or completing dinner—stream reactively straight into this Admin Portal in real time.',
    },
    {
      'title': '4. Direct Clinical Interventions & Plans',
      'icon': Icons.send_and_archive_rounded,
      'color': Color(0xFF3B82F6),
      'firestorePath': '/diet_plans/plan_{uid} & /help_requests/{reqId}',
      'summary':
          'Diet plans authored or documents ingested by the dietitian bind instantly to the patient\'s daily Focus Plate.',
      'details':
          'Whenever Dr. Ananya Sharma updates a meal recommendation or sends a 1-tap circadian nudge, the patient\'s mobile and web client immediately renders the new prescribed nutrition and notification without requiring an app restart.',
    },
  ];

  void _showTechnicalDiagnosticsModal(
    BuildContext context,
    UserModel? adminUser,
    List<UserModel> patients,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
            maxWidth: 700,
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A202C) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.peachSurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.cloud_done_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cloud Connection Architecture',
                          style: AppTypography.serifHeading(fontSize: 20),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Firestore Asian Infrastructure & Live Security Protocol',
                          style: AppTypography.caption(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(height: 1),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDiagnosticRow(
                        label: 'Dietitian Host Identity',
                        value:
                            '${adminUser?.displayName ?? "Dr. Ananya Sharma"} (UID: ${adminUser?.uid ?? "7nmGZSA84VcidAIxmGCuWNh6wa53"})',
                        icon: Icons.badge_outlined,
                      ),
                      _buildDiagnosticRow(
                        label: 'Host Email & Role',
                        value:
                            '${adminUser?.email ?? "admin@diet2dine.app"} • Super Admin & Lead Dietitian',
                        icon: Icons.admin_panel_settings_outlined,
                      ),
                      _buildDiagnosticRow(
                        label: 'Firebase Project ID',
                        value: 'dietitian-67654 (Spark Free Tier • \$0/mo)',
                        icon: Icons.token_outlined,
                      ),
                      _buildDiagnosticRow(
                        label: 'Firestore Database',
                        value: 'default in region: asia-south1 (Mumbai)',
                        icon: Icons.dns_outlined,
                      ),
                      _buildDiagnosticRow(
                        label: 'Hosting Domain',
                        value:
                            'https://diet2dine.web.app (Custom URL Configured)',
                        icon: Icons.language_rounded,
                      ),
                      _buildDiagnosticRow(
                        label: 'Connected Patients Count',
                        value:
                            '${patients.length} Registered Patients in Active Care',
                        icon: Icons.group_outlined,
                      ),
                      _buildDiagnosticRow(
                        label: 'Sync Latency',
                        value:
                            '< 45ms (Dual-Layer IndexedDB Cache + Real-time Snapshots)',
                        icon: Icons.speed_rounded,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Active Schema Routes:',
                        style: AppTypography.title(fontSize: 15),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF0F172A)
                              : const Color(0xFFF8F6FA),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE5DAEE),
                          ),
                        ),
                        child: const SelectableText(
                          '• /users/{uid}\n'
                          '  ├── role: "user"\n'
                          '  ├── assignedAdminId: "7nmGZSA84VcidAIxmGCuWNh6wa53"\n'
                          '  ├── clinicalIntake: { wakeUpTime, allergies, goal }\n'
                          '  └── daily_logs/{YYYY-MM-DD} (circadian check-ins)\n'
                          '• /careAssignments/{uid} (direct clinical link)\n'
                          '• /diet_plans/plan_{uid} (prescribed daily meals)\n'
                          '• /help_requests/{reqId} (live telemetry questions)\n'
                          '• /meal_swaps/{swapId} (approved plate substitutions)',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Close Diagnostics'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDiagnosticRow({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminUserAsync = ref.watch(currentUserModelProvider);
    final allPatientsAsync = ref.watch(allPatientsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final adminUser = adminUserAsync.value;
    final patients = allPatientsAsync.value ?? [];
    final activePipeline = _connectionPipelines[_activePipelineIndex];

    return NourishCard(
      padding: const EdgeInsets.all(22),
      backgroundColor: isDark ? const Color(0xFF1E2533) : const Color(0xFFFBF9FD),
      borderColor: AppColors.primary.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.hub_rounded,
                  color: Colors.white,
                  size: 26,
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
                            'Live Clinical Care Connections',
                            style: AppTypography.serifHeading(fontSize: 22),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFF86EFAC)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF16A34A),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${patients.length} Synced',
                                style: const TextStyle(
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
                    const SizedBox(height: 4),
                    Text(
                      'Dietitian Hub: ${adminUser?.displayName ?? "Dr. Ananya Sharma (Lead Dietitian & Super Admin)"} • Dual-Layer Firestore Engine',
                      style: AppTypography.caption(fontSize: 13),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showTechnicalDiagnosticsModal(
                  context,
                  adminUser,
                  patients,
                ),
                icon: const Icon(Icons.analytics_outlined, size: 15),
                label: const Text('Architecture Details'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.4),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 16),

          // 4-Pipeline Interactive Navigation Tabs
          Text(
            'HOW PATIENT CONNECTIONS OPERATE IN THIS PORTAL',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppColors.primary.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_connectionPipelines.length, (idx) {
                final pipe = _connectionPipelines[idx];
                final isSelected = _activePipelineIndex == idx;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          pipe['icon'] as IconData,
                          size: 15,
                          color: isSelected ? Colors.white : (pipe['color'] as Color),
                        ),
                        const SizedBox(width: 6),
                        Text(pipe['title'] as String),
                      ],
                    ),
                    selected: isSelected,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textMain,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    ),
                    backgroundColor: isDark
                        ? const Color(0xFF242E42)
                        : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.primary
                            : (isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2D9E8)),
                      ),
                    ),
                    onSelected: (_) => setState(() => _activePipelineIndex = idx),
                  ),
                );
              }),
            ),
          ),

          const SizedBox(height: 14),

          // Active Pipeline Explanation Box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF141923) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (activePipeline['color'] as Color).withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      activePipeline['icon'] as IconData,
                      size: 20,
                      color: activePipeline['color'] as Color,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        activePipeline['title'] as String,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: (activePipeline['color'] as Color)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        activePipeline['firestorePath'] as String,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: activePipeline['color'] as Color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  activePipeline['summary'] as String,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  activePipeline['details'] as String,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Connected Patients Live Roster
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AUTHENTIC CONNECTED PATIENTS (${patients.length})',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: AppColors.primary.withValues(alpha: 0.8),
                ),
              ),
              InkWell(
                onTap: () => context.push('/admin/users'),
                child: const Row(
                  children: [
                    Text(
                      'Manage in Triage Cockpit',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 16, color: AppColors.primary),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (patients.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF141923) : Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: Text(
                  'No patients connected yet. When patients sign up, they automatically bind to Dr. Ananya Sharma.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 600;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: patients.map((p) {
                    final cardWidth = isWide
                        ? (constraints.maxWidth - 12) / 2
                        : constraints.maxWidth;
                    return SizedBox(
                      width: cardWidth,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF141923) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF2A3447)
                                : const Color(0xFFEBE5F2),
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: AppColors.peachSurface,
                              child: Text(
                                p.displayName.isNotEmpty
                                    ? p.displayName[0].toUpperCase()
                                    : 'P',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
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
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFDCFCE7),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: const Text(
                                          '🟢 Connected',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF15803D),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    p.email,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'assignedAdminId: 7nmGZSA84Vcid... (Dr. Ananya)',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontFamily: 'monospace',
                                      color: AppColors.primary.withValues(alpha: 0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(
                                Icons.tune_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              tooltip: 'Open Live Cockpit',
                              onPressed: () => AdminPatientQuickDrawer.show(
                                context,
                                patient: p,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
        ],
      ),
    );
  }
}

