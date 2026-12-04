import 'package:flutter/material.dart';
import 'package:nourish/core/theme/app_colors.dart';
import 'package:nourish/core/theme/app_typography.dart';
import 'package:nourish/core/widgets/nourish_card.dart';
import 'package:nourish/features/health_trackers/models/health_tracker_models.dart';

class BillScreen extends StatelessWidget {
  const BillScreen({super.key});

  static final List<BillItem> _bills = [
    BillItem(
      id: 'b1',
      invoiceNo: 'INV-2026-0891',
      serviceName: 'Comprehensive Monthly Nutrition Plan & Care',
      amount: 1499.00,
      date: 'Oct 01, 2026',
      status: 'Paid',
    ),
    BillItem(
      id: 'b2',
      invoiceNo: 'INV-2026-0742',
      serviceName: '1-on-1 Dietitian Consultation & Lab Review',
      amount: 799.00,
      date: 'Sep 15, 2026',
      status: 'Paid',
    ),
  ];

  @override
  Widget build(BuildContext context) {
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
                          'Diet 2 Dine Subscription',
                          style: AppTypography.title(
                            fontSize: 17,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          'Personalized Care Active • Next renewal on Nov 01, 2026',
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

            ..._bills.map(
              (b) => NourishCard(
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
                          '₹${b.amount.toStringAsFixed(0)}',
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
                            color: AppColors.streakCard,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            b.status,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
  }
}
