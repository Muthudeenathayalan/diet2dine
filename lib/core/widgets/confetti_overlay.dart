import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class ConfettiParticle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  Color color;
  double rotation;
  double rotationSpeed;

  ConfettiParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.rotation,
    required this.rotationSpeed,
  });
}

class GentleConfettiWidget extends StatefulWidget {
  final Duration duration;
  final VoidCallback? onFinished;

  const GentleConfettiWidget({
    super.key,
    this.duration = const Duration(
      milliseconds: 1300,
    ), // 1.3s gentle celebration
    this.onFinished,
  });

  @override
  State<GentleConfettiWidget> createState() => _GentleConfettiWidgetState();
}

class _GentleConfettiWidgetState extends State<GentleConfettiWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<ConfettiParticle> _particles = [];
  final Random _random = Random();

  final List<Color> _palette = [
    AppColors.primary,
    AppColors.accentWarm,
    AppColors.accentGold,
    AppColors.peachSurface,
    const Color(0xFFE5A88B),
    const Color(0xFFC76D49),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);

    // Generate ~35 gentle confetti pieces (not overwhelming)
    for (int i = 0; i < 35; i++) {
      _particles.add(
        ConfettiParticle(
          x: 0.5 + (_random.nextDouble() - 0.5) * 0.3,
          y: 0.45,
          vx: (_random.nextDouble() - 0.5) * 0.8,
          vy: -0.6 - _random.nextDouble() * 0.7, // Initial gentle upward burst
          size: 6 + _random.nextDouble() * 6,
          color: _palette[_random.nextInt(_palette.length)],
          rotation: _random.nextDouble() * 2 * pi,
          rotationSpeed: (_random.nextDouble() - 0.5) * 8,
        ),
      );
    }

    _controller.forward().then((_) {
      if (mounted && widget.onFinished != null) {
        widget.onFinished!();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final progress = _controller.value;
          final opacity = (1.0 - progress * 0.9).clamp(0.0, 1.0);

          return CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(
              particles: _particles,
              progress: progress,
              opacity: opacity,
            ),
          );
        },
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<ConfettiParticle> particles;
  final double progress;
  final double opacity;

  _ConfettiPainter({
    required this.particles,
    required this.progress,
    required this.opacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gravity = 1.2 * progress * progress;

    for (final p in particles) {
      final currentX = (p.x + p.vx * progress) * size.width;
      final currentY = (p.y + p.vy * progress + gravity) * size.height;
      final currentRot = p.rotation + p.rotationSpeed * progress;

      final paint = Paint()
        ..color = p.color.withValues(alpha: opacity)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(currentX, currentY);
      canvas.rotate(currentRot);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.6,
          ),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => true;
}
