import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/motion_helpers.dart';
import '../../../health_trackers/controllers/health_tracker_controllers.dart';
import '../../../meals/controllers/self_food_diary_controller.dart';
import '../../../meals/models/food_combination_model.dart';
import '../../../meals/presentation/widgets/add_combo_item_modal.dart';
import '../../../questionnaires/models/clinical_intake_profile.dart';
import 'daily_macro_rings_strip.dart';

/// Reusable 4-ring macro summary (driven by user Height, Weight & Growth/Maintain goal)
/// + 5-slot Self Food Log diary synced live to Admin & cross-device Firestore.
class SelfFoodDiaryBoard extends ConsumerWidget {
  final String userId;
  final String selectedDateStr;
  final String? planId;
  final int? planVersion;
  final ClinicalIntakeProfile intake;
  final Widget? topBanner;

  const SelfFoodDiaryBoard({
    super.key,
    required this.userId,
    required this.selectedDateStr,
    this.planId,
    this.planVersion,
    required this.intake,
    this.topBanner,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    final diaryState = ref.watch(selfFoodDiaryProvider);
    final weightLogs = ref.watch(weightLogsProvider).value;
    final double? latestLoggedWeight =
        (weightLogs != null && weightLogs.isNotEmpty)
            ? weightLogs.first.weightKg
            : null;

    final slotsMap = diaryState.slotsForDate(selectedDateStr);
    final targets = MacroTargetSummary.compute(
      intake: intake,
      latestWeightKg: latestLoggedWeight,
      goalModeOverride: diaryState.goalMode,
      activityLevel: diaryState.activityLevel,
      overrideCalories: diaryState.customCalorieTarget,
    );

    int totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFats = 0;
    double totalFiber = 0;
    double totalIron = 0;
    double totalCalcium = 0;
    double totalVitC = 0;
    double totalPotassium = 0;
    double totalFolate = 0;
    for (final list in slotsMap.values) {
      for (final item in list) {
        totalCalories += item.calories;
        totalProtein += item.proteinGrams;
        totalCarbs += item.carbsGrams;
        totalFats += item.fatsGrams;
        totalFiber += item.fibreGrams;
        totalIron += item.ironMg;
        totalCalcium += item.calciumMg;
        totalVitC += item.vitaminCMg;
        totalPotassium += item.potassiumMg;
        totalFolate += item.folateMcg;
      }
    }

    final isVerifiedDay = diaryState.isVerifiedForDate(selectedDateStr);
    final verifiedByName = diaryState.verifiedByForDate(selectedDateStr);
    final verificationNote = diaryState.verificationNoteForDate(selectedDateStr);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (topBanner != null) ...[
          topBanner!,
          const SizedBox(height: 12),
        ],
        if (isVerifiedDay) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  size: 18,
                  color: Color(0xFF059669),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        verifiedByName != null && verifiedByName.isNotEmpty
                            ? 'Day Log Verified by $verifiedByName'
                            : 'Day Log Verified by Nutritionist',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF065F46),
                        ),
                      ),
                      if (verificationNote != null &&
                          verificationNote.isNotEmpty)
                        Text(
                          verificationNote,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF047857),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        DailyMacroRingsStrip(
          consumedCalories: totalCalories,
          targetCalories: targets.calories,
          consumedProtein: totalProtein,
          targetProtein: targets.proteinGrams,
          consumedCarbs: totalCarbs,
          targetCarbs: targets.carbsGrams,
          consumedFats: totalFats,
          targetFats: targets.fatsGrams,
          hasTargets: targets.calories > 0,
          goalContextLabel: targets.contextSummary,
          onCompleteIntake: () => context.push('/mandatory-intake'),
          onEditTarget: () => _openNutritionGoalCustomizer(
            context,
            ref,
            diaryState: diaryState,
            latestWeightKg: latestLoggedWeight,
            currentTargets: targets,
          ),
        ),
        if (totalFiber > 0 ||
            totalIron > 0 ||
            totalCalcium > 0 ||
            totalVitC > 0 ||
            totalPotassium > 0 ||
            totalFolate > 0) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor.withValues(alpha: 0.7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '1-Day Fiber & Micronutrients Logged',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (totalFiber > 0)
                      _buildMicroPill('Fiber ${totalFiber.toStringAsFixed(1)}g',
                          const Color(0xFF059669)),
                    if (totalIron > 0)
                      _buildMicroPill('Iron ${totalIron.toStringAsFixed(1)}mg',
                          const Color(0xFFB45309)),
                    if (totalCalcium > 0)
                      _buildMicroPill('Calcium ${totalCalcium.round()}mg',
                          const Color(0xFF0284C7)),
                    if (totalVitC > 0)
                      _buildMicroPill('Vit C ${totalVitC.toStringAsFixed(1)}mg',
                          const Color(0xFFEA580C)),
                    if (totalPotassium > 0)
                      _buildMicroPill('Potassium ${totalPotassium.round()}mg',
                          const Color(0xFF7C3AED)),
                    if (totalFolate > 0)
                      _buildMicroPill('Folate ${totalFolate.round()}mcg',
                          const Color(0xFF0D9488)),
                  ],
                ),
              ],
            ),
          ),
        ],
        ...selfFoodDiarySlots.map((slot) {
          final items = slotsMap[slot.id] ?? const <ComboFoodItem>[];
          final dummyCombo = FoodCombinationModel(
            id: 'diary_${slot.id}_$selectedDateStr',
            comboNumber: 1,
            category: slot.id,
            title: slot.label,
            portion: 'Self Log',
            calories: 0,
            proteinGrams: 0,
            carbsGrams: 0,
            fatsGrams: 0,
            fibreGrams: 0,
            itemDetails: const [],
            clinicalTip: '',
            imageAsset: 'assets/images/rice_dal.jpg',
            tags: const [],
          );

          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        slot.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TactileScaleTap(
                      onTap: () => AddComboItemModal.show(
                        context,
                        combo: dummyCombo,
                        onSaveItem: (newItem) {
                          ref.read(selfFoodDiaryProvider.notifier).addEntry(
                                date: selectedDateStr,
                                slotId: slot.id,
                                item: newItem,
                                userId: userId,
                                planId: planId,
                                planVersion: planVersion,
                              );
                        },
                      ),
                      child: Material(
                        color: const Color(0xFF10B981),
                        borderRadius: BorderRadius.circular(10),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Add',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AnimatedSize(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: items.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            'No items added',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontStyle: FontStyle.italic,
                              color: secondaryTextColor.withValues(alpha: 0.7),
                            ),
                          ),
                        )
                      : Column(
                          children: items
                              .map(
                                (item) => Container(
                                  key: ValueKey(item.id),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: surfaceColor,
                                    borderRadius: BorderRadius.circular(14),
                                    border:
                                        Border.all(color: borderColor, width: 1.1),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.name,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: textColor,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 4,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 7,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: isDark
                                                        ? AppColors
                                                            .selectedSurfaceDark
                                                        : const Color(0xFFF1F3F2),
                                                    borderRadius:
                                                        BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    'My Entry',
                                                    style: TextStyle(
                                                      fontSize: 10.5,
                                                      fontWeight: FontWeight.w700,
                                                      color: isDark
                                                          ? primaryColor
                                                          : const Color(0xFF475569),
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  '${item.quantity} ${item.unit} • ${item.calories} kcal',
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: secondaryTextColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Edit food',
                                        icon: Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                          color: secondaryTextColor,
                                        ),
                                        onPressed: () => AddComboItemModal.show(
                                          context,
                                          combo: dummyCombo,
                                          initialItem: item,
                                          onSaveItem: (edited) {
                                            ref
                                                .read(selfFoodDiaryProvider.notifier)
                                                .updateEntry(
                                                  date: selectedDateStr,
                                                  slotId: slot.id,
                                                  updatedItem: edited,
                                                  userId: userId,
                                                  planId: planId,
                                                  planVersion: planVersion,
                                                );
                                          },
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Remove food',
                                        icon: Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                          color: secondaryTextColor,
                                        ),
                                        onPressed: () => ref
                                            .read(selfFoodDiaryProvider.notifier)
                                            .removeEntry(
                                              date: selectedDateStr,
                                              slotId: slot.id,
                                              itemId: item.id,
                                              userId: userId,
                                              planId: planId,
                                              planVersion: planVersion,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Future<void> _openNutritionGoalCustomizer(
    BuildContext context,
    WidgetRef ref, {
    required SelfFoodDiaryState diaryState,
    double? latestWeightKg,
    required MacroTargetSummary currentTargets,
  }) async {
    String selectedGoal = diaryState.goalMode == 'auto'
        ? currentTargets.effectiveGoalMode
        : diaryState.goalMode;
    String selectedActivity = diaryState.activityLevel;
    final calController = TextEditingController(
      text: diaryState.customCalorieTarget?.toString() ?? '',
    );

    final effWeight = (latestWeightKg != null && latestWeightKg > 25)
        ? latestWeightKg
        : intake.weightKg;

    try {
      await showModalBottomSheet<void>(
        context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final customVal = int.tryParse(calController.text.trim());
          final preview = MacroTargetSummary.compute(
            intake: intake,
            latestWeightKg: latestWeightKg,
            goalModeOverride: selectedGoal,
            activityLevel: selectedActivity,
            overrideCalories:
                (customVal != null && customVal >= 900) ? customVal : null,
          );

          return Container(
            margin: EdgeInsets.only(
              top: 48,
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            decoration: const BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: AppColors.borderLight,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  Text(
                    'Daily Nutrition Goal',
                    style: AppTypography.serifHeading(
                      fontSize: 20,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    intake.hasValidBiometrics
                        ? 'Auto-calculated from Height (${intake.heightCm.toStringAsFixed(0)} cm), Weight (${effWeight.toStringAsFixed(1)} kg), Age (${intake.age}) & BMI (${intake.bmi})'
                        : 'Complete the Clinical Health Form (Height, Weight & Age) to auto-calculate your daily targets, or set a custom kcal goal below.',
                    style: AppTypography.caption(
                      fontSize: 12,
                      color: AppColors.secondaryTextLight,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Goal Focus (Growth vs Maintain)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final opt in [
                        ('growth', 'Growth / Gain'),
                        ('maintain', 'Maintain'),
                        ('loss', 'Fat Loss'),
                      ])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: ChoiceChip(
                              label: SizedBox(
                                width: double.infinity,
                                child: Text(
                                  opt.$2,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: selectedGoal == opt.$1
                                        ? Colors.white
                                        : AppColors.textLight,
                                  ),
                                ),
                              ),
                              selected: selectedGoal == opt.$1,
                              selectedColor: AppColors.primaryLight,
                              backgroundColor: AppColors.backgroundLight,
                              onSelected: (_) {
                                setModalState(() {
                                  selectedGoal = opt.$1;
                                  calController.clear();
                                });
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Daily Activity Level',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final act in [
                        ('sedentary', 'Sedentary'),
                        ('light', 'Light'),
                        ('moderate', 'Moderate'),
                        ('active', 'Active'),
                      ])
                        ChoiceChip(
                          label: Text(
                            act.$2,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selectedActivity == act.$1
                                  ? Colors.white
                                  : AppColors.textLight,
                            ),
                          ),
                          selected: selectedActivity == act.$1,
                          selectedColor: AppColors.primaryLight,
                          backgroundColor: AppColors.backgroundLight,
                          onSelected: (_) {
                            setModalState(() {
                              selectedActivity = act.$1;
                              calController.clear();
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.selectedSurfaceLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.primaryLight.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Recommended: ${preview.calories} kcal/day',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryLight,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Protein ${preview.proteinGrams.toStringAsFixed(1)}g  •  Carbs ${preview.carbsGrams.toStringAsFixed(1)}g  •  Fats ${preview.fatsGrams.toStringAsFixed(1)}g',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: calController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setModalState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Optional Custom Calorie Override (kcal)',
                      hintText: 'Leave blank to use Height/Weight formula',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final auto = MacroTargetSummary.compute(
                              intake: intake,
                              latestWeightKg: latestWeightKg,
                              goalModeOverride: 'auto',
                              activityLevel: 'light',
                            );
                            await ref
                                .read(selfFoodDiaryProvider.notifier)
                                .setNutritionGoalPreferences(
                                  goalMode: 'auto',
                                  activityLevel: 'light',
                                  clearCustomTarget: true,
                                  resolvedTargets: auto,
                                  userId: userId,
                                );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          },
                          child: const Text('Reset Auto'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryLight,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () async {
                            final val = int.tryParse(calController.text.trim());
                            final validOverride =
                                (val != null && val >= 900 && val <= 6000)
                                    ? val
                                    : null;
                            await ref
                                .read(selfFoodDiaryProvider.notifier)
                                .setNutritionGoalPreferences(
                                  goalMode: selectedGoal,
                                  activityLevel: selectedActivity,
                                  customCalorieTarget: validOverride,
                                  clearCustomTarget: validOverride == null,
                                  resolvedTargets: preview,
                                  userId: userId,
                                );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          },
                          child: const Text('Apply Goals'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    } finally {
      calController.dispose();
    }
  }

  Widget _buildMicroPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
