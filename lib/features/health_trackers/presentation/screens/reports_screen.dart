import 'package:flutter/material.dart';
import 'package:nourish/core/theme/app_colors.dart';
import 'package:nourish/core/theme/app_typography.dart';
import 'package:nourish/core/widgets/nourish_button.dart';
import 'package:nourish/core/widgets/nourish_card.dart';
import 'package:nourish/core/widgets/nourish_text_field.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final List<Map<String, String>> _reports = [
    {
      'title': 'Comprehensive Metabolic Panel (CMP)',
      'date': 'Oct 4, 2026',
      'doctor': 'Dr. Sarah (Lead Clinical Dietitian)',
      'type': 'Blood Chemistry',
      'status': 'Reviewed & Integrated into Plan',
    },
    {
      'title': 'Lipid Profile & HbA1c Report',
      'date': 'Sep 22, 2026',
      'doctor': 'City Diagnostic Labs',
      'type': 'Lab Diagnostics',
      'status': 'Normal Range',
    },
  ];

  void _showUploadDialog(BuildContext context) {
    final titleController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Upload Medical Report',
          style: AppTypography.serifHeading(fontSize: 20),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NourishTextField(
              label: 'Report Title',
              hintText: 'e.g. Thyroid Profile / Annual Checkup',
              controller: titleController,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.peachSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.cloud_upload_outlined,
                    size: 40,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap to select PDF or image file',
                    style: AppTypography.title(fontSize: 14),
                  ),
                  Text(
                    'Stored securely in private HIPAA-compliant Cloud Storage',
                    style: AppTypography.caption(fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () {
              if (titleController.text.isNotEmpty) {
                setState(() {
                  _reports.insert(0, {
                    'title': titleController.text.trim(),
                    'date': 'Just now',
                    'doctor': 'Uploaded by Patient',
                    'type': 'Document',
                    'status': 'Submitted for Dietitian Review',
                  });
                });
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Report securely uploaded!'),
                    backgroundColor: AppColors.primary,
                  ),
                );
              }
            },
            child: const Text(
              'Confirm Upload',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Medical Reports',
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
                      Icons.assignment_outlined,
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
                          'Private Health Documents',
                          style: AppTypography.title(
                            fontSize: 17,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          'Upload blood tests or diagnostic records for your dietitian to review.',
                          style: AppTypography.caption(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            NourishButton(
              text: 'Upload New Report',
              icon: Icons.upload_file,
              onPressed: () => _showUploadDialog(context),
            ),
            const SizedBox(height: 28),

            Text(
              'Uploaded Diagnostic Records',
              style: AppTypography.serifHeading(fontSize: 20),
            ),
            const SizedBox(height: 12),

            ..._reports.map(
              (rep) => NourishCard(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.picture_as_pdf,
                      color: AppColors.primary,
                      size: 36,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rep['title']!,
                            style: AppTypography.title(fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${rep['date']} • ${rep['doctor']}',
                            style: AppTypography.caption(fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.peachSurface,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              rep['status']!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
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
