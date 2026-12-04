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
  });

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
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] is DateTime
                ? map['createdAt']
                : (map['createdAt'].toDate != null
                      ? map['createdAt'].toDate()
                      : null))
          : null,
      respondedAt: map['respondedAt'] != null
          ? (map['respondedAt'] is DateTime
                ? map['respondedAt']
                : (map['respondedAt'].toDate != null
                      ? map['respondedAt'].toDate()
                      : null))
          : null,
      respondedBy: map['respondedBy'] as String?,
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
    };
  }
}
