/// Data model representing the patient's mandatory clinical intake.
/// Captures all essential physiological biometrics, medical safety boundaries,
/// allergies, dislikes, and circadian lifestyle timings required for safe
/// dietitian prescription.
class ClinicalIntakeProfile {
  final String userId;
  final String gender; // 'Female', 'Male', 'Other'
  final int age;
  final double heightCm;
  final double weightKg;
  final String primaryGoal; // Comma-joined or primary summary goal
  final List<String> primaryGoals; // Multi-selected primary health goals
  final String? customGoal; // Set when patient selected the Custom primary goal option
  final String dietPreference; // 'Vegetarian', 'Non-Vegetarian', 'Eggetarian', 'Vegan'
  final List<String> allergies; // 'None', 'Lactose', 'Gluten', 'Peanuts', etc.
  final List<String> dislikes; // 'Plain milk', 'Cheese', 'Paneer', 'Butter', etc.
  final List<String> medicalConditions; // 'None', 'Hypothyroidism', 'Diabetes', 'PCOS', etc.
  final String? phone;
  final String customGoalNote;
  final String customSafetyNote;
  final String customScheduleNote;
  final String wakeUpTime;
  final String bedTime;
  final String breakfastTime;
  final String lunchTime;
  final String dinnerTime;
  final String? customScheduleSlotName;
  final String? customScheduleSlotTime;
  final String? programStartDate; // YYYY-MM-DD
  final String? programEndDate; // YYYY-MM-DD
  final bool isCompleted;
  final DateTime? completedAt;
  final String status; // 'incomplete', 'pending_approval', 'approved'
  final bool hasPendingApproval;
  final Map<String, dynamic>? pendingChanges;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? rejectionNote;

  const ClinicalIntakeProfile({
    required this.userId,
    this.gender = 'Female',
    this.age = 30,
    this.heightCm = 160.0,
    this.weightKg = 65.0,
    this.primaryGoal = 'Weight Loss & Caloric Deficit',
    this.primaryGoals = const [],
    this.customGoal,
    this.dietPreference = 'Non-Vegetarian',
    this.allergies = const ['None'],
    this.dislikes = const [],
    this.medicalConditions = const ['None'],
    this.phone,
    this.customGoalNote = '',
    this.customSafetyNote = '',
    this.customScheduleNote = '',
    this.wakeUpTime = '07:00 AM',
    this.bedTime = '10:30 PM',
    this.breakfastTime = '11:00 AM',
    this.lunchTime = '03:00 PM',
    this.dinnerTime = '08:30 PM',
    this.customScheduleSlotName,
    this.customScheduleSlotTime,
    this.programStartDate,
    this.programEndDate,
    this.isCompleted = false,
    this.completedAt,
    this.status = 'incomplete',
    this.hasPendingApproval = false,
    this.pendingChanges,
    this.reviewedAt,
    this.reviewedBy,
    this.rejectionNote,
  });

  /// Computes Body Mass Index (BMI = kg / m^2)
  double get bmi {
    if (heightCm <= 0) return 0.0;
    final heightMeters = heightCm / 100.0;
    final val = weightKg / (heightMeters * heightMeters);
    return double.parse(val.toStringAsFixed(1));
  }

  /// Categorizes BMI into clinical classification
  String get bmiCategory {
    final b = bmi;
    if (b < 18.5) return 'Underweight';
    if (b < 25.0) return 'Healthy Weight';
    if (b < 30.0) return 'Overweight';
    return 'Obesity';
  }

  /// Calculates estimated ideal weight range based on normal BMI (18.5 - 24.9)
  String get idealWeightRange {
    if (heightCm <= 0) return 'Not calculated';
    final heightM = heightCm / 100.0;
    final minW = (18.5 * heightM * heightM).toStringAsFixed(1);
    final maxW = (24.9 * heightM * heightM).toStringAsFixed(1);
    return '$minW - $maxW kg';
  }

