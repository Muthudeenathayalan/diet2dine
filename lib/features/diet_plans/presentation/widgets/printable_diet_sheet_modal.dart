import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/meal_model.dart';

/// Printable Refrigerator Diet Sheet.
/// Generates an aesthetic, clinical-grade 1-page summary of the patient's
/// prescribed meal combinations, portion rules, and clinical guidelines
/// designed for printing or posting on a refrigerator.
class PrintableDietSheetModal extends StatelessWidget {
  final String patientName;
  final String dailyCalories;
  final String dailyProtein;
  final String dietitianName;
  final List<MealModel> meals;

  const PrintableDietSheetModal({
    super.key,
    this.patientName = 'Patient',
    this.dailyCalories = 'Not set',
    this.dailyProtein = 'Not set',
    this.dietitianName = 'Diet2Dine Care Team',
    this.meals = const [],
  });

  static Future<void> show(
    BuildContext context, {
    String patientName = 'Patient',
    String dailyCalories = 'Not set',
    String dailyProtein = 'Not set',
    String dietitianName = 'Diet2Dine Care Team',
    List<MealModel> meals = const [],
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PrintableDietSheetModal(
        patientName: patientName,
        dailyCalories: dailyCalories,
        dailyProtein: dailyProtein,
        dietitianName: dietitianName,
        meals: meals,
      ),
    );
  }

