class HelpRequestMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String senderRole; // 'patient' | 'admin'
  final String text;
  final DateTime? sentAt;

  const HelpRequestMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.text,
    this.sentAt,
  });

  bool get isPatient => senderRole == 'patient';
  bool get isAdmin => senderRole == 'admin';

  factory HelpRequestMessage.fromMap(Map<String, dynamic> map) {
    return HelpRequestMessage(
      id: map['id'] as String? ?? '',
      senderId: map['senderId'] as String? ?? '',
      senderName: map['senderName'] as String? ??
          ((map['senderRole'] == 'admin') ? 'Nutritionist' : 'Patient'),
      senderRole: map['senderRole'] as String? ?? 'patient',
      text: map['text'] as String? ?? '',
      sentAt: HelpRequestModel._parseDate(map['sentAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'senderName': senderName,
      'senderRole': senderRole,
      'text': text,
      'sentAt': (sentAt ?? DateTime.now()).toIso8601String(),
    };
  }
}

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
  final DateTime? updatedAt;
  final String? respondedBy;
  final String? respondedByName;
  final bool unreadByAdmin;
  final bool unreadByPatient;
  final List<HelpRequestMessage> messages;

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
    this.updatedAt,
    this.respondedBy,
    this.respondedByName,
    this.unreadByAdmin = true,
    this.unreadByPatient = false,
    this.messages = const [],
  });

  /// Chronological message thread across both legacy single-turn requests and
  /// multi-message conversation threads.
  List<HelpRequestMessage> get effectiveThread {
    if (messages.isNotEmpty) {
      final sorted = List<HelpRequestMessage>.from(messages)
        ..sort(
          (a, b) => (a.sentAt ?? DateTime(2000)).compareTo(
            b.sentAt ?? DateTime(2000),
          ),
        );
      return sorted;
    }

    final fallback = <HelpRequestMessage>[];
    if (message.trim().isNotEmpty) {
      fallback.add(
        HelpRequestMessage(
          id: '${id}_initial',
          senderId: userId,
          senderName: userName,
          senderRole: 'patient',
          text: message.trim(),
          sentAt: createdAt,
        ),
      );
    }
    if (adminResponse != null && adminResponse!.trim().isNotEmpty) {
      fallback.add(
        HelpRequestMessage(
          id: '${id}_reply',
          senderId: respondedBy ?? 'nutritionist',
          senderName: respondedByName ?? 'Nutritionist',
          senderRole: 'admin',
          text: adminResponse!.trim(),
          sentAt: respondedAt ?? updatedAt ?? createdAt,
        ),
      );
    }
    return fallback;
  }

  DateTime get latestActivityAt {
    final thread = effectiveThread;
    if (thread.isNotEmpty && thread.last.sentAt != null) {
      return thread.last.sentAt!;
    }
    return updatedAt ?? respondedAt ?? createdAt ?? DateTime(2000);
  }

  String get latestPreviewText {
    final thread = effectiveThread;
    if (thread.isNotEmpty) return thread.last.text;
    if (adminResponse != null && adminResponse!.trim().isNotEmpty) {
      return adminResponse!.trim();
    }
    return message;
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

  factory HelpRequestModel.fromMap(Map<String, dynamic> map, String docId) {
    final rawMsgs = map['messages'];
    final parsedMsgs = <HelpRequestMessage>[];
    if (rawMsgs is List) {
      for (final item in rawMsgs) {
        if (item is Map) {
          parsedMsgs.add(
            HelpRequestMessage.fromMap(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return HelpRequestModel(
      id: docId,
      userId: map['userId'] as String? ?? '',
      userName: map['userName'] as String? ?? 'Patient',
      userEmail: map['userEmail'] as String? ?? '',
      planId: map['planId'] as String?,
      mealId: map['mealId'] as String?,
      mealName: map['mealName'] as String?,
      subject: map['subject'] as String? ?? 'Care Request',
      message: map['message'] as String? ?? '',
      category: map['category'] as String?,
      status: map['status'] as String? ?? 'open',
      adminResponse: map['adminResponse'] as String?,
      createdAt: _parseDate(map['createdAt']),
      respondedAt: _parseDate(map['respondedAt']),
      updatedAt: _parseDate(map['updatedAt']),
      respondedBy: map['respondedBy'] as String?,
      respondedByName: map['respondedByName'] as String?,
      unreadByAdmin: map['unreadByAdmin'] as bool? ??
          ((map['status'] as String? ?? 'open') == 'open'),
      unreadByPatient: map['unreadByPatient'] as bool? ?? false,
      messages: parsedMsgs,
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
      if (respondedByName != null) 'respondedByName': respondedByName,
      'messages': messages.map((m) => m.toMap()).toList(),
    };
  }
}
