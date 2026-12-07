class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String role; // 'user', 'patient', 'dietitian', 'super_admin', or legacy 'admin'
  final String timezone; // default 'Asia/Kolkata'
  final int? age;
  final String? phone;
  final String? specialization;
  final String? assignedAdminId;
  final String? assignedAdminName;
  final String? currentPlanId;
  final int? currentPlanVersion;
  final bool hasActivePlan;
  final bool isAvailable;
  final String status;
  final String? preferredCallTime;
  final Map<String, dynamic>? sksPrescription;
  final Map<String, dynamic>? followUpPlan;
  final Map<String, dynamic>? clinicalIntake;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.role = 'user',
    this.timezone = 'Asia/Kolkata',
    this.age,
    this.phone,
    this.specialization,
    this.assignedAdminId,
    this.assignedAdminName,
    this.currentPlanId,
    this.currentPlanVersion,
    this.hasActivePlan = false,
    this.isAvailable = true,
    this.status = 'active',
    this.preferredCallTime,
    this.sksPrescription,
    this.followUpPlan,
    this.clinicalIntake,
    this.createdAt,
    this.updatedAt,
  });

  /// Normalized role identifier.
  String get normalizedRole => role.trim().toLowerCase();

  /// Platform-wide Super Admin (privileged management, dietitian provisioning, billing, audit).
  bool get isSuperAdmin =>
      normalizedRole == 'super_admin' || normalizedRole == 'admin';

  /// Clinical Dietitian managing assigned patients.
  bool get isDietitian => normalizedRole == 'dietitian';

  /// Any authorized portal staff (Super Admin or Dietitian).
  bool get isStaff => isSuperAdmin || isDietitian;

  /// Backwards-compatible getter for portal routing (derived strictly from role, never email/name).
  bool get isAdmin => isStaff;

  bool get isPatient => !isStaff;

  String get roleLabel {
    if (isSuperAdmin) return 'Super Admin';
    if (isDietitian) return 'Nutritionist';
    return 'Patient';
  }

  bool get hasPendingApproval =>
      status == 'pending_approval' ||
      status == 'submitted' ||
      status == 'needs_review';

  bool get dietitianApproved =>
      status == 'active' ||
      status == 'approved' ||
      hasActivePlan;

  static DateTime? _parseDateTime(dynamic val) {
    if (val == null) return null;
    if (val is DateTime) return val;
    if (val is String) return DateTime.tryParse(val);
    if (val is num) return DateTime.fromMillisecondsSinceEpoch(val.toInt());
    try {
      return (val as dynamic).toDate() as DateTime?;
    } catch (_) {
      return null;
    }
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    String computedStatus = map['status'] as String? ?? 'active';
    if (map['hasPendingApproval'] == true && computedStatus == 'active') {
      computedStatus = 'pending_approval';
    }
    return UserModel(
      uid: id,
      email: map['email'] as String? ?? '',
      displayName: map['displayName'] as String? ?? 'Member',
      role: map['role'] as String? ?? 'user',
      timezone: map['timezone'] as String? ?? 'Asia/Kolkata',
      age: (map['age'] as num?)?.toInt(),
      phone: map['phone'] as String?,
      specialization: map['specialization'] as String?,
      assignedAdminId: map['assignedAdminId'] as String?,
      assignedAdminName: map['assignedAdminName'] as String?,
      currentPlanId: map['currentPlanId'] as String?,
      currentPlanVersion: (map['currentPlanVersion'] as num?)?.toInt(),
      hasActivePlan: map['hasActivePlan'] as bool? ?? false,
      isAvailable: map['isAvailable'] as bool? ?? true,
      status: computedStatus,
      preferredCallTime: map['preferredCallTime'] as String?,
      sksPrescription: map['sksPrescription'] is Map
          ? Map<String, dynamic>.from(map['sksPrescription'] as Map)
          : null,
      followUpPlan: map['followUpPlan'] is Map
          ? Map<String, dynamic>.from(map['followUpPlan'] as Map)
          : null,
      clinicalIntake: map['clinicalIntake'] is Map
          ? Map<String, dynamic>.from(map['clinicalIntake'] as Map)
          : null,
      createdAt: _parseDateTime(map['createdAt']),
      updatedAt: _parseDateTime(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'role': role,
      'timezone': timezone,
      if (age != null) 'age': age,
      if (phone != null) 'phone': phone,
      if (specialization != null) 'specialization': specialization,
      if (assignedAdminId != null) 'assignedAdminId': assignedAdminId,
      if (assignedAdminName != null) 'assignedAdminName': assignedAdminName,
      if (currentPlanId != null) 'currentPlanId': currentPlanId,
      if (currentPlanVersion != null) 'currentPlanVersion': currentPlanVersion,
      'hasActivePlan': hasActivePlan,
      'isAvailable': isAvailable,
      'status': status,
      if (preferredCallTime != null) 'preferredCallTime': preferredCallTime,
      if (sksPrescription != null) 'sksPrescription': sksPrescription,
      if (followUpPlan != null) 'followUpPlan': followUpPlan,
      if (clinicalIntake != null) 'clinicalIntake': clinicalIntake,
    };
  }

  UserModel copyWith({
    String? displayName,
    String? role,
    String? timezone,
    int? age,
    String? phone,
    String? specialization,
    String? assignedAdminId,
    String? assignedAdminName,
    String? currentPlanId,
    int? currentPlanVersion,
    bool? hasActivePlan,
    bool? isAvailable,
    String? status,
    String? preferredCallTime,
    Map<String, dynamic>? sksPrescription,
    Map<String, dynamic>? followUpPlan,
    Map<String, dynamic>? clinicalIntake,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid,
      email: email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      timezone: timezone ?? this.timezone,
      age: age ?? this.age,
      phone: phone ?? this.phone,
      specialization: specialization ?? this.specialization,
      assignedAdminId: assignedAdminId ?? this.assignedAdminId,
      assignedAdminName: assignedAdminName ?? this.assignedAdminName,
      currentPlanId: currentPlanId ?? this.currentPlanId,
      currentPlanVersion: currentPlanVersion ?? this.currentPlanVersion,
      hasActivePlan: hasActivePlan ?? this.hasActivePlan,
      isAvailable: isAvailable ?? this.isAvailable,
      status: status ?? this.status,
      preferredCallTime: preferredCallTime ?? this.preferredCallTime,
      sksPrescription: sksPrescription ?? this.sksPrescription,
      followUpPlan: followUpPlan ?? this.followUpPlan,
      clinicalIntake: clinicalIntake ?? this.clinicalIntake,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
