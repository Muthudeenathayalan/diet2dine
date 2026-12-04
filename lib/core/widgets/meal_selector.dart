import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class MealSelectorItem {
  final String slotId; // 'breakfast', 'lunch', 'dinner'
  final String label; // 'Breakfast', 'Lunch', 'Dinner'
  final String time; // '8:30 AM'
  final String foodName;
  final String? imageUrl;
  final bool isCompleted;

  const MealSelectorItem({
    required this.slotId,
    required this.label,
    required this.time,
    required this.foodName,
    this.imageUrl,
    this.isCompleted = false,
  });
}

class MealSelector extends StatelessWidget {
  final List<MealSelectorItem> items;
  final String selectedSlotId;
  final ValueChanged<String> onSelectSlot;
  final bool motionEnabled;

  const MealSelector({
    super.key,
    required this.items,
    required this.selectedSlotId,
    required this.onSelectSlot,
    this.motionEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Reflow to multi-row if screen is narrow (< 360) or text scaling is large (> 1.2)
        final bool shouldReflow =
            constraints.maxWidth < 360 || textScale > 1.25;

        if (shouldReflow) {
          return Column(
            children: items.map((item) {
              final isSelected = item.slotId == selectedSlotId;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildSelectorTile(
                  context,
                  item,
                  isSelected,
                  isDark,
                  isWide: true,
                ),
              );
            }).toList(),
          );
        }

        // 3-column row
        return Row(
          children: items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final isSelected = item.slotId == selectedSlotId;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 0 : 6,
                  right: index == items.length - 1 ? 0 : 6,
                ),
                child: _buildSelectorTile(
                  context,
                  item,
                  isSelected,
                  isDark,
                  isWide: false,
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildSelectorTile(
    BuildContext context,
    MealSelectorItem item,
    bool isSelected,
    bool isDark, {
    required bool isWide,
  }) {
    final bgColor = isSelected
        ? (isDark
              ? AppColors.selectedSurfaceDark
              : AppColors.selectedSurfaceLight)
        : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight);

    final borderColor = isSelected
        ? (isDark ? AppColors.primaryDark : AppColors.primaryLight)
        : (isDark ? AppColors.borderDark : AppColors.borderLight);

    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final subtextColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${item.label}, ${item.foodName}, ${item.time}. ${item.isCompleted ? "Completed" : "Not completed"}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onSelectSlot(item.slotId),
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: Duration(milliseconds: motionEnabled ? 350 : 0),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: borderColor,
                width: isSelected ? 2.0 : 1.2,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color:
                            (isDark
                                    ? AppColors.primaryDark
                                    : AppColors.primaryLight)
                                .withValues(alpha: 0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: isWide
                ? Row(
                    children: [
                      _buildThumbnail(item, isDark, size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.label,
                              style: AppTypography.title(
                                fontSize: 16,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w600,
                                color: textColor,
                              ),
                            ),
                            Text(
                              item.time,
                              style: AppTypography.caption(
                                fontSize: 13,
                                color: subtextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.isCompleted) _buildCompletionCheck(isDark),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          _buildThumbnail(item, isDark, size: 54),
                          if (item.isCompleted)
                            Positioned(
                              top: -2,
                              right: -4,
                              child: _buildCompletionCheck(isDark),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTypography.title(
                          fontSize: 15,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.time,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTypography.caption(
                          fontSize: 12,
                          color: subtextColor,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail(
    MealSelectorItem item,
    bool isDark, {
    required double size,
  }) {
    final imgUrl = item.imageUrl;
    Widget img;
    if (imgUrl == null || imgUrl.isEmpty) {
      img = Container(
        color: isDark ? AppColors.surfaceDark : AppColors.selectedSurfaceLight,
        child: Icon(
          Icons.restaurant_rounded,
          size: size * 0.45,
          color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
        ),
      );
    } else if (imgUrl.startsWith('http')) {
      img = Image.network(
        imgUrl,
        fit: BoxFit.cover,
        width: size,
        height: size,
        errorBuilder: (context, error, stackTrace) => Container(
          color: isDark
              ? AppColors.surfaceDark
              : AppColors.selectedSurfaceLight,
          child: Icon(
            Icons.restaurant,
            size: size * 0.45,
            color: AppColors.primaryLight,
          ),
        ),
      );
    } else {
      img = Image.asset(
        imgUrl,
        fit: BoxFit.cover,
        width: size,
        height: size,
        errorBuilder: (context, error, stackTrace) => Container(
          color: isDark
              ? AppColors.surfaceDark
              : AppColors.selectedSurfaceLight,
          child: Icon(
            Icons.restaurant,
            size: size * 0.45,
            color: AppColors.primaryLight,
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 2.0,
        ),
      ),
      child: ClipOval(child: img),
    );
  }

  Widget _buildCompletionCheck(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
        shape: BoxShape.circle,
        border: Border.all(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          width: 1.5,
        ),
      ),
      child: Icon(
        Icons.check_rounded,
        size: 13,
        color: isDark ? AppColors.onPrimaryDark : AppColors.onPrimaryLight,
      ),
    );
  }
}
