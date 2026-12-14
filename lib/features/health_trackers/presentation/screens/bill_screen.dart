import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';

class BillScreen extends ConsumerWidget {
  const BillScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserModelProvider).value;
    final uid = user?.uid ?? ref.watch(authStateProvider).value?.uid;
    if (uid == null || uid.isEmpty) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final invoicesAsync = ref.watch(_userInvoicesProvider(uid));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Billing & Invoices',
          style: AppTypography.serifHeading(fontSize: 22),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NourishCard(
                  backgroundColor: AppColors.peachSurface,
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          color: AppColors.primary,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Diet2Dine Care Plan',
                              style: AppTypography.title(
                                fontSize: 17,
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              user?.hasActivePlan == true
                                  ? 'Active Clinical Program • Account ${user?.displayName ?? 'Member'}'
                                  : 'Account Status: ${(user?.status ?? 'active').toUpperCase()}',
                              style: AppTypography.caption(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Invoice History',
                  style: AppTypography.serifHeading(fontSize: 20),
                ),
                const SizedBox(height: 12),
                invoicesAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  ),
                  error: (e, _) => Text('Error loading invoices: $e'),
                  data: (invoices) {
                    if (invoices.isEmpty) {
                      return NourishCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.receipt_outlined,
                              size: 40,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No invoices issued yet.',
                              style: AppTypography.title(fontSize: 15),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Any clinic invoices or consultation receipts will appear here automatically.',
                              textAlign: TextAlign.center,
                              style: AppTypography.caption(fontSize: 13),
                            ),
                          ],
                        ),
                      );
                    }
                    return Column(
                      children: invoices.map((b) {
                        final isPaid = b.status.toLowerCase() == 'paid';
                        return NourishCard(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.description_outlined,
                                color: AppColors.primary,
                                size: 32,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      b.serviceName,
                                      style: AppTypography.title(fontSize: 15),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${b.invoiceNo} • ${b.date}',
                                      style: AppTypography.caption(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${b.currency == 'USD' ? '\$' : (b.currency == 'INR' || b.currency.isEmpty ? '₹' : '${b.currency} ')}${b.amount.toStringAsFixed(0)}',
                                    style: AppTypography.title(
                                      fontSize: 16,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isPaid
                                          ? const Color(0xFFDCFCE7)
                                          : AppColors.peachSurface,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      b.status,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isPaid
                                            ? const Color(0xFF15803D)
                                            : AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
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
      ),
    );
  }
}

final _userInvoicesProvider =
    StreamProvider.family<List<InvoiceItem>, String>((ref, userId) {
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamUserInvoices(userId)
      .handleError((_) => const <InvoiceItem>[]);
});
