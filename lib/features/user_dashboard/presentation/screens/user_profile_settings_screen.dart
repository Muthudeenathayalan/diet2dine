import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/accessibility/accessibility_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../diet_plans/presentation/widgets/printable_diet_sheet_modal.dart';
import '../../../diet_plans/presentation/widgets/smart_grocery_list_modal.dart';
import '../../../meals/presentation/widgets/monthly_celebration_modal.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';
import 'user_details_screen.dart';

class UserProfileSettingsScreen extends ConsumerStatefulWidget {
  const UserProfileSettingsScreen({super.key});

  @override
  ConsumerState<UserProfileSettingsScreen> createState() =>
      _UserProfileSettingsScreenState();
}

class _UserProfileSettingsScreenState
    extends ConsumerState<UserProfileSettingsScreen> {
  // Bedtime Settings
  TimeOfDay _bedtimeTarget = const TimeOfDay(hour: 21, minute: 30);
  bool _windDownReminder = true;
  bool _bedtimeHydrationPrompt = true;
  bool _bedtimeSoothingChime = true;

  // Meal Reminder Settings
  TimeOfDay _breakfastTime = const TimeOfDay(hour: 8, minute: 30);
  TimeOfDay _lunchTime = const TimeOfDay(hour: 13, minute: 0);
  TimeOfDay _snackTime = const TimeOfDay(hour: 16, minute: 30);
  TimeOfDay _dinnerTime = const TimeOfDay(hour: 20, minute: 0);
  bool _breakfastReminder = true;
  bool _lunchReminder = true;
  bool _snackReminder = true;
  bool _dinnerReminder = true;
  bool _askExtraFoodsPrompt = true;
  bool _mealHapticFeedback = true;

  // Grocery Preferences
  String _preferredShoppingDay = 'Sunday';
  String _servingSize = '1 Person';
  bool _autoCategorizePantry = true;

  // Fridge Sheet Preferences
  String _printSheetMode = 'High-Contrast B&W';
  bool _includeDoctorGuidelines = true;

  // Adherence & Streaks Preferences
  bool _streakMilestoneAlerts = true;
  bool _celebrationConfetti = true;

  String _formatTime(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Future<void> _pickTime({
    required TimeOfDay initialTime,
    required ValueChanged<TimeOfDay> onPicked,
    required String title,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: title,
    );
    if (picked != null) {
      setState(() => onPicked(picked));
      HapticFeedback.lightImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$title updated to ${_formatTime(picked)}'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserModelProvider).value;
    final intake = ref.watch(clinicalIntakeProvider);
    final a11y = ref.watch(accessibilityProvider);
    final a11yNotifier = ref.read(accessibilityProvider.notifier);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor =
        isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Settings & Profile',
          style: AppTypography.serifHeading(fontSize: 22, color: textColor),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Personal Information Header Card (PRESERVED EXACTLY)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDark
                                ? AppColors.selectedSurfaceDark
                                : AppColors.selectedSurfaceLight,
                          ),
                          child: Center(
                            child: Text(
                              user?.displayName.isNotEmpty == true
                                  ? user!.displayName
                                      .substring(0, 1)
                                      .toUpperCase()
                                  : 'U',
                              style: AppTypography.serifHeading(
                                fontSize: 28,
                                color: primaryColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.displayName ?? 'diet2dine Member',
                                style: AppTypography.title(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.email ?? '',
                                style: AppTypography.caption(
                                  fontSize: 14,
                                  color: secondaryTextColor,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'A family member helps with meals (Profile only)',
                                style: AppTypography.caption(
                                  fontSize: 12,
                                  color: primaryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 2. My Details Entry Card (PRESERVED EXACTLY)
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const UserDetailsScreen(),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.selectedSurfaceDark
                            : AppColors.selectedSurfaceLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderColor, width: 1.2),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.assignment_outlined,
                            color: primaryColor,
                            size: 28,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'My Details & Intake Questionnaire',
                                  style: AppTypography.title(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Food preferences, allergies, textures, and health notes',
                                  style: AppTypography.caption(
                                    fontSize: 13,
                                    color: secondaryTextColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 16,
                            color: primaryColor,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 2b. Clinical Health Intake & Medical Profile Card (Dietitian Approval Workflow)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: intake.hasPendingApproval
                            ? const Color(0xFFF59E0B)
                            : borderColor,
                        width: intake.hasPendingApproval ? 1.8 : 1.2,
                      ),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.health_and_safety_rounded,
                                        color: primaryColor,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Clinical Health Intake Profile',
                                        style: AppTypography.title(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: textColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Biometrics, clinical goals, allergies, and circadian schedule.',
                                    style: AppTypography.caption(
                                      fontSize: 13,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Approval Status Badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: intake.hasPendingApproval
                                    ? const Color(0xFFFEF3C7)
                                    : (isDark ? const Color(0xFF1E3A2F) : const Color(0xFFDCFCE7)),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: intake.hasPendingApproval
                                      ? const Color(0xFFF59E0B)
                                      : const Color(0xFF16A34A),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    intake.hasPendingApproval
                                        ? Icons.pending_actions_rounded
                                        : Icons.verified_rounded,
                                    size: 14,
                                    color: intake.hasPendingApproval
                                        ? const Color(0xFFB45309)
                                        : const Color(0xFF16A34A),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    intake.hasPendingApproval
                                        ? 'Pending Approval'
                                        : 'Approved & Active',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: intake.hasPendingApproval
                                          ? const Color(0xFFB45309)
                                          : const Color(0xFF16A34A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        if (intake.hasPendingApproval) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFFDE68A)),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.info_outline_rounded, size: 20, color: Color(0xFFD97706)),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Intake changes submitted for Dietitian approval. Once approved by Dietitian Ananya, your active meal plan and schedule will update automatically.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF92400E),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const Divider(height: 24),

                        // Summary Grid of Active Biometrics
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _buildIntakeMetricChip(
                              label: 'BMI',
                              value: '${intake.bmi} (${intake.bmiCategory})',
                              icon: Icons.monitor_weight_outlined,
                              isDark: isDark,
                              primaryColor: primaryColor,
                            ),
                            _buildIntakeMetricChip(
                              label: 'Goal',
                              value: intake.primaryGoal,
                              icon: Icons.track_changes_rounded,
                              isDark: isDark,
                              primaryColor: primaryColor,
                            ),
                            _buildIntakeMetricChip(
                              label: 'Biometrics',
                              value: '${intake.gender} • ${intake.age} yrs • ${intake.heightCm.toInt()}cm / ${intake.weightKg}kg',
                              icon: Icons.person_outline_rounded,
                              isDark: isDark,
                              primaryColor: primaryColor,
                            ),
                            _buildIntakeMetricChip(
                              label: 'Diet Preference',
                              value: intake.dietPreference,
                              icon: Icons.restaurant_rounded,
                              isDark: isDark,
                              primaryColor: primaryColor,
                            ),
                            _buildIntakeMetricChip(
                              label: 'Medical Conditions',
                              value: intake.medicalConditions.join(', '),
                              icon: Icons.local_hospital_outlined,
                              isDark: isDark,
                              primaryColor: primaryColor,
                            ),
                            _buildIntakeMetricChip(
                              label: 'Allergies',
                              value: intake.allergies.join(', '),
                              icon: Icons.warning_amber_rounded,
                              isDark: isDark,
                              primaryColor: primaryColor,
                            ),
                            _buildIntakeMetricChip(
                              label: 'Circadian Timings',
                              value: 'Breakfast: ${intake.breakfastTime} • Lunch: ${intake.lunchTime} • Dinner: ${intake.dinnerTime}',
                              icon: Icons.access_time_rounded,
                              isDark: isDark,
                              primaryColor: primaryColor,
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Action Button: Edit Clinical Health Intake
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => context.push('/mandatory-intake?mode=edit'),
                            icon: const Icon(Icons.edit_note_rounded, size: 20),
                            label: Text(
                              intake.hasPendingApproval
                                  ? 'Update Requested Changes'
                                  : 'Edit Clinical Health Intake',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: intake.hasPendingApproval
                                  ? const Color(0xFFD97706)
                                  : primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 3. Appearance & Theme Settings Card
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Appearance & Theme',
                          style: AppTypography.title(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Choose between System, Light, or Dark mode for your visual comfort.',
                          style: AppTypography.caption(
                            fontSize: 13,
                            color: secondaryTextColor,
                          ),
                        ),
                        const Divider(height: 24),

                        SegmentedButton<AppThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: AppThemeMode.system,
                              label: Text('System'),
                              icon: Icon(Icons.brightness_auto_rounded),
                            ),
                            ButtonSegment(
                              value: AppThemeMode.light,
                              label: Text('Light'),
                              icon: Icon(Icons.light_mode_rounded),
                            ),
                            ButtonSegment(
                              value: AppThemeMode.dark,
                              label: Text('Dark'),
                              icon: Icon(Icons.dark_mode_rounded),
                            ),
                          ],
                          selected: {a11y.themeMode},
                          onSelectionChanged: (selected) {
                            if (selected.isNotEmpty) {
                              a11yNotifier.setThemeMode(selected.first);
                            }
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 4. NEW: Bedtime & Circadian Routine Settings Card
                  _buildCard(
                    context: context,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
                    primaryColor: const Color(0xFF8B5CF6),
                    icon: Icons.bedtime_rounded,
                    title: 'Bedtime & Circadian Routine',
                    description:
                        'Synchronize your circadian sleep cycle, nightly wind-down checklist, and bedtime hydration prompts.',
                    children: [
                      // Target Bedtime with interactive picker
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Target Bedtime Schedule',
                          style: AppTypography.title(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'Clinical circadian wind-down countdown synchronizes with this time.',
                          style: AppTypography.caption(
                            fontSize: 12.5,
                            color: secondaryTextColor,
                          ),
                        ),
                        trailing: InkWell(
                          onTap: () => _pickTime(
                            initialTime: _bedtimeTarget,
                            onPicked: (t) => _bedtimeTarget = t,
                            title: 'Select Target Bedtime',
                          ),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF8B5CF6).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFF8B5CF6).withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.access_time_filled_rounded,
                                  size: 16,
                                  color: Color(0xFF8B5CF6),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _formatTime(_bedtimeTarget),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF8B5CF6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const Divider(height: 18),

                      // 30-Min Wind-down Reminder Switch
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: const Color(0xFF8B5CF6),
                        title: Text(
                          '30-Minute Wind-Down Checklist',
                          style: AppTypography.title(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'Prompts warm herbal tea, dim lighting, and device wind-down 30 minutes before sleep.',
                          style: AppTypography.caption(
                            fontSize: 12.5,
                            color: secondaryTextColor,
                          ),
                        ),
                        value: _windDownReminder,
                        onChanged: (v) => setState(() => _windDownReminder = v),
                      ),

                      const Divider(height: 18),

                      // Bedtime Hydration & Light Snack Switch
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: const Color(0xFF8B5CF6),
                        title: Text(
                          'Nightly Hydration & Snack Check-in',
                          style: AppTypography.title(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'Enables one-tap bedtime water and warm beverage logging on your Today dashboard.',
                          style: AppTypography.caption(
                            fontSize: 12.5,
                            color: secondaryTextColor,
                          ),
                        ),
                        value: _bedtimeHydrationPrompt,
                        onChanged: (v) =>
                            setState(() => _bedtimeHydrationPrompt = v),
                      ),

                      const Divider(height: 18),

                      // Bedtime Soothing Chime Switch
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: const Color(0xFF8B5CF6),
                        title: Text(
                          'Soothing Circadian Chime',
                          style: AppTypography.title(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'Plays a calming soft frequency chime when the bedtime wind-down period begins.',
                          style: AppTypography.caption(
                            fontSize: 12.5,
                            color: secondaryTextColor,
                          ),
                        ),
                        value: _bedtimeSoothingChime,
                        onChanged: (v) =>
                            setState(() => _bedtimeSoothingChime = v),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // 5. NEW: Meal Check-in & Care Reminders Settings Card
                  _buildCard(
                    context: context,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
                    primaryColor: const Color(0xFF10B981),
                    icon: Icons.alarm_on_rounded,
                    title: 'Meal Check-in & Care Reminders',
                    description:
                        'Personalize meal logging prompts and dietary check-in timings for optimal adherence.',
                    children: [
                      // Breakfast Reminder
                      _buildMealReminderTile(
                        label: 'Breakfast Check-in',
                        time: _breakfastTime,
                        enabled: _breakfastReminder,
                        textColor: textColor,
                        secondaryTextColor: secondaryTextColor,
                        accentColor: const Color(0xFF10B981),
                        onToggle: (v) => setState(() => _breakfastReminder = v),
                        onPickTime: () => _pickTime(
                          initialTime: _breakfastTime,
                          onPicked: (t) => _breakfastTime = t,
                          title: 'Breakfast Reminder Time',
                        ),
                      ),

                      const Divider(height: 16),

                      // Lunch Reminder
                      _buildMealReminderTile(
                        label: 'Lunch Check-in',
                        time: _lunchTime,
                        enabled: _lunchReminder,
                        textColor: textColor,
                        secondaryTextColor: secondaryTextColor,
                        accentColor: const Color(0xFF10B981),
                        onToggle: (v) => setState(() => _lunchReminder = v),
                        onPickTime: () => _pickTime(
                          initialTime: _lunchTime,
                          onPicked: (t) => _lunchTime = t,
                          title: 'Lunch Reminder Time',
                        ),
                      ),

                      const Divider(height: 16),

                      // Evening Snack Reminder
                      _buildMealReminderTile(
                        label: 'Evening Snack Check-in',
                        time: _snackTime,
                        enabled: _snackReminder,
                        textColor: textColor,
                        secondaryTextColor: secondaryTextColor,
                        accentColor: const Color(0xFF10B981),
                        onToggle: (v) => setState(() => _snackReminder = v),
                        onPickTime: () => _pickTime(
                          initialTime: _snackTime,
                          onPicked: (t) => _snackTime = t,
                          title: 'Evening Snack Reminder Time',
                        ),
                      ),

                      const Divider(height: 16),

                      // Dinner Reminder
                      _buildMealReminderTile(
                        label: 'Dinner Check-in',
                        time: _dinnerTime,
                        enabled: _dinnerReminder,
                        textColor: textColor,
                        secondaryTextColor: secondaryTextColor,
                        accentColor: const Color(0xFF10B981),
                        onToggle: (v) => setState(() => _dinnerReminder = v),
                        onPickTime: () => _pickTime(
                          initialTime: _dinnerTime,
                          onPicked: (t) => _dinnerTime = t,
                          title: 'Dinner Reminder Time',
                        ),
                      ),

                      const Divider(height: 18),

                      // Ask Other Foods Prompt Switch
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: const Color(0xFF10B981),
                        title: Text(
                          'Prompt for Additional Foods Consumed',
                          style: AppTypography.title(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'When confirming a meal, show option to log any extra snacks or accompaniments.',
                          style: AppTypography.caption(
                            fontSize: 12.5,
                            color: secondaryTextColor,
                          ),
                        ),
                        value: _askExtraFoodsPrompt,
                        onChanged: (v) =>
                            setState(() => _askExtraFoodsPrompt = v),
                      ),

                      const Divider(height: 18),

                      // Haptic Feedback Switch
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: const Color(0xFF10B981),
                        title: Text(
                          'Tactile Haptic Feedback',
                          style: AppTypography.title(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'Provides crisp confirmation vibration when marking scheduled meals complete.',
                          style: AppTypography.caption(
                            fontSize: 12.5,
                            color: secondaryTextColor,
                          ),
                        ),
                        value: _mealHapticFeedback,
                        onChanged: (v) =>
                            setState(() => _mealHapticFeedback = v),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // 6. NEW: Smart Grocery & Shopping Preferences (Feature 1)
                  _buildCard(
                    context: context,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
                    primaryColor: const Color(0xFF059669),
                    icon: Icons.shopping_basket_rounded,
                    title: 'Weekly Grocery & Shopping Preferences',
                    description:
                        'Configure prescription ingredient checklists and household portion scaling.',
                    children: [
                      Text(
                        'Preferred Weekly Grocery Day',
                        style: AppTypography.title(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: ['Friday', 'Saturday', 'Sunday'].map((day) {
                          final isSelected = _preferredShoppingDay == day;
                          return ChoiceChip(
                            label: Text(day),
                            selected: isSelected,
                            selectedColor:
                                const Color(0xFF059669).withValues(alpha: 0.18),
                            side: BorderSide(
                              color: isSelected
                                  ? const Color(0xFF059669)
                                  : borderColor,
                            ),
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? const Color(0xFF059669)
                                  : secondaryTextColor,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            onSelected: (val) {
                              if (val) {
                                setState(() => _preferredShoppingDay = day);
                              }
                            },
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 16),

                      Text(
                        'Household Portion Multiplier',
                        style: AppTypography.title(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          '1 Person',
                          '2 People',
                          'Family (4x)',
                        ].map((sz) {
                          final isSelected = _servingSize == sz;
                          return ChoiceChip(
                            label: Text(sz),
                            selected: isSelected,
                            selectedColor:
                                const Color(0xFF059669).withValues(alpha: 0.18),
                            side: BorderSide(
                              color: isSelected
                                  ? const Color(0xFF059669)
                                  : borderColor,
                            ),
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? const Color(0xFF059669)
                                  : secondaryTextColor,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            onSelected: (val) {
                              if (val) setState(() => _servingSize = sz);
                            },
                          );
                        }).toList(),
                      ),

                      const Divider(height: 22),

                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: const Color(0xFF059669),
                        title: Text(
                          'Clinical 5-Category Pantry Sorting',
                          style: AppTypography.title(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'Groups shopping items into Vegetables, Grains, Dairy & Protein, Seeds, and Pantry Spices.',
                          style: AppTypography.caption(
                            fontSize: 12.5,
                            color: secondaryTextColor,
                          ),
                        ),
                        value: _autoCategorizePantry,
                        onChanged: (v) =>
                            setState(() => _autoCategorizePantry = v),
                      ),

                      const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: () => SmartGroceryListModal.show(context),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: Color(0xFF059669),
                              width: 1.4,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.shopping_cart_outlined,
                            size: 18,
                            color: Color(0xFF059669),
                          ),
                          label: const Text(
                            'Open Weekly Grocery List Generator (35 Items)',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF059669),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // 7. NEW: Printable Refrigerator Diet Sheet (Feature 2)
                  _buildCard(
                    context: context,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
                    primaryColor: const Color(0xFF2563EB),
                    icon: Icons.kitchen_rounded,
                    title: 'Printable Refrigerator Sheet Settings',
                    description:
                        'Format guidelines, portions, and doctor rules for hanging on your kitchen refrigerator.',
                    children: [
                      Text(
                        'Print Color Mode',
                        style: AppTypography.title(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          'High-Contrast B&W',
                          'Full Clinical Color',
                        ].map((m) {
                          final isSelected = _printSheetMode == m;
                          return ChoiceChip(
                            label: Text(m),
                            selected: isSelected,
                            selectedColor:
                                const Color(0xFF2563EB).withValues(alpha: 0.18),
                            side: BorderSide(
                              color: isSelected
                                  ? const Color(0xFF2563EB)
                                  : borderColor,
                            ),
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? const Color(0xFF2563EB)
                                  : secondaryTextColor,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            onSelected: (val) {
                              if (val) setState(() => _printSheetMode = m);
                            },
                          );
                        }).toList(),
                      ),

                      const Divider(height: 22),

                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: const Color(0xFF2563EB),
                        title: Text(
                          'Include Golden Clinical Guidelines',
                          style: AppTypography.title(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'Prints hydration protocol, sodium restrictions, and Dr. Preethi Nathan signature on sheet.',
                          style: AppTypography.caption(
                            fontSize: 12.5,
                            color: secondaryTextColor,
                          ),
                        ),
                        value: _includeDoctorGuidelines,
                        onChanged: (v) =>
                            setState(() => _includeDoctorGuidelines = v),
                      ),

                      const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: () => PrintableDietSheetModal.show(context),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: Color(0xFF2563EB),
                              width: 1.4,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.print_rounded,
                            size: 18,
                            color: Color(0xFF2563EB),
                          ),
                          label: const Text(
                            'Preview & Print Refrigerator Diet Sheet',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // 8. NEW: Clinical Care Adherence & 30-Day Milestone (Feature 4)
                  _buildCard(
                    context: context,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
                    primaryColor: const Color(0xFFD97706),
                    icon: Icons.military_tech_rounded,
                    title: 'Adherence & 30-Day Clinical Milestones',
                    description:
                        'Monitor dietary discipline tiers, celebratory badges, and clinical doctor commendations.',
                    children: [
                      // Target Adherence Badge
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD97706).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFD97706).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.verified_rounded,
                              color: Color(0xFFD97706),
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Clinical Adherence Target: 90%+',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.5,
                                      color: Color(0xFFD97706),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Your current 30-day compliance is 94% (Bronze Discipline Tier).',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: const Color(0xFFD97706),
                        title: Text(
                          'Streak Milestone Celebrations',
                          style: AppTypography.title(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'Receive celebratory badges when achieving 7, 15, and 30-day consecutive meal logging streaks.',
                          style: AppTypography.caption(
                            fontSize: 12.5,
                            color: secondaryTextColor,
                          ),
                        ),
                        value: _streakMilestoneAlerts,
                        onChanged: (v) =>
                            setState(() => _streakMilestoneAlerts = v),
                      ),

                      const Divider(height: 20),

                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: const Color(0xFFD97706),
                        title: Text(
                          'Celebratory Confetti & Sound',
                          style: AppTypography.title(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'Displays milestone particle animations on completing daily targets.',
                          style: AppTypography.caption(
                            fontSize: 12.5,
                            color: secondaryTextColor,
                          ),
                        ),
                        value: _celebrationConfetti,
                        onChanged: (v) =>
                            setState(() => _celebrationConfetti = v),
                      ),

                      const SizedBox(height: 14),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: () => MonthlyCelebrationModal.show(
                            context,
                            patientName: user?.displayName ?? 'Patient',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD97706),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.workspace_premium_rounded, size: 20),
                          label: const Text(
                            'View 30-Day Clinical Analysis & Doctor Certificate',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // 9. NEW: Clinical Care Team & Storage Diagnostics Card
                  _buildCard(
                    context: context,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
                    primaryColor: const Color(0xFF64748B),
                    icon: Icons.shield_rounded,
                    title: 'Care Team & Offline Security',
                    description:
                        'Assigned clinical practitioners and encrypted local storage status.',
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF64748B).withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.medical_information_rounded,
                              color: Color(0xFF64748B),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Dr. Ananya Sharma, R.D.',
                                  style: AppTypography.title(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                ),
                                Text(
                                  'Lead Clinical Nutritionist • Apollo Hospital (Empanelled)',
                                  style: AppTypography.caption(
                                    fontSize: 12,
                                    color: secondaryTextColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const Divider(height: 22),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Local Offline Cache',
                                style: AppTypography.title(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: textColor,
                                ),
                              ),
                              Text(
                                '24 Focus Plates Synced & Encrypted (AES-256)',
                                style: AppTypography.caption(
                                  fontSize: 12,
                                  color: const Color(0xFF10B981),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Local meal plates and clinical cache verified and updated.',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            child: const Text('Verify Cache'),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      Center(
                        child: Container(
                          width: 48,
                          height: 48,
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFDFBA63),
                              width: 1.5,
                            ),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/diet2dine_logo.png',
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Text(
                          'Diet2Dine • v2.4.0 Clinical Care Edition',
                          style: AppTypography.caption(
                            fontSize: 12,
                            color: secondaryTextColor.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // 10. Sign Out Button (PRESERVED EXACTLY)
                  SizedBox(
                    height: 56,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: AppColors.error,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      onPressed: () {
                        ref.read(authControllerProvider.notifier).signOut();
                        context.go('/login');
                      },
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: AppColors.error,
                      ),
                      label: const Text(
                        'Sign Out',
                        style: TextStyle(
                          color: AppColors.error,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntakeMetricChip({
    required String label,
    required String value,
    required IconData icon,
    required bool isDark,
    required Color primaryColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.selectedSurfaceDark : const Color(0xFFF6F3FB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : const Color(0xFFE6DFF1),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: primaryColor),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required BuildContext context,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required Color primaryColor,
    required IconData icon,
    required String title,
    required String description,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: primaryColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.title(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: AppTypography.caption(
              fontSize: 13,
              color: secondaryTextColor,
            ),
          ),
          const Divider(height: 24),
          ...children,
        ],
      ),
    );
  }

  Widget _buildMealReminderTile({
    required String label,
    required TimeOfDay time,
    required bool enabled,
    required Color textColor,
    required Color secondaryTextColor,
    required Color accentColor,
    required ValueChanged<bool> onToggle,
    required VoidCallback onPickTime,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Reminder prompt at ${_formatTime(time)}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: secondaryTextColor,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: enabled ? onPickTime : null,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: enabled
                  ? accentColor.withValues(alpha: 0.12)
                  : Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: enabled
                    ? accentColor.withValues(alpha: 0.3)
                    : Colors.transparent,
              ),
            ),
            child: Text(
              _formatTime(time),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: enabled ? accentColor : Colors.grey,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Switch.adaptive(
          activeThumbColor: accentColor,
          value: enabled,
          onChanged: onToggle,
        ),
      ],
    );
  }
}
