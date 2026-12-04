import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/diet_plan_model.dart';
import '../repositories/diet_plan_repository.dart';

final dietPlanRepositoryProvider = Provider<DietPlanRepository>((ref) {
  return DietPlanRepository();
});

class ActivePlanParams {
  final String userId;
  final String localDate;

  const ActivePlanParams({required this.userId, required this.localDate});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ActivePlanParams &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          localDate == other.localDate;

  @override
  int get hashCode => userId.hashCode ^ localDate.hashCode;
}

final userActivePlanProvider =
    StreamProvider.family<DietPlanModel?, ActivePlanParams>((ref, params) {
      return ref
          .watch(dietPlanRepositoryProvider)
          .getUserActivePlanStream(params.userId, params.localDate);
    });

final userAllPlansProvider = StreamProvider.family<List<DietPlanModel>, String>(
  (ref, userId) {
    return ref
        .watch(dietPlanRepositoryProvider)
        .getAllUserPlansStream(userId);
  },
);

class DietPlanController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() {
    return const AsyncValue.data(null);
  }

  DietPlanRepository get _repository => ref.read(dietPlanRepositoryProvider);

  Future<String?> publish({
    required DietPlanModel plan,
    required String adminId,
  }) async {
    state = const AsyncValue.loading();
    try {
      final planId = await _repository.publishPlan(
        plan: plan,
        adminId: adminId,
      );
      state = const AsyncValue.data(null);
      return planId;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }

  Future<String?> publishPlan(
    DietPlanModel plan, {
    String adminId = 'ananya_dietitian',
  }) {
    return publish(plan: plan, adminId: adminId);
  }

  Future<bool> saveDraft(DietPlanModel plan) async {
    try {
      await _repository.saveDraftPlan(plan);
      return true;
    } catch (e) {
      return false;
    }
  }
}

final dietPlanControllerProvider =
    NotifierProvider<DietPlanController, AsyncValue<void>>(
      DietPlanController.new,
    );