  void _copyDietSheet(BuildContext context) {
    final buf = StringBuffer()
      ..writeln('DIET2DINE CLINICAL NUTRITION PRESCRIPTION')
      ..writeln('========================================')
      ..writeln('Patient: $patientName')
      ..writeln('Daily Target: $dailyCalories | Protein: $dailyProtein')
      ..writeln('Clinical Dietitian: $dietitianName\n')
      ..writeln('DAILY MEAL SCHEDULE:')
      ..writeln('----------------------------------------');
    if (meals.isEmpty) {
      buf.writeln('No diet plan published yet.');
    } else {
      for (int i = 0; i < meals.length; i++) {
        final m = meals[i];
        final slotLabel =
            (m.customSlotName?.trim().isNotEmpty == true)
                ? m.customSlotName!.trim().toUpperCase()
                : m.mealType.toUpperCase();
        buf.writeln('${i + 1}. $slotLabel (${m.time})');
        buf.writeln('   - ${m.name}');
        if (m.portion.isNotEmpty) buf.writeln('   - Portion: ${m.portion}');
        if (m.dietitianNote.isNotEmpty) {
          buf.writeln('   - Note: ${m.dietitianNote}');
        }
        buf.writeln('');
      }
    }
    buf.writeln('========================================');
    final text = buf.toString();

    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Diet Sheet copied! Ready to print or share.',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _shareToWhatsApp(BuildContext context) {
    _copyDietSheet(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF25D366), size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Formatted for WhatsApp! Copied to clipboard ready to paste & send.',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF075E54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final borderColor =
        isDark ? AppColors.borderDark : AppColors.borderLight;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        margin: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          top: 20,
        ),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: borderColor.withValues(alpha: 0.9),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.20),
              blurRadius: 36,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag Pill
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                // Modal Header
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.print_rounded,
                            color: primaryColor, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Refrigerator Diet Sheet',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Prescription summary formatted for kitchen / fridge posting',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),

                Divider(height: 1, color: borderColor.withValues(alpha: 0.6)),

                // Sheet Content (Clean Paper Preview)
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E2128)
                            : const Color(0xFFFFFDF9), // Warm clinical paper
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFE2D9CC),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Clinical Header
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.local_hospital_rounded,
                                            color: primaryColor, size: 20),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            'DIET2DINE CLINICAL CARE',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w900,
                                              color: primaryColor,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Department of Medical Nutrition Therapy',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: secondaryTextColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: const Color(0xFF10B981), width: 1),
                                ),
                                child: const Text(
                                  'CERTIFIED PROTOCOL',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF10B981),
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 14),
                          Divider(color: borderColor),
                          const SizedBox(height: 10),

                          // Patient Metrics Bar
                          Row(
                            children: [
                              Expanded(
                                child: _buildMetricItem(
                                    'Patient', patientName, textColor, secondaryTextColor),
                              ),
                              Expanded(
                                child: _buildMetricItem('Target Calories', dailyCalories,
                                    Colors.amber[800]!, secondaryTextColor),
                              ),
                              Expanded(
                                child: _buildMetricItem('Target Protein', dailyProtein,
                                    primaryColor, secondaryTextColor),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // Meal Schedules from actual published DietPlanModel
                          if (meals.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.backgroundDark
                                    : AppColors.backgroundLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: primaryColor.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Text(
                                'No meals published yet. Once your Nutritionist publishes your diet plan, your full daily meal schedule will appear here.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: secondaryTextColor,
                                ),
                              ),
                            )
                          else
                            for (int i = 0; i < meals.length; i++) ...[
                              () {
                                final m = meals[i];
                                final slotHeading =
                                    (m.customSlotName?.trim().isNotEmpty == true)
                                        ? m.customSlotName!.trim().toUpperCase()
                                        : m.mealType.toUpperCase();
                                final lowerType = m.mealType.toLowerCase();
                                final IconData mealIcon =
                                    lowerType.contains('breakfast') ||
                                            lowerType.contains('early')
                                        ? Icons.wb_sunny_rounded
                                        : lowerType.contains('lunch')
                                            ? Icons.lunch_dining_rounded
                                            : lowerType.contains('bed')
                                                ? Icons.bedtime_rounded
                                                : Icons.dinner_dining_rounded;
                                final Color accent =
                                    lowerType.contains('breakfast') ||
                                            lowerType.contains('early')
                                        ? Colors.amber[700]!
                                        : lowerType.contains('lunch')
                                            ? const Color(0xFFF97316)
                                            : lowerType.contains('bed')
                                                ? const Color(0xFF8B5CF6)
                                                : const Color(0xFF6366F1);
                                final portionsText = m.portion.isNotEmpty
                                    ? m.portion
                                    : m.foodItems
                                        .map((fi) => fi.summaryLine)
                                        .join(' • ');
                                return _buildMealScheduleCard(
                                  mealTime: m.time,
                                  mealName: slotHeading,
                                  icon: mealIcon,
                                  accentColor: accent,
                                  comboTitle: m.name,
                                  portions: portionsText.isNotEmpty
                                      ? portionsText
                                      : m.description,
                                  clinicalNote: m.dietitianNote.isNotEmpty
                                      ? m.dietitianNote
                                      : 'Follow prescribed portion and meal timing.',
                                  isDark: isDark,
                                );
                              }(),
                              const SizedBox(height: 10),
                            ],

                          const SizedBox(height: 16),

                          // Clinical Golden Rules
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: primaryColor.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: primaryColor.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.verified_user_rounded,
                                        size: 15, color: primaryColor),
                                    const SizedBox(width: 6),
                                    Text(
                                      'CLINICAL REFRIGERATOR GUIDELINES',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: primaryColor,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                _buildRuleBullet(
                                    '1. Water Intake: 2.5 - 3.0 Litres spaced evenly; stop 30m before meals.'),
                                _buildRuleBullet(
                                    '2. Portion Control: Use 150ml Katori and 250ml Bowl measuring standards.'),
                                _buildRuleBullet(
                                    '3. Logging Discipline: Check in meals in Diet2Dine within 30 mins.'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                Divider(height: 1, color: borderColor.withValues(alpha: 0.6)),

                // Actions
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _copyDietSheet(context),
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('Copy Protocol'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF25D366),
                          side: const BorderSide(color: Color(0xFF25D366), width: 1.2),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _shareToWhatsApp(context),
                        icon: const Icon(Icons.share_rounded, size: 16, color: Color(0xFF25D366)),
                        label: const Text('WhatsApp'),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 2,
                        ),
                        onPressed: () {
                          _copyDietSheet(context);
                        },
                        icon: const Icon(Icons.print_rounded, size: 16),
                        label: const Text(
                          'Print / Save Diet Sheet',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricItem(
      String title, String val, Color valColor, Color titleColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 10.5, color: titleColor),
        ),
        const SizedBox(height: 2),
        Text(
          val,
          style: TextStyle(
              fontSize: 13.5, fontWeight: FontWeight.w800, color: valColor),
        ),
      ],
    );
  }

  Widget _buildMealScheduleCard({
    required String mealTime,
    required String mealName,
    required IconData icon,
    required Color accentColor,
    required String comboTitle,
    required String portions,
    required String clinicalNote,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF282C34) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: accentColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      mealName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Text(
                      mealTime,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  comboTitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  portions,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '💡 $clinicalNote',
                  style: TextStyle(
                    fontSize: 10,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRuleBullet(String rule) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Text(
        rule,
        style: TextStyle(
          fontSize: 10.5,
          color: Colors.grey[800],
          height: 1.25,
        ),
      ),
    );
  }
}
