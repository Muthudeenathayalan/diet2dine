class MealLogModel {
  final String id;
  final String userId;
  final String planId;
  final int planVersion;
  final String mealId;
  final String mealName;
  final String localDate; // YYYY-MM-DD
  final bool completed;
  final DateTime? completedAt;

  const MealLogModel({
    required this.id,
    required this.userId,
    required this.planId,
    required this.planVersion,
    required this.mealId,
    required this.mealName,
    required this.localDate,
    required this.completed,
    this.completedAt,
  });

  factory MealLogModel.fromMap(Map<String, dynamic> map, String docId) {
    return MealLogModel(
      id: docId,
      userId: map['userId'] as String? ?? '',
      planId: map['planId'] as String? ?? '',
      planVersion: map['planVersion'] as int? ?? 1,
      mealId: map['mealId'] as String? ?? '',
      mealName: map['mealName'] as String? ?? '',
      localDate: map['localDate'] as String? ?? '',
      completed: map['completed'] as bool? ?? true,
      completedAt: map['completedAt'] != null
          ? (map['completedAt'] is DateTime
                ? map['completedAt']
                : (map['completedAt'].toDate != null
                      ? map['completedAt'].toDate()
                      : null))
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'planId': planId,
      'planVersion': planVersion,
      'mealId': mealId,
      'mealName': mealName,
      'localDate': localDate,
      'completed': completed,
    };
  }
}
