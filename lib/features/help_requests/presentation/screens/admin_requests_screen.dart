import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:diet2dine/core/theme/admin_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_button.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/core/widgets/nourish_text_field.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';
import 'package:diet2dine/features/help_requests/controllers/help_request_controller.dart';
import 'package:diet2dine/features/help_requests/models/help_request_model.dart';
import 'package:diet2dine/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:diet2dine/features/questionnaires/controllers/questionnaire_controller.dart';
import 'package:diet2dine/features/questionnaires/models/submission_model.dart';
import 'package:diet2dine/features/admin_dashboard/repositories/admin_portal_repository.dart';

class AdminRequestsScreen extends ConsumerStatefulWidget {
  const AdminRequestsScreen({super.key});

  @override
  ConsumerState<AdminRequestsScreen> createState() =>
      _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends ConsumerState<AdminRequestsScreen> {
  final Map<String, TextEditingController> _responseControllers = {};
  final Map<String, TextEditingController> _bookingNoteControllers = {};
  final Map<String, TextEditingController> _bookingTimeControllers = {};
  final Map<String, String> _selectedBookingDates = {};
  final Set<String> _busyBookingIds = {};
  final Set<String> _busyRequestIds = {};
  final Set<String> _markedReadRequestIds = {};
  String? _selectedRequestId;
  String _section = 'messages'; // 'messages' | 'consultations' | 'intakes'
  String _messageFilter = 'all'; // 'open' | 'unread' | 'all'

  @override
  void dispose() {
    for (final c in _responseControllers.values) {
      c.dispose();
    }
    for (final c in _bookingNoteControllers.values) {
      c.dispose();
    }
    for (final c in _bookingTimeControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _getBookingNoteController(String id, String initial) {
    return _bookingNoteControllers.putIfAbsent(
      id,
      () => TextEditingController(text: initial),
    );
  }

  TextEditingController _getBookingTimeController(String id, String initial) {
    return _bookingTimeControllers.putIfAbsent(
      id,
      () => TextEditingController(text: initial),
    );
  }

  TextEditingController _getController(String id) {
    return _responseControllers.putIfAbsent(id, TextEditingController.new);
  }

  Future<void> _sendResponse(HelpRequestModel req) async {
    final adminUser = ref.read(currentUserModelProvider).value;
    if (adminUser == null || _busyRequestIds.contains(req.id)) return;
    final controller = _getController(req.id);
    final responseText = controller.text.trim();

    if (responseText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your response before sending.'),
          backgroundColor: AdminColors.error,
        ),
      );
      return;
    }

    setState(() => _busyRequestIds.add(req.id));
    try {
      final ok = await ref.read(helpRequestControllerProvider.notifier).reply(
            requestId: req.id,
            adminResponse: responseText,
            adminId: adminUser.uid,
            adminName: adminUser.displayName,
          );

      if (mounted && ok) {
        controller.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reply sent & delivered to patient.'),
            backgroundColor: AdminColors.primary,
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to deliver reply. Please retry.'),
            backgroundColor: AdminColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyRequestIds.remove(req.id));
    }
  }

  void _selectRequestConversation(HelpRequestModel req) {
    setState(() => _selectedRequestId = req.id);
    if (req.unreadByAdmin && !_markedReadRequestIds.contains(req.id)) {
      _markedReadRequestIds.add(req.id);
      Future.microtask(
        () => ref
            .read(helpRequestControllerProvider.notifier)
            .markReadByAdmin(req.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final allRequestsAsync = ref.watch(allRequestsProvider);
    final bookingsAsync = ref.watch(scopedConsultationsProvider);
    final pendingSubsAsync = ref.watch(pendingSubmissionsProvider);
    final patients = ref.watch(allPatientsProvider).value ?? const <UserModel>[];
    final staff = ref.watch(currentUserModelProvider).value;

    final unreadCount =
        allRequestsAsync.value?.where((r) => r.unreadByAdmin).length ?? 0;
    final pendingConsultCount = bookingsAsync.value
            ?.where((b) => b.status.toLowerCase() == 'pending')
            .length ??
        0;
    final pendingSubUids =
        (pendingSubsAsync.value ?? const []).map((s) => s.userId).toSet();
    final extraPatientPending = patients
        .where(
          (p) =>
              !pendingSubUids.contains(p.uid) &&
              (p.hasPendingApproval ||
                  (!p.hasActivePlan && p.status == 'submitted')),
        )
        .length;
    final pendingIntakeCount = pendingSubUids.length + extraPatientPending;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AdminColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AdminColors.border),
                ),
                child: Row(
                  children: [
                    if (MediaQuery.of(context).size.width >= 600) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/admin_care_desk.jpg',
                          width: 72,
                          height: 58,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(width: 14),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Care Communications, Consultations & Intake Reviews',
                            style: AppTypography.serifHeading(fontSize: 24),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Manage unread patient messages, appointment slots, and clinical intake questionnaire reviews.',
                            style: AppTypography.caption(fontSize: 13.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Section Switcher
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ChoiceChip(
                    label: Text(
                      unreadCount > 0
                          ? 'Messages & Help ($unreadCount unread)'
                          : 'Messages & Help',
                    ),
                    selected: _section == 'messages',
                    selectedColor: AdminColors.peachSurface,
                    onSelected: (_) => setState(() => _section = 'messages'),
                  ),
                  ChoiceChip(
                    label: Text(
                      pendingConsultCount > 0
                          ? 'Consultations ($pendingConsultCount pending)'
                          : 'Consultations',
                    ),
                    selected: _section == 'consultations',
                    selectedColor: AdminColors.peachSurface,
                    onSelected: (_) =>
                        setState(() => _section = 'consultations'),
                  ),
                  ChoiceChip(
                    label: Text(
                      pendingIntakeCount > 0
                          ? 'Intake Reviews ($pendingIntakeCount pending)'
                          : 'Intake Reviews',
                    ),
                    selected: _section == 'intakes',
                    selectedColor: AdminColors.peachSurface,
                    onSelected: (_) => setState(() => _section = 'intakes'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (_section == 'messages')
                _buildMessagesSection(context, allRequestsAsync, patients, staff)
              else if (_section == 'consultations')
                _buildConsultationsSection(context, bookingsAsync, patients, staff)
              else
                _buildIntakeReviewsSection(
                  context,
                  pendingSubsAsync: pendingSubsAsync,
                  patients: patients,
                  staff: staff,
                ),
            ],
          ),
        ),
      ),
    );
  }

  UserModel? _findPatient(List<UserModel> patients, String userId) {
    for (final p in patients) {
      if (p.uid == userId) return p;
    }
    return null;
  }

  Widget _buildRequesterDetailsBanner({
    required String userId,
    required String fallbackName,
    required String fallbackEmail,
    required List<UserModel> patients,
  }) {
    final p = _findPatient(patients, userId);
    final name = (p?.displayName.isNotEmpty == true)
        ? p!.displayName
        : (fallbackName.isNotEmpty ? fallbackName : 'Patient');
    final email = (p?.email.isNotEmpty == true) ? p!.email : fallbackEmail;
    final phone = p?.phone;
    final ci = p?.clinicalIntake ?? const <String, dynamic>{};
    final age = p?.age ?? (ci['age'] as num?)?.toInt();
    final gender = ci['gender']?.toString();
    final heightCm = (ci['heightCm'] as num?)?.toDouble();
    final weightKg = (ci['weightKg'] as num?)?.toDouble();
    final goal = ci['primaryGoal']?.toString();
    final diet = ci['dietPreference']?.toString();

    final basicParts = <String>[
      if (phone != null && phone.trim().isNotEmpty) 'Phone: $phone',
      if (age != null && age > 0) 'Age: $age',
      if (gender != null && gender.isNotEmpty && gender != 'Not specified')
        gender,
      if (heightCm != null && heightCm > 0 && weightKg != null && weightKg > 0)
        '${heightCm.toStringAsFixed(0)} cm / ${weightKg.toStringAsFixed(1)} kg',
      if (diet != null && diet.isNotEmpty) 'Diet: $diet',
      if (goal != null && goal.isNotEmpty) 'Goal: $goal',
    ];

    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AdminColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.person_outline_rounded,
                      size: 15, color: AdminColors.primaryDeep),
                  const SizedBox(width: 4),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AdminColors.text,
                    ),
                  ),
                ],
              ),
              if (email.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.email_outlined,
                        size: 14, color: AdminColors.primaryDeep),
                    const SizedBox(width: 4),
                    Text(
                      email,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AdminColors.secondaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (basicParts.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              basicParts.join(' • '),
              style: const TextStyle(
                fontSize: 12,
                color: AdminColors.secondaryText,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMessagesSection(
    BuildContext context,
    AsyncValue<List<HelpRequestModel>> allRequestsAsync,
    List<UserModel> patients,
    UserModel? staff,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('All Conversations'),
              selected: _messageFilter == 'all',
              selectedColor: AdminColors.peachSurface,
              onSelected: (_) => setState(() => _messageFilter = 'all'),
            ),
            ChoiceChip(
              label: const Text('Open'),
              selected: _messageFilter == 'open',
              selectedColor: AdminColors.peachSurface,
              onSelected: (_) => setState(() => _messageFilter = 'open'),
            ),
            ChoiceChip(
              label: const Text('Unread Only'),
              selected: _messageFilter == 'unread',
              selectedColor: AdminColors.peachSurface,
              onSelected: (_) => setState(() => _messageFilter = 'unread'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        allRequestsAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(color: AdminColors.primary),
            ),
          ),
          error: (err, _) => Text('Error: $err'),
          data: (allReqs) {
            final filtered = switch (_messageFilter) {
              'open' => allReqs.where((r) => r.status == 'open').toList(),
              'unread' => allReqs.where((r) => r.unreadByAdmin).toList(),
              _ => allReqs,
            };

            if (filtered.isEmpty) {
              return const NourishCard(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: Text(
                    'No patient inquiries match this filter.',
                    style: TextStyle(color: AdminColors.textSecondary),
                  ),
                ),
              );
            }

            final selected = filtered
                    .where((r) => r.id == _selectedRequestId)
                    .firstOrNull ??
                filtered.first;

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 860;
                final listPanel = _buildConversationListPanel(
                  filtered: filtered,
                  selectedId: selected.id,
                  patients: patients,
                );
                final threadPanel = _buildConversationThreadPanel(
                  req: selected,
                  patients: patients,
                  staff: staff,
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 340, child: listPanel),
                      const SizedBox(width: 16),
                      Expanded(child: threadPanel),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    listPanel,
                    const SizedBox(height: 16),
                    threadPanel,
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildConversationListPanel({
    required List<HelpRequestModel> filtered,
    required String selectedId,
    required List<UserModel> patients,
  }) {
    return NourishCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              'Patient Conversations (${filtered.length})',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: AdminColors.textMain,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...filtered.map((req) {
            final isSelected = req.id == selectedId;
            final patient = patients.where((u) => u.uid == req.userId).firstOrNull;
            final displayName =
                (patient?.displayName.trim().isNotEmpty ?? false)
                    ? patient!.displayName
                    : req.userName;
            final preview = req.latestPreviewText;
            final timeStr = DateFormat('MMM d, h:mm a').format(req.latestActivityAt);

            return InkWell(
              onTap: () => _selectRequestConversation(req),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AdminColors.primary.withValues(alpha: 0.08)
                      : AdminColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? AdminColors.primary
                        : (req.unreadByAdmin
                              ? AdminColors.amber
                              : AdminColors.borderLight),
                    width: isSelected ? 1.5 : 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: isSelected
                              ? AdminColors.primary
                              : AdminColors.peachSurface,
                          foregroundColor: isSelected
                              ? Colors.white
                              : AdminColors.primary,
                          child: Text(
                            displayName.isNotEmpty
                                ? displayName[0].toUpperCase()
                                : 'P',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AdminColors.textMain,
                            ),
                          ),
                        ),
                        if (req.unreadByAdmin)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AdminColors.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'UNREAD',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      req.subject,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.primaryDeep,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AdminColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          timeStr,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AdminColors.textSecondary,
                          ),
                        ),
                        Text(
                          req.status == 'resolved' ? 'Answered' : 'Open',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: req.status == 'resolved'
                                ? AdminColors.success
                                : const Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildConversationThreadPanel({
    required HelpRequestModel req,
    required List<UserModel> patients,
    required UserModel? staff,
  }) {
    final isResolved = req.status == 'resolved';
    final isBusy = _busyRequestIds.contains(req.id);
    final thread = req.effectiveThread;

    return NourishCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    req.subject,
                    style: AppTypography.serifHeading(fontSize: 20),
                  ),
                  if (req.mealName != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Linked Meal: ${req.mealName}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AdminColors.primary,
                      ),
                    ),
                  ],
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (req.unreadByAdmin)
                    TextButton.icon(
                      onPressed: () => ref
                          .read(helpRequestControllerProvider.notifier)
                          .markReadByAdmin(req.id),
                      icon: const Icon(Icons.mark_email_read_outlined, size: 16),
                      label: const Text('Mark Read'),
                    ),
                  Chip(
                    label: Text(
                      isResolved ? 'Answered' : 'Open • Needs Response',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isResolved
                            ? AdminColors.primary
                            : AdminColors.textMain,
                      ),
                    ),
                    backgroundColor: isResolved
                        ? AdminColors.peachSurface
                        : const Color(0xFFFDECE9),
                  ),
                ],
              ),
            ],
          ),
          _buildRequesterDetailsBanner(
            userId: req.userId,
            fallbackName: req.userName,
            fallbackEmail: req.userEmail,
            patients: patients,
          ),
          if (!isResolved && req.category == 'clinical_intake_review')
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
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
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Clinical Health Intake awaiting approval.',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final staffName =
                          staff?.displayName ?? 'Your Nutritionist';
                      await ref
                          .read(clinicalIntakeProvider.notifier)
                          .approvePatientIntake(
                            req.userId,
                            adminName: staffName,
                          );
                      await ref
                          .read(helpRequestControllerProvider.notifier)
                          .reply(
                            requestId: req.id,
                            adminResponse:
                                'Your Clinical Health Intake has been reviewed and approved by $staffName! Your personalized plan is being prepared.',
                            adminId: staff?.uid ?? 'staff',
                            adminName: staffName,
                          );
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
          const Divider(height: 22),
          // Complete Conversation History
          if (thread.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No messages in this thread yet.',
                style: TextStyle(color: AdminColors.textSecondary),
              ),
            )
          else
            ...thread.map((m) {
              final isAdminMsg = m.isAdmin;
              final timeText = m.sentAt != null
                  ? DateFormat('MMM d, yyyy • h:mm a').format(m.sentAt!)
                  : '';
              return Align(
                alignment:
                    isAdminMsg ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 560),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isAdminMsg
                        ? AdminColors.primary.withValues(alpha: 0.1)
                        : AdminColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isAdminMsg
                          ? AdminColors.primary.withValues(alpha: 0.35)
                          : AdminColors.borderLight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isAdminMsg
                                ? Icons.medical_services_rounded
                                : Icons.person_outline_rounded,
                            size: 14,
                            color: isAdminMsg
                                ? AdminColors.primary
                                : AdminColors.textSecondary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            isAdminMsg
                                ? '${m.senderName} (Care Team)'
                                : '${m.senderName} (Patient)',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: isAdminMsg
                                  ? AdminColors.primaryDeep
                                  : AdminColors.textMain,
                            ),
                          ),
                          if (timeText.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Text(
                              timeText,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AdminColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        m.text,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: AdminColors.textMain,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          const Divider(height: 24),
          Text(
            'Send Reply to Patient',
            style: AppTypography.title(fontSize: 15),
          ),
          const SizedBox(height: 8),
          NourishTextField(
            label: '',
            hint: 'Type a direct reply or clinical recommendation...',
            controller: _getController(req.id),
            minLines: 2,
            maxLines: 4,
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: NourishButton(
              text: isBusy ? 'Sending...' : 'Send Reply',
              height: 44,
              onPressed: isBusy ? null : () => _sendResponse(req),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsultationsSection(
    BuildContext context,
    AsyncValue<List<ConsultationBooking>> bookingsAsync,
    List<UserModel> patients,
    UserModel? staff,
  ) {
    return bookingsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(color: AdminColors.primary),
        ),
      ),
      error: (e, _) => Text('Error loading consultations: $e'),
      data: (bookings) {
        if (bookings.isEmpty) {
          return const NourishCard(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text(
                'No consultation requests booked yet.',
                style: TextStyle(color: AdminColors.textSecondary),
              ),
            ),
          );
        }

        return Column(
          children: bookings.map((b) {
            final noteCtrl = _getBookingNoteController(b.id, b.dietitianNotes ?? '');
            final timeCtrl = _getBookingTimeController(b.id, b.preferredTimeSlot);
            final isBusy = _busyBookingIds.contains(b.id);
            final selectedDate = _selectedBookingDates[b.id] ?? b.preferredDate;

            return StatefulBuilder(
              builder: (ctx, setCardState) => NourishCard(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Book a Call Request • ${b.patientName}',
                            style: AppTypography.title(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(
                            b.status,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: b.status == 'Confirmed'
                                  ? const Color(0xFF15803D)
                                  : AdminColors.primary,
                            ),
                          ),
                          backgroundColor: b.status == 'Confirmed'
                              ? const Color(0xFFDCFCE7)
                              : AdminColors.peachSurface,
                        ),
                      ],
                    ),
                    _buildRequesterDetailsBanner(
                      userId: b.userId,
                      fallbackName: b.patientName,
                      fallbackEmail: '',
                      patients: patients,
                    ),
                    Text(
                      'Requested Slot: ${b.preferredDate} • ${b.preferredTimeSlot} | Phone: ${b.phone}',
                      style: AppTypography.caption(fontSize: 13),
                    ),
                    if (b.healthGoals.isNotEmpty)
                      Text(
                        'Goals: ${b.healthGoals}',
                        style: AppTypography.caption(fontSize: 13),
                      ),
                    if (b.medicalNotes.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Medical Notes: ${b.medicalNotes}',
                        style: AppTypography.bodyText(fontSize: 14),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text('Date: $selectedDate'),
                          onPressed: () async {
                            final now = DateTime.now();
                            final today = DateTime(now.year, now.month, now.day);
                            final last = today.add(const Duration(days: 60));
                            final parsed = DateTime.tryParse(selectedDate) ??
                                today.add(const Duration(days: 1));
                            final safeInitial = parsed.isBefore(today)
                                ? today
                                : (parsed.isAfter(last) ? last : parsed);
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: safeInitial,
                              firstDate: today,
                              lastDate: last,
                            );
                            if (picked != null && mounted) {
                              setState(() {
                                _selectedBookingDates[b.id] =
                                    DateFormat('yyyy-MM-dd').format(picked);
                              });
                            }
                          },
                        ),
                        SizedBox(
                          width: 240,
                          child: TextField(
                            controller: timeCtrl,
                            decoration: InputDecoration(
                              labelText: 'Admin Assigned Call Time',
                              isDense: true,
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.access_time_rounded,
                                    size: 18),
                                onPressed: () async {
                                  final picked = await showTimePicker(
                                    context: ctx,
                                    initialTime:
                                        const TimeOfDay(hour: 11, minute: 0),
                                  );
                                  if (picked != null && ctx.mounted) {
                                    timeCtrl.text = picked.format(ctx);
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: TextField(
                            controller: noteCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Call Instructions / Link',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.schedule_send_rounded, size: 16),
                          label: Text(isBusy ? 'Saving...' : 'Assign Timing & Confirm'),
                          onPressed: isBusy
                              ? null
                              : () async {
                                  setState(() => _busyBookingIds.add(b.id));
                                  try {
                                    final assignedSlot =
                                        timeCtrl.text.trim().isNotEmpty
                                            ? timeCtrl.text.trim()
                                            : b.preferredTimeSlot;
                                    await ref
                                        .read(healthTrackerRepositoryProvider)
                                        .updateConsultationBooking(
                                          bookingId: b.id,
                                          userId: b.userId,
                                          preferredDate: selectedDate,
                                          preferredTimeSlot: assignedSlot,
                                          status: 'Confirmed',
                                          dietitianNotes: noteCtrl.text.trim(),
                                          staffUid: staff?.uid,
                                          staffName: staff?.displayName,
                                        );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Confirmed call for ${b.patientName} at $assignedSlot ($selectedDate).',
                                          ),
                                          backgroundColor: AdminColors.primary,
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Failed to update consultation: $e',
                                          ),
                                          backgroundColor: AdminColors.error,
                                        ),
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() => _busyBookingIds.remove(b.id));
                                    }
                                  }
                                },
                        ),
                        OutlinedButton(
                          onPressed: isBusy
                              ? null
                              : () async {
                                  setState(() => _busyBookingIds.add(b.id));
                                  try {
                                    await ref
                                        .read(healthTrackerRepositoryProvider)
                                        .updateConsultationBooking(
                                          bookingId: b.id,
                                          userId: b.userId,
                                          status: 'Completed',
                                          dietitianNotes: noteCtrl.text.trim(),
                                          staffUid: staff?.uid,
                                          staffName: staff?.displayName,
                                        );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Marked ${b.patientName} consultation completed.',
                                          ),
                                          backgroundColor: AdminColors.primary,
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Failed to complete consultation: $e',
                                          ),
                                          backgroundColor: AdminColors.error,
                                        ),
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() => _busyBookingIds.remove(b.id));
                                    }
                                  }
                                },
                          child: const Text('Complete'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildIntakeReviewsSection(
    BuildContext context, {
    required AsyncValue<List<QuestionnaireSubmission>> pendingSubsAsync,
    required List<UserModel> patients,
    required UserModel? staff,
  }) {
    final pendingPatients = patients
        .where((p) => p.hasPendingApproval || (!p.hasActivePlan && p.status == 'submitted'))
        .toList();
    final submissions = pendingSubsAsync.value ?? const <QuestionnaireSubmission>[];

    if (pendingPatients.isEmpty && submissions.isEmpty) {
      return const NourishCard(
        padding: EdgeInsets.all(32),
        child: Center(
          child: Text(
            'All clinical intakes and questionnaires are up to date.',
            style: TextStyle(color: AdminColors.textSecondary),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...pendingPatients.map(
          (p) => NourishCard(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildRequesterDetailsBanner(
                        userId: p.uid,
                        fallbackName: p.displayName,
                        fallbackEmail: p.email,
                        patients: patients,
                      ),
                      Text(
                        'Status: ${p.status}',
                        style: AppTypography.caption(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final staffName =
                        staff?.displayName ?? 'Assigned Nutritionist';
                    await ref
                        .read(clinicalIntakeProvider.notifier)
                        .approvePatientIntake(
                          p.uid,
                          adminName: staffName,
                        );
                    final openIntakeReqs =
                        (ref.read(allRequestsProvider).value ?? const <HelpRequestModel>[])
                            .where(
                              (r) =>
                                  r.userId == p.uid &&
                                  r.category == 'clinical_intake_review' &&
                                  r.status == 'open',
                            )
                            .toList();
                    for (final req in openIntakeReqs) {
                      await ref
                          .read(helpRequestControllerProvider.notifier)
                          .reply(
                            requestId: req.id,
                            adminResponse:
                                'Your Clinical Health Intake has been reviewed and approved by $staffName! Your personalized plan is being prepared.',
                            adminId: staff?.uid ?? 'staff',
                            adminName: staffName,
                          );
                    }
                  },
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Approve Clinical Intake'),
                ),
              ],
            ),
          ),
        ),
        ...submissions.map(
          (sub) => NourishCard(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildRequesterDetailsBanner(
                  userId: sub.userId,
                  fallbackName: sub.userName ?? sub.userId,
                  fallbackEmail: '',
                  patients: patients,
                ),
                Text(
                  'Questionnaire Submission • ${sub.userName ?? sub.userId}',
                  style: AppTypography.title(fontSize: 15),
                ),
                const SizedBox(height: 6),
                ...sub.responses.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      '${e.value.label}: ${e.value.value}',
                      style: AppTypography.caption(fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed: () => ref
                          .read(questionnaireControllerProvider.notifier)
                          .review(
                            submissionId: sub.id,
                            userId: sub.userId,
                            adminId: staff?.uid ?? 'staff',
                            status: 'reviewed',
                          ),
                      child: const Text('Mark Reviewed'),
                    ),
                    OutlinedButton(
                      onPressed: () => ref
                          .read(questionnaireControllerProvider.notifier)
                          .review(
                            submissionId: sub.id,
                            userId: sub.userId,
                            adminId: staff?.uid ?? 'staff',
                            status: 'needs-information',
                            clarificationRequest:
                                'Please update or attach lab reports for complete clinical evaluation.',
                          ),
                      child: const Text('Request Clarification'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
