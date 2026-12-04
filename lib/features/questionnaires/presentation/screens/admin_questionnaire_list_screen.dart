import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nourish/core/theme/app_colors.dart';
import 'package:nourish/core/theme/app_typography.dart';
import 'package:nourish/core/widgets/nourish_button.dart';
import 'package:nourish/core/widgets/nourish_card.dart';
import 'package:nourish/features/questionnaires/controllers/questionnaire_controller.dart';
import 'package:nourish/features/questionnaires/models/questionnaire_model.dart';

class AdminQuestionnaireListScreen extends ConsumerWidget {
  const AdminQuestionnaireListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templatesAsync = ref.watch(questionnairesStreamProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nutrition Questionnaires & Intake Forms',
                        style: AppTypography.serifHeading(fontSize: 28),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Design, configure, and publish versioned intake assessments for your patients.',
                        style: AppTypography.caption(fontSize: 15),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Create New Form'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () =>
                        context.push('/admin/questionnaire-editor'),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              templatesAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
                error: (err, _) => Text('Error: $err'),
                data: (templates) {
                  if (templates.isEmpty) {
                    return NourishCard(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          const Text('No questionnaire templates created yet.'),
                          const SizedBox(height: 16),
                          NourishButton(
                            text: 'Create First Questionnaire',
                            onPressed: () =>
                                context.push('/admin/questionnaire-editor'),
                          ),
                        ],
                      ),
                    );
                  }

                  return Column(
                    children: templates.map((tmpl) {
                      return NourishCard(
                        margin: const EdgeInsets.only(bottom: 18),
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  tmpl.title,
                                  style: AppTypography.title(fontSize: 20),
                                ),
                                Chip(
                                  label: Text(
                                    'Version ${tmpl.version} • ${tmpl.status.toUpperCase()}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  backgroundColor: AppColors.peachSurface,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              tmpl.description,
                              style: AppTypography.bodyText(fontSize: 15),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${tmpl.questions.length} configured questions (text, units, choice, dates, file uploads)',
                              style: AppTypography.caption(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              children: tmpl.questions.map((q) {
                                return Chip(
                                  label: Text(
                                    '${q.order}. ${q.label} [${q.type.displayName}]',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  backgroundColor: AppColors.card,
                                );
                              }).toList(),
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
    );
  }
}
