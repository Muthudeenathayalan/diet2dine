import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class FocusPlateHero extends StatefulWidget {
  final String? imageUrl;
  final String? videoUrl;
  final String mealName;
  final String mealType;
  final String mealTime;
  final bool isCelebrating;
  final bool motionEnabled;
  final VoidCallback? onWatchPlateTap;
  final double? plateDiameter;

  const FocusPlateHero({
    super.key,
    required this.imageUrl,
    this.videoUrl,
    required this.mealName,
    required this.mealType,
    required this.mealTime,
    this.isCelebrating = false,
    this.motionEnabled = true,
    this.onWatchPlateTap,
    this.plateDiameter,
  });

  @override
  State<FocusPlateHero> createState() => _FocusPlateHeroState();
}

class _FocusPlateHeroState extends State<FocusPlateHero>
    with SingleTickerProviderStateMixin {
  late AnimationController _tiltController;
  late Animation<double> _tiltAnimation;

  @override
  void initState() {
    super.initState();
    _tiltController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    // Finite plate tilt of about -4° to +2° as required by spec
    _tiltAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween:
            Tween<double>(begin: 0.0, end: -0.07) // approx -4 degrees
                .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween:
            Tween<double>(begin: -0.07, end: 0.035) // approx +2 degrees
                .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.035,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeInCubic)),
        weight: 30,
      ),
    ]).animate(_tiltController);

    if (widget.isCelebrating && widget.motionEnabled) {
      _tiltController.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant FocusPlateHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isCelebrating &&
        widget.isCelebrating &&
        widget.motionEnabled) {
      _tiltController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _tiltController.dispose();
    super.dispose();
  }

  Widget _buildFoodImage(BuildContext context, double size) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final imgUrl = widget.imageUrl;

    Widget imageWidget;
    if (imgUrl == null || imgUrl.isEmpty) {
      imageWidget = Container(
        color: isDark
            ? AppColors.selectedSurfaceDark
            : AppColors.selectedSurfaceLight,
        child: Icon(
          Icons.restaurant_rounded,
          size: size * 0.35,
          color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
        ),
      );
    } else if (imgUrl.startsWith('http')) {
      imageWidget = Image.network(
        imgUrl,
        fit: BoxFit.cover,
        width: size,
        height: size,
        errorBuilder: (ctx, err, stack) => _buildFallbackImage(size, isDark),
        loadingBuilder: (ctx, child, progress) {
          if (progress == null) return child;
          return Container(
            color: isDark ? AppColors.surfaceDark : AppColors.backgroundLight,
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
              ),
            ),
          );
        },
      );
    } else {
      // Local asset
      imageWidget = Image.asset(
        imgUrl,
        fit: BoxFit.cover,
        width: size,
        height: size,
        errorBuilder: (ctx, err, stack) => _buildFallbackImage(size, isDark),
      );
    }

    // 12px surface-coloured ring and soft shadow
    return GestureDetector(
      onTap: widget.onWatchPlateTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: surfaceColor,
          boxShadow: AppColors.plateShadow,
        ),
        padding: const EdgeInsets.all(12), // 12px surface-coloured ring
        child: ClipOval(
          child: AnimatedSwitcher(
            duration: Duration(milliseconds: widget.motionEnabled ? 400 : 0),
            transitionBuilder: (child, animation) {
              return FadeTransition(opacity: animation, child: child);
            },
            child: SizedBox(
              key: ValueKey<String>('${widget.mealName}_$imgUrl'),
              width: size - 24,
              height: size - 24,
              child: imageWidget,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackImage(double size, bool isDark) {
    return Container(
      color: isDark ? AppColors.surfaceDark : AppColors.selectedSurfaceLight,
      child: Center(
        child: Icon(
          Icons.restaurant_menu_rounded,
          size: size * 0.3,
          color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Responsive diameter: around 260px on 320px screens, 295–335px on standard phones
    final double plateSize = widget.plateDiameter ??
        math.min(
          335.0,
          math.max(260.0, screenWidth * 0.78),
        );

    final pillBg = isDark
        ? AppColors.surfaceDark.withValues(alpha: 0.95)
        : AppColors.surfaceLight.withValues(alpha: 0.96);
    final pillBorder = isDark ? AppColors.borderDark : AppColors.borderLight;
    final pillText = isDark ? AppColors.textDark : AppColors.textLight;

    return Center(
      child: AnimatedBuilder(
        animation: _tiltAnimation,
        builder: (context, child) {
          final angle = widget.motionEnabled ? _tiltAnimation.value : 0.0;
          return Transform.rotate(angle: angle, child: child);
        },
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Circular framed plate
            _buildFoodImage(context, plateSize),

            // Small pill near the bottom of the plate showing meal type and assigned time
            Positioned(
              bottom: 12,
              child: Semantics(
                label: '${widget.mealType} assigned at ${widget.mealTime}',
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: pillBorder, width: 1.2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A382E4B),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark
                              ? AppColors.primaryDark
                              : AppColors.primaryLight,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${widget.mealType.toUpperCase()} • ${widget.mealTime}',
                        style: AppTypography.caption(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: pillText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
