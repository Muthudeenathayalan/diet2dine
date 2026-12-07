class DietitianModel {
  final String uid;
  final String email;
  final String displayName;
  final String role; // 'dietitian' or 'super_admin'
  final String specialization;
  final String phone;
  final String status; // 'active' or 'suspended'
  final bool isAvailable;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const DietitianModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.role = 'dietitian',
    this.specialization = 'Clinical Nutrition',
    this.phone = '',
    this.status = 'active',
    this.isAvailable = true,
    this.createdAt,
    this.updatedAt,
  });

  bool get isSuperAdmin => role == 'super_admin' || role == 'admin';
  bool get isActive => status == 'active';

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

  factory DietitianModel.fromMap(Map<String, dynamic> map, String docId) {
    return DietitianModel(
      uid: docId,
      email: map['email'] as String? ?? '',
      displayName: map['displayName'] as String? ?? 'Nutritionist',
      role: map['role'] as String? ?? 'dietitian',
      specialization: map['specialization'] as String? ?? 'Clinical Nutrition',
      phone: map['phone'] as String? ?? '',
      status: map['status'] as String? ?? 'active',
      isAvailable: map['isAvailable'] as bool? ?? true,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'role': role,
      'specialization': specialization,
      'phone': phone,
      'status': status,
      'isAvailable': isAvailable,
    };
  }
}

class DailyLogSummary {
  final String id;
  final String userId;
  final String date; // YYYY-MM-DD
  final int completedMealCount;
  final int totalMealCount;
  final Map<String, dynamic> meals;
  final DateTime? updatedAt;

  const DailyLogSummary({
    required this.id,
    required this.userId,
    required this.date,
    required this.completedMealCount,
    required this.totalMealCount,
    this.meals = const {},
    this.updatedAt,
  });

  static DateTime? _parseDate(dynamic val) {
    if (val == null) return null;
    if (val is DateTime) return val;
    try {
      return (val as dynamic).toDate() as DateTime?;
    } catch (_) {
      return null;
    }
  }

  factory DailyLogSummary.fromMap(Map<String, dynamic> map, String docId) {
    final rawMeals = map['meals'] is Map
        ? Map<String, dynamic>.from(map['meals'] as Map)
        : <String, dynamic>{};
    return DailyLogSummary(
      id: docId,
      userId: map['userId'] as String? ?? '',
      date: map['date'] as String? ?? '',
      completedMealCount:
          (map['completedMealCount'] as num?)?.toInt() ?? rawMeals.length,
      totalMealCount: (map['totalMealCount'] as num?)?.toInt() ?? 4,
      meals: rawMeals,
      updatedAt: _parseDate(map['updatedAt']),
    );
  }
}