  /// Effective list of selected primary goals (supports legacy single primaryGoal & new multi-select primaryGoals).
  List<String> get effectivePrimaryGoals {
    if (primaryGoals.isNotEmpty) return primaryGoals;
    if (primaryGoal.trim().isNotEmpty) {
      return primaryGoal
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  /// True only when real height, weight, and age have been entered.
  bool get hasValidBiometrics => heightCm > 90 && weightKg > 25 && age > 5;

  /// Shared Mifflin-St Jeor BMR formula used across App & Admin Portal.
  static int computeBmr({
    required double weightKg,
    required double heightCm,
    required int age,
    required String gender,
  }) {
    if (heightCm <= 0 || weightKg <= 0 || age <= 0) return 0;
    final lower = gender.toLowerCase();
    if (lower.contains('female')) {
      final bmr = (10 * weightKg) + (6.25 * heightCm) - (5 * age) - 161;
      return bmr.round().clamp(1000, 3000);
    } else if (lower == 'male') {
      final bmr = (10 * weightKg) + (6.25 * heightCm) - (5 * age) + 5;
      return bmr.round().clamp(1200, 3500);
    } else {
      final bmr = (10 * weightKg) + (6.25 * heightCm) - (5 * age) - 78;
      return bmr.round().clamp(1000, 3500);
    }
  }

  /// Calculates Basal Metabolic Rate (BMR) via Mifflin-St Jeor equation
  int get estimatedBmr => computeBmr(
    weightKg: weightKg,
    heightCm: heightCm,
    age: age,
    gender: gender,
  );

  ClinicalIntakeProfile copyWith({
    String? userId,
    String? gender,
    int? age,
    double? heightCm,
    double? weightKg,
    String? primaryGoal,
    List<String>? primaryGoals,
    String? customGoal,
    String? dietPreference,
    List<String>? allergies,
    List<String>? dislikes,
    List<String>? medicalConditions,
    String? phone,
    String? customGoalNote,
    String? customSafetyNote,
    String? customScheduleNote,
    String? wakeUpTime,
    String? bedTime,
    String? breakfastTime,
    String? lunchTime,
    String? dinnerTime,
    String? customScheduleSlotName,
    String? customScheduleSlotTime,
    String? programStartDate,
    String? programEndDate,
    bool? isCompleted,
    DateTime? completedAt,
    String? status,
    bool? hasPendingApproval,
    Map<String, dynamic>? pendingChanges,
    DateTime? reviewedAt,
    String? reviewedBy,
    String? rejectionNote,
  }) {
    return ClinicalIntakeProfile(
      userId: userId ?? this.userId,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      primaryGoal: primaryGoal ?? this.primaryGoal,
      primaryGoals: primaryGoals ?? this.primaryGoals,
      customGoal: customGoal ?? this.customGoal,
      dietPreference: dietPreference ?? this.dietPreference,
      allergies: allergies ?? this.allergies,
      dislikes: dislikes ?? this.dislikes,
      medicalConditions: medicalConditions ?? this.medicalConditions,
      phone: phone ?? this.phone,
      customGoalNote: customGoalNote ?? this.customGoalNote,
      customSafetyNote: customSafetyNote ?? this.customSafetyNote,
      customScheduleNote: customScheduleNote ?? this.customScheduleNote,
      wakeUpTime: wakeUpTime ?? this.wakeUpTime,
      bedTime: bedTime ?? this.bedTime,
      breakfastTime: breakfastTime ?? this.breakfastTime,
      lunchTime: lunchTime ?? this.lunchTime,
      dinnerTime: dinnerTime ?? this.dinnerTime,
      customScheduleSlotName:
          customScheduleSlotName ?? this.customScheduleSlotName,
      customScheduleSlotTime:
          customScheduleSlotTime ?? this.customScheduleSlotTime,
      programStartDate: programStartDate ?? this.programStartDate,
      programEndDate: programEndDate ?? this.programEndDate,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
      hasPendingApproval: hasPendingApproval ?? this.hasPendingApproval,
      pendingChanges: pendingChanges ?? this.pendingChanges,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      rejectionNote: rejectionNote ?? this.rejectionNote,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'gender': gender,
      'age': age,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'bmi': bmi,
      'primaryGoal': primaryGoal,
      if (effectivePrimaryGoals.isNotEmpty) 'primaryGoals': effectivePrimaryGoals,
      if (customGoal != null && customGoal!.trim().isNotEmpty)
        'customGoal': customGoal!.trim(),
      'dietPreference': dietPreference,
      'allergies': allergies,
      'dislikes': dislikes,
      'medicalConditions': medicalConditions,
      if (phone != null && phone!.trim().isNotEmpty) 'phone': phone!.trim(),
      if (customGoalNote.trim().isNotEmpty)
        'customGoalNote': customGoalNote.trim(),
      if (customSafetyNote.trim().isNotEmpty)
        'customSafetyNote': customSafetyNote.trim(),
      if (customScheduleNote.trim().isNotEmpty)
        'customScheduleNote': customScheduleNote.trim(),
      'wakeUpTime': wakeUpTime,
      'bedTime': bedTime,
      'breakfastTime': breakfastTime,
      'lunchTime': lunchTime,
      'dinnerTime': dinnerTime,
      if (customScheduleSlotName != null &&
          customScheduleSlotName!.trim().isNotEmpty)
        'customScheduleSlotName': customScheduleSlotName!.trim(),
      if (customScheduleSlotTime != null &&
          customScheduleSlotTime!.trim().isNotEmpty)
        'customScheduleSlotTime': customScheduleSlotTime!.trim(),
      if (programStartDate != null && programStartDate!.trim().isNotEmpty)
        'programStartDate': programStartDate!.trim(),
      if (programEndDate != null && programEndDate!.trim().isNotEmpty)
        'programEndDate': programEndDate!.trim(),
      'isCompleted': isCompleted,
      'completedAt': completedAt?.toIso8601String(),
      'status': status,
      'hasPendingApproval': hasPendingApproval,
      'pendingChanges': pendingChanges,
      'reviewedAt': reviewedAt?.toIso8601String(),
      'reviewedBy': reviewedBy,
      'rejectionNote': rejectionNote,
    };
  }

  static DateTime? parseYmdDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static String formatYmd(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static int? computeDaysLeft(String? endDateStr, {DateTime? nowOverride}) {
    final end = parseYmdDate(endDateStr);
    if (end == null) return null;
    final refNow = nowOverride ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);
    return end.difference(today).inDays;
  }

  static String formatDaysLeftLabel(
    String? endDateStr, {
    DateTime? nowOverride,
  }) {
    final days = computeDaysLeft(endDateStr, nowOverride: nowOverride);
    if (days == null) return 'Not provided';
    if (days == 0) return 'Ends today (0 days left)';
    if (days == 1) return '1 day left';
    if (days > 1) return '$days days left';
    final past = days.abs();
    return 'Ended $past ${past == 1 ? 'day' : 'days'} ago';
  }

  int? get programDaysLeft => computeDaysLeft(programEndDate);

  static DateTime? _parseDate(dynamic val) {
    if (val == null) return null;
    if (val is DateTime) return val;
    if (val is String) return DateTime.tryParse(val);
    try {
      return (val as dynamic).toDate() as DateTime?;
    } catch (_) {
      return null;
    }
  }

  factory ClinicalIntakeProfile.fromMap(Map<String, dynamic> map, String id) {
    final rawPrimaryGoal = (map['primaryGoal'] as String? ?? '').trim();
    final parsedGoals = (map['primaryGoals'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        rawPrimaryGoal
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();

    return ClinicalIntakeProfile(
      userId: id,
      gender: map['gender'] as String? ?? '',
      age: (map['age'] as num?)?.toInt() ?? 0,
      heightCm: (map['heightCm'] as num?)?.toDouble() ?? 0.0,
      weightKg: (map['weightKg'] as num?)?.toDouble() ?? 0.0,
      primaryGoal: rawPrimaryGoal.isNotEmpty
          ? rawPrimaryGoal
          : parsedGoals.join(', '),
      primaryGoals: parsedGoals,
      customGoal: map['customGoal'] as String?,
      dietPreference: map['dietPreference'] as String? ?? '',
      allergies: List<String>.from(map['allergies'] as List? ?? ['None']),
      dislikes: List<String>.from(map['dislikes'] as List? ?? []),
      medicalConditions: List<String>.from(map['medicalConditions'] as List? ?? ['None']),
      phone: map['phone'] as String?,
      customGoalNote: map['customGoalNote'] as String? ?? '',
      customSafetyNote: map['customSafetyNote'] as String? ?? '',
      customScheduleNote: map['customScheduleNote'] as String? ?? '',
      wakeUpTime: map['wakeUpTime'] as String? ?? '07:00 AM',
      bedTime: map['bedTime'] as String? ?? '10:30 PM',
      breakfastTime: map['breakfastTime'] as String? ?? '11:00 AM',
      lunchTime: map['lunchTime'] as String? ?? '03:00 PM',
      dinnerTime: map['dinnerTime'] as String? ?? '08:30 PM',
      customScheduleSlotName: map['customScheduleSlotName'] as String?,
      customScheduleSlotTime: map['customScheduleSlotTime'] as String?,
      programStartDate: map['programStartDate'] as String?,
      programEndDate: map['programEndDate'] as String?,
      isCompleted: map['isCompleted'] as bool? ?? false,
      completedAt: _parseDate(map['completedAt']),
      status: map['status'] as String? ?? (map['isCompleted'] == true ? 'approved' : 'incomplete'),
      hasPendingApproval: map['hasPendingApproval'] as bool? ?? false,
      pendingChanges: map['pendingChanges'] != null
          ? Map<String, dynamic>.from(map['pendingChanges'] as Map)
          : null,
      reviewedAt: _parseDate(map['reviewedAt']),
      reviewedBy: map['reviewedBy'] as String?,
      rejectionNote: map['rejectionNote'] as String?,
    );
  }
}
