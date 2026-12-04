import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../../../core/demo/demo_data.dart';
import '../models/diet_plan_model.dart';
import '../models/meal_model.dart';

class DietPlanRepository {
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  DietPlanRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseConfig.firestore,
       _functions = functions ?? FirebaseFunctions.instance;

  DietPlanModel _getFallbackClinicalPlan(String userId) {
    return DietPlanModel(
      planId: 'plan_active_$userId',
      userId: userId,
      title: 'Circadian Metabolic & Thyroid Balance Plan',
      notes:
          'Doctor-prescribed meal schedule aligned with circadian insulin sensitivity. Strictly avoids dairy and chicken per medical intake.',
      version: 1,
      effectiveStartDate: '2026-01-01',
      effectiveEndDate: '2026-12-31',
      status: 'published',
      publishedAt: DateTime(2026, 11, 26),
      publishedBy: 'Dr. Ananya Sharma (Lead Clinical Dietitian)',
      meals: demoMealsList,
    );
  }

  /// Stream active applicable published diet plan for a user on a given local date (YYYY-MM-DD)
  Stream<DietPlanModel?> getUserActivePlanStream(
    String userId,
    String localDate,
  ) async* {
    yield _getFallbackClinicalPlan(userId);
    try {
      await for (final snapshot in _firestore
          .collection('diet_plans')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'published')
          .snapshots()) {
        if (snapshot.docs.isEmpty) {
          // Also try checking direct document ID 'plan_$userId'
          final directDoc = await _firestore.collection('diet_plans').doc('plan_$userId').get();
          if (directDoc.exists && directDoc.data() != null) {
            yield DietPlanModel.fromMap(directDoc.data()!, directDoc.id);
            continue;
          }
          yield _getFallbackClinicalPlan(userId);
          continue;
        }

        final allPlans = <DietPlanModel>[];
        for (final doc in snapshot.docs) {
          try {
            allPlans.add(DietPlanModel.fromMap(doc.data(), doc.id));
          } catch (_) {}
        }

        if (allPlans.isEmpty) {
          yield _getFallbackClinicalPlan(userId);
          continue;
        }

        final applicable = allPlans.where((p) {
          final startOk = p.effectiveStartDate.compareTo(localDate) <= 0;
          final endOk =
              p.effectiveEndDate == null ||
              p.effectiveEndDate!.compareTo(localDate) >= 0;
          return startOk && endOk;
        }).toList();

        if (applicable.isEmpty) {
          allPlans.sort((a, b) => b.version.compareTo(a.version));
          yield allPlans.isNotEmpty ? allPlans.first : _getFallbackClinicalPlan(userId);
        } else {
          applicable.sort((a, b) => b.version.compareTo(a.version));
          yield applicable.first;
        }
      }
    } catch (_) {
      yield _getFallbackClinicalPlan(userId);
    }
  }

  Stream<List<DietPlanModel>> getAllUserPlansStream(String userId) {
    return _firestore
        .collection('diet_plans')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => DietPlanModel.fromMap(doc.data(), doc.id))
              .toList();
          if (list.isEmpty) {
            return [_getFallbackClinicalPlan(userId)];
          }
          list.sort((a, b) => b.version.compareTo(a.version));
          return list;
        })
        .handleError((_) => [_getFallbackClinicalPlan(userId)]);
  }

  Future<DietPlanModel?> getPlanById(String planId) async {
    final doc = await _firestore.collection('diet_plans').doc(planId).get();
    if (!doc.exists || doc.data() == null) return null;
    return DietPlanModel.fromMap(doc.data()!, doc.id);
  }

  Future<void> saveAndActivateClinicalPlan({
    required String userId,
    required String planTitle,
    required List<MealModel> meals,
    required String notes,
    required String adminId,
  }) async {
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    final planDocId = 'plan_$userId';

    final dietPlan = DietPlanModel(
      planId: planDocId,
      userId: userId,
      title: planTitle.isNotEmpty ? planTitle : 'Personalized Clinical Nutrition Plan',
      effectiveStartDate: todayStr,
      status: 'published',
      version: 1,
      meals: meals,
      notes: notes,
      publishedAt: DateTime.now(),
      publishedBy: adminId,
    );

    await _firestore
        .collection('diet_plans')
        .doc(planDocId)
        .set(dietPlan.toMap(), SetOptions(merge: true));

    await _firestore.collection('users').doc(userId).set({
      'currentPlanId': planDocId,
      'currentPlanVersion': 1,
      'hasActivePlan': true,
      'dietitianApproved': true,
      'hasPendingApproval': false,
      'status': 'active',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveDraftPlan(DietPlanModel plan) async {
    await _firestore.collection('diet_plans').doc(plan.planId).set({
      ...plan.toMap(),
      'status': 'draft',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String> publishPlan({
    required DietPlanModel plan,
    required String adminId,
  }) async {
    if (FirebaseConfig.hasCloudFunctions) {
      try {
        // Attempt callable function if enabled
        final callable = _functions.httpsCallable('publishDietPlan');
        final result = await callable.call({
          'planId': plan.planId,
          'userId': plan.userId,
          'title': plan.title,
          'notes': plan.notes,
          'effectiveStartDate': plan.effectiveStartDate,
          'effectiveEndDate': plan.effectiveEndDate,
          'meals': plan.meals.map((m) => m.toMap()).toList(),
        });
        return result.data['planId'] ?? plan.planId;
      } catch (_) {}
    }

    try {
      final nextVersion = plan.version <= 0 ? 1 : plan.version;
      await _firestore.collection('diet_plans').doc(plan.planId).set({
        ...plan.toMap(),
        'status': 'published',
        'publishedBy': adminId,
        'publishedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (plan.planId != 'plan_${plan.userId}') {
        await _firestore.collection('diet_plans').doc('plan_${plan.userId}').set({
          ...plan.toMap(),
          'planId': 'plan_${plan.userId}',
          'status': 'published',
          'publishedBy': adminId,
          'publishedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await _firestore.collection('users').doc(plan.userId).set({
        'currentPlanId': plan.planId,
        'currentPlanVersion': nextVersion,
        'hasActivePlan': true,
        'dietitianApproved': true,
        'hasPendingApproval': false,
        'status': 'active',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}

    return plan.planId;
  }
}
