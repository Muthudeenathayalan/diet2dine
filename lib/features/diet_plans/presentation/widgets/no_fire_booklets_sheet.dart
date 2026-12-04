import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Modal sheet showcasing the 3 clinical No-Fire Cooking patient booklets
class NoFireBookletsSheet extends StatelessWidget {
  const NoFireBookletsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const NoFireBookletsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : Colors.white;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor = isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final primaryColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    final booklets = [
      {
        'title': 'No Fire Cooking Recipes – Vegetarian',
        'subtitle': 'Nutrient-rich salads, sprouted chaats, and chilled soups',
        'diet': 'Vegetarian',
        'dietColor': const Color(0xFF10B981),
        'icon': Icons.eco_rounded,
        'size': '9.1 MB • Complete Patient Edition',
        'highlights': [
          'Zero stove / heat cooking required',
          'Enzyme & micronutrient preservation',
          'Ideal for senior digestion and office meals'
        ],
      },
      {
        'title': 'No Fire Cooking Recipes – Eggetarian',
        'subtitle': 'Boiled egg salads, protein bowls, and chilled savoury plates',
        'diet': 'Eggetarian',
        'dietColor': Colors.amber[800]!,
        'icon': Icons.egg_rounded,
        'size': '9.1 MB • Complete Patient Edition',
        'highlights': [
          'High bioavailable protein without frying',
          'Pre-cooked & no-heat assembly',
          'Muscle preservation and sustained satiety'
        ],
      },
      {
        'title': 'No Fire Cooking Recipes – Non-Vegetarian',
        'subtitle': 'Poached chicken bowls, cold meat wraps, and nutrient dressings',
        'diet': 'Non-Veg',
        'dietColor': const Color(0xFFEF4444),
        'icon': Icons.restaurant_rounded,
        'size': '11.1 MB • Complete Patient Edition',
        'highlights': [
          'Lean protein focus with zero oil cooking',
          'Anti-inflammatory dressings and herbs',
          'Custom curated by clinical dietitians'
        ],
      },
    ];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 20,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.menu_book_rounded,
                      color: primaryColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No-Fire Cooking Guidebooks',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Illustrated patient booklets prepared by Dr. Kayalvilizhi & Team',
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
                  color: secondaryTextColor,
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: booklets.length,
              separatorBuilder: (_, index) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final b = booklets[index];
                final dietColor = b['dietColor'] as Color;
                final highlights = b['highlights'] as List<String>;

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: borderColor),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: dietColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(b['icon'] as IconData,
                                color: dietColor, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b['title'] as String,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  b['size'] as String,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: dietColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        b['subtitle'] as String,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: textColor,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.grey.withValues(alpha: 0.08)
                              : const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: highlights.map((h) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  Icon(Icons.check_circle_rounded,
                                      size: 13, color: dietColor),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      h,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: secondaryTextColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      '${b['title']} is saved in your offline clinic resources.'),
                                  backgroundColor: primaryColor,
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primaryColor,
                              side: BorderSide(color: primaryColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                            ),
                            icon: const Icon(Icons.picture_as_pdf_rounded,
                                size: 16),
                            label: const Text(
                              'Access Booklet',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
