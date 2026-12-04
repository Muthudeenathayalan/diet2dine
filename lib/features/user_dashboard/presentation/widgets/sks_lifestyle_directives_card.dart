import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// SKS (Start • Keep • Stop) Clinical Lifestyle Directives Card.
/// Key clinical coaching concept formulated by Dr. Ananya Sharma:
/// - START: Essential therapeutic habits to initiate today (e.g., Warm water in morning)
/// - KEEP: Positive baseline habits to maintain (e.g., Walking for 40 min daily)
/// - STOP: Detrimental patterns to discontinue (e.g., Taking coffee on an empty stomach)
class SksLifestyleDirectivesCard extends StatelessWidget {
  final List<String>? customStart;
  final List<String>? customKeep;
  final List<String>? customStop;

  const SksLifestyleDirectivesCard({
    super.key,
    this.customStart,
    this.customKeep,
    this.customStop,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor =
        isDark ? const Color(0xFF1E2533) : const Color(0xFFFFFFFF);
    final borderColor =
        isDark ? const Color(0xFF2C3549) : const Color(0xFFE5DEEE);
    final textColor =
        isDark ? const Color(0xFFF1F5F9) : const Color(0xFF1E293B);
    final secondaryTextColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final startHabits = customStart ??
        const [
          'Warm water in the morning (Gut activation & gentle peristalsis)',
          'Circadian meal window (Complete dinner 2.5 hrs before bed)',
        ];

    final keepHabits = customKeep ??
        const [
          'Keep walking for 40 min daily (Post-meal insulin & glucose blunting)',
          'Optimal hydration (2.5L to 3.0L clean water throughout the day)',
        ];

    final stopHabits = customStop ??
        const [
          'Taking coffee on an empty stomach (Prevents cortisol spike & acid reflux)',
          'Late-night snacking after 09:30 PM (Protects metabolic rest)',
        ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Badge & Title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.psychology_alt_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'SKS Clinical Directives',
                          style: AppTypography.serifHeading(
                            fontSize: 17,
                            color: textColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE9FE),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Key Concept',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF6D28D9),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Start • Keep • Stop habit coaching by your clinical dietitian',
                      style: TextStyle(
                        fontSize: 12,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 16),

          // 1. START SECTION (Green)
          _buildSksSection(
            label: 'START',
            subtitle: 'New therapeutic routines to initiate',
            icon: Icons.play_arrow_rounded,
            badgeColor: const Color(0xFF16A34A), // Green
            bgColor: isDark ? const Color(0xFF14291E) : const Color(0xFFF0FDF4),
            borderColor: const Color(0xFF86EFAC).withValues(alpha: 0.6),
            items: startHabits,
            textColor: textColor,
          ),

          const SizedBox(height: 12),

          // 2. KEEP SECTION (Blue)
          _buildSksSection(
            label: 'KEEP',
            subtitle: 'Healthy baseline habits to maintain',
            icon: Icons.check_circle_outline_rounded,
            badgeColor: const Color(0xFF2563EB), // Blue
            bgColor: isDark ? const Color(0xFF172554) : const Color(0xFFEFF6FF),
            borderColor: const Color(0xFF93C5FD).withValues(alpha: 0.6),
            items: keepHabits,
            textColor: textColor,
          ),

          const SizedBox(height: 12),

          // 3. STOP SECTION (Red)
          _buildSksSection(
            label: 'STOP',
            subtitle: 'Detrimental habits to discontinue',
            icon: Icons.block_rounded,
            badgeColor: const Color(0xFFDC2626), // Red
            bgColor: isDark ? const Color(0xFF2E1719) : const Color(0xFFFEF2F2),
            borderColor: const Color(0xFFFCA5A5).withValues(alpha: 0.6),
            items: stopHabits,
            textColor: textColor,
          ),
        ],
      ),
    );
  }

  Widget _buildSksSection({
    required String label,
    required String subtitle,
    required IconData icon,
    required Color badgeColor,
    required Color bgColor,
    required Color borderColor,
    required List<String> items,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 12, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4, right: 8),
                    child: Icon(Icons.circle, size: 6, color: badgeColor),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: textColor,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
