import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum CelebrationMilestone { firstMeal, secondMeal, allMeals }

class CelebrationPanel extends StatefulWidget {
  final CelebrationMilestone milestone;
  final VoidCallback? onUndo;
  final VoidCallback? onDismiss;
  final bool motionEnabled;

  const CelebrationPanel({
    super.key,
    required this.milestone,
    this.onUndo,
    this.onDismiss,
    this.motionEnabled = true,
  });

  @override
  State<CelebrationPanel> createState() => _CelebrationPanelState();
}

class _CelebrationPanelState extends State<CelebrationPanel>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    // 450-650 ms gentle entrance
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    if (widget.motionEnabled) {
      _controller.forward();
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _title {
    switch (widget.milestone) {
      case CelebrationMilestone.firstMeal:
        return 'Excellent!';
      case CelebrationMilestone.secondMeal:
        return 'Great job!';
      case CelebrationMilestone.allMeals:
        return 'Superb!';
    }
  }

  String get _message {
    switch (widget.milestone) {
      case CelebrationMilestone.firstMeal:
        return 'You showed up for yourself today.';
      case CelebrationMilestone.secondMeal:
        return 'You’re on a great path, one meal at a time.';
      case CelebrationMilestone.allMeals:
        return 'All your meals are checked in.';
    }
  }

  IconData get _icon {
    switch (widget.milestone) {
      case CelebrationMilestone.firstMeal:
        return Icons.wb_sunny_rounded;
      case CelebrationMilestone.secondMeal:
        return Icons.auto_awesome_rounded;
      case CelebrationMilestone.allMeals:
        return Icons.task_alt_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final subtextColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    final content = Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14382E4B),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.selectedSurfaceDark
                      : AppColors.selectedSurfaceLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(_icon, color: primaryColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _title,
                      style: AppTypography.serifHeading(
                        fontSize: 22,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _message,
                      style: AppTypography.bodyText(
                        fontSize: 16,
                        color: subtextColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.onDismiss != null)
                IconButton(
                  onPressed: widget.onDismiss,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: subtextColor,
                  ),
                  tooltip: 'Dismiss message',
                ),
            ],
          ),
          if (widget.onUndo != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: widget.onUndo,
                icon: Icon(Icons.undo_rounded, size: 18, color: primaryColor),
                label: Text(
                  'Undo this meal',
                  style: AppTypography.button(
                    fontSize: 15,
                    color: primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (!widget.motionEnabled) {
      return content;
    }

    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(opacity: _fadeAnimation, child: content),
    );
  }
}
