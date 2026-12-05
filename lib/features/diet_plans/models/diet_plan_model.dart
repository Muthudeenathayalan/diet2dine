import 'meal_model.dart';

class DietPlanModel {
  final String planId;
  final String userId;
  final String title;
  final String notes;
  final int version;
  final String effectiveStartDate; // Format: YYYY-MM-DD
  final String? effectiveEndDate; // Format: YYYY-MM-DD
  final int durationDays;
  final Map<String, String> selectedComboIds;
  final String status; // 'draft' or 'published'
  final List<MealModel> meals;
  final DateTime? publishedAt;
  final String? publishedBy;
  final DateTime? updatedAt;

  const DietPlanModel({
    required this.planId,
    required this.userId,
    required this.title,
    this.notes = '',
    this.version = 1,
    required this.effectiveStartDate,
    this.effectiveEndDate,
    this.durationDays = 14,
    this.selectedComboIds = const {},
    this.status = 'published',
    this.meals = const [],
    this.publishedAt,
    this.publishedBy,
    this.updatedAt,
  });

  bool get isDraft => status == 'draft';
  bool get isPublished => status == 'published';
  bool get isArchived => status == 'archived';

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

  factory DietPlanModel.fromMap(Map<String, dynamic> map, String docId) {
    final rawMeals =
        (map['meals'] as List<dynamic>?)
            ?.map((e) => MealModel.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList() ??
        [];
    rawMeals.sort((a, b) => a.order.compareTo(b.order));

    return DietPlanModel(
      planId: docId,
      userId: map['userId'] as String? ?? '',
      title: map['title'] as String? ?? 'Diet Plan',
      notes: map['notes'] as String? ?? '',
      version: (map['version'] as num?)?.toInt() ?? 1,
      effectiveStartDate: map['effectiveStartDate'] as String? ?? '',
      effectiveEndDate: map['effectiveEndDate'] as String?,
      durationDays: (map['durationDays'] as num?)?.toInt() ?? 14,
      selectedComboIds: map['selectedComboIds'] is Map
          ? Map<String, String>.from(
              (map['selectedComboIds'] as Map).map(
                (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
              ),
            )
          : const {},
      status: map['status'] as String? ?? 'published',
      meals: rawMeals,
      publishedAt: _parseDateTime(map['publishedAt']),
      publishedBy: map['publishedBy'] as String?,
      updatedAt: _parseDateTime(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'planId': planId,
      'userId': userId,
      'title': title,
      'notes': notes,
      'version': version,
      'effectiveStartDate': effectiveStartDate,
      if (effectiveEndDate != null) 'effectiveEndDate': effectiveEndDate,
      'durationDays': durationDays,
      if (selectedComboIds.isNotEmpty) 'selectedComboIds': selectedComboIds,
      'status': status,
      'meals': meals.map((m) => m.toMap()).toList(),
      if (publishedBy != null) 'publishedBy': publishedBy,
    };
  }

  DietPlanModel copyWith({
    String? planId,
    String? userId,
    String? title,
    String? notes,
    int? version,
    String? effectiveStartDate,
    String? effectiveEndDate,
    int? durationDays,
    Map<String, String>? selectedComboIds,
    String? status,
    List<MealModel>? meals,
    DateTime? publishedAt,
    String? publishedBy,
    DateTime? updatedAt,
  }) {
    return DietPlanModel(
      planId: planId ?? this.planId,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      version: version ?? this.version,
      effectiveStartDate: effectiveStartDate ?? this.effectiveStartDate,
      effectiveEndDate: effectiveEndDate ?? this.effectiveEndDate,
      durationDays: durationDays ?? this.durationDays,
      selectedComboIds: selectedComboIds ?? this.selectedComboIds,
      status: status ?? this.status,
      meals: meals ?? this.meals,
      publishedAt: publishedAt ?? this.publishedAt,
      publishedBy: publishedBy ?? this.publishedBy,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
