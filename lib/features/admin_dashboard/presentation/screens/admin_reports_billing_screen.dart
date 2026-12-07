import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/nourish_card.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../auth/models/user_model.dart';
import '../../../health_trackers/models/health_tracker_models.dart';
import '../../../health_trackers/repositories/health_tracker_repository.dart';
import '../../../meals/controllers/meal_controller.dart';
import '../../../meals/models/meal_log_model.dart';
import '../../repositories/admin_portal_repository.dart';

class AdminReportsBillingScreen extends ConsumerStatefulWidget {
  const AdminReportsBillingScreen({super.key});

  @override
  ConsumerState<AdminReportsBillingScreen> createState() =>
      _AdminReportsBillingScreenState();
}

class _AdminReportsBillingScreenState
    extends ConsumerState<AdminReportsBillingScreen> {
  String _activeTab = 'billing'; // 'billing' | 'meals'
  String _invoiceStatusFilter = 'All';
  String? _selectedMealPatientId;

  Future<void> _showCreateInvoiceDialog(
    BuildContext context,
    List<UserModel> patients,
  ) async {
    if (patients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No patients available to bill.')),
      );
      return;
    }

    String selectedPatientId = patients.first.uid;
    final serviceCtrl = TextEditingController(
      text: 'Monthly Clinical Nutrition Care & Diet Chart',
    );
    final amountCtrl = TextEditingController(text: '1499');
    final notesCtrl = TextEditingController();
    String status = 'Pending';
    bool isSubmitting = false;
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            'Create Patient Invoice',
            style: AppTypography.serifHeading(fontSize: 20),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedPatientId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Patient',
                    border: OutlineInputBorder(),
                  ),
                  items: patients
                      .map(
                        (p) => DropdownMenuItem(
                          value: p.uid,
                          child: Text(p.displayName),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedPatientId = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: serviceCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Service / Plan Description',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                if (MediaQuery.of(ctx).size.width < 560) ...[
                  TextField(
                    controller: amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Amount (INR ₹)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                      DropdownMenuItem(value: 'Paid', child: Text('Paid')),
                      DropdownMenuItem(value: 'Overdue', child: Text('Overdue')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => status = v);
                    },
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Amount (INR ₹)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: status,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Status',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                            DropdownMenuItem(value: 'Paid', child: Text('Paid')),
                            DropdownMenuItem(value: 'Overdue', child: Text('Overdue')),
                          ],
                          onChanged: (v) {
                            if (v != null) setDialogState(() => status = v);
                          },
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notes (Optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errorMsg!,
                    style: const TextStyle(color: AdminColors.error, fontSize: 12.5),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final patient = patients.firstWhere(
                        (p) => p.uid == selectedPatientId,
                      );
                      final serviceName = serviceCtrl.text.trim();
                      if (serviceName.isEmpty) {
                        setDialogState(() {
                          errorMsg = 'Please enter a service description.';
                        });
                        return;
                      }
                      final amount =
                          double.tryParse(amountCtrl.text.trim()) ?? 0.0;
                      if (amount <= 0) {
                        setDialogState(() {
                          errorMsg = 'Amount must be greater than zero.';
                        });
                        return;
                      }

                      setDialogState(() {
                        isSubmitting = true;
                        errorMsg = null;
                      });

                      try {
                        final invNo =
                            'INV-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';
                        await ref
                            .read(healthTrackerRepositoryProvider)
                            .createInvoice(
                              InvoiceItem(
                                id: '',
                                userId: patient.uid,
                                patientName: patient.displayName,
                                invoiceNo: invNo,
                                serviceName: serviceName,
                                amount: amount,
                                date: DateFormat('yyyy-MM-dd')
                                    .format(DateTime.now()),
                                status: status,
                                notes: notesCtrl.text.trim().isNotEmpty
                                    ? notesCtrl.text.trim()
                                    : null,
                                createdAt: DateTime.now(),
                              ),
                            );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Created invoice $invNo for ${patient.displayName}',
                            ),
                            backgroundColor: AdminColors.primary,
                          ),
                        );
                      } catch (e) {
                        setDialogState(() {
                          isSubmitting = false;
                          errorMsg = 'Failed to create invoice: $e';
                        });
                      }
                    },
              child: Text(isSubmitting ? 'Issuing...' : 'Issue Invoice'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showMealFeedbackDialog(
    BuildContext context,
    String patientId,
    MealLogModel log,
  ) async {
    final feedbackCtrl =
        TextEditingController(text: log.dietitianFeedback ?? '');
    final reviewerUid = ref.read(authStateProvider).value?.uid ?? '';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Review: ${log.mealName}'),
        content: TextField(
          controller: feedbackCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Nutritionist Feedback for Patient',
            hintText: 'e.g. Good protein balance! Try reducing cooking oil slightly.',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              await ref.read(mealRepositoryProvider).reviewMealEntry(
                    userId: patientId,
                    mealLogId: log.id,
                    feedback: feedbackCtrl.text.trim(),
                    reviewerUid: reviewerUid,
                    reviewed: true,
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save & Mark Reviewed'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentStaff = ref.watch(currentUserModelProvider).value;
    final isSuperAdmin = currentStaff?.isSuperAdmin == true;
    final patients = ref.watch(allPatientsProvider).value ?? const <UserModel>[];
    final invoicesAsync = ref.watch(scopedInvoicesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (MediaQuery.of(context).size.width >= 600) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            'assets/images/admin_hero_nutrition.jpg',
                            width: 60,
                            height: 50,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Meal Tracking Review, Practice Reports & Billing',
                              style: AppTypography.serifHeading(fontSize: 24),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Inspect submitted patient daily meal adherence & status, export practice metrics, and manage invoices.',
                              style: AppTypography.caption(fontSize: 13.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Billing & Practice Summary'),
                        selected: _activeTab == 'billing',
                        selectedColor: AdminColors.peachSurface,
                        onSelected: (_) => setState(() => _activeTab = 'billing'),
                      ),
                      ChoiceChip(
                        label: const Text('Meal Submissions Review'),
                        selected: _activeTab == 'meals',
                        selectedColor: AdminColors.peachSurface,
                        onSelected: (_) => setState(() => _activeTab = 'meals'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (_activeTab == 'billing')
                _buildBillingAndPracticeTab(
                  context,
                  isSuperAdmin: isSuperAdmin,
                  patients: patients,
                  invoicesAsync: invoicesAsync,
                )
              else
                _buildMealReviewQueueTab(context, patients: patients),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBillingAndPracticeTab(
    BuildContext context, {
    required bool isSuperAdmin,
    required List<UserModel> patients,
    required AsyncValue<List<InvoiceItem>> invoicesAsync,
  }) {
    return invoicesAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(color: AdminColors.primary),
        ),
      ),
      error: (e, _) => Text('Error loading invoices: $e'),
      data: (allInvoices) {
        final totalPaid = allInvoices
            .where((i) => i.status == 'Paid')
            .fold<double>(0.0, (acc, i) => acc + i.amount);
        final totalPending = allInvoices
            .where((i) => i.status != 'Paid')
            .fold<double>(0.0, (acc, i) => acc + i.amount);

        final filtered = _invoiceStatusFilter == 'All'
            ? allInvoices
            : allInvoices
                .where((i) => i.status == _invoiceStatusFilter)
                .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                _metricCard(
                  'Collected Revenue',
                  '₹${NumberFormat('#,##0').format(totalPaid)}',
                  Icons.payments_rounded,
                  const Color(0xFF15803D),
                ),
                _metricCard(
                  'Pending / Overdue',
                  '₹${NumberFormat('#,##0').format(totalPending)}',
                  Icons.hourglass_bottom_rounded,
                  const Color(0xFFB45309),
                ),
                _metricCard(
                  'Total Invoices',
                  '${allInvoices.length}',
                  Icons.receipt_long_rounded,
                  AdminColors.primary,
                ),
                _metricCard(
                  'Scoped Active Patients',
                  '${patients.where((p) => p.hasActivePlan).length}/${patients.length}',
                  Icons.people_alt_rounded,
                  const Color(0xFF1E88E5),
                ),
              ],
            ),
            const SizedBox(height: 20),

            NourishCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(
                        spacing: 8,
                        children: ['All', 'Paid', 'Pending', 'Overdue'].map((s) {
                          return FilterChip(
                            label: Text(s),
                            selected: _invoiceStatusFilter == s,
                            selectedColor: AdminColors.peachSurface,
                            onSelected: (_) =>
                                setState(() => _invoiceStatusFilter = s),
                          );
                        }).toList(),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              final buffer = StringBuffer(
                                'InvoiceNo,Patient,Service,Amount,Currency,Date,Status\n',
                              );
                              for (final inv in filtered) {
                                buffer.writeln(
                                  '"${inv.invoiceNo}","${inv.patientName}","${inv.serviceName}",${inv.amount},${inv.currency},"${inv.date}","${inv.status}"',
                                );
                              }
                              Clipboard.setData(
                                ClipboardData(text: buffer.toString()),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Practice Billing CSV copied to clipboard.',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_all_rounded, size: 16),
                            label: const Text('Copy CSV'),
                          ),
                          if (isSuperAdmin)
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AdminColors.primary,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () =>
                                  _showCreateInvoiceDialog(context, patients),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Create Invoice'),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'No invoices match the selected filter.',
                          style: TextStyle(color: AdminColors.textSecondary),
                        ),
                      ),
                    )
                  else
                    ...filtered.map((inv) {
                      final isPaid = inv.status == 'Paid';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AdminColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AdminColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${inv.invoiceNo} • ${inv.patientName}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '${inv.serviceName} • ${inv.date}',
                                    style: AppTypography.caption(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '₹${inv.amount.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AdminColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isPaid
                                    ? const Color(0xFFDCFCE7)
                                    : AdminColors.peachSurface,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                inv.status,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isPaid
                                      ? const Color(0xFF15803D)
                                      : AdminColors.primary,
                                ),
                              ),
                            ),
                            if (isSuperAdmin && !isPaid) ...[
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: () => ref
                                    .read(healthTrackerRepositoryProvider)
                                    .updateInvoiceStatus(inv.id, 'Paid'),
                                child: const Text('Mark Paid'),
                              ),
                            ],
                            if (isSuperAdmin) ...[
                              const SizedBox(width: 4),
                              IconButton(
                                tooltip: 'Delete Invoice',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AdminColors.error,
                                  size: 20,
                                ),
                                onPressed: () async {
                                  final messenger =
                                      ScaffoldMessenger.of(context);
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Delete Invoice'),
                                      content: Text(
                                        'Delete ${inv.invoiceNo} for ${inv.patientName} (₹${inv.amount.toStringAsFixed(0)})? This action cannot be undone.',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(false),
                                          child: const Text('Cancel'),
                                        ),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AdminColors.error,
                                            foregroundColor: Colors.white,
                                          ),
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(true),
                                          child: const Text('Delete'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    await ref
                                        .read(healthTrackerRepositoryProvider)
                                        .deleteInvoice(inv.id);
                                    if (mounted) {
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Deleted invoice ${inv.invoiceNo}.',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMealReviewQueueTab(
    BuildContext context, {
    required List<UserModel> patients,
  }) {
    if (patients.isEmpty) {
      return const NourishCard(
        padding: EdgeInsets.all(24),
        child: Text('No patients assigned to review meal submissions.'),
      );
    }

    final effectiveId =
        patients.any((p) => p.uid == _selectedMealPatientId)
            ? _selectedMealPatientId!
            : patients.first.uid;

    final mealHistoryAsync = ref.watch(_patientMealHistoryProvider(effectiveId));

    return NourishCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: effectiveId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Inspect Meal Submissions & Photos for Patient',
              border: OutlineInputBorder(),
            ),
            items: patients
                .map(
                  (p) => DropdownMenuItem(
                    value: p.uid,
                    child: Text(
                      '${p.displayName} (${p.email})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedMealPatientId = v);
            },
          ),
          const SizedBox(height: 16),
          mealHistoryAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: AdminColors.primary),
              ),
            ),
            error: (e, _) => Text('Error loading meal logs: $e'),
            data: (logs) {
              if (logs.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      'No meal entries logged by this patient yet.',
                      style: TextStyle(color: AdminColors.textSecondary),
                    ),
                  ),
                );
              }
              return Column(
                children: logs.map((log) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AdminColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AdminColors.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (log.photoUrl != null && log.photoUrl!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                log.photoUrl!,
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  width: 72,
                                  height: 72,
                                  color: AdminColors.peachSurface,
                                  child: const Icon(
                                    Icons.image_not_supported_outlined,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    log.mealName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: log.reviewed
                                          ? const Color(0xFFDCFCE7)
                                          : AdminColors.peachSurface,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      log.reviewed ? 'Reviewed' : 'Awaiting Review',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: log.reviewed
                                            ? const Color(0xFF15803D)
                                            : AdminColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${log.localDate} • ${log.mealId.toUpperCase()}',
                                style: AppTypography.caption(fontSize: 12),
                              ),
                              if (log.patientNote != null &&
                                  log.patientNote!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Patient Note: ${log.patientNote!}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              if (log.dietitianFeedback != null &&
                                  log.dietitianFeedback!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Nutritionist Feedback: ${log.dietitianFeedback!}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF15803D),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => _showMealFeedbackDialog(
                            context,
                            effectiveId,
                            log,
                          ),
                          icon: const Icon(Icons.rate_review_outlined, size: 16),
                          label: Text(log.reviewed ? 'Edit Review' : 'Review'),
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
    );
  }

  Widget _metricCard(
    String label,
    String value,
    IconData icon,
    Color accent,
  ) {
    return SizedBox(
      width: 245,
      child: NourishCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    label,
                    style: AppTypography.caption(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final _patientMealHistoryProvider =
    StreamProvider.family<List<MealLogModel>, String>((ref, userId) {
  return ref
      .watch(mealRepositoryProvider)
      .streamPatientMealHistory(userId, limit: 60);
});
