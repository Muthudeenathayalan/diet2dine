import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// SKS (Start • Keep • Stop) Clinical Habit Prescription Card
/// Designed from the Diet2Dine Clinical Behavior Modification Framework:
/// - START: Positive new habits to begin immediately (e.g. Warm water upon waking)
/// - KEEP: Existing beneficial habits to sustain (e.g. 40 minutes daily walk)
/// - STOP: Harmful lifestyle triggers to eliminate (e.g. Coffee on an empty stomach)
class SksHabitCard extends StatefulWidget {
  final String startHabit;
  final String keepHabit;
  final String stopHabit;
  final bool initialStartChecked;
  final bool initialKeepChecked;
  final bool initialStopChecked;
  final void Function({
    required bool startChecked,
    required bool keepChecked,
    required bool stopChecked,
  })? onCheckChanged;
  final VoidCallback? onEditSks;

  const SksHabitCard({
    super.key,
    this.startHabit = 'Warm water in morning (300 ml)',
    this.keepHabit = 'Keep walking for 40 min daily',
    this.stopHabit = 'Taking coffee or tea on empty stomach',
    this.initialStartChecked = false,
    this.initialKeepChecked = false,
    this.initialStopChecked = true,
    this.onCheckChanged,
    this.onEditSks,
  });

  @override
  State<SksHabitCard> createState() => _SksHabitCardState();
}

class _SksHabitCardState extends State<SksHabitCard> {
  late bool _startChecked;
  late bool _keepChecked;
  late bool _stopChecked;

  @override
  void initState() {
    super.initState();
    _startChecked = widget.initialStartChecked;
    _keepChecked = widget.initialKeepChecked;
    _stopChecked = widget.initialStopChecked;
  }

  @override
  void didUpdateWidget(covariant SksHabitCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialStartChecked != oldWidget.initialStartChecked ||
        widget.initialKeepChecked != oldWidget.initialKeepChecked ||
        widget.initialStopChecked != oldWidget.initialStopChecked) {
      setState(() {
        _startChecked = widget.initialStartChecked;
        _keepChecked = widget.initialKeepChecked;
        _stopChecked = widget.initialStopChecked;
      });
    }
  }

  void _toggleHabit({bool? start, bool? keep, bool? stop}) {
    setState(() {
      if (start != null) _startChecked = start;
      if (keep != null) _keepChecked = keep;
      if (stop != null) _stopChecked = stop;
    });
    widget.onCheckChanged?.call(
      startChecked: _startChecked,
      keepChecked: _keepChecked,
      stopChecked: _stopChecked,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final borderColor =
        isDark ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFDFBA63).withValues(alpha: 0.45),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.25)
                : const Color(0x0C3C2E27),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFDFBA63).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.psychology_rounded,
                  color: Color(0xFFB8860B),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          'SKS Habit Prescription',
                          style: AppTypography.title(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFF10B981).withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Text(
                            'Key Concept',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF059669),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Start • Keep • Stop daily circadian guidelines',
                      style: AppTypography.caption(
                        fontSize: 13,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.onEditSks != null)
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  color: secondaryTextColor,
                  tooltip: 'Edit SKS Habits',
                  onPressed: widget.onEditSks,
                ),
            ],
          ),

          const SizedBox(height: 18),

          // 3 Columns / Cards: START, KEEP, STOP
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 600;

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildHabitPill(
                        tag: 'START',
                        tagColor: const Color(0xFF10B981),
                        bgLight: const Color(0xFFF0FDF4),
                        bgDark: const Color(0xFF064E3B),
                        icon: Icons.play_circle_fill_rounded,
                        text: widget.startHabit,
                        isChecked: _startChecked,
                        onToggle: () => _toggleHabit(start: !_startChecked),
                        isDark: isDark,
                        textColor: textColor,
                        borderColor: borderColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildHabitPill(
                        tag: 'KEEP',
                        tagColor: const Color(0xFF3B82F6),
                        bgLight: const Color(0xFFEFF6FF),
                        bgDark: const Color(0xFF1E3A8A),
                        icon: Icons.directions_walk_rounded,
                        text: widget.keepHabit,
                        isChecked: _keepChecked,
                        onToggle: () => _toggleHabit(keep: !_keepChecked),
                        isDark: isDark,
                        textColor: textColor,
                        borderColor: borderColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildHabitPill(
                        tag: 'STOP',
                        tagColor: const Color(0xFFEF4444),
                        bgLight: const Color(0xFFFEF2F2),
                        bgDark: const Color(0xFF7F1D1D),
                        icon: Icons.block_rounded,
                        text: widget.stopHabit,
                        isChecked: _stopChecked,
                        onToggle: () => _toggleHabit(stop: !_stopChecked),
                        isDark: isDark,
                        textColor: textColor,
                        borderColor: borderColor,
                      ),
                    ),
                  ],
                );
              }

              // Vertical stack on mobile
              return Column(
                children: [
                  _buildHabitPill(
                    tag: 'START',
                    tagColor: const Color(0xFF10B981),
                    bgLight: const Color(0xFFF0FDF4),
                    bgDark: const Color(0xFF064E3B),
                    icon: Icons.play_circle_fill_rounded,
                    text: widget.startHabit,
                    isChecked: _startChecked,
                    onToggle: () => _toggleHabit(start: !_startChecked),
                    isDark: isDark,
                    textColor: textColor,
                    borderColor: borderColor,
                  ),
                  const SizedBox(height: 10),
                  _buildHabitPill(
                    tag: 'KEEP',
                    tagColor: const Color(0xFF3B82F6),
                    bgLight: const Color(0xFFEFF6FF),
                    bgDark: const Color(0xFF1E3A8A),
                    icon: Icons.directions_walk_rounded,
                    text: widget.keepHabit,
                    isChecked: _keepChecked,
                    onToggle: () => _toggleHabit(keep: !_keepChecked),
                    isDark: isDark,
                    textColor: textColor,
                    borderColor: borderColor,
                  ),
                  const SizedBox(height: 10),
                  _buildHabitPill(
                    tag: 'STOP',
                    tagColor: const Color(0xFFEF4444),
                    bgLight: const Color(0xFFFEF2F2),
                    bgDark: const Color(0xFF7F1D1D),
                    icon: Icons.block_rounded,
                    text: widget.stopHabit,
                    isChecked: _stopChecked,
                    onToggle: () => _toggleHabit(stop: !_stopChecked),
                    isDark: isDark,
                    textColor: textColor,
                    borderColor: borderColor,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHabitPill({
    required String tag,
    required Color tagColor,
    required Color bgLight,
    required Color bgDark,
    required IconData icon,
    required String text,
    required bool isChecked,
    required VoidCallback onToggle,
    required bool isDark,
    required Color textColor,
    required Color borderColor,
  }) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? bgDark.withValues(alpha: 0.28) : bgLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isChecked ? tagColor : borderColor.withValues(alpha: 0.6),
            width: isChecked ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: isChecked ? tagColor : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isChecked ? tagColor : tagColor.withValues(alpha: 0.7),
                  width: 1.8,
                ),
              ),
              child: isChecked
                  ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 16, color: tagColor),
                      const SizedBox(width: 5),
                      Text(
                        tag,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: tagColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                      height: 1.25,
                      decoration: isChecked ? TextDecoration.none : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
