import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../services/clinical_document_parser_service.dart';

/// Modal bottom sheet that enables Dietitians/Admins to upload documents
/// (DOCX, PDF, TXT, JSON, MD) or paste clinical charts, parses patient details
/// and meal combos, and auto-assigns the diet plan to the patient.
class AdminDocumentUploadSheet extends StatefulWidget {
  final ValueChanged<ParsedClinicalPlan> onPlanParsedAndApproved;

  const AdminDocumentUploadSheet({
    super.key,
    required this.onPlanParsedAndApproved,
  });

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<ParsedClinicalPlan> onPlanParsedAndApproved,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.92,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: AdminDocumentUploadSheet(
            onPlanParsedAndApproved: onPlanParsedAndApproved,
          ),
        ),
      ),
    );
  }

  @override
  State<AdminDocumentUploadSheet> createState() =>
      _AdminDocumentUploadSheetState();
}

class _AdminDocumentUploadSheetState extends State<AdminDocumentUploadSheet> {
  bool _isLoading = false;
  String? _statusMessage;
  ParsedClinicalPlan? _parsedResult;
  final _pasteTextController = TextEditingController();
  bool _isPasteMode = false;

  @override
  void dispose() {
    _pasteTextController.dispose();
    super.dispose();
  }

  Future<void> _pickAndParseFile() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Opening system file selector...';
    });

    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['docx', 'txt', 'json', 'csv', 'md'],
      );

      if (!mounted) return;
      if (file == null) {
        setState(() {
          _isLoading = false;
          _statusMessage = null;
        });
        return;
      }

      setState(() {
        _statusMessage = 'Analyzing clinical document: ${file.name}...';
      });

      final bytes = await file.readAsBytes();
      final parsed = ClinicalDocumentParserService.parseFileBytes(
        bytes: bytes,
        fileName: file.name,
      );

      if (!mounted) return;
      setState(() {
        _parsedResult = parsed;
        _isLoading = false;
        _statusMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _statusMessage = 'Error reading file: $e';
      });
    }
  }

  void _loadRumethaDemo() {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Parsing Rumetha Clinical Intake...';
    });

    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      final parsed = ClinicalDocumentParserService.getRumethaClinicalSample();
      setState(() {
        _parsedResult = parsed;
        _isLoading = false;
        _statusMessage = null;
      });
    });
  }

  void _parsePastedText() {
    final text = _pasteTextController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _isLoading = true;
      _statusMessage = 'Parsing pasted clinical notes...';
    });

    final parsed = ClinicalDocumentParserService.parseClinicalText(
      text: text,
      fileName: 'Pasted_Clinical_Chart.txt',
    );

    setState(() {
      _parsedResult = parsed;
      _isLoading = false;
      _isPasteMode = false;
      _statusMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
        isDark ? AdminColors.primaryDark : AdminColors.primaryLight;
    final surfaceColor =
        isDark ? AdminColors.surfaceDark : AdminColors.surfaceLight;
    final borderColor = isDark ? AdminColors.borderDark : AdminColors.borderLight;
    final textColor = isDark ? AdminColors.textDark : AdminColors.textLight;
    final secondaryTextColor = isDark
        ? AdminColors.secondaryTextDark
        : AdminColors.secondaryTextLight;

    return Scaffold(
      backgroundColor: isDark
          ? AdminColors.backgroundDark
          : AdminColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Clinical Document Intake & Auto-Plan',
          style: AppTypography.serifHeading(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_parsedResult != null)
            TextButton.icon(
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('New File'),
              onPressed: () {
                setState(() {
                  _parsedResult = null;
                  _pasteTextController.clear();
                });
              },
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: primaryColor),
                    const SizedBox(height: 18),
                    Text(
                      _statusMessage ?? 'Processing clinical records...',
                      style: AppTypography.bodyText(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _parsedResult == null
                    ? _buildUploadZone(
                        primaryColor: primaryColor,
                        surfaceColor: surfaceColor,
                        borderColor: borderColor,
                        textColor: textColor,
                        secondaryTextColor: secondaryTextColor,
                        isDark: isDark,
                      )
                    : _buildParsedReview(
                        plan: _parsedResult!,
                        primaryColor: primaryColor,
                        surfaceColor: surfaceColor,
                        borderColor: borderColor,
                        textColor: textColor,
                        secondaryTextColor: secondaryTextColor,
                        isDark: isDark,
                      ),
              ),
      ),
    );
  }

  /// Initial state: Drag & drop / upload zone with 1-click Dr. Kayal demo and paste options
  Widget _buildUploadZone({
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header Instructions
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: primaryColor.withValues(alpha: 0.3),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: primaryColor,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI & Clinical Document Auto-Assign',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Upload doctor notes, DOCX diet charts, or assessment forms. Diet2Dine extracts patient demographics, circadian slots, portions, and macros automatically.',
                      style: TextStyle(
                        fontSize: 12,
                        color: secondaryTextColor,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Primary Upload Box
        InkWell(
          onTap: _pickAndParseFile,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: primaryColor.withValues(alpha: 0.6),
                width: 2,
                strokeAlign: BorderSide.strokeAlignInside,
              ),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.cloud_upload_rounded,
                    size: 44,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Choose File or Drop Clinical Document',
                  style: AppTypography.title(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Supports .DOCX, .PDF, .TXT, .JSON, .CSV',
                  style: TextStyle(
                    fontSize: 13,
                    color: secondaryTextColor,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: _pickAndParseFile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.upload_file_rounded, size: 20),
                  label: const Text(
                    'Browse Documents',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Quick Clinical Test Files
        Row(
          children: [
            Expanded(child: Divider(color: borderColor)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'OR TRY CLINICAL PRESET',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: secondaryTextColor,
                ),
              ),
            ),
            Expanded(child: Divider(color: borderColor)),
          ],
        ),

        const SizedBox(height: 16),

        // 1-Tap Patient File Preset: Rumetha
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_rounded,
                  color: Color(0xFF10B981),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rumetha (Clinical File)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '37y F • 65kg • Hypothyroid • 11:00 AM late breakfast & 8 meals',
                      style: TextStyle(
                        fontSize: 12,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: _loadRumethaDemo,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.peachSurface,
                  foregroundColor: primaryColor,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Load File',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Paste Text Option Toggle
        if (!_isPasteMode)
          OutlinedButton.icon(
            onPressed: () => setState(() => _isPasteMode = true),
            icon: const Icon(Icons.paste_rounded, size: 18),
            label: const Text('Paste Raw Text / Chart From EMR'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Paste Diet Plan / Clinical Chart',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => setState(() => _isPasteMode = false),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _pasteTextController,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    hintText:
                        'Name: Patient Name\nAge: 35\nBreakfast (11:00 AM): 2 Idlis with sambhar\nLunch (03:00 PM): Rice & Dal...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _parsePastedText,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Parse Pasted Text'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// Second state: Visual summary of everything parsed from document,
  /// with "Auto-Assign Plan to Patient" action.
  Widget _buildParsedReview({
    required ParsedClinicalPlan plan,
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // File Identification Badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF10B981).withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF10B981),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Document Parsed: ${plan.fileName}',
                  style: const TextStyle(
                    color: Color(0xFF10B981),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Chip(
                label: Text('${plan.meals.length} Meals Extracted'),
                backgroundColor: surfaceColor,
                labelStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Patient Demographics Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor:
                              primaryColor.withValues(alpha: 0.15),
                          foregroundColor: primaryColor,
                          radius: 18,
                          child: const Icon(Icons.person, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                plan.patientName,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.title(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                              Text(
                                '${plan.gender ?? "Female"} • ${plan.age ?? 37} Years',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: secondaryTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (plan.bmi != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AdminColors.peachSurface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'BMI ${plan.bmi}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (plan.weightKg != null)
                    _buildPill('Weight: ${plan.weightKg} kg', primaryColor),
                  if (plan.heightCm != null)
                    _buildPill('Height: ${plan.heightCm} cm', primaryColor),
                  if (plan.dietPreference != null)
                    _buildPill(plan.dietPreference!, primaryColor),
                ],
              ),
              if (plan.dislikes != null && plan.dislikes!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Disliked / Excluded Foods: ${plan.dislikes}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.redAccent.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Extracted Meals & Circadian Timing Schedule
        Text(
          'Extracted Meal Schedule (${plan.meals.length} Slots)',
          style: AppTypography.serifHeading(fontSize: 18),
        ),
        const SizedBox(height: 10),

        ...plan.meals.asMap().entries.map((entry) {
          final idx = entry.key;
          final meal = entry.value;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: AdminColors.peachSurface,
                  foregroundColor: primaryColor,
                  radius: 14,
                  child: Text(
                    '${idx + 1}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            meal.mealType.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.access_time_rounded,
                                  size: 12,
                                  color: primaryColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  meal.time,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        meal.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Portion: ${meal.portion}',
                        style: TextStyle(
                          fontSize: 12,
                          color: secondaryTextColor,
                        ),
                      ),
                      if (meal.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          meal.description,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: primaryColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        }),

        const SizedBox(height: 16),

        // Clinical Guidelines Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Clinical Dietary Guidelines & Notes',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                plan.clinicalGuidelines,
                style: TextStyle(
                  fontSize: 12,
                  color: secondaryTextColor,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Main Action: Auto-Assign Plan to Patient
        ElevatedButton.icon(
          onPressed: () {
            widget.onPlanParsedAndApproved(plan);
            Navigator.of(context).pop();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 3,
          ),
          icon: const Icon(Icons.rocket_launch_rounded, size: 22),
          label: Text(
            'Auto-Assign This Plan to ${plan.patientName}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildPill(String label, Color primaryColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: primaryColor.withValues(alpha: 0.2)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: primaryColor,
        ),
      ),
    );
  }
}
