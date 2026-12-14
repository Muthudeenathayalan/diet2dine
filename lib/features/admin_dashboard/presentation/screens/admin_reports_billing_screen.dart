import 'dart:convert';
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
  String _activeTab = 'billing'; // 'billing' | 'meals' | 'reports'
  String _invoiceStatusFilter = 'All';
  String? _selectedMealPatientId;
  String _reportStatusFilter = 'All';
  String? _selectedReportPatientId;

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
                        if (ctx.mounted) {
                          setDialogState(() {
                            isSubmitting = false;
                            errorMsg = 'Failed to create invoice: $e';
                          });
                        }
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
    try {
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
    } finally {
      feedbackCtrl.dispose();
    }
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
                      ChoiceChip(
                        label: const Text('Medical Reports'),
                        selected: _activeTab == 'reports',
                        selectedColor: AdminColors.peachSurface,
                        onSelected: (_) =>
                            setState(() => _activeTab = 'reports'),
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
              else if (_activeTab == 'meals')
                _buildMealReviewQueueTab(context, patients: patients)
              else
                _buildMedicalReportsTab(
                  context,
                  isSuperAdmin: isSuperAdmin,
                  patients: patients,
                ),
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

        final currencies = allInvoices.map((i) => i.currency).toSet();
        final summarySymbol = currencies.length == 1
            ? _currencySymbol(currencies.first)
            : '₹';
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
                  '$summarySymbol${NumberFormat('#,##0').format(totalPaid)}',
                  Icons.payments_rounded,
                  const Color(0xFF15803D),
                ),
                _metricCard(
                  'Pending / Overdue',
                  '$summarySymbol${NumberFormat('#,##0').format(totalPending)}',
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
                              '${_currencySymbol(inv.currency)}${inv.amount.toStringAsFixed(0)}',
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

  String _currencySymbol(String currency) {
    switch (currency.toUpperCase()) {
      case 'INR':
        return '₹';
      case 'USD':
        return r'$';
      case 'EUR':
        return '€';
      case 'GBP':
        return '£';
      default:
        return '$currency ';
    }
  }

  Widget _buildMedicalReportsTab(
    BuildContext context, {
    required bool isSuperAdmin,
    required List<UserModel> patients,
  }) {
    final patientMap = <String, UserModel>{
      for (final p in patients) p.uid: p,
    };
    final reportsAsync = ref.watch(
      _allMedicalReportsProvider(
        _ReportsScopeKey(
          isSuperAdmin: isSuperAdmin,
          patientIdsKey: (patients.map((p) => p.uid).toList()..sort()).join(','),
        ),
      ),
    );

    return reportsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(color: AdminColors.primary),
        ),
      ),
      error: (e, _) => NourishCard(
        padding: const EdgeInsets.all(20),
        child: Text('Error loading medical reports: $e'),
      ),
      data: (reports) {
        bool isPendingStatus(String status) =>
            status == 'Pending Review' || status == 'Submitted';

        final filtered = reports.where((r) {
          final matchesStatus = _reportStatusFilter == 'All' ||
              (_reportStatusFilter == 'Pending Review'
                  ? isPendingStatus(r.status)
                  : r.status == _reportStatusFilter);
          final matchesPatient = _selectedReportPatientId == null ||
              r.userId == _selectedReportPatientId;
          return matchesStatus && matchesPatient;
        }).toList();

        final pendingCount =
            reports.where((r) => isPendingStatus(r.status)).length;
        final storageCount = reports
            .where(
              (r) =>
                  r.storagePath.isNotEmpty &&
                  r.storagePath != 'inline_firestore',
            )
            .length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                _metricCard(
                  'Total Reports',
                  '${reports.length}',
                  Icons.folder_shared_rounded,
                  AdminColors.primary,
                ),
                _metricCard(
                  'Pending Review',
                  '$pendingCount',
                  Icons.pending_actions_rounded,
                  const Color(0xFFB45309),
                ),
                _metricCard(
                  'Cloud Storage Files',
                  '$storageCount',
                  Icons.cloud_done_rounded,
                  const Color(0xFF15803D),
                ),
              ],
            ),
            const SizedBox(height: 16),
            NourishCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Patient Medical Reports',
                            style: AppTypography.title(fontSize: 17),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Files uploaded from the mobile app or staff portal with uploader attribution.',
                            style: AppTypography.caption(fontSize: 12.5),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final s in const [
                            'All',
                            'Pending Review',
                            'Reviewed',
                          ])
                            ChoiceChip(
                              label: Text(s),
                              selected: _reportStatusFilter == s,
                              onSelected: (_) =>
                                  setState(() => _reportStatusFilter = s),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: _selectedReportPatientId,
                    decoration: const InputDecoration(
                      labelText: 'Filter by Patient',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All Patients'),
                      ),
                      ...patients.map(
                        (p) => DropdownMenuItem<String?>(
                          value: p.uid,
                          child: Text(
                            '${p.displayName.isNotEmpty ? p.displayName : p.email} (${p.uid.substring(0, p.uid.length > 6 ? 6 : p.uid.length)})',
                          ),
                        ),
                      ),
                    ],
                    onChanged: (val) =>
                        setState(() => _selectedReportPatientId = val),
                  ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'No medical reports match the selected filters.',
                          style: TextStyle(color: AdminColors.textSecondary),
                        ),
                      ),
                    )
                  else
                    ...filtered.map((report) {
                      final patient = patientMap[report.userId];
                      final patientLabel = (report.patientName ?? '').trim().isNotEmpty
                          ? report.patientName!.trim()
                          : (patient != null && patient.displayName.trim().isNotEmpty
                              ? patient.displayName.trim()
                              : report.userId);
                      final uploaderLabel =
                          (report.uploadedByName ?? '').trim().isNotEmpty
                              ? report.uploadedByName!.trim()
                              : (report.uploadedBy == 'admin'
                                  ? 'Clinic Staff'
                                  : patientLabel);
                      final isCloud = report.storagePath.isNotEmpty &&
                          report.storagePath != 'inline_firestore';
                      final isPdf = report.fileName.toLowerCase().endsWith('.pdf') ||
                          report.fileUrl.startsWith('data:application/pdf');
                      final isReviewed = report.status == 'Reviewed';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AdminColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AdminColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  isPdf
                                      ? Icons.picture_as_pdf_rounded
                                      : Icons.image_rounded,
                                  color: isPdf
                                      ? Colors.redAccent
                                      : AdminColors.primary,
                                  size: 26,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        report.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Patient: $patientLabel • Uploaded by: $uploaderLabel',
                                        style: AppTypography.caption(
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      Text(
                                        '${report.category} • ${report.fileName} • ${DateFormat('dd MMM yyyy, h:mm a').format(report.createdAt)}',
                                        style: AppTypography.caption(
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    Chip(
                                      label: Text(
                                        isCloud ? 'Cloud Storage' : 'Inline',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    Chip(
                                      label: Text(
                                        report.status,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: isReviewed
                                              ? const Color(0xFF15803D)
                                              : const Color(0xFFB45309),
                                        ),
                                      ),
                                      backgroundColor: isReviewed
                                          ? const Color(0xFFDCFCE7)
                                          : AdminColors.peachSurface,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _openReportViewer(context, report),
                                  icon: const Icon(Icons.visibility_outlined,
                                      size: 16),
                                  label: const Text('View File'),
                                ),
                                if (!isReviewed)
                                  FilledButton.tonalIcon(
                                    onPressed: () async {
                                      await ref
                                          .read(healthTrackerRepositoryProvider)
                                          .reviewMedicalReport(
                                            reportId: report.id,
                                            status: 'Reviewed',
                                          );
                                    },
                                    icon: const Icon(
                                      Icons.check_circle_outline,
                                      size: 16,
                                    ),
                                    label: const Text('Mark Reviewed'),
                                  ),
                                TextButton.icon(
                                  onPressed: () => _confirmDeleteMedicalReport(
                                    context,
                                    report,
                                  ),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 16,
                                    color: Colors.redAccent,
                                  ),
                                  label: const Text(
                                    'Delete',
                                    style: TextStyle(color: Colors.redAccent),
                                  ),
                                ),
                              ],
                            ),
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

  void _openReportViewer(BuildContext context, MedicalReportItem report) {
    final isPdf = report.fileName.toLowerCase().endsWith('.pdf') ||
        report.fileUrl.startsWith('data:application/pdf');
    final isDataUri = report.fileUrl.startsWith('data:');
    final hasUrl = report.fileUrl.isNotEmpty && !isDataUri;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(report.title),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'File: ${report.fileName} • Category: ${report.category}',
                  style: AppTypography.caption(fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                if (!isPdf && isDataUri)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      base64Decode(report.fileUrl.split(',').last),
                      fit: BoxFit.contain,
                    ),
                  )
                else if (!isPdf && hasUrl)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      report.fileUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Text(
                        'Unable to load image preview. Use the link below.',
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AdminColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AdminColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.picture_as_pdf_rounded,
                          color: Colors.redAccent,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            hasUrl
                                ? 'PDF stored in Firebase Storage. Copy the download URL below to open in a browser tab.'
                                : 'Inline PDF stored in Firestore (${report.fileName}).',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (hasUrl) ...[
                  const SizedBox(height: 12),
                  SelectableText(
                    report.fileUrl,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AdminColors.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          if (hasUrl)
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: report.fileUrl));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Report URL copied')),
                );
              },
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy URL'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteMedicalReport(
    BuildContext context,
    MedicalReportItem report,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Medical Report'),
        content: Text(
          'Delete "${report.title}" (${report.fileName}) from both Firestore and Firebase Storage? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(healthTrackerRepositoryProvider).deleteMedicalReport(
            reportId: report.id,
            storagePath: report.storagePath,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Medical report deleted')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not delete report: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }
}

class _ReportsScopeKey {
  const _ReportsScopeKey({
    required this.isSuperAdmin,
    required this.patientIdsKey,
  });

  final bool isSuperAdmin;
  final String patientIdsKey;

  @override
  bool operator ==(Object other) =>
      other is _ReportsScopeKey &&
      other.isSuperAdmin == isSuperAdmin &&
      other.patientIdsKey == patientIdsKey;

  @override
  int get hashCode => Object.hash(isSuperAdmin, patientIdsKey);
}

final _allMedicalReportsProvider =
    StreamProvider.family<List<MedicalReportItem>, _ReportsScopeKey>(
  (ref, key) {
    final ids = key.patientIdsKey.isEmpty
        ? const <String>{}
        : key.patientIdsKey.split(',').toSet();
    return ref.watch(healthTrackerRepositoryProvider).streamAllMedicalReports(
          isSuperAdmin: key.isSuperAdmin,
          assignedPatientIds: ids,
          limit: 150,
        );
  },
);

final _patientMealHistoryProvider =
    StreamProvider.family<List<MealLogModel>, String>((ref, userId) {
  return ref
      .watch(mealRepositoryProvider)
      .streamPatientMealHistory(userId, limit: 60);
});
