import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:diet2dine/core/firebase/firebase_config.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_button.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/core/widgets/nourish_text_field.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  Future<void> _showUploadDialog(BuildContext context, String userId) async {
    final titleController = TextEditingController();
    String selectedCategory = 'Blood Chemistry';
    PlatformFile? pickedFile;
    bool isUploading = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Upload Medical Report',
            style: AppTypography.serifHeading(fontSize: 20),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NourishTextField(
                  label: 'Report Title',
                  hintText: 'e.g. Thyroid Profile / Annual Checkup',
                  controller: titleController,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Report Category',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Blood Chemistry', child: Text('Blood Chemistry')),
                    DropdownMenuItem(value: 'Lab Diagnostics', child: Text('Lab Diagnostics')),
                    DropdownMenuItem(value: 'Prescription', child: Text('Prescription')),
                    DropdownMenuItem(value: 'Imaging / Other', child: Text('Imaging / Other')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedCategory = v);
                  },
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: isUploading
                      ? null
                      : () async {
                          final picked = await FilePicker.pickFile(
                            type: FileType.custom,
                            allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
                          );
                          if (picked != null) {
                            setDialogState(() {
                              pickedFile = picked;
                              if (titleController.text.trim().isEmpty) {
                                titleController.text = picked.name;
                              }
                            });
                          }
                        },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.peachSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          pickedFile != null
                              ? Icons.check_circle_outline_rounded
                              : Icons.cloud_upload_outlined,
                          size: 38,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          pickedFile != null
                              ? 'Selected: ${pickedFile!.name}'
                              : 'Tap to select PDF or image file',
                          style: AppTypography.title(fontSize: 14),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Stored securely in private Firebase Cloud Storage',
                          style: AppTypography.caption(fontSize: 12),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isUploading ? null : () => Navigator.of(ctx).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: isUploading || pickedFile == null
                  ? null
                  : () async {
                      final title = titleController.text.trim().isNotEmpty
                          ? titleController.text.trim()
                          : pickedFile!.name;
                      setDialogState(() => isUploading = true);
                      try {
                        final Uint8List bytes = await pickedFile!.readAsBytes();
                        final lower = pickedFile!.name.toLowerCase();
                        final isPdf = lower.endsWith('.pdf');
                        final mimeType = isPdf
                            ? 'application/pdf'
                            : (lower.endsWith('.png')
                                ? 'image/png'
                                : 'image/jpeg');
                        String storagePath =
                            'users/$userId/reports/${DateTime.now().millisecondsSinceEpoch}_${pickedFile!.name}';
                        String url = '';
                        if (FirebaseConfig.canUseCloudStorage) {
                          try {
                            final refStorage =
                                FirebaseStorage.instance.ref().child(storagePath);
                            await refStorage.putData(
                              bytes,
                              SettableMetadata(contentType: mimeType),
                            );
                            url = await refStorage.getDownloadURL();
                          } catch (_) {
                            if (bytes.length <= 600 * 1024) {
                              storagePath = 'inline_firestore';
                              url =
                                  'data:$mimeType;base64,${base64Encode(bytes)}';
                            } else {
                              rethrow;
                            }
                          }
                        } else if (bytes.length <= 600 * 1024) {
                          storagePath = 'inline_firestore';
                          url = 'data:$mimeType;base64,${base64Encode(bytes)}';
                        } else {
                          throw Exception(
                            'File exceeds 600 KB inline limit while Cloud Storage is disabled.',
                          );
                        }
                        final uploaderName =
                            ref.read(currentUserModelProvider).value?.displayName;
                        await ref
                            .read(healthTrackerRepositoryProvider)
                            .createMedicalReport(
                              MedicalReportItem(
                                id: '',
                                userId: userId,
                                title: title,
                                category: selectedCategory,
                                fileName: pickedFile!.name,
                                fileUrl: url,
                                storagePath: storagePath,
                                uploadedBy: userId,
                                uploadedByName: uploaderName,
                                patientName: uploaderName,
                                status: 'Pending Review',
                                createdAt: DateTime.now(),
                              ),
                            );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Report securely uploaded to Cloud!'),
                            backgroundColor: AppColors.primary,
                          ),
                        );
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() => isUploading = false);
                        }
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Upload failed: $e')),
                        );
                      }
                    },
              child: Text(
                isUploading ? 'Uploading...' : 'Confirm Upload',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    ).then((_) => titleController.dispose());
  }

  void _showReportPreview(BuildContext context, MedicalReportItem report) {
    final lower = report.fileName.toLowerCase();
    final isImage = lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        report.fileUrl.startsWith('data:image/');
    Uint8List? inlineBytes;
    if (report.fileUrl.startsWith('data:') &&
        report.fileUrl.contains('base64,')) {
      try {
        inlineBytes = base64Decode(report.fileUrl.split('base64,').last);
      } catch (_) {}
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(report.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Text('${report.category} • ${report.status}'),
            if (report.clinicalNotes != null && report.clinicalNotes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Dietitian Note: ${report.clinicalNotes}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 12),
            if (isImage && inlineBytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  inlineBytes,
                  height: 220,
                  fit: BoxFit.contain,
                ),
              )
            else if (isImage && report.fileUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  report.fileUrl,
                  height: 220,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) =>
                      const Text('Preview unavailable offline.'),
                ),
              )
            else if (report.fileUrl.startsWith('data:application/pdf'))
              Text(
                'Attached PDF: ${report.fileName} (${((inlineBytes?.length ?? 0) / 1024).toStringAsFixed(1)} KB)',
                style: const TextStyle(fontSize: 13, color: AppColors.primary),
              )
            else
              SelectableText(
                report.fileUrl,
                style: const TextStyle(fontSize: 12, color: AppColors.primary),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAndDeleteReport(
    BuildContext context,
    MedicalReportItem report,
    String currentUid,
  ) async {
    final isAuthorized =
        currentUid.isNotEmpty &&
        (report.userId == currentUid || report.uploadedBy == currentUid);
    if (!isAuthorized) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You are not authorized to delete this report.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete Medical Report?',
          style: AppTypography.serifHeading(fontSize: 20),
        ),
        content: Text(
          'Are you sure you want to permanently delete "${report.title}"? This action cannot be undone.',
          style: AppTypography.body(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref
          .read(healthTrackerRepositoryProvider)
          .deleteMedicalReport(
            reportId: report.id,
            storagePath: report.storagePath,
          );
      ref.invalidate(_userReportsProvider(currentUid));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted "${report.title}".'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to delete report: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserModelProvider).value;
    final authUid = ref.watch(authStateProvider).value?.uid;
    final currentUid = user?.uid ?? authUid;
    if (currentUid == null || currentUid.isEmpty) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final reportsAsync = ref.watch(_userReportsProvider(currentUid));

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
                  onPressed: () => _showUploadDialog(context, currentUid),
                ),
                const SizedBox(height: 28),
                Text(
                  'Uploaded Diagnostic Records',
                  style: AppTypography.serifHeading(fontSize: 20),
                ),
                const SizedBox(height: 12),
                reportsAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  ),
                  error: (e, _) => Text('Error loading reports: $e'),
                  data: (reports) {
                    if (reports.isEmpty) {
                      return NourishCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.folder_open_outlined,
                              size: 40,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No diagnostic records uploaded yet.',
                              style: AppTypography.title(fontSize: 15),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tap "Upload New Report" above to share lab reports with your care team.',
                              textAlign: TextAlign.center,
                              style: AppTypography.caption(fontSize: 13),
                            ),
                          ],
                        ),
                      );
                    }
                    return Column(
                      children: reports
                          .map(
                            (rep) => NourishCard(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              onTap: () => _showReportPreview(context, rep),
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          rep.title,
                                          style:
                                              AppTypography.title(fontSize: 16),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${DateFormat('MMM d, yyyy').format(rep.createdAt)} • ${rep.category}',
                                          style: AppTypography.caption(
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.peachSurface,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            rep.status,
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
                                  const Icon(
                                    Icons.visibility_outlined,
                                    color: AppColors.primary,
                                  ),
                                  if (rep.userId == currentUid ||
                                      rep.uploadedBy == currentUid) ...[
                                    const SizedBox(width: 4),
                                    IconButton(
                                      tooltip: 'Delete Report',
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppColors.error,
                                      ),
                                      onPressed: () => _confirmAndDeleteReport(
                                        context,
                                        rep,
                                        currentUid,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          )
                          .toList(),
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

final _userReportsProvider =
    StreamProvider.family<List<MedicalReportItem>, String>((ref, userId) {
  return ref
      .watch(healthTrackerRepositoryProvider)
      .streamMedicalReports(userId)
      .handleError((_) => const <MedicalReportItem>[]);
});
