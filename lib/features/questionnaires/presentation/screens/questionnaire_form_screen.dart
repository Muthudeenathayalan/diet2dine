import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_button.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/core/widgets/nourish_empty_state.dart';
import 'package:diet2dine/core/widgets/nourish_text_field.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';
import 'package:diet2dine/features/questionnaires/controllers/questionnaire_controller.dart';
import 'package:diet2dine/features/questionnaires/models/questionnaire_model.dart';
import 'package:diet2dine/features/questionnaires/models/submission_model.dart';

class QuestionnaireFormScreen extends ConsumerStatefulWidget {
  final String questionnaireId;

  const QuestionnaireFormScreen({super.key, required this.questionnaireId});

  @override
  ConsumerState<QuestionnaireFormScreen> createState() =>
      _QuestionnaireFormScreenState();
}

class _QuestionnaireFormScreenState
    extends ConsumerState<QuestionnaireFormScreen> {
  int _currentStep = 0;
  bool _isReviewStep = false;
  bool _isSubmitted = false;
  final Map<String, dynamic> _answers = {};
  QuestionnaireTemplate? _template;
  bool _loadingTemplate = true;

  @override
  void initState() {
    super.initState();
    _loadQuestionnaire();
  }

  Future<void> _loadQuestionnaire() async {
    final repo = ref.read(questionnaireRepositoryProvider);
    final t = await repo.getQuestionnaire(widget.questionnaireId);
    if (mounted) {
      setState(() {
        _template = t;
        _loadingTemplate = false;
      });
    }
  }

  void _onAnswerChanged(String questionId, dynamic value) {
    setState(() {
      _answers[questionId] = value;
    });
  }

  bool _validateStep(QuestionItem question) {
    if (!question.required) return true;
    final ans = _answers[question.id];
    if (ans == null) return false;
    if (ans is String && ans.trim().isEmpty) return false;
    if (ans is List && ans.isEmpty) return false;
    if (question.type == QuestionType.number) {
      final numVal = num.tryParse(ans.toString());
      if (numVal == null) {
        return false;
      }
      if (question.minValue != null && numVal < question.minValue!) {
        return false;
      }
      if (question.maxValue != null && numVal > question.maxValue!) {
        return false;
      }
    }
    return true;
  }

  Future<void> _saveDraft() async {
    final user = ref.read(currentUserModelProvider).value;
    if (user == null || _template == null) return;

    final submissionId = 'sub_${user.uid}_${_template!.id}';
    final responses = <String, QuestionResponse>{};

    for (final q in _template!.questions) {
      if (_answers.containsKey(q.id)) {
        responses[q.id] = QuestionResponse(
          label: q.label,
          value: _answers[q.id],
        );
      }
    }

    final submission = QuestionnaireSubmission(
      id: submissionId,
      questionnaireId: _template!.id,
      questionnaireVersion: _template!.version,
      userId: user.uid,
      userName: user.displayName,
      status: 'draft',
      responses: responses,
      updatedAt: DateTime.now(),
    );

    final ok = await ref
        .read(questionnaireControllerProvider.notifier)
        .saveDraft(submission);
    if (mounted && ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your draft has been saved. You can continue anytime.'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  Future<void> _submitFinal() async {
    final user = ref.read(currentUserModelProvider).value;
    if (user == null || _template == null) return;

    final submissionId = 'sub_${user.uid}_${_template!.id}';
    final responses = <String, QuestionResponse>{};

    for (final q in _template!.questions) {
      responses[q.id] = QuestionResponse(
        label: q.label,
        value: _answers[q.id] ?? (q.type == QuestionType.multiChoice ? [] : ''),
      );
    }

    final submission = QuestionnaireSubmission(
      id: submissionId,
      questionnaireId: _template!.id,
      questionnaireVersion: _template!.version,
      userId: user.uid,
      userName: user.displayName,
      status: 'submitted',
      responses: responses,
      submittedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final ok = await ref
        .read(questionnaireControllerProvider.notifier)
        .submitResponse(submission);

    if (mounted && ok) {
      setState(() => _isSubmitted = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingTemplate) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_template == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Intake Questionnaire')),
        body: const NourishEmptyState(
          title: 'Questionnaire Not Found',
          message:
              'The requested questionnaire could not be located. Please contact your dietitian.',
        ),
      );
    }

    if (_isSubmitted) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: NourishCard(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: const BoxDecoration(
                          color: AppColors.peachSurface,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_circle_outline,
                          color: AppColors.primary,
                          size: 44,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Thank You!',
                        style: AppTypography.serifHeading(fontSize: 28),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Your nutrition intake has been safely submitted to your dietitian for clinical review. Your personalized meal plan will be ready soon.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyText(fontSize: 17),
                      ),
                      const SizedBox(height: 32),
                      NourishButton(
                        text: 'Return to Today',
                        onPressed: () => context.go('/today'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final questions = _template!.questions;
    final totalSteps = questions.length;
    if (totalSteps == 0) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: Text(_template!.title)),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No questions are configured in this questionnaire yet.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    final safeStep = _currentStep.clamp(0, totalSteps - 1);
    final pctComplete = (((safeStep + 1) / totalSteps) * 100).round().clamp(0, 100);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_template!.title),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.save_outlined, size: 20),
            label: const Text('Save Draft'),
            onPressed: _saveDraft,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Progress header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          _isReviewStep
                              ? 'Review & Confirmation'
                              : 'Step ${safeStep + 1} of $totalSteps',
                          style: AppTypography.title(
                            fontSize: 16,
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        _isReviewStep
                            ? '100% complete'
                            : '$pctComplete% complete',
                        style: AppTypography.caption(fontSize: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: _isReviewStep ? 1.0 : (safeStep + 1) / totalSteps,
                      backgroundColor: AppColors.border,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (_isReviewStep) ...[
                    _buildReviewStep(questions),
                  ] else ...[
                    _buildQuestionStep(questions[safeStep]),
                  ],
                  const SizedBox(height: 28),

                  // Navigation buttons
                  Row(
                    children: [
                      if (_currentStep > 0 || _isReviewStep) ...[
                        Expanded(
                          child: NourishButton(
                            text: 'Back',
                            type: NourishButtonType.secondary,
                            onPressed: () {
                              setState(() {
                                if (_isReviewStep) {
                                  _isReviewStep = false;
                                } else if (_currentStep > 0) {
                                  _currentStep--;
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 14),
                      ],
                      Expanded(
                        child: NourishButton(
                          text: _isReviewStep
                              ? 'Submit to Dietitian'
                              : (_currentStep == totalSteps - 1
                                    ? 'Review Answers'
                                    : 'Next Step'),
                          onPressed: () {
                            if (_isReviewStep) {
                              _submitFinal();
                            } else {
                              final currentQ = questions[_currentStep];
                              if (!_validateStep(currentQ)) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      currentQ.required
                                          ? 'Please answer this required question to proceed.'
                                          : 'Please check your input formatting.',
                                    ),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                                return;
                              }
                              if (_currentStep == totalSteps - 1) {
                                setState(() => _isReviewStep = true);
                              } else {
                                setState(() => _currentStep++);
                              }
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionStep(QuestionItem q) {
    return NourishCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  q.label,
                  style: AppTypography.serifHeading(
                    fontSize: 22,
                    color: AppColors.textMain,
                  ),
                ),
              ),
              if (q.required)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.peachSurface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Required',
                    style: AppTypography.caption(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          if (q.placeholder != null) ...[
            const SizedBox(height: 8),
            Text(q.placeholder!, style: AppTypography.caption(fontSize: 15)),
          ],
          const SizedBox(height: 20),
          _buildInputForType(q),
        ],
      ),
    );
  }

  Widget _buildInputForType(QuestionItem q) {
    switch (q.type) {
      case QuestionType.shortText:
        return NourishTextField(
          label: 'Your answer',
          initialValue: _answers[q.id]?.toString(),
          onChanged: (val) => _onAnswerChanged(q.id, val),
        );

      case QuestionType.longText:
        return NourishTextField(
          label: 'Your answer',
          initialValue: _answers[q.id]?.toString(),
          minLines: 3,
          maxLines: 5,
          onChanged: (val) => _onAnswerChanged(q.id, val),
        );

      case QuestionType.number:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NourishTextField(
              label: q.unit != null ? 'Number (${q.unit})' : 'Number',
              initialValue: _answers[q.id]?.toString(),
              keyboardType: TextInputType.number,
              hint: q.unit != null ? 'e.g. 70 ${q.unit}' : 'e.g. 70',
              onChanged: (val) => _onAnswerChanged(q.id, val),
            ),
            if (q.minValue != null || q.maxValue != null) ...[
              const SizedBox(height: 6),
              Text(
                'Allowed range: ${q.minValue ?? 0} to ${q.maxValue ?? "any"} ${q.unit ?? ""}',
                style: AppTypography.caption(fontSize: 13),
              ),
            ],
          ],
        );

      case QuestionType.singleChoice:
        final currentSelection = _answers[q.id];
        return Column(
          children: q.options.map((opt) {
            final isSelected = currentSelection == opt;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.peachSurface : AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                  width: isSelected ? 2.0 : 1.0,
                ),
              ),
              child: ListTile(
                title: Text(
                  opt,
                  style: AppTypography.bodyText(
                    fontSize: 17,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
                leading: Icon(
                  isSelected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                  size: 24,
                ),
                onTap: () => _onAnswerChanged(q.id, opt),
              ),
            );
          }).toList(),
        );

      case QuestionType.multiChoice:
        final currentList = List<String>.from(_answers[q.id] as List? ?? []);
        return Column(
          children: q.options.map((opt) {
            final isChecked = currentList.contains(opt);
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: isChecked ? AppColors.peachSurface : AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isChecked ? AppColors.primary : AppColors.border,
                  width: isChecked ? 2.0 : 1.0,
                ),
              ),
              child: CheckboxListTile(
                title: Text(
                  opt,
                  style: AppTypography.bodyText(
                    fontSize: 17,
                    fontWeight: isChecked ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
                value: isChecked,
                activeColor: AppColors.primary,
                onChanged: (bool? checked) {
                  final nextList = List<String>.from(currentList);
                  if (checked == true) {
                    if (opt == 'None') {
                      nextList.clear();
                      nextList.add('None');
                    } else {
                      nextList.remove('None');
                      nextList.add(opt);
                    }
                  } else {
                    nextList.remove(opt);
                  }
                  _onAnswerChanged(q.id, nextList);
                },
              ),
            );
          }).toList(),
        );

      case QuestionType.date:
        final currentDate = _answers[q.id];
        return OutlinedButton.icon(
          icon: const Icon(Icons.calendar_today, color: AppColors.primary),
          label: Text(
            currentDate != null ? 'Selected: $currentDate' : 'Pick a Date',
            style: AppTypography.bodyText(fontSize: 17),
          ),
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: DateTime.now(),
              firstDate: DateTime(1920),
              lastDate: DateTime.now(),
            );
            if (picked != null && mounted) {
              _onAnswerChanged(q.id, DateFormat('yyyy-MM-dd').format(picked));
            }
          },
        );

      case QuestionType.fileUpload:
        final uploaded = _answers[q.id];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.upload_file, color: AppColors.primary),
              label: Text(
                uploaded != null
                    ? 'File Attached: $uploaded'
                    : 'Upload Medical Report (Optional)',
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyText(fontSize: 16),
              ),
              onPressed: () async {
                final user = ref.read(currentUserModelProvider).value;
                if (user == null) return;
                final picked = await FilePicker.pickFile(
                  type: FileType.custom,
                  allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
                );
                if (picked == null) return;
                try {
                  final bytes = await picked.readAsBytes();
                  final safeName =
                      '${DateTime.now().millisecondsSinceEpoch}_${picked.name}';
                  final url = await ref
                      .read(questionnaireRepositoryProvider)
                      .uploadReportFile(
                        userId: user.uid,
                        fileName: safeName,
                        bytes: bytes,
                      );
                  await ref
                      .read(healthTrackerRepositoryProvider)
                      .createMedicalReport(
                        MedicalReportItem(
                          id: '',
                          userId: user.uid,
                          title: q.label,
                          category: 'Intake Upload',
                          fileName: picked.name,
                          fileUrl: url,
                          storagePath: 'users/${user.uid}/reports/$safeName',
                          uploadedBy: user.uid,
                          status: 'Submitted',
                          createdAt: DateTime.now(),
                        ),
                      );
                  if (!mounted) return;
                  _onAnswerChanged(q.id, url);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Uploaded ${picked.name} securely.'),
                      backgroundColor: AppColors.primary,
                    ),
                  );
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Upload failed: $e')),
                    );
                  }
                }
              },
            ),
            if (uploaded != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.check, color: AppColors.primary, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Attached: $uploaded',
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
    }
  }

  Widget _buildReviewStep(List<QuestionItem> questions) {
    return NourishCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Review Your Responses',
            style: AppTypography.serifHeading(fontSize: 24),
          ),
          const SizedBox(height: 8),
          Text(
            'Please double check your details before sending them to your dietitian.',
            style: AppTypography.caption(fontSize: 15),
          ),
          const Divider(height: 32),
          ...questions.map((q) {
            final val = _answers[q.id];
            String displayVal = 'Not answered';
            if (val != null) {
              if (val is List) {
                displayVal = val.isEmpty ? 'None' : val.join(', ');
              } else {
                displayVal = val.toString();
              }
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    q.label,
                    style: AppTypography.title(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayVal,
                    style: AppTypography.bodyText(
                      fontSize: 17,
                      color: val != null
                          ? AppColors.textMain
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
