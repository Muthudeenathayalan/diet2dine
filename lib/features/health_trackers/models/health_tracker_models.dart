import 'package:cloud_firestore/cloud_firestore.dart';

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
    return WeightLog(
      id: doc.id,
      userId: data['userId'] ?? '',
      weightKg: (data['weightKg'] as num?)?.toDouble() ?? 0.0,
      targetWeightKg: (data['targetWeightKg'] as num?)?.toDouble(),
      date: data['date'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'weightKg': weightKg,
    'targetWeightKg': targetWeightKg,
    'date': date,
    'timestamp': FieldValue.serverTimestamp(),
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
  final String quality; // 'Good', 'Fair', 'Poor'

  SleepLog({
    required this.id,
    required this.userId,
    required this.date,
    required this.hours,
    required this.bedtime,
    required this.wakeTime,
    required this.quality,
  });

  factory SleepLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SleepLog(
      id: doc.id,
      userId: data['userId'] ?? '',
      date: data['date'] ?? '',
      hours: (data['hours'] as num?)?.toDouble() ?? 7.0,
      bedtime: data['bedtime'] ?? '10:00 PM',
      wakeTime: data['wakeTime'] ?? '06:00 AM',
      quality: data['quality'] ?? 'Good',
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'date': date,
    'hours': hours,
    'bedtime': bedtime,
    'wakeTime': wakeTime,
    'quality': quality,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

class BglLog {
  final String id;
  final String userId;
  final String date;
  final double levelMgDl;
  final String context; // 'Fasting', 'Post-Meal', 'Random'
  final DateTime timestamp;

  BglLog({
    required this.id,
    required this.userId,
    required this.date,
    required this.levelMgDl,
    required this.context,
    required this.timestamp,
  });

  factory BglLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BglLog(
      id: doc.id,
      userId: data['userId'] ?? '',
      date: data['date'] ?? '',
      levelMgDl: (data['levelMgDl'] as num?)?.toDouble() ?? 0.0,
      context: data['context'] ?? 'Fasting',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'date': date,
    'levelMgDl': levelMgDl,
    'context': context,
    'timestamp': FieldValue.serverTimestamp(),
  };
}

class MedicationItem {
  final String id;
  final String userId;
  final String name;
  final String dosage;
  final String timing; // 'Morning', 'Afternoon', 'Night'
  final bool isTakenToday;

  MedicationItem({
    required this.id,
    required this.userId,
    required this.name,
    required this.dosage,
    required this.timing,
    this.isTakenToday = false,
  });

  factory MedicationItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MedicationItem(
      id: doc.id,
      userId: data['userId'] ?? '',
      name: data['name'] ?? '',
      dosage: data['dosage'] ?? '',
      timing: data['timing'] ?? 'Morning',
      isTakenToday: data['isTakenToday'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'name': name,
    'dosage': dosage,
    'timing': timing,
    'isTakenToday': isTakenToday,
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
  final String status; // 'Pending', 'Confirmed', 'Completed'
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
    'createdAt': FieldValue.serverTimestamp(),
  };
}
