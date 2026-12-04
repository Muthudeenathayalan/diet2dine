import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/meal_log_model.dart';
import '../models/streak_stats_model.dart';
import '../repositories/meal_repository.dart';

final mealRepositoryProvider = Provider<MealRepository>((ref) {
  return MealRepository();
});

class MealLogParams {
  final String userId;
  final String localDate;

  const MealLogParams({required this.userId, required this.localDate});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MealLogParams &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          localDate == other.localDate;

  @override
  int get hashCode => userId.hashCode ^ localDate.hashCode;
}

final todayMealLogsProvider =
    StreamProvider.family<Map<String, MealLogModel>, MealLogParams>((
      ref,
      params,
    ) {
      return ref
          .watch(mealRepositoryProvider)
          .getMealLogsForDateStream(params.userId, params.localDate)
          .handleError((_) => <String, MealLogModel>{});
    });

final streakStatsProvider = StreamProvider.family<StreakStatsModel?, String>((
  ref,
  userId,
) {
  return ref
      .watch(mealRepositoryProvider)
      .getStreakStatsStream(userId)
      .handleError((_) => null);
});

class MealActionState {
  final Set<String> pendingMealIds;
  final MealCompletionResult? latestCelebration;

  const MealActionState({
    this.pendingMealIds = const {},
    this.latestCelebration,
  });

  MealActionState copyWith({
    Set<String>? pendingMealIds,
    MealCompletionResult? latestCelebration,
    bool clearCelebration = false,
  }) {
    return MealActionState(
      pendingMealIds: pendingMealIds ?? this.pendingMealIds,
      latestCelebration: clearCelebration
          ? null
          : (latestCelebration ?? this.latestCelebration),
    );
  }
}

class MealActionController extends Notifier<MealActionState> {
  @override
  MealActionState build() {
    return const MealActionState();
  }

  MealRepository get _repository => ref.read(mealRepositoryProvider);

  void clearCelebration() {
    state = state.copyWith(clearCelebration: true);
  }

  Future<MealCompletionResult?> toggleMeal({
    required String userId,
    required String planId,
    required int planVersion,
    required String mealId,
    required String mealName,
    required String localDate,
    required bool completed,
    required int totalAssignedMeals,
    String? photoUrl,
    String? patientNote,
    String timezone = 'Asia/Kolkata',
  }) async {
    // Prevent rapid duplicate clicks
    if (state.pendingMealIds.contains(mealId)) return null;

    final updatedPending = Set<String>.from(state.pendingMealIds)..add(mealId);
    state = state.copyWith(
      pendingMealIds: updatedPending,
      clearCelebration: true,
    );

    try {
      final result = await _repository.toggleMeal(
        userId: userId,
        planId: planId,
        planVersion: planVersion,
        mealId: mealId,
        mealName: mealName,
        localDate: localDate,
        completed: completed,
        totalAssignedMeals: totalAssignedMeals,
        photoUrl: photoUrl,
        patientNote: patientNote,
        timezone: timezone,
      );

      ref.invalidate(
        todayMealLogsProvider(
          MealLogParams(userId: userId, localDate: localDate),
        ),
      );
      ref.invalidate(streakStatsProvider(userId));

      final nextPending = Set<String>.from(state.pendingMealIds)
        ..remove(mealId);

      if (completed && result.celebrationType != 'none') {
        state = MealActionState(
          pendingMealIds: nextPending,
          latestCelebration: result,
        );
      } else {
        state = MealActionState(
          pendingMealIds: nextPending,
          latestCelebration: null,
        );
      }

      return result;
    } catch (e) {
      final nextPending = Set<String>.from(state.pendingMealIds)
        ..remove(mealId);
      state = state.copyWith(pendingMealIds: nextPending);
      rethrow;
    }
  }
}

final mealActionControllerProvider =
    NotifierProvider<MealActionController, MealActionState>(
      MealActionController.new,
    );

final mealControllerProvider = mealActionControllerProvider;
