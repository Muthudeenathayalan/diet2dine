import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

/// Pure Flutter 60-120fps luxury splash animation recreating the Diet2Dine
/// brand video sequence with zero video buffering, zero black-frame flashes,
/// and instant native responsiveness.
class SplashScreen extends StatefulWidget {
  final VoidCallback? onComplete;

  const SplashScreen({super.key, this.onComplete});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _ambientController;
  bool _hasNavigated = false;

  // Staggered Animation Sequences
  late Animation<double> _ringProgress;
  late Animation<double> _leavesProgress;
  late Animation<double> _twoProgress;
  late Animation<double> _dietProgress;
  late Animation<double> _dineProgress;
  late Animation<double> _shimmerProgress;
  late Animation<double> _sparkleProgress;
  late Animation<double> _exitFade;

  // Ambient Star Particles
  final List<_StarParticle> _stars = [];

  @override
  void initState() {
    super.initState();
    _initParticles();

    // Ambient floating star loop
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    // Main narrative animation sequence (snappy 1.4 seconds for fast load)
    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    // 1. Golden Double Ring sweeps 360° (0.05 to 0.45)
    _ringProgress = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.05, 0.45, curve: Curves.easeInOutCubic),
    );

    // 2. Botanical Leaf Vines Blossom (0.32 to 0.60)
    _leavesProgress = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.32, 0.60, curve: Curves.easeOutBack),
    );

    // 3. Central Golden Serif "2" Emerges & Scales (0.38 to 0.68)
    _twoProgress = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.38, 0.68, curve: Curves.easeOutCubic),
    );

    // 4. "DIET" Glides In From Left (0.50 to 0.74)
    _dietProgress = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.50, 0.74, curve: Curves.easeOutCubic),
    );

    // 5. "DINE" Glides In From Right (0.55 to 0.78)
    _dineProgress = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.55, 0.78, curve: Curves.easeOutCubic),
    );

    // 6. Luxury Metallic Shimmer Sweep Across Logo (0.65 to 0.90)
    _shimmerProgress = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.65, 0.90, curve: Curves.easeInOut),
    );

    // 7. Twinkling Diamond Star Flares (0.45 to 0.95)
    _sparkleProgress = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.45, 0.95, curve: Curves.easeInOut),
    );

    // 8. Soft Final Reveal to App (0.92 to 1.0)
    _exitFade = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.92, 1.0, curve: Curves.easeIn),
    );

    _mainController.forward();
    _mainController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _navigateToHome();
      }
    });
  }

  void _initParticles() {
    final rng = math.Random(42);
    for (int i = 0; i < 35; i++) {
      _stars.add(
        _StarParticle(
          x: rng.nextDouble(),
          y: rng.nextDouble(),
          radius: 1.0 + rng.nextDouble() * 2.8,
          alpha: 0.15 + rng.nextDouble() * 0.65,
          speed: 0.2 + rng.nextDouble() * 0.8,
          isDiamond: rng.nextDouble() > 0.65,
        ),
      );
    }
  }

  void _navigateToHome() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    if (widget.onComplete != null) {
      widget.onComplete!();
      return;
    }

    if (context.mounted) {
      context.go('/app/today');
    }
  }

  @override
  void dispose() {
    _mainController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F1),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _navigateToHome,
        child: Stack(
          fit: StackFit.expand,
          children: [
          // Background: Diet2Dine Warm Cream Radial Glow (Light-only)
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.15,
                colors: [
                  Color(0xFFFFFDFA), // Bright warm card cream core
                  Color(0xFFFFF8F1), // Canonical Warm Cream background
                  Color(0xFFFAE8DC), // Soft peach vignette edge
                ],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
          ),

          // Ambient Floating Stars & Bokeh
          AnimatedBuilder(
            animation: _ambientController,
            builder: (context, _) {
              return CustomPaint(
                size: size,
                painter: _AmbientStarsPainter(
                  stars: _stars,
                  animationValue: _ambientController.value,
                ),
              );
            },
          ),

          // Main Recreated Video Animation: Rings, Botanical Leaves & Diamond Flares
          AnimatedBuilder(
            animation: _mainController,
            builder: (context, _) {
              return Center(
                child: SizedBox(
                  width: 380,
                  height: 380,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Double Golden Ring & Botanical Vines Custom Paint
                      CustomPaint(
                        size: const Size(360, 360),
                        painter: _Diet2DineEmblemPainter(
                          ringProgress: _ringProgress.value,
                          leavesProgress: _leavesProgress.value,
                          sparkleProgress: _sparkleProgress.value,
                        ),
                      ),

                      // Logo Typography: "DIET 2 DINE"
                      _buildLogoTypography(),
                    ],
                  ),
                ),
              );
            },
          ),

          // Top-Right Skip Pill Button
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: TextButton(
                  onPressed: _navigateToHome,
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFFAE8DC),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                      side: const BorderSide(
                        color: Color(0xFFE6B5A3),
                      ),
                    ),
                  ),
                  child: const Text(
                    'SKIP',
                    style: TextStyle(
                      color: Color(0xFFA63E27),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.0,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Exit fade overlay for smooth handoff to Warm Cream app
          AnimatedBuilder(
            animation: _exitFade,
            builder: (context, _) {
              return IgnorePointer(
                child: Container(
                  color: const Color(0xFFFFF8F1).withValues(alpha: _exitFade.value * 0.65),
                ),
              );
            },
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildLogoTypography() {
    final twoVal = _twoProgress.value;
    final dietVal = _dietProgress.value;
    final dineVal = _dineProgress.value;
    final shimmerVal = _shimmerProgress.value;

    return SizedBox(
      width: 320,
      height: 320,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Center Big Golden "2"
          if (twoVal > 0.0)
            Transform.scale(
              scale: 0.7 + (twoVal * 0.3),
              child: Opacity(
                opacity: twoVal.clamp(0.0, 1.0),
                child: ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) {
                    final slide = (shimmerVal * 2.0) - 0.5;
                    return LinearGradient(
                      begin: Alignment(-1.5 + slide, -1.0),
                      end: Alignment(0.5 + slide, 1.0),
                      colors: const [
                        Color(0xFFA63E27),
                        Color(0xFFC96845),
                        Color(0xFF8C311D),
                        Color(0xFFDFBA63),
                        Color(0xFFA63E27),
                      ],
                      stops: const [0.0, 0.3, 0.55, 0.75, 1.0],
                    ).createShader(bounds);
                  },
                  child: Text(
                    '2',
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 112,
                      fontWeight: FontWeight.w400,
                      height: 1.0,
                      letterSpacing: -2,
                    ),
                  ),
                ),
              ),
            ),

          // Top-Left "DIET"
          if (dietVal > 0.0)
            Positioned(
              left: 20 + ((1.0 - dietVal) * -24),
              top: 76,
              child: Opacity(
                opacity: dietVal.clamp(0.0, 1.0),
                child: ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) {
                    return const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFC96845),
                        Color(0xFFA63E27),
                        Color(0xFF3C2E27),
                      ],
                    ).createShader(bounds);
                  },
                  child: Text(
                    'DIET',
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4.5,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ),

          // Bottom-Right "DINE"
          if (dineVal > 0.0)
            Positioned(
              right: 20 + ((1.0 - dineVal) * -24),
              bottom: 76,
              child: Opacity(
                opacity: dineVal.clamp(0.0, 1.0),
                child: ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) {
                    return const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFC96845),
                        Color(0xFFA63E27),
                        Color(0xFF3C2E27),
                      ],
                    ).createShader(bounds);
                  },
                  child: Text(
                    'DINE',
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4.5,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Particle model for starry background
class _StarParticle {
  final double x;
  final double y;
  final double radius;
  final double alpha;
  final double speed;
  final bool isDiamond;

  const _StarParticle({
    required this.x,
    required this.y,
    required this.radius,
    required this.alpha,
    required this.speed,
    required this.isDiamond,
  });
}

/// Background Ambient Floating Stars & Bokeh Painter
class _AmbientStarsPainter extends CustomPainter {
  final List<_StarParticle> stars;
  final double animationValue;

  _AmbientStarsPainter({
    required this.stars,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in stars) {
      final curY = ((s.y - (animationValue * s.speed * 0.25)) % 1.0) * size.height;
      final curX = s.x * size.width;

      final twinkle = 0.5 + 0.5 * math.sin((animationValue * math.pi * 4 * s.speed) + (s.x * 10));
      final opacity = (s.alpha * twinkle).clamp(0.0, 1.0);

      if (s.isDiamond) {
        _drawDiamond(canvas, Offset(curX, curY), s.radius * 2.2, opacity);
      } else {
        final paint = Paint()
          ..color = const Color(0xFFC96845).withValues(alpha: opacity * 0.45)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset(curX, curY), s.radius, paint);
      }
    }
  }

  void _drawDiamond(Canvas canvas, Offset center, double size, double opacity) {
    final paint = Paint()
      ..color = const Color(0xFFA63E27).withValues(alpha: opacity * 0.35)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(center.dx, center.dy - size)
      ..lineTo(center.dx + (size * 0.35), center.dy)
      ..lineTo(center.dx, center.dy + size)
      ..lineTo(center.dx - (size * 0.35), center.dy)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _AmbientStarsPainter oldDelegate) => true;
}

