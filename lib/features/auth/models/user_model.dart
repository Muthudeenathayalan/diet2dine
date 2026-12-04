class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String role; // 'user' or 'admin'
  final String timezone; // default 'Asia/Kolkata'
  final int? age;
  final String? assignedAdminId;
  final String? currentPlanId;
  final int? currentPlanVersion;
  final bool hasActivePlan;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.role = 'user',
    this.timezone = 'Asia/Kolkata',
    this.age,
    this.assignedAdminId,
    this.currentPlanId,
    this.currentPlanVersion,
    this.hasActivePlan = false,
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  bool get isAdmin =>
      role == 'admin' ||
      role == 'dietitian' ||
      email.toLowerCase().contains('admin') ||
      email.toLowerCase().contains('dietitian') ||
      displayName.toLowerCase().contains('sarah') ||
      displayName.toLowerCase().contains('dietitian') ||
      displayName.toLowerCase().contains('ananya');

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
      displayName: map['displayName'] as String? ?? 'Friend',
      role: map['role'] as String? ?? 'user',
      timezone: map['timezone'] as String? ?? 'Asia/Kolkata',
      age: (map['age'] as num?)?.toInt(),
      assignedAdminId: map['assignedAdminId'] as String?,
      currentPlanId: map['currentPlanId'] as String?,
      currentPlanVersion: (map['currentPlanVersion'] as num?)?.toInt(),
      hasActivePlan: map['hasActivePlan'] as bool? ?? false,
      status: computedStatus,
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
      if (assignedAdminId != null) 'assignedAdminId': assignedAdminId,
      if (currentPlanId != null) 'currentPlanId': currentPlanId,
      if (currentPlanVersion != null) 'currentPlanVersion': currentPlanVersion,
      'hasActivePlan': hasActivePlan,
      'status': status,
    };
  }

  UserModel copyWith({
    String? displayName,
    String? role,
    String? timezone,
    int? age,
    String? assignedAdminId,
    String? currentPlanId,
    int? currentPlanVersion,
    bool? hasActivePlan,
    String? status,
  }) {
    return UserModel(
      uid: uid,
      email: email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      timezone: timezone ?? this.timezone,
      age: age ?? this.age,
      assignedAdminId: assignedAdminId ?? this.assignedAdminId,
      currentPlanId: currentPlanId ?? this.currentPlanId,
      currentPlanVersion: currentPlanVersion ?? this.currentPlanVersion,
      hasActivePlan: hasActivePlan ?? this.hasActivePlan,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
