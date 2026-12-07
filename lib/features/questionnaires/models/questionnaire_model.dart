enum QuestionType {
  shortText,
  longText,
  number,
  singleChoice,
  multiChoice,
  date,
  fileUpload,
}

extension QuestionTypeX on QuestionType {
  String toValue() {
    switch (this) {
      case QuestionType.shortText:
        return 'short_text';
      case QuestionType.longText:
        return 'long_text';
      case QuestionType.number:
        return 'number';
      case QuestionType.singleChoice:
        return 'single_choice';
      case QuestionType.multiChoice:
        return 'multi_choice';
      case QuestionType.date:
        return 'date';
      case QuestionType.fileUpload:
        return 'file_upload';
    }
  }

  static QuestionType fromValue(String value) {
    switch (value) {
      case 'long_text':
        return QuestionType.longText;
      case 'number':
        return QuestionType.number;
      case 'single_choice':
        return QuestionType.singleChoice;
      case 'multi_choice':
        return QuestionType.multiChoice;
      case 'date':
        return QuestionType.date;
      case 'file_upload':
        return QuestionType.fileUpload;
      case 'short_text':
      default:
        return QuestionType.shortText;
    }
  }

  String get displayName {
    switch (this) {
      case QuestionType.shortText:
        return 'Short Text';
      case QuestionType.longText:
        return 'Long Text';
      case QuestionType.number:
        return 'Number with Unit';
      case QuestionType.singleChoice:
        return 'Single Choice';
      case QuestionType.multiChoice:
        return 'Multiple Choice';
      case QuestionType.date:
        return 'Date';
      case QuestionType.fileUpload:
        return 'Private File Upload';
    }
  }
}

class QuestionItem {
  final String id;
  final QuestionType type;
  final String label;
  final String? unit; // e.g. "kg", "cm", "years"
  final bool required;
  final List<String> options;
  final String? placeholder;
  final num? minValue;
  final num? maxValue;
  final String? fileType; // e.g. "pdf,image"
  final int order;

  const QuestionItem({
    required this.id,
    required this.type,
    required this.label,
    this.unit,
    this.required = true,
    this.options = const [],
    this.placeholder,
    this.minValue,
    this.maxValue,
    this.fileType,
    required this.order,
  });

  factory QuestionItem.fromMap(Map<String, dynamic> map) {
    return QuestionItem(
      id: map['id'] as String? ?? '',
      type: QuestionTypeX.fromValue(map['type'] as String? ?? 'short_text'),
      label: map['label'] as String? ?? '',
      unit: map['unit'] as String?,
      required: map['required'] as bool? ?? true,
      options:
          (map['options'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      placeholder: map['placeholder'] as String?,
      minValue: map['minValue'] as num?,
      maxValue: map['maxValue'] as num?,
      fileType: map['fileType'] as String?,
      order: map['order'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.toValue(),
      'label': label,
      if (unit != null) 'unit': unit,
      'required': required,
      'options': options,
      if (placeholder != null) 'placeholder': placeholder,
      if (minValue != null) 'minValue': minValue,
      if (maxValue != null) 'maxValue': maxValue,
      if (fileType != null) 'fileType': fileType,
      'order': order,
    };
  }
}

class QuestionnaireTemplate {
  final String id;
  final String title;
  final String description;
  final int version;
  final String status; // 'draft' or 'published'
  final String? createdBy;
  final DateTime? createdAt;
  final List<QuestionItem> questions;

  const QuestionnaireTemplate({
    required this.id,
    required this.title,
    required this.description,
    this.version = 1,
    this.status = 'published',
    this.createdBy,
    this.createdAt,
    this.questions = const [],
  });

  static DateTime? _parseCreatedAt(dynamic val) {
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

  factory QuestionnaireTemplate.fromMap(
    Map<String, dynamic> map,
    String docId,
  ) {
    final qList =
        (map['questions'] as List<dynamic>?)
            ?.map(
              (e) => QuestionItem.fromMap(Map<String, dynamic>.from(e as Map)),
            )
            .toList() ??
        [];
    qList.sort((a, b) => a.order.compareTo(b.order));

    return QuestionnaireTemplate(
      id: docId,
      title: map['title'] as String? ?? 'Questionnaire',
      description: map['description'] as String? ?? '',
      version: map['version'] as int? ?? 1,
      status: map['status'] as String? ?? 'published',
      createdBy: map['createdBy'] as String?,
      createdAt: _parseCreatedAt(map['createdAt']),
      questions: qList,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'version': version,
      'status': status,
      if (createdBy != null) 'createdBy': createdBy,
      'questions': questions.map((q) => q.toMap()).toList(),
    };
  }
}
