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
  final String primaryGoal; // 'Weight Loss & Caloric Deficit', 'PCOS / PCOD', 'Thyroid Care', 'Type 2 Diabetes', 'Muscle Tone'
  final String dietPreference; // 'Vegetarian', 'Non-Vegetarian', 'Eggetarian', 'Vegan'
  final List<String> allergies; // 'None', 'Lactose', 'Gluten', 'Peanuts', etc.
  final List<String> dislikes; // 'Plain milk', 'Cheese', 'Paneer', 'Butter', etc.
  final List<String> medicalConditions; // 'None', 'Hypothyroidism', 'Diabetes', 'PCOS', etc.
  final String wakeUpTime;
  final String bedTime;
  final String breakfastTime;
  final String lunchTime;
  final String dinnerTime;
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
    this.dietPreference = 'Non-Vegetarian',
    this.allergies = const ['None'],
    this.dislikes = const [],
    this.medicalConditions = const ['None'],
    this.wakeUpTime = '07:00 AM',
    this.bedTime = '10:30 PM',
    this.breakfastTime = '11:00 AM',
    this.lunchTime = '03:00 PM',
    this.dinnerTime = '08:30 PM',
    this.isCompleted = false,
    this.completedAt,
    this.status = 'approved',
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
    if (heightCm <= 0) return '50 - 65 kg';
    final heightM = heightCm / 100.0;
    final minW = (18.5 * heightM * heightM).toStringAsFixed(1);
    final maxW = (24.9 * heightM * heightM).toStringAsFixed(1);
    return '$minW - $maxW kg';
  }

  /// Calculates Basal Metabolic Rate (BMR) via Mifflin-St Jeor equation
  int get estimatedBmr {
    if (gender.toLowerCase().contains('female')) {
      // BMR = 10W + 6.25H - 5A - 161
      final bmr = (10 * weightKg) + (6.25 * heightCm) - (5 * age) - 161;
      return bmr.round().clamp(1000, 3000);
    } else {
      // BMR = 10W + 6.25H - 5A + 5
      final bmr = (10 * weightKg) + (6.25 * heightCm) - (5 * age) + 5;
      return bmr.round().clamp(1200, 3500);
    }
  }

  ClinicalIntakeProfile copyWith({
    String? userId,
    String? gender,
    int? age,
    double? heightCm,
    double? weightKg,
    String? primaryGoal,
    String? dietPreference,
    List<String>? allergies,
    List<String>? dislikes,
    List<String>? medicalConditions,
    String? wakeUpTime,
    String? bedTime,
    String? breakfastTime,
    String? lunchTime,
    String? dinnerTime,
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
      dietPreference: dietPreference ?? this.dietPreference,
      allergies: allergies ?? this.allergies,
      dislikes: dislikes ?? this.dislikes,
      medicalConditions: medicalConditions ?? this.medicalConditions,
      wakeUpTime: wakeUpTime ?? this.wakeUpTime,
      bedTime: bedTime ?? this.bedTime,
      breakfastTime: breakfastTime ?? this.breakfastTime,
      lunchTime: lunchTime ?? this.lunchTime,
      dinnerTime: dinnerTime ?? this.dinnerTime,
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
      'dietPreference': dietPreference,
      'allergies': allergies,
      'dislikes': dislikes,
      'medicalConditions': medicalConditions,
      'wakeUpTime': wakeUpTime,
      'bedTime': bedTime,
      'breakfastTime': breakfastTime,
      'lunchTime': lunchTime,
      'dinnerTime': dinnerTime,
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
    return ClinicalIntakeProfile(
      userId: id,
      gender: map['gender'] as String? ?? 'Female',
      age: (map['age'] as num?)?.toInt() ?? 30,
      heightCm: (map['heightCm'] as num?)?.toDouble() ?? 160.0,
      weightKg: (map['weightKg'] as num?)?.toDouble() ?? 65.0,
      primaryGoal: map['primaryGoal'] as String? ?? 'Weight Loss & Caloric Deficit',
      dietPreference: map['dietPreference'] as String? ?? 'Non-Vegetarian',
      allergies: List<String>.from(map['allergies'] as List? ?? ['None']),
      dislikes: List<String>.from(map['dislikes'] as List? ?? []),
      medicalConditions: List<String>.from(map['medicalConditions'] as List? ?? ['None']),
      wakeUpTime: map['wakeUpTime'] as String? ?? '07:00 AM',
      bedTime: map['bedTime'] as String? ?? '10:30 PM',
      breakfastTime: map['breakfastTime'] as String? ?? '11:00 AM',
      lunchTime: map['lunchTime'] as String? ?? '03:00 PM',
      dinnerTime: map['dinnerTime'] as String? ?? '08:30 PM',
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
