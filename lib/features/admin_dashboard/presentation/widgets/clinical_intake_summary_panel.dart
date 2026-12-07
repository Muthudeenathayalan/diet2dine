import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/admin_colors.dart';
import '../../../auth/models/user_model.dart';
import '../../../health_trackers/models/health_tracker_models.dart';
import '../../../questionnaires/models/clinical_intake_profile.dart';

/// Displays the patient's exact submitted Clinical Health Intake without
/// hardcoded sample defaults, organized into 10 compact scannable sections.
class ClinicalIntakeSummaryPanel extends StatelessWidget {
  final UserModel patient;
  final Map<String, dynamic>? intakeMap;
  final SleepLog? latestSleep;
  final List<BglLog> bglLogs;
  final int questionnaireSubmissionsCount;
  final VoidCallback? onReassignQuestionnaire;

  const ClinicalIntakeSummaryPanel({
    super.key,
    required this.patient,
    required this.intakeMap,
    this.latestSleep,
    this.bglLogs = const [],
    this.questionnaireSubmissionsCount = 0,
    this.onReassignQuestionnaire,
  });

  static const Set<String> _predefinedGoals = {
    'Weight loss',
    'Weight gain',
    'Body recom',
    'Muscle building',
    'Sports',
    'Thyroid Care & Caloric Deficit',
    'PCOS / PCOD Management',
    'Type 2 Diabetes Balance',
    'Weight Loss & Caloric Deficit',
  };

  static String _strOrMissing(dynamic val, {String fallback = 'Not provided'}) {
    if (val == null) return fallback;
    final s = val.toString().trim();
    if (s.isEmpty || s == 'Not specified') return fallback;
    return s;
  }

  static String _listOrMissing(dynamic val) {
    if (val is List) {
      final cleaned =
          val.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      if (cleaned.isEmpty) return 'Not provided';
      return cleaned.join(', ');
    }
    return _strOrMissing(val);
  }

