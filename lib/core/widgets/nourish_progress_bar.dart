import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class NourishProgressBar extends StatelessWidget {
  final int completed;
  final int total;
  final bool animate;
  final bool showHeader;

  const NourishProgressBar({
    super.key,
    required this.completed,
    required this.total,
    this.animate = true,
    this.showHeader = true,
  });

  @override
  Widget build(BuildContext context) {
    final double fraction = total > 0
        ? (completed / total).clamp(0.0, 1.0)
        : 0.0;
    final int percent = (fraction * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeader) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Today\'s Nourishment',
                style: AppTypography.title(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMain,
                ),
              ),
              Text(
                '$completed of $total meals ($percent%)',
                style: AppTypography.caption(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 14,
            width: double.infinity,
            color: AppColors.peachSurface,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fraction,
              child: AnimatedContainer(
                duration: animate
                    ? const Duration(milliseconds: 350)
                    : Duration.zero,
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
