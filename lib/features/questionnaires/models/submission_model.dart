class QuestionResponse {
  final String label;
  final dynamic value;

  const QuestionResponse({required this.label, required this.value});

  factory QuestionResponse.fromMap(Map<String, dynamic> map) {
    return QuestionResponse(
      label: map['label'] as String? ?? '',
      value: map['value'],
    );
  }

  Map<String, dynamic> toMap() {
    return {'label': label, 'value': value};
  }
}

class QuestionnaireSubmission {
  final String id;
  final String questionnaireId;
  final int questionnaireVersion;
  final String userId;
  final String? userName;
  final String status; // 'draft', 'submitted', 'needs-information', 'reviewed'
  final String? adminClarificationRequest;
  final Map<String, QuestionResponse> responses;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final DateTime? updatedAt;

  const QuestionnaireSubmission({
    required this.id,
    required this.questionnaireId,
    required this.questionnaireVersion,
    required this.userId,
    this.userName,
    this.status = 'submitted',
    this.adminClarificationRequest,
    this.responses = const {},
    this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.updatedAt,
  });

  factory QuestionnaireSubmission.fromMap(
    Map<String, dynamic> map,
    String docId,
  ) {
    final respRaw = map['responses'] as Map<String, dynamic>? ?? {};
    final parsedResponses = <String, QuestionResponse>{};
    respRaw.forEach((k, v) {
      if (v is Map) {
        parsedResponses[k] = QuestionResponse.fromMap(
          Map<String, dynamic>.from(v),
        );
      } else {
        parsedResponses[k] = QuestionResponse(label: k, value: v);
      }
    });

    return QuestionnaireSubmission(
      id: docId,
      questionnaireId: map['questionnaireId'] as String? ?? '',
      questionnaireVersion: map['questionnaireVersion'] as int? ?? 1,
      userId: map['userId'] as String? ?? '',
      userName: map['userName'] as String?,
      status: map['status'] as String? ?? 'submitted',
      adminClarificationRequest: map['adminClarificationRequest'] as String?,
      responses: parsedResponses,
      submittedAt: map['submittedAt'] != null
          ? (map['submittedAt'] is DateTime
                ? map['submittedAt']
                : (map['submittedAt'].toDate != null
                      ? map['submittedAt'].toDate()
                      : null))
          : null,
      reviewedAt: map['reviewedAt'] != null
          ? (map['reviewedAt'] is DateTime
                ? map['reviewedAt']
                : (map['reviewedAt'].toDate != null
                      ? map['reviewedAt'].toDate()
                      : null))
          : null,
      reviewedBy: map['reviewedBy'] as String?,
      updatedAt: map['updatedAt'] != null
          ? (map['updatedAt'] is DateTime
                ? map['updatedAt']
                : (map['updatedAt'].toDate != null
                      ? map['updatedAt'].toDate()
                      : null))
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'questionnaireId': questionnaireId,
      'questionnaireVersion': questionnaireVersion,
      'userId': userId,
      if (userName != null) 'userName': userName,
      'status': status,
      if (adminClarificationRequest != null)
        'adminClarificationRequest': adminClarificationRequest,
      'responses': responses.map((k, v) => MapEntry(k, v.toMap())),
    };
  }
}

class QuestionnaireAssignment {
  final String id;
  final String questionnaireId;
  final String userId;
  final String? assignedBy;
  final DateTime? assignedAt;
  final String status;

  const QuestionnaireAssignment({
    required this.id,
    required this.questionnaireId,
    required this.userId,
    this.assignedBy,
    this.assignedAt,
    this.status = 'assigned',
  });

  factory QuestionnaireAssignment.fromMap(
    Map<String, dynamic> map,
    String docId,
  ) {
    return QuestionnaireAssignment(
      id: docId,
      questionnaireId: map['questionnaireId'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      assignedBy: map['assignedBy'] as String?,
      status: map['status'] as String? ?? 'assigned',
      assignedAt: map['assignedAt'] != null
          ? (map['assignedAt'] is DateTime
                ? map['assignedAt']
                : (map['assignedAt'].toDate != null
                      ? map['assignedAt'].toDate()
                      : null))
          : null,
    );
  }
}
