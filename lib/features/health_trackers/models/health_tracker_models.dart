import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class WeightLog {
  final String id;
  final String userId;
  final double weightKg;
  final double? targetWeightKg;
  final String date;
  final DateTime timestamp;

  WeightLog({
    required this.id,
    required this.userId,
    required this.weightKg,
    this.targetWeightKg,
    required this.date,
    required this.timestamp,
  });

  factory WeightLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawTs = data['timestamp'] ?? data['loggedAt'];
    DateTime parsedTs = DateTime.now();
    if (rawTs is Timestamp) {
      parsedTs = rawTs.toDate();
    } else if (rawTs is DateTime) {
      parsedTs = rawTs;
    } else if (rawTs is String) {
      parsedTs = DateTime.tryParse(rawTs) ?? DateTime.now();
    }
    return WeightLog(
      id: doc.id,
      userId: data['userId'] ?? '',
      weightKg: ((data['weightKg'] ?? data['weight']) as num?)?.toDouble() ?? 0.0,
      targetWeightKg: (data['targetWeightKg'] as num?)?.toDouble(),
      date: data['date'] ?? '',
      timestamp: parsedTs,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'weightKg': weightKg,
    'weight': weightKg,
    if (targetWeightKg != null) 'targetWeightKg': targetWeightKg,
    'date': date,
    'timestamp': FieldValue.serverTimestamp(),
    'loggedAt': FieldValue.serverTimestamp(),
  };
}

class WaterLog {
  final String id;
  final String userId;
  final String date;
  final int glasses; // 250ml each
  final int targetGlasses;

  WaterLog({
    required this.id,
    required this.userId,
    required this.date,
    required this.glasses,
    this.targetGlasses = 8,
  });

