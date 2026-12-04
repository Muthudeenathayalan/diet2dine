class HelpRequestModel {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String? planId;
  final String? mealId;
  final String? mealName;
  final String subject;
  final String message;
  final String? category;
  final String status; // 'open' or 'resolved'
  final String? adminResponse;
  final DateTime? createdAt;
  final DateTime? respondedAt;
  final String? respondedBy;
  final bool unreadByAdmin;
  final bool unreadByPatient;

  const HelpRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    this.planId,
    this.mealId,
    this.mealName,
    required this.subject,
    required this.message,
    this.category,
    this.status = 'open',
    this.adminResponse,
    this.createdAt,
    this.respondedAt,
    this.respondedBy,
    this.unreadByAdmin = true,
    this.unreadByPatient = false,
  });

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

  factory HelpRequestModel.fromMap(Map<String, dynamic> map, String docId) {
    return HelpRequestModel(
      id: docId,
      userId: map['userId'] as String? ?? '',
      userName: map['userName'] as String? ?? 'Patient',
      userEmail: map['userEmail'] as String? ?? '',
      planId: map['planId'] as String?,
      mealId: map['mealId'] as String?,
      mealName: map['mealName'] as String?,
      subject: map['subject'] as String? ?? 'Help Request',
      message: map['message'] as String? ?? '',
      category: map['category'] as String?,
      status: map['status'] as String? ?? 'open',
      adminResponse: map['adminResponse'] as String?,
      createdAt: _parseDate(map['createdAt']),
      respondedAt: _parseDate(map['respondedAt']),
      respondedBy: map['respondedBy'] as String?,
      unreadByAdmin: map['unreadByAdmin'] as bool? ??
          ((map['status'] as String? ?? 'open') == 'open'),
      unreadByPatient: map['unreadByPatient'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      if (planId != null) 'planId': planId,
      if (mealId != null) 'mealId': mealId,
      if (mealName != null) 'mealName': mealName,
      'subject': subject,
      'message': message,
      if (category != null) 'category': category,
      'status': status,
      if (adminResponse != null) 'adminResponse': adminResponse,
      'unreadByAdmin': unreadByAdmin,
      'unreadByPatient': unreadByPatient,
    };
  }
}