/// Master Painter that draws the exact elements from the video:
/// - Golden Double Ring with luminous drawing sweep
/// - Flourishing botanical green leaves on top-right and bottom-left
/// - Twinkling corner diamond sparkles
class _Diet2DineEmblemPainter extends CustomPainter {
  final double ringProgress;
  final double leavesProgress;
  final double sparkleProgress;

  _Diet2DineEmblemPainter({
    required this.ringProgress,
    required this.leavesProgress,
    required this.sparkleProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const outerRadius = 118.0;
    const innerRadius = 111.0;

    // 1. Draw Golden Double Ring
    if (ringProgress > 0.0) {
      final sweepAngle = ringProgress * 2 * math.pi;
      const startAngle = -math.pi / 2;

      final goldShader = const SweepGradient(
        colors: [
          Color(0xFFE8D08D),
          Color(0xFFDFBA63),
          Color(0xFF9E7728),
          Color(0xFFFFF0B8),
          Color(0xFFDFBA63),
          Color(0xFFE8D08D),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: outerRadius));

      // Glow backdrop for the ring
      final glowPaint = Paint()
        ..color = const Color(0xFFDFBA63).withValues(alpha: 0.28 * ringProgress)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerRadius),
        startAngle,
        sweepAngle,
        false,
        glowPaint,
      );

      // Outer Ring
      final outerPaint = Paint()
        ..shader = goldShader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerRadius),
        startAngle,
        sweepAngle,
        false,
        outerPaint,
      );

      // Inner Ring
      final innerPaint = Paint()
        ..shader = goldShader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: innerRadius),
        startAngle,
        sweepAngle,
        false,
        innerPaint,
      );

      // Leading golden spark head that travels along the circumference
      if (ringProgress < 0.98) {
        final headAngle = startAngle + sweepAngle;
        final sparkX = center.dx + outerRadius * math.cos(headAngle);
        final sparkY = center.dy + outerRadius * math.sin(headAngle);

        final sparkPaint = Paint()
          ..color = const Color(0xFFFFF8D6)
          ..style = PaintingStyle.fill
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

        canvas.drawCircle(Offset(sparkX, sparkY), 4.5, sparkPaint);
      }
    }

    // 2. Draw Botanical Leaf Vines (Top-Right & Bottom-Left)
    if (leavesProgress > 0.0) {
      _drawBotanicalVines(canvas, center, outerRadius, leavesProgress);
    }

    // 3. Diamond Star Sparkles
    if (sparkleProgress > 0.0) {
      _drawSparkles(canvas, size, sparkleProgress);
    }
  }

  void _drawBotanicalVines(
    Canvas canvas,
    Offset center,
    double radius,
    double progress,
  ) {
    canvas.save();

    // Top-Right Vine (~52° on the ring)
    final trAngle = -math.pi * 0.22;
    final trAnchor = Offset(
      center.dx + radius * math.cos(trAngle),
      center.dy + radius * math.sin(trAngle),
    );

    canvas.save();
    canvas.translate(trAnchor.dx, trAnchor.dy);
    canvas.scale(progress, progress);
    canvas.rotate(0.35);
    _drawLeafBranch(canvas, isFlipped: false);
    canvas.restore();

    // Bottom-Left Vine (~228° on the ring)
    final blAngle = math.pi * 0.72;
    final blAnchor = Offset(
      center.dx + radius * math.cos(blAngle),
      center.dy + radius * math.sin(blAngle),
    );

    canvas.save();
    canvas.translate(blAnchor.dx, blAnchor.dy);
    canvas.scale(progress, progress);
    canvas.rotate(-2.75);
    _drawLeafBranch(canvas, isFlipped: true);
    canvas.restore();

    canvas.restore();
  }

  void _drawLeafBranch(Canvas canvas, {required bool isFlipped}) {
    // Elegant watercolor leaf branch
    final stemPaint = Paint()
      ..color = const Color(0xFF3B6E47)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final stemPath = Path()
      ..moveTo(0, 0)
      ..cubicTo(20, -10, 45, -5, 65, -15);

    canvas.drawPath(stemPath, stemPaint);

    // Leaves along the stem
    const leafOffsets = [
      Offset(18, -8),
      Offset(32, -6),
      Offset(46, -10),
      Offset(58, -12),
      Offset(66, -16),
    ];

    const leafAngles = [-0.65, 0.70, -0.75, 0.60, -0.15];
    const leafSizes = [13.0, 15.0, 16.0, 14.0, 12.0];

    for (int i = 0; i < leafOffsets.length; i++) {
      canvas.save();
      canvas.translate(leafOffsets[i].dx, leafOffsets[i].dy);
      canvas.rotate(leafAngles[i]);

      final leafPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF86BA7A), // Fresh meadow green tip
            Color(0xFF4C8552), // Deep herbal green base
            Color(0xFF2A5932), // Forest shade
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(Rect.fromLTWH(0, -6, leafSizes[i], 12))
        ..style = PaintingStyle.fill;

      final leafPath = Path()
        ..moveTo(0, 0)
        ..cubicTo(leafSizes[i] * 0.35, -7, leafSizes[i] * 0.85, -5, leafSizes[i], 0)
        ..cubicTo(leafSizes[i] * 0.85, 5, leafSizes[i] * 0.35, 7, 0, 0)
        ..close();

      canvas.drawPath(leafPath, leafPaint);

      // Fine central leaf vein
      final veinPaint = Paint()
        ..color = const Color(0xFF9CD190).withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;

      canvas.drawLine(Offset.zero, Offset(leafSizes[i] * 0.85, 0), veinPaint);

      canvas.restore();
    }
  }

  void _drawSparkles(Canvas canvas, Size size, double progress) {
    final twinkle = (math.sin(progress * math.pi * 3) * 0.5 + 0.5).clamp(0.0, 1.0);
    if (twinkle <= 0.05) return;

    // Sparkle 1: Bottom Right corner of emblem
    _drawDiamondSparkle(
      canvas,
      Offset(size.width * 0.84, size.height * 0.78),
      size: 16.0 * twinkle,
      alpha: twinkle,
    );

    // Sparkle 2: Top Left ambient star
    _drawDiamondSparkle(
      canvas,
      Offset(size.width * 0.18, size.height * 0.22),
      size: 11.0 * twinkle,
      alpha: twinkle * 0.8,
    );

    // Sparkle 3: Ring rim gleam
    _drawDiamondSparkle(
      canvas,
      Offset(size.width * 0.50, size.height * 0.17),
      size: 13.0 * twinkle,
      alpha: twinkle * 0.9,
    );
  }

  void _drawDiamondSparkle(
    Canvas canvas,
    Offset center, {
    required double size,
    required double alpha,
  }) {
    if (size <= 0) return;

    // Glowing halo
    final glow = Paint()
      ..color = const Color(0xFFFFF0B8).withValues(alpha: alpha * 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(center, size * 0.8, glow);

    // 4-Point Diamond Flare
    final flarePaint = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: alpha)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(center.dx, center.dy - size)
      ..cubicTo(center.dx, center.dy, center.dx, center.dy, center.dx + (size * 0.28), center.dy)
      ..cubicTo(center.dx, center.dy, center.dx, center.dy, center.dx, center.dy + size)
      ..cubicTo(center.dx, center.dy, center.dx, center.dy, center.dx - (size * 0.28), center.dy)
      ..close();

    canvas.drawPath(path, flarePaint);

    final horizPath = Path()
      ..moveTo(center.dx - size, center.dy)
      ..cubicTo(center.dx, center.dy, center.dx, center.dy, center.dx, center.dy + (size * 0.28))
      ..cubicTo(center.dx, center.dy, center.dx, center.dy, center.dx + size, center.dy)
      ..cubicTo(center.dx, center.dy, center.dx, center.dy, center.dx, center.dy - (size * 0.28))
      ..close();

    canvas.drawPath(horizPath, flarePaint);
  }

  @override
  bool shouldRepaint(covariant _Diet2DineEmblemPainter oldDelegate) =>
      oldDelegate.ringProgress != ringProgress ||
      oldDelegate.leavesProgress != leavesProgress ||
      oldDelegate.sparkleProgress != sparkleProgress;
}
