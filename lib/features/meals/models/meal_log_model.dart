class MealLogModel {
  final String id;
  final String userId;
  final String planId;
  final int planVersion;
  final String mealId;
  final String mealName;
  final String localDate; // YYYY-MM-DD
  final bool completed;
  final String status; // 'completed', 'partial', 'skipped'
  final String? actualQuantity;
  final String? skipReason;
  final DateTime? completedAt;
  final String? photoUrl;
  final String? patientNote;
  final bool reviewed;
  final String? dietitianFeedback;
  final String? reviewedBy;
  final DateTime? reviewedAt;

  const MealLogModel({
    required this.id,
    required this.userId,
    required this.planId,
    required this.planVersion,
    required this.mealId,
    required this.mealName,
    required this.localDate,
    required this.completed,
    this.status = 'completed',
    this.actualQuantity,
    this.skipReason,
    this.completedAt,
    this.photoUrl,
    this.patientNote,
    this.reviewed = false,
    this.dietitianFeedback,
    this.reviewedBy,
    this.reviewedAt,
  });

  bool get isCompleted => status == 'completed' || (completed && status != 'partial' && status != 'skipped');
  bool get isPartial => status == 'partial';
  bool get isSkipped => status == 'skipped';

  static DateTime? _parseDate(dynamic val) {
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

  factory MealLogModel.fromMap(Map<String, dynamic> map, String docId) {
    final comp = map['completed'] as bool? ?? true;
    final parsedStatus = (map['status'] as String?) ??
        (comp ? 'completed' : 'skipped');
    return MealLogModel(
      id: docId,
      userId: map['userId'] as String? ?? '',
      planId: map['planId'] as String? ?? '',
      planVersion: (map['planVersion'] as num?)?.toInt() ?? 1,
      mealId: (map['mealId'] ?? map['slotId']) as String? ?? '',
      mealName: map['mealName'] as String? ?? '',
      localDate: map['localDate'] as String? ?? '',
      completed: comp,
      status: parsedStatus,
      actualQuantity: map['actualQuantity'] as String?,
      skipReason: map['skipReason'] as String?,
      completedAt: _parseDate(map['completedAt']),
      photoUrl: map['photoUrl'] as String?,
      patientNote: map['patientNote'] as String?,
      reviewed: map['reviewed'] as bool? ?? false,
      dietitianFeedback: map['dietitianFeedback'] as String?,
      reviewedBy: map['reviewedBy'] as String?,
      reviewedAt: _parseDate(map['reviewedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'planId': planId,
      'planVersion': planVersion,
      'mealId': mealId,
      'slotId': mealId,
      'mealName': mealName,
      'localDate': localDate,
      'completed': completed,
      'status': status,
      if (actualQuantity != null) 'actualQuantity': actualQuantity,
      if (skipReason != null) 'skipReason': skipReason,
      if (photoUrl != null) 'photoUrl': photoUrl,
      if (patientNote != null) 'patientNote': patientNote,
      'reviewed': reviewed,
      if (dietitianFeedback != null) 'dietitianFeedback': dietitianFeedback,
      if (reviewedBy != null) 'reviewedBy': reviewedBy,
    };
  }
}
