import 'package:flutter/material.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_button.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/features/diet_plans/models/meal_model.dart';

class MealCard extends StatelessWidget {
  final MealModel meal;
  final bool isCompleted;
  final bool isPending;
  final bool isHero;
  final VoidCallback onToggle;
  final VoidCallback onNeedChange;
  final VoidCallback? onViewDetails;
  final bool motionEnabled;

  const MealCard({
    super.key,
    required this.meal,
    required this.isCompleted,
    required this.isPending,
    required this.onToggle,
    required this.onNeedChange,
    this.onViewDetails,
    this.isHero = false,
    this.motionEnabled = true,
  });

  String _getMealButtonLabel() {
    if (isCompleted) {
      return 'Recorded (Tap to undo)';
    }
    switch (meal.mealType.toLowerCase()) {
      case 'breakfast':
        return 'I\'ve had my breakfast';
      case 'lunch':
        return 'I\'ve had my lunch';
      case 'dinner':
        return 'I\'ve had my dinner';
      case 'snack':
        return 'I\'ve had my snack';
      default:
        return 'I\'ve had my ${meal.name.toLowerCase()}';
    }
  }

  String _getStatusText() {
    if (isCompleted) return 'Completed';

    // Parse meal time to determine if Upcoming or Not logged
    try {
      final now = DateTime.now();
      final parts = meal.time.split(' ');
      if (parts.length == 2) {
        final timeParts = parts[0].split(':');
        int hour = int.parse(timeParts[0]);
        final int minute = int.parse(timeParts[1]);
        final isPm = parts[1].toUpperCase() == 'PM';
        if (isPm && hour < 12) hour += 12;
        if (!isPm && hour == 12) hour = 0;

        final mealDateTime = DateTime(
          now.year,
          now.month,
          now.day,
          hour,
          minute,
        );
        if (now.isAfter(mealDateTime.add(const Duration(minutes: 30)))) {
          return 'Not logged';
        }
      }
    } catch (_) {}

    return 'Upcoming';
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Completed':
        return const Color(0xFF2E7D32);
      case 'Not logged':
        return const Color(0xFFBA3B28);
      default:
        return AppColors.textSecondary;
    }
  }

  Color _getStatusBg(String status) {
    switch (status) {
      case 'Completed':
        return const Color(0xFFE8F5E9);
      case 'Not logged':
        return const Color(0xFFFDECE9);
      default:
        return AppColors.peachSurface;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _getStatusText();
    final statusColor = _getStatusColor(status);
    final statusBg = _getStatusBg(status);

    if (!isHero) {
      return _buildHorizontalCard(context, status, statusColor, statusBg);
    }

    final imageHeight = 220.0;

    return AnimatedContainer(
      duration: motionEnabled
          ? const Duration(milliseconds: 300)
          : Duration.zero,
      curve: Curves.easeInOut,
      margin: const EdgeInsets.only(bottom: 20),
      child: NourishCard(
        padding: const EdgeInsets.all(0),
        borderColor: AppColors.primary.withValues(alpha: 0.6),
        borderWidth: 2.0,
        backgroundColor: isCompleted ? const Color(0xFFFFFBF7) : AppColors.card,
        child: InkWell(
          onTap: onViewDetails,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Meal photo header
              if (meal.imageUrl != null && meal.imageUrl!.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(15),
                  ),
                  child: Stack(
                    children: [
                      SizedBox(
                        height: imageHeight,
                        width: double.infinity,
                        child: meal.imageUrl!.startsWith('http')
                            ? Image.network(
                                meal.imageUrl!,
                                fit: BoxFit.cover,
                                cacheWidth: 720,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                  color: AppColors.peachSurface,
                                  child: const Center(
                                    child: Icon(
                                      Icons.restaurant,
                                      size: 48,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              )
                            : Image.asset(
                                meal.imageUrl!,
                                fit: BoxFit.cover,
                                cacheWidth: 720,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                  color: AppColors.peachSurface,
                                  child: const Center(
                                    child: Icon(
                                      Icons.restaurant,
                                      size: 48,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                      if (isHero)
                        Positioned(
                          top: 14,
                          left: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.star, color: Colors.white, size: 14),
                                SizedBox(width: 4),
                                Text(
                                  'Next Up',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],

              Padding(
                padding: EdgeInsets.all(isHero ? 22 : 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Time, Category & Status Badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.peachSurface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.access_time,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                meal.time,
                                style: AppTypography.caption(
                                  fontSize: 14,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: statusColor.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isCompleted
                                    ? Icons.check_circle
                                    : (status == 'Not logged'
                                          ? Icons.info_outline
                                          : Icons.schedule),
                                size: 15,
                                color: statusColor,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                status,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Meal Name
                    Text(
                      meal.name,
                      style: AppTypography.serifHeading(
                        fontSize: isHero ? 24 : 20,
                        color: AppColors.textMain,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Written Portion (Mandatory even when image is present)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.peachSurface.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.pie_chart_outline,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Portion: ${meal.portion}',
                              style: AppTypography.caption(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textMain,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Summary Description
                    Text(
                      meal.description,
                      style: AppTypography.bodyText(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                      maxLines: isHero ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    // Clinical Instructions
                    if (isHero && meal.instructions.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.peachSurface.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                meal.instructions,
                                style: AppTypography.caption(
                                  fontSize: 13,
                                  color: AppColors.textMain,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),

                    // Primary Completion Button
                    NourishButton(
                      text: _getMealButtonLabel(),
                      icon: isCompleted ? Icons.check_circle : Icons.check,
                      type: isCompleted
                          ? NourishButtonType.tonal
                          : NourishButtonType.primary,
                      height: 50,
                      onPressed: onToggle,
                      isLoading: isPending,
                    ),
                    const SizedBox(height: 10),

                    // Secondary Actions: View Details and Request a change
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (onViewDetails != null)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              foregroundColor: AppColors.primary,
                            ),
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 16,
                            ),
                            label: const Text(
                              'View details',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            onPressed: onViewDetails,
                          ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            foregroundColor: AppColors.textSecondary,
                          ),
                          icon: const Icon(Icons.edit_note, size: 16),
                          label: const Text(
                            'Request a change',
                            style: TextStyle(fontSize: 13),
                          ),
                          onPressed: onNeedChange,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHorizontalCard(
    BuildContext context,
    String status,
    Color statusColor,
    Color statusBg,
  ) {
    return AnimatedContainer(
      duration: motionEnabled
          ? const Duration(milliseconds: 300)
          : Duration.zero,
      curve: Curves.easeInOut,
      margin: const EdgeInsets.only(bottom: 14),
      child: NourishCard(
        padding: const EdgeInsets.all(14),
        borderColor: isCompleted
            ? const Color(0xFF2E7D32).withValues(alpha: 0.3)
            : AppColors.border,
        backgroundColor: isCompleted ? const Color(0xFFFBFDFB) : AppColors.card,
        child: InkWell(
          onTap: onViewDetails,
          borderRadius: BorderRadius.circular(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 84x84 Rounded meal photograph with check badge if completed
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 84,
                          height: 84,
                          child:
                              (meal.imageUrl != null &&
                                  meal.imageUrl!.isNotEmpty)
                              ? (meal.imageUrl!.startsWith('http')
                                  ? Image.network(
                                      meal.imageUrl!,
                                      fit: BoxFit.cover,
                                      cacheWidth: 200,
                                      errorBuilder: (context, error, stackTrace) =>
                                          Container(
                                        color: AppColors.peachSurface,
                                        child: const Icon(
                                          Icons.restaurant,
                                          color: AppColors.primary,
                                          size: 28,
                                        ),
                                      ),
                                    )
                                  : Image.asset(
                                      meal.imageUrl!,
                                      fit: BoxFit.cover,
                                      cacheWidth: 200,
                                      errorBuilder: (context, error, stackTrace) =>
                                          Container(
                                        color: AppColors.peachSurface,
                                        child: const Icon(
                                          Icons.restaurant,
                                          color: AppColors.primary,
                                          size: 28,
                                        ),
                                      ),
                                    ))
                              : Container(
                                  color: AppColors.peachSurface,
                                  child: const Icon(
                                    Icons.restaurant,
                                    color: AppColors.primary,
                                    size: 28,
                                  ),
                                ),
                        ),
                      ),
                      if (isCompleted)
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Color(0xFF2E7D32),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              size: 13,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 14),

                  // Center info: Type, time, name, portion
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.peachSurface,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.access_time,
                                      size: 12,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        '${meal.mealType.toUpperCase()} • ${meal.time}',
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.caption(
                                          fontSize: 11,
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                status,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          meal.name,
                          style: AppTypography.serifHeading(
                            fontSize: 17,
                            color: AppColors.textMain,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.pie_chart_outline,
                              size: 13,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                meal.portion,
                                style: AppTypography.caption(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      if (onViewDetails != null)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            foregroundColor: AppColors.primary,
                          ),
                          icon: const Icon(Icons.visibility_outlined, size: 14),
                          label: const Text(
                            'Details',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          onPressed: onViewDetails,
                        ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: AppColors.textSecondary,
                        ),
                        icon: const Icon(Icons.edit_note, size: 14),
                        label: const Text(
                          'Change',
                          style: TextStyle(fontSize: 12),
                        ),
                        onPressed: onNeedChange,
                      ),
                    ],
                  ),
                  // One clear completion button
                  NourishButton(
                    text: isCompleted ? 'Logged' : 'I\'ve had this',
                    icon: isCompleted ? Icons.check_circle : Icons.check,
                    type: isCompleted
                        ? NourishButtonType.tonal
                        : NourishButtonType.primary,
                    height: 38,
                    onPressed: onToggle,
                    isLoading: isPending,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
