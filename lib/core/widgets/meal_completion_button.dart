import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class MealCompletionButton extends StatefulWidget {
  final String mealType; // 'breakfast', 'lunch', 'dinner'
  final bool isCompleted;
  final bool isLoading;
  final VoidCallback? onToggleCompletion;
  final VoidCallback? onWatchPlate;
  final VoidCallback? onMealDetails;
  final bool motionEnabled;

  const MealCompletionButton({
    super.key,
    required this.mealType,
    required this.isCompleted,
    this.isLoading = false,
    this.onToggleCompletion,
    this.onWatchPlate,
    this.onMealDetails,
    this.motionEnabled = true,
  });

  @override
  State<MealCompletionButton> createState() => _MealCompletionButtonState();
}

class _MealCompletionButtonState extends State<MealCompletionButton> {
  bool _isPressed = false;

  String get _buttonText {
    final typeName = widget.mealType.toLowerCase();
    if (widget.isCompleted) {
      return "I've had my $typeName • Undo";
    }
    return "I've had my $typeName";
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final onPrimaryColor = isDark
        ? AppColors.onPrimaryDark
        : AppColors.onPrimaryLight;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Dominant button with 100-150ms press feedback
        GestureDetector(
          onTapDown: widget.isLoading
              ? null
              : (_) => setState(() => _isPressed = true),
          onTapUp: widget.isLoading
              ? null
              : (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          child: AnimatedScale(
            scale: (widget.motionEnabled && _isPressed) ? 0.97 : 1.0,
            duration: const Duration(
              milliseconds: 120,
            ), // 100-150 ms press response
            child: SizedBox(
              height: 58, // Minimum 56px height
              child: ElevatedButton(
                onPressed: widget.isLoading ? null : widget.onToggleCompletion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.isCompleted
                      ? (isDark
                            ? AppColors.selectedSurfaceDark
                            : AppColors.selectedSurfaceLight)
                      : primaryColor,
                  foregroundColor: widget.isCompleted
                      ? primaryColor
                      : onPrimaryColor,
                  elevation: 0,
                  side: widget.isCompleted
                      ? BorderSide(color: primaryColor, width: 1.8)
                      : BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16), // 13-16px radius
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                ),
                child: widget.isLoading
                    ? SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: widget.isCompleted
                              ? primaryColor
                              : onPrimaryColor,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (widget.isCompleted) ...[
                            Icon(
                              Icons.check_circle_rounded,
                              size: 22,
                              color: primaryColor,
                            ),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(
                              _buttonText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTypography.button(
                                fontSize: 18,
                                color: widget.isCompleted
                                    ? primaryColor
                                    : onPrimaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Sub-actions: "Watch plate" and "Meal details"
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: widget.onWatchPlate,
              icon: Icon(
                Icons.play_circle_outline_rounded,
                size: 20,
                color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
              ),
              label: Text(
                'Watch plate',
                style: AppTypography.button(
                  fontSize: 16,
                  color: isDark
                      ? AppColors.primaryDark
                      : AppColors.primaryLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48), // 48px touch target
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
            ),
            Container(
              width: 1,
              height: 20,
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
              margin: const EdgeInsets.symmetric(horizontal: 8),
            ),
            TextButton.icon(
              onPressed: widget.onMealDetails,
              icon: Icon(
                Icons.info_outline_rounded,
                size: 20,
                color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
              ),
              label: Text(
                'Meal details',
                style: AppTypography.button(
                  fontSize: 16,
                  color: isDark
                      ? AppColors.primaryDark
                      : AppColors.primaryLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
