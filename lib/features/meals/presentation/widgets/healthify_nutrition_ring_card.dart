import 'package:flutter/material.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';

class HealthifyNutritionRingCard extends StatelessWidget {
  final int completedMeals;
  final int totalMeals;
  final int waterGlasses;
  final int stepsWalked;
  final bool motionEnabled;

  const HealthifyNutritionRingCard({
    super.key,
    required this.completedMeals,
    required this.totalMeals,
    this.waterGlasses = 0,
    this.stepsWalked = 0,
    this.motionEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final double mealFraction = totalMeals > 0
        ? (completedMeals / totalMeals).clamp(0.0, 1.0)
        : 0.0;
    // Estimated calories: 500 kcal per completed meal out of e.g. 1500-1800 daily target
    final int targetCalories = totalMeals * 500;
    final int currentCalories = completedMeals * 500;
    final int percent = (mealFraction * 100).round();

    return NourishCard(
      backgroundColor: AppColors.peachSurface.withValues(alpha: 0.7),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Daily Nutrition Energy',
                        style: AppTypography.title(
                          fontSize: 16,
                          color: AppColors.textMain,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '$percent% Completed',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          Row(
            children: [
              // HealthifyMe style animated circular ring
              SizedBox(
                width: 110,
                height: 110,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: mealFraction),
                  duration: motionEnabled
                      ? const Duration(milliseconds: 700)
                      : Duration.zero,
                  curve: Curves.easeOutBack,
                  builder: (context, value, child) {
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 100,
                          height: 100,
                          child: CircularProgressIndicator(
                            value: value,
                            strokeWidth: 10,
                            backgroundColor: AppColors.card,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                begin: 0.0,
                                end: currentCalories.toDouble(),
                              ),
                              duration: motionEnabled
                                  ? const Duration(milliseconds: 900)
                                  : Duration.zero,
                              curve: Curves.easeOutCubic,
                              builder: (context, animCal, child) {
                                return Text(
                                  '${animCal.round()}',
                                  style: AppTypography.title(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                );
                              },
                            ),
                            Text(
                              'of $targetCalories kcal',
                              style: AppTypography.caption(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: 22),

              // Breakdown indicators
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildMetricRow(
                      icon: Icons.restaurant_menu_rounded,
                      iconColor: AppColors.primary,
                      title: 'Diet Chart Meals',
                      value: '$completedMeals of $totalMeals Enjoyed',
                    ),
                    const SizedBox(height: 10),
                    _buildMetricRow(
                      icon: Icons.water_drop_rounded,
                      iconColor: Colors.blueAccent,
                      title: 'Hydration Target',
                      value: '$waterGlasses of 8 Glasses',
                    ),
                    const SizedBox(height: 10),
                    _buildMetricRow(
                      icon: Icons.directions_walk_rounded,
                      iconColor: Colors.orange,
                      title: 'Daily Steps',
                      value: '$stepsWalked / 6,000 steps',
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Macro distribution bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMacroItem('Carbs', '50%', AppColors.primary),
                Container(width: 1, height: 22, color: AppColors.border),
                _buildMacroItem('Proteins', '25%', Colors.deepOrange),
                Container(width: 1, height: 22, color: AppColors.border),
                _buildMacroItem('Good Fats', '25%', Colors.amber.shade800),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.caption(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                value,
                style: AppTypography.body(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMacroItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: AppTypography.caption(fontSize: 11)),
      ],
    );
  }
}
