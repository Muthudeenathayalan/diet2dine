import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class DietitianCareCard extends StatelessWidget {
  final String dietitianName;
  final String dietitianTitle;
  final String? avatarUrl;
  final String? dietitianNote;
  final VoidCallback onAskDietitian;

  const DietitianCareCard({
    super.key,
    this.dietitianName = 'Ananya',
    this.dietitianTitle = 'Your Assigned Dietitian',
    this.avatarUrl,
    this.dietitianNote,
    required this.onAskDietitian,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final primaryColor = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    final displayName = dietitianName.startsWith('Dr.')
        ? dietitianName
        : 'Dr. $dietitianName';
    final actionLabel = dietitianName.contains(' ')
        ? 'Ask ${dietitianName.split(' ').first}'
        : 'Ask $dietitianName';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
        children: [
          // Avatar
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark
                  ? AppColors.selectedSurfaceDark
                  : AppColors.selectedSurfaceLight,
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: ClipOval(
              child: avatarUrl != null && avatarUrl!.isNotEmpty
                  ? Image.network(
                      avatarUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.person_outline_rounded,
                        size: 30,
                        color: primaryColor,
                      ),
                    )
                  : Icon(Icons.spa_rounded, size: 28, color: primaryColor),
            ),
          ),
          const SizedBox(width: 14),

          // Name & Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: AppTypography.title(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dietitianTitle,
                  style: AppTypography.caption(
                    fontSize: 14,
                    color: secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Ask Button
          ElevatedButton(
            onPressed: onAskDietitian,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: isDark
                  ? AppColors.onPrimaryDark
                  : AppColors.onPrimaryLight,
              minimumSize: const Size(96, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                const SizedBox(width: 6),
                Text(
                  actionLabel,
                  style: AppTypography.button(
                    fontSize: 14,
                    color: isDark
                        ? AppColors.onPrimaryDark
                        : AppColors.onPrimaryLight,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      if (dietitianNote != null && dietitianNote!.trim().isNotEmpty) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.selectedSurfaceDark
                : AppColors.peachSurface.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: primaryColor.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.tips_and_updates_rounded, size: 16, color: primaryColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '"$dietitianNote"',
                  style: TextStyle(
                    fontSize: 13,
                    color: textColor,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ],
  ),
);
  }
}
