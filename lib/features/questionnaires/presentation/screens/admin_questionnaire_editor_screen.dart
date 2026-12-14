import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:diet2dine/core/theme/admin_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_button.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/core/widgets/nourish_text_field.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/questionnaires/controllers/questionnaire_controller.dart';
import 'package:diet2dine/features/questionnaires/models/questionnaire_model.dart';

class AdminQuestionnaireEditorScreen extends ConsumerStatefulWidget {
  final String? existingTemplateId;

  const AdminQuestionnaireEditorScreen({super.key, this.existingTemplateId});

  @override
  ConsumerState<AdminQuestionnaireEditorScreen> createState() =>
      _AdminQuestionnaireEditorScreenState();
}

class _AdminQuestionnaireEditorScreenState
    extends ConsumerState<AdminQuestionnaireEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final List<QuestionItem> _questions = [];
  final int _version = 1;

  @override
  void initState() {
    super.initState();
    _initDefaultQuestions();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _initDefaultQuestions() {
    _titleController.text = 'Personalized Nutrition & Dietary Assessment';
    _descController.text =
        'Detailed intake covering allergies, preferences, usual meal schedules, and medical background.';
    _questions.addAll([
      const QuestionItem(
        id: 'q_age',
        type: QuestionType.number,
        label: 'What is your age?',
        unit: 'years',
        required: true,
        minValue: 18,
        maxValue: 120,
        order: 1,
      ),
      const QuestionItem(
        id: 'q_diet_pattern',
        type: QuestionType.singleChoice,
        label: 'Primary dietary lifestyle',
        required: true,
        options: [
          'Vegetarian',
          'Vegan',
          'Pescatarian',
          'Balanced Omnivore',
          'Low Sodium',
        ],
        order: 2,
      ),
      const QuestionItem(
        id: 'q_allergies',
        type: QuestionType.multiChoice,
        label: 'Allergies and food intolerances',
        required: false,
        options: [
          'None',
          'Dairy / Lactose',
          'Tree Nuts',
          'Peanuts',
          'Gluten',
          'Soy',
        ],
        order: 3,
      ),
      const QuestionItem(
        id: 'q_meal_times',
        type: QuestionType.longText,
        label: 'Usual meal and snack times',
        required: true,
        placeholder: 'e.g. Breakfast around 8:00 AM, light lunch at 1:00 PM',
        order: 4,
      ),
      const QuestionItem(
        id: 'q_medical_notes',
        type: QuestionType.longText,
        label: 'Health conditions and medications',
        required: false,
        placeholder: 'e.g. Mild hypertension, medication with breakfast',
        order: 5,
      ),
      const QuestionItem(
        id: 'q_report_upload',
        type: QuestionType.fileUpload,
        label: 'Recent health checkup or lab report (Optional)',
        required: false,
        order: 6,
      ),
    ]);
  }

  void _addQuestion() {
    setState(() {
      final nextOrder = _questions.length + 1;
      _questions.add(
        QuestionItem(
          id: 'q_${DateTime.now().millisecondsSinceEpoch}',
          type: QuestionType.shortText,
          label: 'New Question $nextOrder',
          required: true,
          order: nextOrder,
        ),
      );
    });
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;
    final adminUser = ref.read(currentUserModelProvider).value;
    if (adminUser == null) return;

    final templateId =
        widget.existingTemplateId ??
        'intake_${DateTime.now().millisecondsSinceEpoch}';
    final template = QuestionnaireTemplate(
      id: templateId,
      title: _titleController.text.trim(),
      description: _descController.text.trim(),
      version: _version,
      status: 'published',
      createdBy: adminUser.uid,
      createdAt: DateTime.now(),
      questions: _questions,
    );

    final ok = await ref
        .read(questionnaireControllerProvider.notifier)
        .saveTemplate(template);
    if (mounted && ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Questionnaire template published successfully!'),
          backgroundColor: AdminColors.primary,
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/care/questions');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminColors.background,
      appBar: AppBar(
        title: const Text('Questionnaire Editor'),
        actions: [
          ElevatedButton.icon(
            icon: const Icon(Icons.publish, size: 18),
            label: const Text('Publish Template'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: _publish,
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NourishCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Questionnaire Information',
                          style: AppTypography.serifHeading(fontSize: 22),
                        ),
                        const SizedBox(height: 16),
                        NourishTextField(
                          label: 'Form Title',
                          controller: _titleController,
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Required title'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        NourishTextField(
                          label: 'Description & Guidance for Patients',
                          controller: _descController,
                          minLines: 2,
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Questions (${_questions.length})',
                        style: AppTypography.serifHeading(fontSize: 22),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.add, color: AdminColors.primary),
                        label: const Text('Add Question'),
                        onPressed: _addQuestion,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  ..._questions.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final q = entry.value;

                    return NourishCard(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: AdminColors.peachSurface,
                                child: Text(
                                  '${idx + 1}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  key: ValueKey(q.id),
                                  initialValue: q.label,
                                  decoration: const InputDecoration(
                                    labelText: 'Question Label',
                                  ),
                                  style: AppTypography.bodyText(fontSize: 16),
                                  onChanged: (val) {
                                    _questions[idx] = QuestionItem(
                                      id: q.id,
                                      type: q.type,
                                      label: val,
                                      unit: q.unit,
                                      required: q.required,
                                      options: q.options,
                                      placeholder: q.placeholder,
                                      minValue: q.minValue,
                                      maxValue: q.maxValue,
                                      order: q.order,
                                    );
                                  },
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AdminColors.error,
                                ),
                                tooltip: 'Remove question',
                                onPressed: () {
                                  setState(() => _questions.removeAt(idx));
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<QuestionType>(
                                  initialValue: q.type,
                                  decoration: const InputDecoration(
                                    labelText: 'Question Type',
                                  ),
                                  items: QuestionType.values.map((type) {
                                    return DropdownMenuItem(
                                      value: type,
                                      child: Text(type.displayName),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() {
                                        _questions[idx] = QuestionItem(
                                          id: q.id,
                                          type: val,
                                          label: q.label,
                                          unit: q.unit,
                                          required: q.required,
                                          options: q.options,
                                          placeholder: q.placeholder,
                                          minValue: q.minValue,
                                          maxValue: q.maxValue,
                                          order: q.order,
                                        );
                                      });
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 14),
                              Checkbox(
                                value: q.required,
                                activeColor: AdminColors.primary,
                                onChanged: (val) {
                                  setState(() {
                                    _questions[idx] = QuestionItem(
                                      id: q.id,
                                      type: q.type,
                                      label: q.label,
                                      unit: q.unit,
                                      required: val ?? false,
                                      options: q.options,
                                      placeholder: q.placeholder,
                                      minValue: q.minValue,
                                      maxValue: q.maxValue,
                                      order: q.order,
                                    );
                                  });
                                },
                              ),
                              const Text('Required'),
                            ],
                          ),
                          if (q.type == QuestionType.number) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              initialValue: q.unit,
                              decoration: const InputDecoration(
                                labelText: 'Unit (e.g. kg, cm, years)',
                              ),
                              onChanged: (val) {
                                _questions[idx] = QuestionItem(
                                  id: q.id,
                                  type: q.type,
                                  label: q.label,
                                  unit: val,
                                  required: q.required,
                                  options: q.options,
                                  placeholder: q.placeholder,
                                  minValue: q.minValue,
                                  maxValue: q.maxValue,
                                  order: q.order,
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 24),
                  NourishButton(
                    text: 'Publish Questionnaire Template',
                    onPressed: _publish,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
