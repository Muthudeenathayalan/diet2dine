import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nourish/core/theme/admin_colors.dart';
import 'package:nourish/core/theme/app_typography.dart';
import 'package:nourish/core/widgets/nourish_button.dart';
import 'package:nourish/core/widgets/nourish_card.dart';
import 'package:nourish/core/widgets/nourish_text_field.dart';
import 'package:nourish/features/auth/controllers/auth_controller.dart';
import 'package:nourish/features/auth/models/user_model.dart';
import 'package:nourish/features/health_trackers/models/health_tracker_models.dart';
import 'package:nourish/features/health_trackers/repositories/health_tracker_repository.dart';
import 'package:nourish/features/help_requests/controllers/help_request_controller.dart';
import 'package:nourish/features/help_requests/models/help_request_model.dart';
import 'package:nourish/features/questionnaires/controllers/clinical_intake_controller.dart';
import 'package:nourish/features/questionnaires/controllers/questionnaire_controller.dart';
import 'package:nourish/features/questionnaires/models/submission_model.dart';
import 'package:nourish/features/admin_dashboard/repositories/admin_portal_repository.dart';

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
  final Set<String> _busyBookingIds = {};
  String _section = 'messages'; // 'messages' | 'consultations' | 'intakes'
  String _messageFilter = 'open'; // 'open' | 'unread' | 'all'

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
    if (adminUser == null) return;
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

    final ok = await ref.read(helpRequestControllerProvider.notifier).reply(
          requestId: req.id,
          adminResponse: responseText,
          adminId: adminUser.uid,
        );

    if (mounted && ok) {
      controller.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Response delivered & notification queued for patient.'),
          backgroundColor: AdminColors.primary,
        ),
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
    final pendingIntakeCount = (pendingSubsAsync.value?.length ?? 0) +
        patients
            .where((p) => !p.hasActivePlan && p.status == 'submitted')
            .length;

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
          children: [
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
            ChoiceChip(
              label: const Text('All Requests'),
              selected: _messageFilter == 'all',
              selectedColor: AdminColors.peachSurface,
              onSelected: (_) => setState(() => _messageFilter = 'all'),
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

            return Column(
              children: filtered.map((req) {
                final isResolved = req.status == 'resolved';
                final dateFormatted = req.createdAt != null
                    ? DateFormat('MMM d, yyyy • h:mm a').format(req.createdAt!)
                    : '';

                return NourishCard(
                  margin: const EdgeInsets.only(bottom: 18),
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                backgroundColor: AdminColors.peachSurface,
                                foregroundColor: AdminColors.primary,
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
                              if (req.unreadByAdmin) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AdminColors.primary,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'UNREAD',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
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
                                      .read(helpRequestRepositoryProvider)
                                      .markReadByAdmin(req.id),
                                  icon: const Icon(
                                    Icons.mark_email_read_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Mark Read'),
                                ),
                              Chip(
                                label: Text(
                                  isResolved ? 'Resolved' : 'Needs Response',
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
                            color: AdminColors.peachSurface,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Linked Meal: ${req.mealName}',
                            style: AppTypography.caption(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AdminColors.primary,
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
                      if (!isResolved &&
                          req.category == 'clinical_intake_review') ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF16A34A).withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF16A34A)
                                  .withValues(alpha: 0.3),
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
                                child: Text(
                                  'Clinical Health Intake awaiting approval.',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF16A34A),
                                  ),
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  final staffName =
                                      staff?.displayName ?? 'Your Dietitian';
                                  await ref
                                      .read(clinicalIntakeProvider.notifier)
                                      .approvePatientIntake(
                                        req.userId,
                                        adminName: staffName,
                                      );
                                  await ref
                                      .read(
                                        helpRequestControllerProvider.notifier,
                                      )
                                      .reply(
                                        requestId: req.id,
                                        adminResponse:
                                            'Your Clinical Health Intake has been reviewed and approved by $staffName! Your personalized plan is being prepared.',
                                        adminId: staff?.uid ?? 'staff',
                                      );
                                },
                                icon: const Icon(
                                  Icons.check_circle_rounded,
                                  size: 16,
                                ),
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
                      if (isResolved && req.adminResponse != null)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color:
                                AdminColors.peachSurface.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AdminColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sent Clinical Response:',
                                style: AppTypography.caption(
                                  fontWeight: FontWeight.bold,
                                  color: AdminColors.primary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                req.adminResponse!,
                                style: AppTypography.bodyText(fontSize: 15),
                              ),
                            ],
                          ),
                        )
                      else ...[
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
            String selectedDate = b.preferredDate;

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
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: DateTime.tryParse(selectedDate) ??
                                  DateTime.now().add(const Duration(days: 1)),
                              firstDate: DateTime.now(),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 60)),
                            );
                            if (picked != null) {
                              setCardState(() {
                                selectedDate =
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
                    await ref
                        .read(clinicalIntakeProvider.notifier)
                        .approvePatientIntake(
                          p.uid,
                          adminName: staff?.displayName ?? 'Assigned Dietitian',
                        );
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
                Row(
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
                    const SizedBox(width: 8),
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