  static String _dateOrMissing(dynamic val) {
    if (val == null) return 'Not provided';
    DateTime? parsed;
    if (val is DateTime) {
      parsed = val;
    } else if (val is String) {
      parsed = DateTime.tryParse(val);
    } else {
      try {
        parsed = (val as dynamic).toDate() as DateTime?;
      } catch (_) {}
    }
    if (parsed == null) return 'Not provided';
    return DateFormat('dd MMM yyyy, hh:mm a').format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final raw = intakeMap ?? const <String, dynamic>{};

    // Exact patient fields with zero invented defaults
    final name = _strOrMissing(raw['fullName'] ?? raw['name'] ?? patient.displayName);
    final email = _strOrMissing(raw['email'] ?? patient.email);
    final phone = _strOrMissing(raw['phone'] ?? patient.phone);
    final ageVal = (raw['age'] as num?)?.toInt() ?? patient.age;
    final ageText = ageVal != null && ageVal > 0 ? '$ageVal years' : 'Not provided';
    final gender = _strOrMissing(raw['gender'] ?? patient.clinicalIntake?['gender']);
    final submittedAt = _dateOrMissing(raw['completedAt'] ?? raw['submittedAt']);
    final reviewedAt = _dateOrMissing(raw['reviewedAt']);
    final reviewedBy = _strOrMissing(raw['reviewedBy']);

    final rawStartDate = raw['programStartDate']?.toString().trim();
    final rawEndDate = raw['programEndDate']?.toString().trim();
    final parsedStart = ClinicalIntakeProfile.parseYmdDate(rawStartDate);
    final parsedEnd = ClinicalIntakeProfile.parseYmdDate(rawEndDate);
    final programStartDisplay = parsedStart != null
        ? DateFormat('dd MMM yyyy').format(parsedStart)
        : _strOrMissing(rawStartDate);
    final programEndDisplay = parsedEnd != null
        ? DateFormat('dd MMM yyyy').format(parsedEnd)
        : _strOrMissing(rawEndDate);
    final daysLeftLabel =
        ClinicalIntakeProfile.formatDaysLeftLabel(rawEndDate);

    final rawStatus = (raw['status']?.toString() ?? patient.status).trim();
    final hasPending =
        raw['hasPendingApproval'] == true || patient.hasPendingApproval;
    final approvalStatusLabel = hasPending
        ? 'Pending Nutritionist Review'
        : (rawStatus == 'approved' || patient.dietitianApproved)
            ? 'Approved'
            : (rawStatus == 'needs_revision' || rawStatus == 'needs_information')
                ? 'Needs Clarification'
                : (rawStatus.isNotEmpty ? rawStatus : 'Not provided');

    // Primary Goal
    final customGoalRaw = raw['customGoal']?.toString().trim();
    final primaryGoalRaw =
        (raw['primaryGoal'] ?? patient.clinicalIntake?['primaryGoal'])
            ?.toString()
            .trim();
    final exactGoal = (customGoalRaw != null && customGoalRaw.isNotEmpty)
        ? customGoalRaw
        : _strOrMissing(primaryGoalRaw);
    final isCustomGoal =
        (customGoalRaw != null && customGoalRaw.isNotEmpty) ||
        (exactGoal != 'Not provided' && !_predefinedGoals.contains(exactGoal));
    final customGoalNote = _strOrMissing(raw['customGoalNote']);

    // Body measurements
    final heightCm = (raw['heightCm'] as num?)?.toDouble();
    final weightKg = (raw['weightKg'] as num?)?.toDouble();
    final targetWeightKg = (raw['targetWeightKg'] as num?)?.toDouble();
    double? computedBmi;
    if (heightCm != null && heightCm > 0 && weightKg != null && weightKg > 0) {
      final hM = heightCm / 100.0;
      computedBmi = double.parse((weightKg / (hM * hM)).toStringAsFixed(1));
    }
    String bmiDisplay = 'Not provided';
    if (computedBmi != null) {
      final cat = computedBmi < 18.5
          ? 'Underweight'
          : (computedBmi < 25.0
                ? 'Healthy Weight'
                : (computedBmi < 30.0 ? 'Overweight' : 'Obesity'));
      bmiDisplay = '$computedBmi ($cat)';
    }
    String bmrDisplay = 'Not provided';
    if (heightCm != null &&
        heightCm > 0 &&
        weightKg != null &&
        weightKg > 0 &&
        ageVal != null &&
        ageVal > 0) {
      final isFemale = gender.toLowerCase().contains('female');
      final rawBmr = (10 * weightKg) +
          (6.25 * heightCm) -
          (5 * ageVal) +
          (isFemale ? -161 : 5);
      bmrDisplay = '${rawBmr.round()} kcal/day';
    }

    // Conditions & Allergies
    final conditionsText = _listOrMissing(raw['medicalConditions']);
    final allergiesText = _listOrMissing(raw['allergies']);

    // Food Preferences
    final dietPref = _strOrMissing(raw['dietPreference']);
    final dislikesText = _listOrMissing(raw['dislikes']);

    // Meal Timings (Patient Intake Preferred)
    final breakfastTime = _strOrMissing(raw['breakfastTime']);
    final lunchTime = _strOrMissing(raw['lunchTime']);
    final dinnerTime = _strOrMissing(raw['dinnerTime']);
    final customSlotName = _strOrMissing(raw['customScheduleSlotName']);
    final customSlotTime = _strOrMissing(raw['customScheduleSlotTime']);
    final customSlotDisplay = customSlotName != 'Not provided'
        ? '$customSlotName (${customSlotTime != 'Not provided' ? customSlotTime : 'Time not set'})'
        : 'Not provided';
    final customScheduleNote = _strOrMissing(raw['customScheduleNote']);

    // Sleep Info
    final intakeWakeUp = _strOrMissing(raw['wakeUpTime']);
    final intakeBedTime = _strOrMissing(raw['bedTime']);
    final sleepLatestSummary = latestSleep != null
        ? '${latestSleep!.bedtime} -> ${latestSleep!.wakeTime} (${latestSleep!.hours.toStringAsFixed(1)} hrs • ${latestSleep!.quality})'
        : 'Not provided';

    // BGL Info (combine any intake keys + latest logged reading)
    final intakeFastingBgl = raw['fastingBgl'] ?? raw['bglFasting'];
    final intakePostMealBgl = raw['postMealBgl'] ?? raw['bglPostMeal'];
    final sortedBgl = List<BglLog>.from(bglLogs)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final latestBgl = sortedBgl.isNotEmpty ? sortedBgl.first : null;
    final latestBglText = latestBgl != null
        ? '${latestBgl.levelMgDl.toStringAsFixed(latestBgl.levelMgDl % 1 == 0 ? 0 : 1)} ${latestBgl.unit} (${latestBgl.displayContext})'
        : 'Not provided';
    final latestBglTimeText = latestBgl != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(latestBgl.timestamp)
        : 'Not provided';

    // Other clinical info
    final customSafetyNote = _strOrMissing(raw['customSafetyNote']);
    final rejectionNote = _strOrMissing(raw['rejectionNote']);
    final recognizedKeys = {
      'userId',
      'fullName',
      'name',
      'email',
      'phone',
      'age',
      'gender',
      'heightCm',
      'weightKg',
      'targetWeightKg',
      'bmi',
      'primaryGoal',
      'customGoal',
      'dietPreference',
      'allergies',
      'dislikes',
      'medicalConditions',
      'customGoalNote',
      'customSafetyNote',
      'customScheduleNote',
      'wakeUpTime',
      'bedTime',
      'breakfastTime',
      'lunchTime',
      'dinnerTime',
      'customScheduleSlotName',
      'customScheduleSlotTime',
      'isCompleted',
      'completedAt',
      'submittedAt',
      'programStartDate',
      'programEndDate',
      'status',
      'hasPendingApproval',
      'pendingChanges',
      'reviewedAt',
      'reviewedBy',
      'rejectionNote',
      'dietitianApproved',
      'fastingBgl',
      'postMealBgl',
      'bglFasting',
      'bglPostMeal',
    };
    final extraEntries = raw.entries
        .where((e) => !recognizedKeys.contains(e.key) && e.value != null)
        .map((e) => _IntakeFieldRow(label: e.key, value: _strOrMissing(e.value)))
        .toList();

    final sections = <Widget>[
      _buildSectionCard(
        number: '1',
        title: 'Patient Information',
        icon: Icons.person_outline_rounded,
        accent: AdminColors.primary,
        badge: daysLeftLabel != 'Not provided'
            ? daysLeftLabel.toUpperCase()
            : null,
        rows: [
          _IntakeFieldRow(label: 'Full Name', value: name),
          _IntakeFieldRow(label: 'Email', value: email),
          _IntakeFieldRow(label: 'Phone', value: phone),
          _IntakeFieldRow(label: 'Age', value: ageText),
          _IntakeFieldRow(label: 'Gender', value: gender),
          _IntakeFieldRow(label: 'Program Start Date', value: programStartDisplay),
          _IntakeFieldRow(label: 'Program End Date', value: programEndDisplay),
          _IntakeFieldRow(label: 'Days Left', value: daysLeftLabel),
          _IntakeFieldRow(label: 'Approval Status', value: approvalStatusLabel),
          _IntakeFieldRow(label: 'Submitted At', value: submittedAt),
          _IntakeFieldRow(
            label: 'Last Review',
            value: reviewedBy == 'Not provided' && reviewedAt == 'Not provided'
                ? 'Not provided'
                : '$reviewedBy • $reviewedAt',
          ),
        ],
      ),
      _buildSectionCard(
        number: '2',
        title: 'Primary Health Goal',
        icon: Icons.track_changes_rounded,
        accent: const Color(0xFF0F766E),
        badge: isCustomGoal ? 'CUSTOM GOAL' : null,
        rows: [
          _IntakeFieldRow(label: 'Selected Primary Goal', value: exactGoal),
          _IntakeFieldRow(label: 'Additional Goal Notes', value: customGoalNote),
        ],
      ),
      _buildSectionCard(
        number: '3',
        title: 'Body Measurements',
        icon: Icons.monitor_weight_outlined,
        accent: const Color(0xFF6D28D9),
        rows: [
          _IntakeFieldRow(
            label: 'Height',
            value: heightCm != null && heightCm > 0
                ? '${heightCm.toStringAsFixed(heightCm % 1 == 0 ? 0 : 1)} cm'
                : 'Not provided',
          ),
          _IntakeFieldRow(
            label: 'Submitted Weight',
            value: weightKg != null && weightKg > 0
                ? '${weightKg.toStringAsFixed(1)} kg'
                : 'Not provided',
          ),
          _IntakeFieldRow(
            label: 'Target Weight',
            value: targetWeightKg != null && targetWeightKg > 0
                ? '${targetWeightKg.toStringAsFixed(1)} kg'
                : 'Not provided',
          ),
          _IntakeFieldRow(label: 'BMI', value: bmiDisplay),
          _IntakeFieldRow(label: 'Estimated BMR', value: bmrDisplay),
        ],
      ),
      _buildSectionCard(
        number: '4',
        title: 'Medical Conditions',
        icon: Icons.medical_information_outlined,
        accent: const Color(0xFFDC2626),
        rows: [
          _IntakeFieldRow(
            label: 'Reported Conditions',
            value: conditionsText,
          ),
        ],
      ),
      _buildSectionCard(
        number: '5',
        title: 'Allergies',
        icon: Icons.warning_amber_rounded,
        accent: const Color(0xFFD97706),
        rows: [
          _IntakeFieldRow(label: 'Reported Allergies', value: allergiesText),
        ],
      ),
      _buildSectionCard(
        number: '6',
        title: 'Food Preferences',
        icon: Icons.restaurant_menu_rounded,
        accent: const Color(0xFF15803D),
        rows: [
          _IntakeFieldRow(label: 'Diet Preference', value: dietPref),
          _IntakeFieldRow(label: 'Foods to Avoid / Dislikes', value: dislikesText),
        ],
      ),
      _buildSectionCard(
        number: '7',
        title: 'Meal Timings',
        icon: Icons.schedule_rounded,
        accent: const Color(0xFF0369A1),
        rows: [
          _IntakeFieldRow(label: 'Breakfast Time (Patient)', value: breakfastTime),
          _IntakeFieldRow(label: 'Lunch Time (Patient)', value: lunchTime),
          _IntakeFieldRow(label: 'Dinner Time (Patient)', value: dinnerTime),
          _IntakeFieldRow(label: 'Custom Timing Slot', value: customSlotDisplay),
          _IntakeFieldRow(label: 'Schedule Notes', value: customScheduleNote),
        ],
      ),
      _buildSectionCard(
        number: '8',
        title: 'Sleep Information',
        icon: Icons.bedtime_outlined,
        accent: const Color(0xFF4338CA),
        rows: [
          _IntakeFieldRow(label: 'Intake Wake-Up Time', value: intakeWakeUp),
          _IntakeFieldRow(label: 'Intake Bedtime', value: intakeBedTime),
          _IntakeFieldRow(label: 'Latest Sleep Log', value: sleepLatestSummary),
        ],
      ),
      _buildSectionCard(
        number: '9',
        title: 'Blood Glucose Information',
        icon: Icons.bloodtype_outlined,
        accent: const Color(0xFFB91C1C),
        rows: [
          _IntakeFieldRow(label: 'Latest Logged Reading', value: latestBglText),
          _IntakeFieldRow(label: 'Measurement Time', value: latestBglTimeText),
          _IntakeFieldRow(
            label: 'Total Readings Logged',
            value: sortedBgl.isNotEmpty ? '${sortedBgl.length} entries' : 'Not provided',
          ),
          if (intakeFastingBgl != null)
            _IntakeFieldRow(
              label: 'Intake Fasting BGL',
              value: '$intakeFastingBgl mg/dL',
            ),
          if (intakePostMealBgl != null)
            _IntakeFieldRow(
              label: 'Intake Post-Meal BGL',
              value: '$intakePostMealBgl mg/dL',
            ),
        ],
      ),
      _buildSectionCard(
        number: '10',
        title: 'Other Clinical Information',
        icon: Icons.fact_check_outlined,
        accent: AdminColors.textSecondary,
        rows: [
          _IntakeFieldRow(label: 'Safety & Food Notes', value: customSafetyNote),
          _IntakeFieldRow(label: 'Revision / Clarification Note', value: rejectionNote),
          _IntakeFieldRow(
            label: 'Submitted Forms',
            value: questionnaireSubmissionsCount > 0
                ? '$questionnaireSubmissionsCount recorded'
                : 'Not provided',
          ),
          ...extraEntries,
        ],
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border),
        boxShadow: AdminColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AdminColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.assignment_ind_outlined,
                      size: 20,
                      color: AdminColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Clinical Health Intake Record',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.bold,
                          color: AdminColors.textMain,
                        ),
                      ),
                      Text(
                        intakeMap == null
                            ? 'No onboarding clinical intake submitted yet.'
                            : 'Exact patient-submitted clinical values from Firestore.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AdminColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (onReassignQuestionnaire != null)
                OutlinedButton.icon(
                  onPressed: onReassignQuestionnaire,
                  icon: const Icon(Icons.assignment_late_outlined, size: 15),
                  label: const Text('Re-assign Intake Form'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 780;
              if (!twoCols) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: sections
                      .map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: s,
                        ),
                      )
                      .toList(),
                );
              }
              final itemWidth = (constraints.maxWidth - 14) / 2;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: sections
                    .map((s) => SizedBox(width: itemWidth, child: s))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String number,
    required String title,
    required IconData icon,
    required Color accent,
    required List<_IntakeFieldRow> rows,
    String? badge,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  number,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, size: 17, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AdminColors.textMain,
                  ),
                ),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AdminColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AdminColors.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AdminColors.borderLight),
          const SizedBox(height: 10),
          ...rows.map((r) => _buildFieldRow(r)),
        ],
      ),
    );
  }

  Widget _buildFieldRow(_IntakeFieldRow row) {
    final isMissing = row.value == 'Not provided';
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 138,
            child: Text(
              row.label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AdminColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              row.value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isMissing ? FontWeight.w500 : FontWeight.w700,
                fontStyle: isMissing ? FontStyle.italic : FontStyle.normal,
                color: isMissing
                    ? AdminColors.textSecondary.withValues(alpha: 0.72)
                    : AdminColors.textMain,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IntakeFieldRow {
  final String label;
  final String value;

  const _IntakeFieldRow({
    required this.label,
    required this.value,
  });
}
