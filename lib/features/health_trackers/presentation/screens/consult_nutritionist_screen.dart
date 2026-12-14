import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_button.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/core/widgets/nourish_text_field.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';
import 'package:diet2dine/features/health_trackers/controllers/health_tracker_controllers.dart';
import 'package:diet2dine/features/health_trackers/models/health_tracker_models.dart';
import 'package:diet2dine/features/health_trackers/repositories/health_tracker_repository.dart';

class ConsultNutritionistScreen extends ConsumerStatefulWidget {
  const ConsultNutritionistScreen({super.key});

  @override
  ConsumerState<ConsultNutritionistScreen> createState() =>
      _ConsultNutritionistScreenState();
}

class _ConsultNutritionistScreenState
    extends ConsumerState<ConsultNutritionistScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _ageController = TextEditingController();
  final _goalsController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String _selectedSlot = '10:00 AM - 10:45 AM';
  bool _isSubmitting = false;

  final List<String> _timeSlots = [
    '09:00 AM - 09:45 AM',
    '10:00 AM - 10:45 AM',
    '11:30 AM - 12:15 PM',
    '02:00 PM - 02:45 PM',
    '04:00 PM - 04:45 PM',
    '05:30 PM - 06:15 PM',
  ];

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserModelProvider).value;
    if (user != null) {
      _nameController.text = user.displayName;
      if (user.age != null) _ageController.text = user.age.toString();
      if (user.phone != null && user.phone!.trim().isNotEmpty) {
        _phoneController.text = user.phone!.trim();
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _ageController.dispose();
    _goalsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitBooking() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentUserModelProvider).value;
    if (user == null) return;

    setState(() => _isSubmitting = true);

    try {
      final booking = ConsultationBooking(
        id: '',
        userId: user.uid,
        patientName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        age: _ageController.text.trim(),
        healthGoals: _goalsController.text.trim(),
        medicalNotes: _notesController.text.trim(),
        preferredDate: DateFormat('yyyy-MM-dd').format(_selectedDate),
        preferredTimeSlot: _selectedSlot,
        status: 'Pending',
        createdAt: DateTime.now(),
      );

      await ref.read(healthTrackerRepositoryProvider).bookConsultation(booking);

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              'Consultation Requested!',
              style: AppTypography.title(
                fontSize: 20,
                color: AppColors.primary,
              ),
            ),
            content: Text(
              'Your details have been submitted to our clinical nutritionist team. We will review your health profile and confirm your slot on ${DateFormat('EEE, MMM d').format(_selectedDate)} at $_selectedSlot.',
              style: AppTypography.body(fontSize: 16),
            ),
            actions: [
              NourishButton(
                text: 'Back to Diet 2 Dine',
                onPressed: () {
                  Navigator.of(ctx).pop();
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/app/today');
                  }
                },
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to book: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(userConsultationsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Book a Call',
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
            // About Nutritionist Bio Card (Rumetha G.S.)
            NourishCard(
              backgroundColor: AppColors.peachSurface,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(
                          Icons.medical_services_outlined,
                          color: AppColors.primary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'About Nutritionist • Rumetha G.S.',
                              style: AppTypography.title(
                                fontSize: 17.5,
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              'Founder & Head Nutritionist • M.Sc. Food & Nutrition',
                              style: AppTypography.caption(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    "Hello! I'm Rumetha G.S., Founder & Head Nutritionist at Diet2Dine, with a Master's degree in Food and Nutrition and over 6+ years of experience.",
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Having worked with 3,000+ clients across diverse health backgrounds, I believe that good nutrition is not about starving yourself or following restrictive diets. It is about understanding your body, making informed food choices, and building sustainable habits that fit into your everyday lifestyle.\n\nMy approach focuses on personalized nutrition plans tailored to your health goals, food preferences, lifestyle, and medical requirements. Whether your goal is weight management, improving metabolic health, managing lifestyle-related conditions, or simply feeling healthier, I’m here to help you make lasting changes through practical, science-backed nutrition.\n\nAt Diet2Dine, we believe in nourishing your body, not depriving it.",
                    style: AppTypography.body(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ).copyWith(height: 1.5),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Let's make your journey towards better health sustainable, enjoyable, and achievable!",
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Form Section
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Step 1: Your Health Details',
                    style: AppTypography.serifHeading(fontSize: 20),
                  ),
                  const SizedBox(height: 12),

                  NourishTextField(
                    label: 'Full Name *',
                    hintText: 'Enter your full name',
                    controller: _nameController,
                    validator: (v) => v == null || v.isEmpty
                        ? 'Please enter your name'
                        : null,
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: NourishTextField(
                          label: 'Age *',
                          hintText: 'e.g. 58',
                          keyboardType: TextInputType.number,
                          controller: _ageController,
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Required' : null,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: NourishTextField(
                          label: 'Phone Number *',
                          hintText: 'e.g. +91 9876543210',
                          keyboardType: TextInputType.phone,
                          controller: _phoneController,
                          validator: (v) {
                            final trimmed = v?.trim() ?? '';
                            if (trimmed.isEmpty) {
                              return 'Phone number is required';
                            }
                            final digits =
                                trimmed.replaceAll(RegExp(r'\D'), '');
                            if (digits.length < 7) {
                              return 'Enter valid phone';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  NourishTextField(
                    label: 'Primary Health Goal *',
                    hintText:
                        'e.g., Weight management, blood sugar control, healthy digestion',
                    controller: _goalsController,
                    validator: (v) => v == null || v.isEmpty
                        ? 'Please describe your main goal'
                        : null,
                  ),
                  const SizedBox(height: 14),

                  NourishTextField(
                    label: 'Medical Notes & Dietary Restrictions (Optional)',
                    hintText:
                        'Allergies, medications, BP, thyroid, diabetes, or dietary preferences',
                    maxLines: 3,
                    controller: _notesController,
                  ),
                  const SizedBox(height: 24),

                  Text(
                    'Step 2: Preferred Consultation Slot',
                    style: AppTypography.serifHeading(fontSize: 20),
                  ),
                  const SizedBox(height: 12),

                  NourishCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Consultation Date',
                            style: AppTypography.title(fontSize: 16),
                          ),
                          subtitle: Text(
                            DateFormat(
                              'EEEE, MMMM d, yyyy',
                            ).format(_selectedDate),
                            style: AppTypography.caption(fontSize: 14),
                          ),
                          trailing: const Icon(
                            Icons.calendar_today,
                            color: AppColors.primary,
                          ),
                          onTap: () async {
                            final now = DateTime.now();
                            final today = DateTime(now.year, now.month, now.day);
                            final last = today.add(const Duration(days: 30));
                            final safeInitial = _selectedDate.isBefore(today)
                                ? today
                                : (_selectedDate.isAfter(last) ? last : _selectedDate);
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: safeInitial,
                              firstDate: today,
                              lastDate: last,
                            );
                            if (picked != null && mounted) {
                              setState(() => _selectedDate = picked);
                            }
                          },
                        ),
                        const Divider(),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedSlot,
                          decoration: const InputDecoration(
                            labelText: 'Preferred Time Window',
                            border: OutlineInputBorder(),
                          ),
                          items: _timeSlots
                              .map(
                                (s) =>
                                    DropdownMenuItem(value: s, child: Text(s)),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedSlot = v);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  NourishButton(
                    text: 'Book Now',
                    icon: Icons.check_circle_outline,
                    isLoading: _isSubmitting,
                    onPressed: _submitBooking,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Book a Call History Section
            bookingsAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, stack) => NourishCard(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Could not load booking history: $err',
                  style: AppTypography.caption(fontSize: 13),
                ),
              ),
              data: (bookings) {
                final pendingCount =
                    bookings.where((b) => b.status == 'Pending').length;
                final confirmedCount =
                    bookings.where((b) => b.status == 'Confirmed').length;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Book a Call History (${bookings.length})',
                            style: AppTypography.serifHeading(fontSize: 20),
                          ),
                        ),
                        if (bookings.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.selectedSurfaceLight,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$confirmedCount Confirmed • $pendingCount Pending',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (bookings.isEmpty)
                      NourishCard(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.history_rounded,
                              color: AppColors.primary,
                              size: 26,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No calls booked yet. Submit your preferred date and time slot above to schedule your first Nutritionist call.',
                                style: AppTypography.caption(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...bookings.map((b) {
                        final isConfirmed = b.status == 'Confirmed';
                        final createdStr = DateFormat('d MMM yyyy • h:mm a')
                            .format(b.createdAt);
                        return NourishCard(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                isConfirmed
                                    ? Icons.phone_in_talk_rounded
                                    : Icons.event_available,
                                color: isConfirmed
                                    ? const Color(0xFF15803D)
                                    : AppColors.primary,
                                size: 28,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isConfirmed
                                          ? 'Call Scheduled: ${b.preferredDate} at ${b.preferredTimeSlot}'
                                          : 'Requested: ${b.preferredDate} (${b.preferredTimeSlot})',
                                      style: AppTypography.title(fontSize: 15),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Requested on $createdStr • Status: ${b.status}${b.assignedDietitianName != null ? ' • Nutritionist: ${b.assignedDietitianName}' : ''}',
                                      style: AppTypography.caption(fontSize: 12.5),
                                    ),
                                    if (b.healthGoals.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          'Focus: ${b.healthGoals}',
                                          style: AppTypography.caption(
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    if (b.dietitianNotes != null &&
                                        b.dietitianNotes!.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          'Nutritionist Note: ${b.dietitianNotes!}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Chip(
                                label: Text(
                                  b.status,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isConfirmed
                                        ? const Color(0xFF15803D)
                                        : AppColors.textMain,
                                  ),
                                ),
                                backgroundColor: isConfirmed
                                    ? const Color(0xFFDCFCE7)
                                    : AppColors.peachSurface,
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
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
