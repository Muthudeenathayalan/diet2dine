import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/accessibility/accessibility_providers.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/nourish_card.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../meals/models/meal_tracking_date_policy.dart';

/// Admin & Dietitian Workspace Settings screen: clinical defaults (14-day plan
/// duration, 30-day patient past logging policy), timezone & motion settings.
class AdminSettingsScreen extends ConsumerWidget {
  const AdminSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserModelProvider).value;
    final accessibility = ref.watch(accessibilityProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/admin_care_desk.jpg',
                      width: 58,
                      height: 48,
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
                          'Portal & Clinical Settings',
                          style: AppTypography.serifHeading(
                            fontSize: 24,
                            color: AdminColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Configure default prescription durations, tracking date windows, and UI accessibility.',
                          style: AppTypography.caption(
                            fontSize: 13,
                            color: AdminColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (currentUser != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AdminColors.secondarySoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AdminColors.border),
                  ),
                  child: Text(
                    '${currentUser.displayName} • ${currentUser.isSuperAdmin ? 'Super Admin' : 'Dietitian'}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AdminColors.primaryHover,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCol = constraints.maxWidth >= 820;
              final clinicalCard = NourishCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.rule_folder_outlined,
                          color: AdminColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Clinical Prescription & Tracking Policies',
                          style: AppTypography.title(fontSize: 15),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _PolicyRow(
                      label: 'Diet Plan Duration & Slots',
                      value: 'Flexible (7 / 14 / 21 / 30 Days • Custom Circadian Slots)',
                      badgeColor: AdminColors.successFill,
                      badgeTextColor: AdminColors.success,
                    ),
                    const SizedBox(height: 8),
                    _PolicyRow(
                      label: 'Historical Meal Logging Window',
                      value: '${MealTrackingDatePolicy.defaultMaxPastDays} Previous Days',
                      badgeColor: AdminColors.secondarySoft,
                      badgeTextColor: AdminColors.primaryHover,
                    ),
                    const SizedBox(height: 8),
                    _PolicyRow(
                      label: 'Future Date Tracking Rule',
                      value: 'View-Only (Blocked on Client & Backend)',
                      badgeColor: AdminColors.warningFill,
                      badgeTextColor: const Color(0xFF92400E),
                    ),
                    const SizedBox(height: 8),
                    _PolicyRow(
                      label: 'Clinic Timezone',
                      value: MealTrackingDatePolicy.clinicTimezone,
                      badgeColor: AdminColors.accentSoft,
                      badgeTextColor: AdminColors.text,
                    ),
                  ],
                ),
              );

              final workspaceCard = NourishCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.tune_rounded,
                          color: AdminColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Workspace Accessibility & Environment',
                          style: AppTypography.title(fontSize: 15),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Subtle UI Animations',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Disable to force reduced-motion transitions across cards & tabs.',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: accessibility.motionEnabled,
                      activeTrackColor: AdminColors.primary,
                      onChanged: (v) => ref
                          .read(accessibilityProvider.notifier)
                          .setMotion(v),
                    ),
                    const Divider(height: 16),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Backend Mode',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AdminColors.secondarySoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            FirebaseConfig.isEmulator
                                ? 'Firebase Local Emulator'
                                : (FirebaseConfig.hasCloudFunctions
                                    ? 'Blaze Cloud Functions'
                                    : 'Spark Serverless Firestore'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AdminColors.primaryHover,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _openTermsEditorDialog(context, ref),
                          icon: const Icon(Icons.gavel_rounded, size: 16),
                          label: const Text('Update Terms & Conditions'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => context.push('/today'),
                          icon: const Icon(Icons.smartphone_rounded, size: 16),
                          label: const Text('Open Patient View'),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            await ref.read(authControllerProvider.notifier).signOut();
                            if (context.mounted) context.go('/login');
                          },
                          icon: const Icon(Icons.logout_rounded,
                              size: 16, color: AdminColors.error),
                          label: const Text(
                            'Sign Out',
                            style: TextStyle(color: AdminColors.error),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );

              if (twoCol) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: clinicalCard),
                    const SizedBox(width: 12),
                    Expanded(child: workspaceCard),
                  ],
                );
              }
              return Column(
                children: [
                  clinicalCard,
                  const SizedBox(height: 12),
                  workspaceCard,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openTermsEditorDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    String initVersion = 'v1.1';
    String initEffective = '';
    String initAddendum = '';
    if (FirebaseConfig.isFirebaseInitialized) {
      try {
        final doc = await FirebaseConfig.firestore
            .collection('clinic_config')
            .doc('terms_and_conditions')
            .get();
        final data = doc.data();
        if (data != null) {
          initVersion = (data['version'] as String? ?? 'v1.1').trim();
          initEffective = (data['effectiveDate'] as String? ?? '').trim();
          initAddendum = (data['customAddendum'] as String? ?? '').trim();
        }
      } catch (_) {}
    }
    if (!context.mounted) return;
    final verCtrl = TextEditingController(text: initVersion);
    final effCtrl = TextEditingController(text: initEffective);
    final addCtrl = TextEditingController(text: initAddendum);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Publish Terms & Conditions Update'),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: verCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Version (e.g. v1.1)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: effCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Effective Date (e.g. 2026-12-09)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Clinic Policy / Terms Addendum',
                    hintText:
                        'Any updated policy note shown live inside the Patient App Terms & Conditions screen.',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Publish to App'),
            ),
          ],
        ),
      );
      if (saved != true || !FirebaseConfig.isFirebaseInitialized) return;
      await FirebaseConfig.firestore
          .collection('clinic_config')
          .doc('terms_and_conditions')
          .set({
            'version': verCtrl.text.trim(),
            'effectiveDate': effCtrl.text.trim(),
            'customAddendum': addCtrl.text.trim(),
            'updatedBy':
                ref.read(currentUserModelProvider).value?.displayName ?? 'Admin',
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Published Terms & Conditions update to Patient App.'),
          backgroundColor: AdminColors.primary,
        ),
      );
    } finally {
      verCtrl.dispose();
      effCtrl.dispose();
      addCtrl.dispose();
    }
  }
}

class _PolicyRow extends StatelessWidget {
  final String label;
  final String value;
  final Color badgeColor;
  final Color badgeTextColor;

  const _PolicyRow({
    required this.label,
    required this.value,
    required this.badgeColor,
    required this.badgeTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AdminColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AdminColors.text,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              value,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: badgeTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
