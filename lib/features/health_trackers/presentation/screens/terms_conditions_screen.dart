import 'package:flutter/material.dart';
import 'package:nourish/core/theme/app_colors.dart';
import 'package:nourish/core/theme/app_typography.dart';
import 'package:nourish/core/widgets/nourish_card.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Terms & Conditions',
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
                      Icons.gavel_rounded,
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
                          'Diet 2 Dine Service Terms',
                          style: AppTypography.title(
                            fontSize: 17,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          'Clinical nutrition care policies and patient privacy standards.',
                          style: AppTypography.caption(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            NourishCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '1. Nutrition & Medical Advice Disclaimer',
                    style: AppTypography.title(
                      fontSize: 16,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Diet 2 Dine provides personalized nutritional guidance created by qualified clinical dietitians. However, our services do not replace acute emergency medical treatment or physician diagnosis. Always consult your attending doctor before modifying prescribed medications.',
                    style: AppTypography.body(fontSize: 14),
                  ),
                  const SizedBox(height: 18),

                  Text(
                    '2. Data Privacy & Health Records',
                    style: AppTypography.title(
                      fontSize: 16,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your uploaded medical reports, blood glucose logs, and questionnaire responses are private, encrypted at rest and in transit, and strictly restricted to your assigned clinical dietitian team. We do not sell or monetize personal health data.',
                    style: AppTypography.body(fontSize: 14),
                  ),
                  const SizedBox(height: 18),

                  Text(
                    '3. Meal Logging & Streaks',
                    style: AppTypography.title(
                      fontSize: 16,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Daily check-ins and streaks are motivational tools designed to build sustainable, lifelong nutritional habits. Streaks are calculated using your local timezone and trusted server timestamps.',
                    style: AppTypography.body(fontSize: 14),
                  ),
                  const SizedBox(height: 18),

                  Text(
                    '4. Subscription & Billing',
                    style: AppTypography.title(
                      fontSize: 16,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Consultation and meal planning fees are billed in accordance with the selected care package. Invoices and receipts remain available in your account billing portal.',
                    style: AppTypography.body(fontSize: 14),
                  ),
                ],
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
