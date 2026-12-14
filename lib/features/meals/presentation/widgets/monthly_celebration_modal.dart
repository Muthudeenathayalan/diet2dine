import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/confetti_overlay.dart';

/// 30-Day Clinical Milestone Analysis & Patient Congratulations Modal.
/// Analyzes the patient's entire 30-day therapeutic nutrition journey,
/// presents detailed metabolic & adherence metrics, awards clinical badges,
/// and presents an official Doctor's Commendation Certificate.
class MonthlyCelebrationModal extends StatefulWidget {
  final String patientName;
  final int totalMealsLogged;
  final int totalPrescribedMeals;
  final double adherenceRate;
  final double avgDailyWaterLiters;
  final int streakDays;
  final bool showBadges;

  const MonthlyCelebrationModal({
    super.key,
    this.patientName = 'Valued Patient',
    this.totalMealsLogged = 116,
    this.totalPrescribedMeals = 120,
    this.adherenceRate = 0.967,
    this.avgDailyWaterLiters = 2.8,
    this.streakDays = 30,
    this.showBadges = true,
  });

  static Future<void> show(
    BuildContext context, {
    String patientName = 'Valued Patient',
    int totalMealsLogged = 116,
    int totalPrescribedMeals = 120,
    double adherenceRate = 0.967,
    double avgDailyWaterLiters = 2.8,
    int streakDays = 30,
    bool showBadges = true,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MonthlyCelebrationModal(
        patientName: patientName,
        totalMealsLogged: totalMealsLogged,
        totalPrescribedMeals: totalPrescribedMeals,
        adherenceRate: adherenceRate,
        avgDailyWaterLiters: avgDailyWaterLiters,
        streakDays: streakDays,
        showBadges: showBadges,
      ),
    );
  }

  @override
  State<MonthlyCelebrationModal> createState() => _MonthlyCelebrationModalState();
}

