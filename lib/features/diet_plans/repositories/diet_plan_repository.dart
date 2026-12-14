import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/firebase/firebase_config.dart';
import '../../meals/models/meal_tracking_date_policy.dart';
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

  /// Stream active applicable published diet plan for a user on a given local date (YYYY-MM-DD).
  /// Never injects fake/demo diet plans when Firestore has none.
  Stream<DietPlanModel?> getUserActivePlanStream(
    String userId,
    String localDate,
  ) async* {
    await for (final snapshot in _firestore
        .collection('diet_plans')
        .where('userId', isEqualTo: userId)
        .where('status', isEqualTo: 'published')
        .snapshots()) {
      if (snapshot.docs.isEmpty) {
        try {
          final directDoc =
              await _firestore.collection('diet_plans').doc('plan_$userId').get();
          if (directDoc.exists && directDoc.data() != null) {
            final directPlan = DietPlanModel.fromMap(directDoc.data()!, directDoc.id);
            final startOk = directPlan.effectiveStartDate.isEmpty ||
                directPlan.effectiveStartDate.compareTo(localDate) <= 0;
            final endOk = directPlan.effectiveEndDate == null ||
                directPlan.effectiveEndDate!.isEmpty ||
                directPlan.effectiveEndDate!.compareTo(localDate) >= 0;
            if (directPlan.status == 'published' && startOk && endOk) {
              yield directPlan;
              continue;
            }
          }
        } catch (e) {
          debugPrint('[DietPlanRepository] Direct plan lookup note: $e');
        }
        yield null;
        continue;
      }

      final allPlans = <DietPlanModel>[];
      for (final doc in snapshot.docs) {
        try {
          allPlans.add(DietPlanModel.fromMap(doc.data(), doc.id));
        } catch (_) {}
      }

      if (allPlans.isEmpty) {
        yield null;
        continue;
      }

      final applicable = allPlans.where((p) {
        final startOk =
            p.effectiveStartDate.isEmpty || p.effectiveStartDate.compareTo(localDate) <= 0;
        final endOk =
            p.effectiveEndDate == null ||
            p.effectiveEndDate!.isEmpty ||
            p.effectiveEndDate!.compareTo(localDate) >= 0;
        return startOk && endOk;
      }).toList();

      if (applicable.isEmpty) {
        // Also surface upcoming published plans cleanly so future-start plans appear right after publishing
        final upcoming = allPlans
            .where((p) => p.effectiveStartDate.compareTo(localDate) > 0)
            .toList()
          ..sort((a, b) {
            final cmp = a.effectiveStartDate.compareTo(b.effectiveStartDate);
            return cmp != 0 ? cmp : b.version.compareTo(a.version);
          });
        yield upcoming.isNotEmpty ? upcoming.first : null;
      } else {
        applicable.sort((a, b) => b.version.compareTo(a.version));
        yield applicable.first;
      }
    }
  }

  Stream<List<DietPlanModel>> getAllUserPlansStream(String userId) {
    return _firestore
        .collection('diet_plans')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final docs = snapshot.docs;
          final hasVersionedDocs = docs.any(
            (d) =>
                d.id.startsWith('plan_${userId}_v') ||
                (d.data()['version'] as num?)?.toInt() != null &&
                    d.id != 'plan_$userId',
          );
          final seenVersions = <int>{};
          final list = <DietPlanModel>[];
          final sortedDocs = docs.toList()
            ..sort((a, b) {
              final va = (a.data()['version'] as num?)?.toInt() ?? 0;
              final vb = (b.data()['version'] as num?)?.toInt() ?? 0;
              return vb.compareTo(va);
            });
          for (final doc in sortedDocs) {
            final data = doc.data();
            if (hasVersionedDocs &&
                (doc.id == 'plan_$userId' || data['sourceVersionId'] != null)) {
              continue; // Hide backwards-compatible pointer doc from history UI
            }
            final plan = DietPlanModel.fromMap(data, doc.id);
            if (!plan.isDraft &&
                plan.version > 0 &&
                !seenVersions.add(plan.version)) {
              continue; // Deduplicate legacy duplicate version docs
            }
            list.add(plan);
          }
          list.sort((a, b) => b.version.compareTo(a.version));
          return list;
        });
  }

  Future<DietPlanModel?> getPlanById(String planId) async {
    final doc = await _firestore.collection('diet_plans').doc(planId).get();
    if (!doc.exists || doc.data() == null) return null;
    return DietPlanModel.fromMap(doc.data()!, doc.id);
  }

  /// Protects meals already logged/completed by the patient today from silent alteration.
  Future<List<MealModel>> _applyCompletedMealProtection({
    required String userId,
    required List<MealModel> proposedMeals,
    required String todayStr,
  }) async {
    final logsSnap = await _firestore
        .collection('users')
        .doc(userId)
        .collection('meal_logs')
        .where('localDate', isEqualTo: todayStr)
        .get();

    final completedDocs = logsSnap.docs
        .where((d) => d.data()['completed'] == true)
        .toList();
    if (completedDocs.isEmpty) return proposedMeals;

    final completedSlots = <String>{};
    for (final d in completedDocs) {
      final slot = ((d.data()['slotId'] ?? d.data()['mealId']) as String? ?? '')
          .toLowerCase();
      if (slot.isNotEmpty) completedSlots.add(slot);
    }
    if (completedSlots.isEmpty) return proposedMeals;

    final DietPlanModel prevPlan;
    try {
      final prevSnap = await _firestore
          .collection('diet_plans')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'published')
          .get();
      if (prevSnap.docs.isEmpty) return proposedMeals;
      final parsedPrev = prevSnap.docs
          .map((d) => DietPlanModel.fromMap(d.data(), d.id))
          .toList()
        ..sort((a, b) => b.version.compareTo(a.version));
      prevPlan = parsedPrev.first;
    } catch (e) {
      debugPrint('[DietPlanRepository] Previous plan lookup skipped: $e');
      return proposedMeals;
    }

    return proposedMeals.map((meal) {
      final key = meal.mealId.toLowerCase();
      final typeKey = meal.mealType.toLowerCase();
      if (completedSlots.contains(key) || completedSlots.contains(typeKey)) {
        final preserved = prevPlan.meals.where(
          (pm) =>
              pm.mealId.toLowerCase() == key ||
              pm.mealType.toLowerCase() == typeKey,
        );
        if (preserved.isNotEmpty) {
          return preserved.first;
        }
      }
      return meal;
    }).toList();
  }

  Future<int> _getNextVersionForUser(String userId) async {
    final snap = await _firestore
        .collection('diet_plans')
        .where('userId', isEqualTo: userId)
        .get();
    int maxVer = 0;
    for (final doc in snap.docs) {
      final v = (doc.data()['version'] as num?)?.toInt() ?? 0;
      if (v > maxVer) maxVer = v;
    }
    return maxVer + 1;
  }

  Future<String> saveAndActivateClinicalPlan({
    required String userId,
    required String planTitle,
    required List<MealModel> meals,
    required String notes,
    required String adminId,
    String? effectiveStartDate,
    String? effectiveEndDate,
  }) async {
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    final dietPlan = DietPlanModel(
      planId: 'plan_${userId}_draft',
      userId: userId,
      title: planTitle.isNotEmpty ? planTitle : 'Personalized Clinical Nutrition Plan',
      effectiveStartDate: effectiveStartDate ?? todayStr,
      effectiveEndDate: effectiveEndDate,
      status: 'published',
      version: 1,
      meals: meals,
      notes: notes,
      publishedBy: adminId,
    );
    return publishPlan(plan: dietPlan, adminId: adminId);
  }

  Future<void> saveDraftPlan(DietPlanModel plan) async {
    final draftId = plan.planId.startsWith('draft_')
        ? plan.planId
        : 'draft_${plan.userId}_${DateTime.now().millisecondsSinceEpoch}';
    final draft = plan.copyWith(planId: draftId, status: 'draft');
    await _firestore.collection('diet_plans').doc(draftId).set({
      ...draft.toMap(),
      'status': 'draft',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Streams patient-scoped custom meal combo drafts / published / archived records.
  Stream<List<Map<String, dynamic>>> streamPatientMealCombos(String userId) {
    return _firestore
        .collection('meal_combos')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => {'comboId': d.id, ...d.data()})
          .toList();
      list.sort((a, b) {
        final ta = a['updatedAt'] as Timestamp?;
        final tb = b['updatedAt'] as Timestamp?;
        if (ta == null && tb == null) return 0;
        if (ta == null) return 1;
        if (tb == null) return -1;
        return tb.compareTo(ta);
      });
      return list;
    });
  }

  /// Saves an individual custom meal combo draft to `meal_combos` without overwriting `meal_logs`.
  Future<String> saveMealComboRecord({
    required String userId,
    required MealModel combo,
    required String status,
    required String adminId,
    String? comboId,
    String? scheduledDate,
  }) async {
    final docId = comboId ??
        'combo_${userId}_${combo.mealType}_${DateTime.now().millisecondsSinceEpoch}';
    await _firestore.collection('meal_combos').doc(docId).set({
      ...combo.toMap(),
      'comboId': docId,
      'userId': userId,
      'status': status,
      'scheduledDate': scheduledDate ?? DateTime.now().toIso8601String().split('T').first,
      'updatedBy': adminId,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return docId;
  }

  /// Archives an existing diet plan revision cleanly without deleting historical records or meal_logs.
  Future<void> archivePlan(String planId, {String? adminId}) async {
    await _firestore.collection('diet_plans').doc(planId).set({
      'status': 'archived',
      'archivedBy': adminId ?? '',
      'archivedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String> publishPlan({
    required DietPlanModel plan,
    required String adminId,
  }) async {
    if (FirebaseConfig.hasCloudFunctions || FirebaseConfig.isEmulator) {
      try {
        final callable = _functions.httpsCallable('publishDietPlan');
        final result = await callable.call({
          'planId': plan.planId,
          'userId': plan.userId,
          'title': plan.title,
          'notes': plan.notes,
          'effectiveStartDate': plan.effectiveStartDate,
          'effectiveEndDate': plan.effectiveEndDate,
          'durationDays': plan.durationDays,
          'selectedComboIds': plan.selectedComboIds,
          'status': 'published',
          'meals': plan.meals
              .map((m) => {
                    ...m.toMap(),
                    'slotId': m.mealId,
                  })
              .toList(),
        });
        return (result.data as Map)['planId']?.toString() ?? plan.planId;
      } catch (e) {
        debugPrint('[DietPlanRepository] Callable publishDietPlan error: $e');
        if (FirebaseConfig.hasCloudFunctions) rethrow;
      }
    }

    final todayStr = MealTrackingDatePolicy.formatYmd(
      MealTrackingDatePolicy.clinicToday(),
    );
    final nextVersion = await _getNextVersionForUser(plan.userId);
    final protectedMeals = await _applyCompletedMealProtection(
      userId: plan.userId,
      proposedMeals: plan.meals,
      todayStr: todayStr,
    );

    // Immutable historical version document ID (never silently overwrites previous published versions)
    final versionedId = 'plan_${plan.userId}_v$nextVersion';
    final versionedPlan = plan.copyWith(
      planId: versionedId,
      version: nextVersion,
      status: 'published',
      meals: protectedMeals,
      publishedBy: adminId,
    );

    final batch = _firestore.batch();
    // If this plan takes effect today or earlier, archive previously active published
    // plans whose start date <= today so there is strictly one active prescription.
    final effectiveNow =
        versionedPlan.effectiveStartDate.isEmpty ||
        versionedPlan.effectiveStartDate.compareTo(todayStr) <= 0;
    if (effectiveNow) {
      final existingPublishedSnap = await _firestore
          .collection('diet_plans')
          .where('userId', isEqualTo: plan.userId)
          .where('status', isEqualTo: 'published')
          .get();
      for (final oldDoc in existingPublishedSnap.docs) {
        if (oldDoc.id == versionedId || oldDoc.id == 'plan_${plan.userId}') {
          continue;
        }
        final oldStart = (oldDoc.data()['effectiveStartDate'] as String?) ?? '';
        if (oldStart.isEmpty || oldStart.compareTo(todayStr) <= 0) {
          batch.set(oldDoc.reference, {
            'status': 'archived',
            'archivedBy': adminId,
            'archivedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      }
    }

    final versionRef = _firestore.collection('diet_plans').doc(versionedId);
    batch.set(versionRef, {
      ...versionedPlan.toMap(),
      'publishedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (plan.planId.startsWith('draft_') && plan.planId != versionedId) {
      batch.delete(_firestore.collection('diet_plans').doc(plan.planId));
    }

    // Active pointer doc for backwards compatibility with single-doc lookups
    final activePointerRef = _firestore.collection('diet_plans').doc('plan_${plan.userId}');
    batch.set(activePointerRef, {
      ...versionedPlan.toMap(),
      'planId': 'plan_${plan.userId}',
      'sourceVersionId': versionedId,
      'publishedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final userRef = _firestore.collection('users').doc(plan.userId);
    batch.set(userRef, {
      'currentPlanId': versionedId,
      'currentPlanVersion': nextVersion,
      'hasActivePlan': true,
      'dietitianApproved': true,
      'hasPendingApproval': false,
      'status': 'active',
      'clinicalIntake': {
        'status': 'approved',
        'hasPendingApproval': false,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final intakeRef = _firestore
        .collection('users')
        .doc(plan.userId)
        .collection('clinical_intake')
        .doc('profile');
    batch.set(intakeRef, {
      'userId': plan.userId,
      'status': 'approved',
      'hasPendingApproval': false,
      'reviewedBy': adminId,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final notifRef = _firestore
        .collection('users')
        .doc(plan.userId)
        .collection('notifications')
        .doc();
    batch.set(notifRef, {
      'title': 'New Diet Plan Published',
      'body': '${versionedPlan.title} (v$nextVersion) is now live in your My Plan & Today tabs.',
      'type': 'plan_published',
      'planId': versionedId,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    return versionedId;
  }
}
