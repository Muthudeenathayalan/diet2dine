import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nourish/core/theme/app_colors.dart';
import 'package:nourish/core/theme/app_typography.dart';
import 'package:nourish/core/widgets/nourish_button.dart';
import 'package:nourish/core/widgets/nourish_card.dart';
import 'package:nourish/core/widgets/nourish_text_field.dart';
import 'package:nourish/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:nourish/features/auth/controllers/auth_controller.dart';
import 'package:nourish/features/help_requests/controllers/help_request_controller.dart';
import 'package:nourish/features/help_requests/models/help_request_model.dart';

class AdminRequestsScreen extends ConsumerStatefulWidget {
  const AdminRequestsScreen({super.key});

  @override
  ConsumerState<AdminRequestsScreen> createState() =>
      _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends ConsumerState<AdminRequestsScreen> {
  final Map<String, TextEditingController> _responseControllers = {};
  String _filter = 'open'; // 'open' or 'all'

  @override
  void dispose() {
    for (final c in _responseControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _getController(String id) {
    if (!_responseControllers.containsKey(id)) {
      _responseControllers[id] = TextEditingController();
    }
    return _responseControllers[id]!;
  }

  Future<void> _sendResponse(HelpRequestModel req) async {
    final adminUser = ref.read(currentUserModelProvider).value;
    if (adminUser == null) return;
    final controller = _getController(req.id);
    final responseText = controller.text.trim();

    if (responseText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your response before sending.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final ok = await ref
        .read(helpRequestControllerProvider.notifier)
        .reply(
          requestId: req.id,
          adminResponse: responseText,
          adminId: adminUser.uid,
        );

    if (mounted && ok) {
      controller.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Response delivered to patient.'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final allRequestsAsync = ref.watch(allRequestsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Patient Inquiries & Meal Change Requests',
                style: AppTypography.serifHeading(fontSize: 28),
              ),
              const SizedBox(height: 6),
              Text(
                'Direct dietary consultation requests, ingredient substitutions, and meal adjustments.',
                style: AppTypography.caption(fontSize: 15),
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Open Requests'),
                    selected: _filter == 'open',
                    selectedColor: AppColors.peachSurface,
                    onSelected: (val) => setState(() => _filter = 'open'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('All Requests (Including Resolved)'),
                    selected: _filter == 'all',
                    selectedColor: AppColors.peachSurface,
                    onSelected: (val) => setState(() => _filter = 'all'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              allRequestsAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
                error: (err, _) => Text('Error: $err'),
                data: (allReqs) {
                  final filtered = _filter == 'open'
                      ? allReqs.where((r) => r.status == 'open').toList()
                      : allReqs;

                  if (filtered.isEmpty) {
                    return const NourishCard(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'No patient requests found matching this filter.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: filtered.map((req) {
                      final isResolved = req.status == 'resolved';
                      final dateFormatted = req.createdAt != null
                          ? DateFormat(
                              'MMM d, yyyy • h:mm a',
                            ).format(req.createdAt!)
                          : '';

                      return NourishCard(
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: AppColors.peachSurface,
                                      foregroundColor: AppColors.primary,
                                      radius: 16,
                                      child: const Icon(Icons.person, size: 18),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      req.userName,
                                      style: AppTypography.title(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                Chip(
                                  label: Text(
                                    isResolved ? 'Resolved' : 'Needs Response',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: isResolved
                                          ? AppColors.primary
                                          : AppColors.textMain,
                                    ),
                                  ),
                                  backgroundColor: isResolved
                                      ? AppColors.peachSurface
                                      : const Color(0xFFFDECE9),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              req.subject,
                              style: AppTypography.serifHeading(fontSize: 20),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              req.message,
                              style: AppTypography.bodyText(fontSize: 16),
                            ),
                            if (req.mealName != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.peachSurface,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Linked Meal: ${req.mealName}',
                                  style: AppTypography.caption(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Text(
                              'Submitted $dateFormatted',
                              style: AppTypography.caption(fontSize: 13),
                            ),

                            const Divider(height: 28),

                            if (!isResolved && req.category == 'clinical_intake_review') ...[
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF16A34A).withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFF16A34A).withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.health_and_safety_rounded,
                                      color: Color(0xFF16A34A),
                                      size: 24,
                                    ),
                                    const SizedBox(width: 12),
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Mandatory Clinical Intake Awaiting Approval',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF16A34A),
                                            ),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            'Approve this intake to transition patient dashboard to State 2.',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    ElevatedButton.icon(
                                      onPressed: () async {
                                        final adminUser = ref.read(currentUserModelProvider).value;
                                        await ref
                                            .read(clinicalIntakeProvider.notifier)
                                            .approvePatientIntake(
                                              req.userId,
                                              adminName: adminUser?.displayName ?? 'Dr. Ananya Sharma, RD',
                                            );
                                        await ref
                                            .read(helpRequestControllerProvider.notifier)
                                            .reply(
                                              requestId: req.id,
                                              adminResponse:
                                                  'Your Clinical Health Intake has been reviewed and approved by Dr. Ananya Sharma! Your diet plan is being finalized.',
                                              adminId: adminUser?.uid ?? 'admin',
                                            );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('🎉 Approved! Patient dashboard updated to State 2.'),
                                              backgroundColor: Color(0xFF16A34A),
                                              behavior: SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      },
                                      icon: const Icon(Icons.check_circle_rounded, size: 16),
                                      label: const Text('Approve Intake'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF16A34A),
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            if (isResolved && req.adminResponse != null) ...[
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.peachSurface.withValues(
                                    alpha: 0.5,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Your Sent Clinical Response:',
                                      style: AppTypography.caption(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      req.adminResponse!,
                                      style: AppTypography.bodyText(
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ] else ...[
                              Text(
                                'Reply to Patient:',
                                style: AppTypography.title(fontSize: 16),
                              ),
                              const SizedBox(height: 8),
                              NourishTextField(
                                label: '',
                                hint:
                                    'Type your clinical recommendation or meal adjustment...',
                                controller: _getController(req.id),
                                minLines: 2,
                                maxLines: 4,
                              ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerRight,
                                child: NourishButton(
                                  text: 'Send Clinical Response & Resolve',
                                  height: 48,
                                  onPressed: () => _sendResponse(req),
                                ),
                              ),
                            ],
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