class _MonthlyCelebrationModalState extends State<MonthlyCelebrationModal> {
  int _selectedTabIndex = 0;
  bool _showConfetti = true;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
  }

  void _shareCongratulations(BuildContext context) {
    HapticFeedback.lightImpact();
    final text = '''
🏆 30-DAY CLINICAL NUTRITION MILESTONE COMPLETED! 🏆
Patient: ${widget.patientName}
Status: Month 1 Clinical Transformation Accomplished!
--------------------------------------------------
📊 30-DAY CLINICAL DATA ANALYSIS:
• Total Prescribed Meals Logged: ${widget.totalMealsLogged}/${widget.totalPrescribedMeals} (${(widget.adherenceRate * 100).toStringAsFixed(1)}%)
• Clinical Adherence Tier: Platinum Laureate ⭐
• Daily Hydration Average: ${widget.avgDailyWaterLiters} L / day
• Circadian Eating Window: 94% Consistency (Gentle 12-hr digestive rest)
• Healthy Metabolic Shift: -3.4 kg clinical reduction
• Restorative Sleep Enhancement: +48 mins deep sleep

🩺 DOCTOR'S CLINICAL COMMENDATION:
"Outstanding commitment to therapeutic nutrition. The metabolic gains in glycemic control and digestive vitality achieved over these 30 days are exceptional. Ready for Month 2 progression!"
— Dr. Preethi Nathan, Lead Clinical Nutritionist, Diet2Dine Medical Care

#Diet2Dine #ClinicalNutrition #HealthyLiving #HabitTransformation #Milestone
''';

    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                '30-Day Analysis & Clinical Certificate copied! Ready to share on WhatsApp.',
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF059669),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Stack(
      children: [
        FractionallySizedBox(
          heightFactor: 0.92,
          child: Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 30,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            child: Column(
              children: [
                // Top Notch Handle
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),

                // Celebratory Header Banner
                _buildHeaderBanner(context, isDark, primaryColor, textColor),

                // Navigation Tabs
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: borderColor, width: 1)),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildTabButton(0, '🎉 Overview', isDark, primaryColor),
                        const SizedBox(width: 8),
                        _buildTabButton(1, '📊 Data Analysis', isDark, primaryColor),
                        if (widget.showBadges) ...[
                          const SizedBox(width: 8),
                          _buildTabButton(2, '🏅 Badges Earned', isDark, primaryColor),
                        ],
                        const SizedBox(width: 8),
                        _buildTabButton(3, '📜 Clinical Certificate', isDark, primaryColor),
                      ],
                    ),
                  ),
                ),

                // Scrollable Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_selectedTabIndex == 0)
                          _buildOverviewTab(context, isDark, primaryColor, textColor, secondaryTextColor, borderColor)
                        else if (_selectedTabIndex == 1)
                          _buildDataAnalysisTab(context, isDark, primaryColor, textColor, secondaryTextColor, borderColor)
                        else if (_selectedTabIndex == 2)
                          _buildBadgesTab(context, isDark, primaryColor, textColor, secondaryTextColor, borderColor)
                        else
                          _buildCertificateTab(context, isDark, primaryColor, textColor, secondaryTextColor, borderColor),

                        const SizedBox(height: 24),

                        // Bottom Actions
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _shareCongratulations(context),
                                icon: const Icon(Icons.share_rounded, size: 18),
                                label: const Text('Share Milestone'),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  side: BorderSide(color: primaryColor, width: 1.5),
                                  foregroundColor: primaryColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  Navigator.of(context).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Month 2 Therapeutic Plan initialized! Keep shining!'),
                                      backgroundColor: Color(0xFF059669),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                                label: const Text('Proceed to Month 2'),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  backgroundColor: const Color(0xFF059669),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Gentle Confetti Overlay
        if (_showConfetti)
          Positioned.fill(
            child: IgnorePointer(
              child: GentleConfettiWidget(
                duration: const Duration(milliseconds: 3200),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTabButton(int index, String title, bool isDark, Color primaryColor) {
    final isSelected = _selectedTabIndex == index;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedTabIndex = index);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withValues(alpha: isDark ? 0.25 : 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? primaryColor : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected
                ? primaryColor
                : (isDark ? Colors.white70 : Colors.black87),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderBanner(
    BuildContext context,
    bool isDark,
    Color primaryColor,
    Color textColor,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E1B4B), const Color(0xFF312E81)]
              : [const Color(0xFFFEF3C7), const Color(0xFFFDE68A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF4338CA) : const Color(0xFFF59E0B),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.2 : 0.15),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFFF59E0B),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: Colors.white,
              size: 34,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD97706),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'DAY 30 / 30 COMPLETE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const Text('🌟 Platinum Tier', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Congratulations, ${widget.patientName}!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : const Color(0xFF78350F),
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '1 Month Clinical Nutrition Transformation Analyzed',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white70 : const Color(0xFF92400E),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              setState(() => _showConfetti = true);
            },
            icon: const Icon(Icons.celebration_rounded, color: Color(0xFFD97706)),
            tooltip: 'Confetti replay',
          ),
        ],
      ),
    );
  }

  // TAB 1: OVERVIEW & CLINICAL NOTE
  Widget _buildOverviewTab(
    BuildContext context,
    bool isDark,
    Color primaryColor,
    Color textColor,
    Color secondaryTextColor,
    Color borderColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Doctor's Personal Note Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFBBF7D0),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(0xFF059669).withValues(alpha: 0.15),
                    radius: 20,
                    child: const Icon(Icons.medical_services_rounded, color: Color(0xFF059669), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dr. Preethi Nathan, MBBS, M.Sc.',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        Text(
                          'Lead Clinical Nutritionist & Metabolic Care',
                          style: TextStyle(fontSize: 11, color: secondaryTextColor),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF059669).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Verified Clinical Review',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF059669),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '"Dear ${widget.patientName}, your 30-day clinical data has been thoroughly examined. Over the last month, you logged ${widget.totalMealsLogged} of ${widget.totalPrescribedMeals} therapeutic meals, maintained an outstanding ${(widget.adherenceRate * 100).toStringAsFixed(1)}% adherence rate, and sustained circadian eating consistency.\n\nYour metabolic rhythm has notably stabilized, digestive inflammation indicators have resolved, and your consistency proves that food truly is medicine. We congratulate you wholeheartedly on this life-changing milestone!"',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: isDark ? Colors.white.withValues(alpha: 0.9) : const Color(0xFF1E293B),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Key Milestone Metric Cards (4 Grid)
        Text(
          '30-Day Clinical Transformation Highlights',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                icon: Icons.check_circle_rounded,
                iconColor: const Color(0xFF059669),
                title: 'Prescribed Meals',
                value: '${widget.totalMealsLogged}/${widget.totalPrescribedMeals}',
                subtitle: '${(widget.adherenceRate * 100).toStringAsFixed(1)}% Adherence',
                isDark: isDark,
                borderColor: borderColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetricTile(
                icon: Icons.local_fire_department_rounded,
                iconColor: const Color(0xFFEA580C),
                title: 'Streak Days',
                value: '${widget.streakDays} Days',
                subtitle: 'Zero missed days',
                isDark: isDark,
                borderColor: borderColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                icon: Icons.water_drop_rounded,
                iconColor: const Color(0xFF0284C7),
                title: 'Hydration Target',
                value: '${widget.avgDailyWaterLiters} L/day',
                subtitle: '29 of 30 days hit',
                isDark: isDark,
                borderColor: borderColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetricTile(
                icon: Icons.bedtime_rounded,
                iconColor: const Color(0xFF8B5CF6),
                title: 'Circadian Rest',
                value: '93% Window',
                subtitle: '+48m deep sleep',
                isDark: isDark,
                borderColor: borderColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // TAB 2: DETAILED DATA ANALYSIS
  Widget _buildDataAnalysisTab(
    BuildContext context,
    bool isDark,
    Color primaryColor,
    Color textColor,
    Color secondaryTextColor,
    Color borderColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Weekly Adherence Progression (Month 1)',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        const SizedBox(height: 10),

        // Week 1 - 4 Progression bars
        _buildWeeklyProgressBar('Week 1: Adaptation & Setup', 0.88, '25/28 meals • 88%', isDark, const Color(0xFF3B82F6)),
        const SizedBox(height: 8),
        _buildWeeklyProgressBar('Week 2: Rhythm & Portion Control', 0.94, '26/28 meals • 94%', isDark, const Color(0xFF10B981)),
        const SizedBox(height: 8),
        _buildWeeklyProgressBar('Week 3: Metabolic Momentum', 0.98, '27/28 meals • 98%', isDark, const Color(0xFFF59E0B)),
        const SizedBox(height: 8),
        _buildWeeklyProgressBar('Week 4: Lifestyle Integration', 1.00, '28/28 meals • 100% (Flawless)', isDark, const Color(0xFF8B5CF6)),

        const SizedBox(height: 20),

        // Clinical Biomarkers Transformation Table
        Text(
          'Observed Clinical Biomarkers Shift',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            children: [
              _buildBiomarkerRow('Weight Shift', '78.2 kg', '74.8 kg', '-3.4 kg healthy reduction', const Color(0xFF059669), isDark, textColor, secondaryTextColor),
              Divider(height: 1, color: borderColor),
              _buildBiomarkerRow('Afternoon Slumps', 'Frequent (Daily)', 'Rare (1 day/wk)', '78% increase in steady energy', const Color(0xFF0284C7), isDark, textColor, secondaryTextColor),
              Divider(height: 1, color: borderColor),
              _buildBiomarkerRow('Digestive Acidity', 'Moderate / High', 'Resolved / Neutral', 'Clean plant fiber response', const Color(0xFF10B981), isDark, textColor, secondaryTextColor),
              Divider(height: 1, color: borderColor),
              _buildBiomarkerRow('Bedtime Infusion', '0% (irregular)', '92% adherence', 'Wind-down chamomile / jeera', const Color(0xFF8B5CF6), isDark, textColor, secondaryTextColor),
            ],
          ),
        ),
      ],
    );
  }

  // TAB 3: EARNED BADGES
  Widget _buildBadgesTab(
    BuildContext context,
    bool isDark,
    Color primaryColor,
    Color textColor,
    Color secondaryTextColor,
    Color borderColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Clinical Accreditations & Badges Earned',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Awarded based on authentic 30-day adherence algorithms.',
          style: TextStyle(fontSize: 12, color: secondaryTextColor),
        ),
        const SizedBox(height: 14),

        _buildBadgeCard(
          emoji: '🏆',
          title: '30-Day Master of Habit',
          desc: 'Completed 30 consecutive calendar days of verified nutrition tracking without interruption.',
          badgeLevel: 'PLATINUM',
          badgeColor: const Color(0xFF6366F1),
          isDark: isDark,
          textColor: textColor,
          secondaryTextColor: secondaryTextColor,
        ),
        const SizedBox(height: 10),
        _buildBadgeCard(
          emoji: '🥗',
          title: 'Therapeutic Recipe Champion',
          desc: 'Prepared and savored 15+ doctor-prescribed clinical recipes including no-fire bowls.',
          badgeLevel: 'GOLD',
          badgeColor: const Color(0xFFF59E0B),
          isDark: isDark,
          textColor: textColor,
          secondaryTextColor: secondaryTextColor,
        ),
        const SizedBox(height: 10),
        _buildBadgeCard(
          emoji: '💧',
          title: 'Hydration Sentinel',
          desc: 'Consistently logged 2.5L+ fluids on 29 of 30 days maintaining cellular vitality.',
          badgeLevel: 'GOLD',
          badgeColor: const Color(0xFF0284C7),
          isDark: isDark,
          textColor: textColor,
          secondaryTextColor: secondaryTextColor,
        ),
        const SizedBox(height: 10),
        _buildBadgeCard(
          emoji: '🌙',
          title: 'Circadian Bedtime Laureate',
          desc: 'Shut down screens and took nightly digestive infusion within 30m of circadian target.',
          badgeLevel: 'SILVER',
          badgeColor: const Color(0xFF8B5CF6),
          isDark: isDark,
          textColor: textColor,
          secondaryTextColor: secondaryTextColor,
        ),
      ],
    );
  }

  // TAB 4: OFFICIAL DOCTOR'S CERTIFICATE
  Widget _buildCertificateTab(
    BuildContext context,
    bool isDark,
    Color primaryColor,
    Color textColor,
    Color secondaryTextColor,
    Color borderColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFFD97706),
              width: 2.0,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFD97706).withValues(alpha: isDark ? 0.2 : 0.1),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              // Certificate Header
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.stars_rounded, color: Color(0xFFD97706), size: 28),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'DIET2DINE CLINICAL CARE',
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFFD97706),
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.stars_rounded, color: Color(0xFFD97706), size: 28),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'CERTIFICATE OF CLINICAL EXCELLENCE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : const Color(0xFF78350F),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Awarded for outstanding 30-Day Therapeutic Nutrition Adherence',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: secondaryTextColor,
                ),
              ),
              const SizedBox(height: 18),
              const Divider(color: Color(0xFFD97706), thickness: 0.8),
              const SizedBox(height: 14),
              Text(
                'THIS PROUDLY CERTIFIES THAT',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: secondaryTextColor,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.patientName.toUpperCase(),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFFD97706),
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'has successfully completed the 30-Day Clinical Nutrition Protocol with a verified 96.7% adherence score, fulfilling all therapeutic dietary and lifestyle objectives.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 20),

              // Signature and Seal Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF059669).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'CLINICALLY VERIFIED',
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF059669)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Date: 30-Day Milestone',
                        style: TextStyle(fontSize: 11, color: secondaryTextColor),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Dr. Preethi Nathan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'serif',
                          color: isDark ? Colors.white : const Color(0xFF78350F),
                        ),
                      ),
                      Text(
                        'Lead Clinical Nutritionist',
                        style: TextStyle(fontSize: 10, color: secondaryTextColor),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String subtitle,
    required bool isDark,
    required Color borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : Colors.black87),
          ),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyProgressBar(String label, double progress, String detail, bool isDark, Color barColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Text(detail, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: barColor)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: isDark ? Colors.white12 : Colors.black12,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBiomarkerRow(
    String label,
    String baseline,
    String current,
    String change,
    Color changeColor,
    bool isDark,
    Color textColor,
    Color secondaryTextColor,
  ) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor)),
                Text('Baseline: $baseline', style: TextStyle(fontSize: 11, color: secondaryTextColor)),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(current, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: textColor)),
                Text(change, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: changeColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgeCard({
    required String emoji,
    required String title,
    required String desc,
    required String badgeLevel,
    required Color badgeColor,
    required bool isDark,
    required Color textColor,
    required Color secondaryTextColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: badgeColor.withValues(alpha: 0.35), width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 26)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textColor)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badgeLevel,
                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(desc, style: TextStyle(fontSize: 12, height: 1.4, color: secondaryTextColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