  factory WaterLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return WaterLog(
      id: doc.id,
      userId: data['userId'] ?? '',
      date: data['date'] ?? '',
      glasses: (data['glasses'] as num?)?.toInt() ?? 0,
      targetGlasses: (data['targetGlasses'] as num?)?.toInt() ?? 8,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'date': date,
    'glasses': glasses,
    'targetGlasses': targetGlasses,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

class StepLog {
  final String id;
  final String userId;
  final String date;
  final int steps;
  final int goalSteps;

  StepLog({
    required this.id,
    required this.userId,
    required this.date,
    required this.steps,
    this.goalSteps = 6000,
  });

  factory StepLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StepLog(
      id: doc.id,
      userId: data['userId'] ?? '',
      date: data['date'] ?? '',
      steps: (data['steps'] as num?)?.toInt() ?? 0,
      goalSteps: (data['goalSteps'] as num?)?.toInt() ?? 6000,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'date': date,
    'steps': steps,
    'goalSteps': goalSteps,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

class SleepLog {
  final String id;
  final String userId;
  final String date;
  final double hours;
  final String bedtime;
  final String wakeTime;
  final String quality; // 'Good', 'Fair', 'Restless'
  final bool isCustomTime;

  SleepLog({
    required this.id,
    required this.userId,
    required this.date,
    required this.hours,
    required this.bedtime,
    required this.wakeTime,
    required this.quality,
    this.isCustomTime = false,
  });

  /// Parses 12h ('10:30 PM', '6:00 am') or 24h ('22:30', '06:00') strings.
  static TimeOfDay? parseTimeString(String input) {
    final raw = input.trim().toUpperCase();
    if (raw.isEmpty) return null;

    final twelveHour = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$').firstMatch(raw);
    if (twelveHour != null) {
      final h = int.tryParse(twelveHour.group(1)!);
      final m = int.tryParse(twelveHour.group(2)!);
      final period = twelveHour.group(3)!;
      if (h == null || m == null || h < 1 || h > 12 || m < 0 || m > 59) {
        return null;
      }
      var hour24 = h % 12;
      if (period == 'PM') hour24 += 12;
      return TimeOfDay(hour: hour24, minute: m);
    }

    final twentyFourHour = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(raw);
    if (twentyFourHour != null) {
      final h = int.tryParse(twentyFourHour.group(1)!);
      final m = int.tryParse(twentyFourHour.group(2)!);
      if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
        return null;
      }
      return TimeOfDay(hour: h, minute: m);
    }
    return null;
  }

  static String formatTimeOfDay(TimeOfDay tod) {
    final period = tod.hour >= 12 ? 'PM' : 'AM';
    final h12 = (tod.hour % 12 == 0) ? 12 : (tod.hour % 12);
    final hStr = h12.toString().padLeft(2, '0');
    final mStr = tod.minute.toString().padLeft(2, '0');
    return '$hStr:$mStr $period';
  }

  /// Calculates total sleep duration in hours, supporting overnight crossing.
  static double calculateDurationHours(TimeOfDay bedtime, TimeOfDay wakeTime) {
    final bedMins = bedtime.hour * 60 + bedtime.minute;
    final wakeMins = wakeTime.hour * 60 + wakeTime.minute;
    var diffMins = wakeMins - bedMins;
    if (diffMins <= 0) {
      diffMins += 24 * 60;
    }
    return double.parse((diffMins / 60.0).toStringAsFixed(1));
  }

  factory SleepLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SleepLog(
      id: doc.id,
      userId: data['userId'] ?? '',
      date: data['date'] ?? '',
      hours: (data['hours'] as num?)?.toDouble() ?? 7.0,
      bedtime: data['bedtime'] ?? '10:30 PM',
      wakeTime: data['wakeTime'] ?? '06:00 AM',
      quality: data['quality'] ?? 'Good',
      isCustomTime: data['isCustomTime'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'date': date,
    'hours': hours,
    'bedtime': bedtime,
    'wakeTime': wakeTime,
    'quality': quality,
    'isCustomTime': isCustomTime,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

class BglLog {
  final String id;
  final String userId;
  final String date;
  final double levelMgDl;
  final String unit;
  final String context; // 'Fasting', 'Before meal', 'After meal', 'Bedtime', 'Random', 'Custom'
  final String? customContext;
  final DateTime timestamp;

  BglLog({
    required this.id,
    required this.userId,
    required this.date,
    required this.levelMgDl,
    this.unit = 'mg/dL',
    required this.context,
    this.customContext,
    required this.timestamp,
  });

  String get displayContext {
    if (customContext != null && customContext!.trim().isNotEmpty) {
      return customContext!.trim();
    }
    return context;
  }

  factory BglLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawCtx = (data['context'] as String? ?? 'Fasting').trim();
    final rawCustom = (data['customContext'] as String?)?.trim();
    DateTime ts = DateTime.now();
    final rawTs = data['timestamp'];
    if (rawTs is Timestamp) {
      ts = rawTs.toDate();
    } else if (rawTs is String) {
      ts = DateTime.tryParse(rawTs) ?? ts;
    }
    return BglLog(
      id: doc.id,
      userId: data['userId'] ?? '',
      date: data['date'] ?? '',
      levelMgDl: (data['levelMgDl'] as num?)?.toDouble() ?? 0.0,
      unit: (data['unit'] as String?) ?? 'mg/dL',
      context: rawCtx,
      customContext: rawCustom,
      timestamp: ts,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'date': date,
    'levelMgDl': levelMgDl,
    'unit': unit,
    'context': context,
    if (customContext != null && customContext!.trim().isNotEmpty)
      'customContext': customContext!.trim(),
    'timestamp': Timestamp.fromDate(timestamp),
    'createdAt': FieldValue.serverTimestamp(),
  };
}

class MedicationItem {
  final String id;
  final String userId;
  final String name;
  final String dosage;
  final String timing; // 'Morning', 'Afternoon', 'Night'
  final bool isTakenToday;
  final String? lastTakenDate;

  MedicationItem({
    required this.id,
    required this.userId,
    required this.name,
    required this.dosage,
    required this.timing,
    this.isTakenToday = false,
    this.lastTakenDate,
  });

  bool get effectiveTakenToday {
    if (!isTakenToday) return false;
    if (lastTakenDate == null || lastTakenDate!.isEmpty) return true;
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return lastTakenDate == today;
  }

  factory MedicationItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawTaken = data['isTakenToday'] ?? false;
    final rawDate = data['lastTakenDate'] as String?;
    return MedicationItem(
      id: doc.id,
      userId: data['userId'] ?? '',
      name: data['name'] ?? '',
      dosage: data['dosage'] ?? '',
      timing: data['timing'] ?? 'Morning',
      isTakenToday: rawTaken,
      lastTakenDate: rawDate,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'name': name,
    'dosage': dosage,
    'timing': timing,
    'isTakenToday': isTakenToday,
    if (lastTakenDate != null) 'lastTakenDate': lastTakenDate,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

class WorkoutItem {
  final String id;
  final String title;
  final String duration;
  final String intensity;
  final String description;
  final bool isCompleted;

  WorkoutItem({
    required this.id,
    required this.title,
    required this.duration,
    required this.intensity,
    required this.description,
    this.isCompleted = false,
  });
}

class WorkoutLogEntry {
  final String id;
  final String userId;
  final String workoutId;
  final String title;
  final String duration;
  final String intensity;
  final String date;
  final bool completed;
  final DateTime timestamp;

  WorkoutLogEntry({
    required this.id,
    required this.userId,
    required this.workoutId,
    required this.title,
    required this.duration,
    required this.intensity,
    required this.date,
    required this.completed,
    required this.timestamp,
  });

  factory WorkoutLogEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return WorkoutLogEntry(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      workoutId: data['workoutId'] as String? ?? '',
      title: data['title'] as String? ?? 'Workout',
      duration: data['duration'] as String? ?? '15 Mins',
      intensity: data['intensity'] as String? ?? 'Moderate',
      date: data['date'] as String? ?? '',
      completed: data['completed'] as bool? ?? true,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'workoutId': workoutId,
    'title': title,
    'duration': duration,
    'intensity': intensity,
    'date': date,
    'completed': completed,
    'timestamp': FieldValue.serverTimestamp(),
  };
}

class RecipeItem {
  final String id;
  final String title;
  final String category; // 'Breakfast', 'Lunch', 'Dinner', 'Snacks'
  final int calories;
  final String prepTime;
  final List<String> ingredients;
  final String instructions;

  RecipeItem({
    required this.id,
    required this.title,
    required this.category,
    required this.calories,
    required this.prepTime,
    required this.ingredients,
    required this.instructions,
  });
}

class BillItem {
  final String id;
  final String invoiceNo;
  final String serviceName;
  final double amount;
  final String date;
  final String status; // 'Paid', 'Pending'

  BillItem({
    required this.id,
    required this.invoiceNo,
    required this.serviceName,
    required this.amount,
    required this.date,
    required this.status,
  });
}

class ConsultationBooking {
  final String id;
  final String userId;
  final String patientName;
  final String phone;
  final String age;
  final String healthGoals;
  final String medicalNotes;
  final String preferredDate;
  final String preferredTimeSlot;
  final String status; // 'Pending', 'Confirmed', 'Completed', 'Cancelled'
  final String? assignedDietitianId;
  final String? assignedDietitianName;
  final String? dietitianNotes;
  final DateTime createdAt;

  ConsultationBooking({
    required this.id,
    required this.userId,
    required this.patientName,
    required this.phone,
    required this.age,
    required this.healthGoals,
    required this.medicalNotes,
    required this.preferredDate,
    required this.preferredTimeSlot,
    required this.status,
    this.assignedDietitianId,
    this.assignedDietitianName,
    this.dietitianNotes,
    required this.createdAt,
  });

  factory ConsultationBooking.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ConsultationBooking(
      id: doc.id,
      userId: data['userId'] ?? '',
      patientName: data['patientName'] ?? '',
      phone: data['phone'] ?? '',
      age: data['age'] ?? '',
      healthGoals: data['healthGoals'] ?? '',
      medicalNotes: data['medicalNotes'] ?? '',
      preferredDate: data['preferredDate'] ?? '',
      preferredTimeSlot: data['preferredTimeSlot'] ?? '',
      status: data['status'] ?? 'Pending',
      assignedDietitianId: data['assignedDietitianId'] as String?,
      assignedDietitianName: data['assignedDietitianName'] as String?,
      dietitianNotes: data['dietitianNotes'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'patientName': patientName,
    'phone': phone,
    'age': age,
    'healthGoals': healthGoals,
    'medicalNotes': medicalNotes,
    'preferredDate': preferredDate,
    'preferredTimeSlot': preferredTimeSlot,
    'status': status,
    if (assignedDietitianId != null) 'assignedDietitianId': assignedDietitianId,
    if (assignedDietitianName != null) 'assignedDietitianName': assignedDietitianName,
    if (dietitianNotes != null) 'dietitianNotes': dietitianNotes,
    'createdAt': FieldValue.serverTimestamp(),
  };
}

class MedicalReportItem {
  final String id;
  final String userId;
  final String title;
  final String category; // 'Lab Report', 'Prescription', 'Scan'
  final String fileName;
  final String fileUrl;
  final String storagePath;
  final String uploadedBy;
  final String? uploadedByName;
  final String? patientName;
  final String status; // 'Pending Review', 'Reviewed'
  final String? clinicalNotes;
  final DateTime createdAt;

  MedicalReportItem({
    required this.id,
    required this.userId,
    required this.title,
    required this.category,
    required this.fileName,
    required this.fileUrl,
    required this.storagePath,
    required this.uploadedBy,
    this.uploadedByName,
    this.patientName,
    this.status = 'Pending Review',
    this.clinicalNotes,
    required this.createdAt,
  });

  factory MedicalReportItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MedicalReportItem(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      title: data['title'] as String? ?? 'Medical Report',
      category: data['category'] as String? ?? 'Lab Report',
      fileName: data['fileName'] as String? ?? 'report.pdf',
      fileUrl: data['fileUrl'] as String? ?? '',
      storagePath: data['storagePath'] as String? ?? '',
      uploadedBy: data['uploadedBy'] as String? ?? '',
      uploadedByName: data['uploadedByName'] as String?,
      patientName: data['patientName'] as String?,
      status: data['status'] as String? ?? 'Pending Review',
      clinicalNotes: data['clinicalNotes'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'title': title,
    'category': category,
    'fileName': fileName,
    'fileUrl': fileUrl,
    'storagePath': storagePath,
    'uploadedBy': uploadedBy,
    if (uploadedByName != null && uploadedByName!.trim().isNotEmpty)
      'uploadedByName': uploadedByName!.trim(),
    if (patientName != null && patientName!.trim().isNotEmpty)
      'patientName': patientName!.trim(),
    'status': status,
    if (clinicalNotes != null) 'clinicalNotes': clinicalNotes,
    'createdAt': FieldValue.serverTimestamp(),
  };
}

class InvoiceItem {
  final String id;
  final String userId;
  final String patientName;
  final String invoiceNo;
  final String serviceName;
  final double amount;
  final String currency;
  final String date;
  final String status; // 'Paid', 'Pending', 'Overdue'
  final String? notes;
  final DateTime createdAt;

  InvoiceItem({
    required this.id,
    required this.userId,
    required this.patientName,
    required this.invoiceNo,
    required this.serviceName,
    required this.amount,
    this.currency = 'INR',
    required this.date,
    required this.status,
    this.notes,
    required this.createdAt,
  });

  factory InvoiceItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return InvoiceItem(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      patientName: data['patientName'] as String? ?? 'Patient',
      invoiceNo: data['invoiceNo'] as String? ?? doc.id,
      serviceName: data['serviceName'] as String? ?? 'Clinical Nutrition Plan',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      currency: data['currency'] as String? ?? 'INR',
      date: data['date'] as String? ?? '',
      status: data['status'] as String? ?? 'Pending',
      notes: data['notes'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'patientName': patientName,
    'invoiceNo': invoiceNo,
    'serviceName': serviceName,
    'amount': amount,
    'currency': currency,
    'date': date,
    'status': status,
    if (notes != null) 'notes': notes,
    'createdAt': FieldValue.serverTimestamp(),
  };
}
