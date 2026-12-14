import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../meals/controllers/meal_controller.dart';
import '../../../questionnaires/controllers/clinical_intake_controller.dart';
import '../widgets/self_food_diary_board.dart';

/// Dedicated Self Food Log screen showing personal logged foods, macros, fiber,
/// micronutrients, and Admin 1-day nutrient verification — separate from Home Dashboard.
class SelfFoodLogScreen extends ConsumerWidget {
  const SelfFoodLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserModelProvider).value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Self Food Log')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final selectedDate = ref.watch(selectedTrackingDateProvider);
    final selectedNormalized =
        DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    final now = DateTime.now();
    final todayNormalized = DateTime(now.year, now.month, now.day);
    final isSelectedToday = selectedNormalized == todayNormalized;
    final selectedDateStr = DateFormat('yyyy-MM-dd').format(selectedNormalized);
    final dateDisplay = isSelectedToday
        ? 'Today, ${DateFormat('d MMM').format(selectedNormalized)}'
        : DateFormat('EEE, d MMM').format(selectedNormalized);
    final intake = ref.watch(clinicalIntakeProvider);

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Self Food Log',
          style: AppTypography.serifHeading(
            fontSize: 21,
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: surfaceColor,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: borderColor.withValues(alpha: 0.8),
                      ),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          tooltip: 'Previous day',
                          icon: Icon(
                            Icons.chevron_left_rounded,
                            size: 20,
                            color: textColor,
                          ),
                          onPressed: () {
                            ref
                                .read(selectedTrackingDateProvider.notifier)
                                .setDate(
                                  selectedNormalized.subtract(
                                    const Duration(days: 1),
                                  ),
                                );
                          },
                        ),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate:
                                    selectedNormalized.isAfter(todayNormalized)
                                        ? todayNormalized
                                        : selectedNormalized,
                                firstDate: DateTime(2024, 1, 1),
                                lastDate: todayNormalized,
                                helpText: 'Select Date for Self Food Log',
                              );
                              if (picked != null && context.mounted) {
                                ref
                                    .read(selectedTrackingDateProvider.notifier)
                                    .setDate(picked);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.calendar_month_rounded,
                                    size: 16,
                                    color: primaryColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      dateDisplay,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: textColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (!isSelectedToday)
                          TextButton(
                            onPressed: () => ref
                                .read(selectedTrackingDateProvider.notifier)
                                .setDate(todayNormalized),
                            child: const Text('Today'),
                          ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          tooltip: 'Next day',
                          icon: Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: isSelectedToday
                                ? secondaryColor.withValues(alpha: 0.35)
                                : textColor,
                          ),
                          onPressed: isSelectedToday
                              ? null
                              : () {
                                  final next = selectedNormalized.add(
                                    const Duration(days: 1),
                                  );
                                  ref
                                      .read(
                                        selectedTrackingDateProvider.notifier,
                                      )
                                      .setDate(
                                        next.isAfter(todayNormalized)
                                            ? todayNormalized
                                            : next,
                                      );
                                },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SelfFoodDiaryBoard(
                    userId: user.uid,
                    selectedDateStr: selectedDateStr,
                    planId: user.currentPlanId,
                    planVersion: user.currentPlanVersion,
                    intake: intake,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
