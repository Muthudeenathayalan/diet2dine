import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

class MeasurementReferenceRow {
  final String unit;
  final String equivalent;
  final String examples;
  final IconData icon;
  final Color accent;

  const MeasurementReferenceRow({
    required this.unit,
    required this.equivalent,
    required this.examples,
    required this.icon,
    required this.accent,
  });
}

/// Interactive Serving Measurements Value Chart helping patients accurately
/// estimate Indian & international household serving quantities.
class ServingMeasurementsChartSheet extends StatelessWidget {
  const ServingMeasurementsChartSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ServingMeasurementsChartSheet(),
    );
  }

  static const List<MeasurementReferenceRow> rows = [
    MeasurementReferenceRow(
      unit: '1 Katori (Small)',
      equivalent: '~150 g',
      examples: 'Cooked Dal, Sambar, Rasam, Curd, Sabzi, Poha, Upma',
      icon: Icons.rice_bowl_outlined,
      accent: Color(0xFF047857),
    ),
    MeasurementReferenceRow(
      unit: '1 Medium Bowl',
      equivalent: '~250 g',
      examples: 'Cooked Rice, Khichdi, Oats Porridge, Fresh Salad, Soup',
      icon: Icons.soup_kitchen_rounded,
      accent: Color(0xFF0284C7),
    ),
    MeasurementReferenceRow(
      unit: '1 Standard Cup',
      equivalent: '~200 g',
      examples: 'Milk, Chopped Fruits, Boiled Pulses / Sundal, Millet',
      icon: Icons.coffee_rounded,
      accent: Color(0xFF7C3AED),
    ),
    MeasurementReferenceRow(
      unit: '1 Glass',
      equivalent: '~250 ml',
      examples: 'Drinking Water, Buttermilk (Chaas), ABC Juice, Smoothie',
      icon: Icons.local_drink_rounded,
      accent: Color(0xFF0EA5E9),
    ),
    MeasurementReferenceRow(
      unit: '1 Tablespoon (tbsp)',
      equivalent: '~15 g',
      examples: 'Coconut Chutney, Curd Dressing, Peanut Butter, Oats',
      icon: Icons.restaurant_rounded,
      accent: Color(0xFFD97706),
    ),
    MeasurementReferenceRow(
      unit: '1 Teaspoon (tsp)',
      equivalent: '~5 g',
      examples: 'Ghee, Cooking Oil, Chia / Flax Seeds, Raw Honey',
      icon: Icons.spa_rounded,
      accent: Color(0xFFB45309),
    ),
    MeasurementReferenceRow(
      unit: '1 Piece / Slice',
      equivalent: 'Standard whole unit',
      examples: '1 Idli (~50g), 1 Phulka (~35g), 1 Boiled Egg (~50g), 1 Bread Slice (~30g)',
      icon: Icons.donut_small_rounded,
      accent: Color(0xFF059669),
    ),
    MeasurementReferenceRow(
      unit: 'Weight & Volume',
      equivalent: '1 kg = 1,000 g  •  1 L = 1,000 ml',
      examples: 'Kitchen-scale weighed paneer, meats, fish, nuts & liquids',
      icon: Icons.scale_rounded,
      accent: Color(0xFF475569),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor =
        isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 640,
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        margin: EdgeInsets.only(
          left: 14,
          right: 14,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 14,
        ),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 4),
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 12, 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.straighten_rounded,
                          color: AppColors.primaryLight,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Serving Measurements Chart',
                              style: AppTypography.serifHeading(
                                fontSize: 19,
                                color: textColor,
                              ),
                            ),
                            Text(
                              'Standard Diet2Dine clinical household portion equivalents',
                              style: TextStyle(
                                fontSize: 12,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: borderColor.withValues(alpha: 0.7)),
                Flexible(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final row = rows[idx];
                      return Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.selectedSurfaceDark
                              : row.accent.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: row.accent.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: row.accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                row.icon,
                                size: 20,
                                color: row.accent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          row.unit,
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                            color: textColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: row.accent.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          row.equivalent,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: row.accent,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    row.examples,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: secondaryTextColor,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
