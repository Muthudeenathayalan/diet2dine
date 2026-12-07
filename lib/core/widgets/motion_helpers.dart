import 'package:flutter/material.dart';

/// Lightweight accessible entrance fade + micro-lift (8 px).
/// Automatically renders without motion when [MediaQuery.disableAnimationsOf] is true.
class GentleReveal extends StatefulWidget {
  final Widget child;
  final int delayMs;
  final Duration duration;

  const GentleReveal({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.duration = const Duration(milliseconds: 240),
  });

  @override
  State<GentleReveal> createState() => _GentleRevealState();
}

class _GentleRevealState extends State<GentleReveal> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    if (widget.delayMs <= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _visible = true);
      });
    } else {
      Future.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) setState(() => _visible = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }

    return AnimatedOpacity(
      opacity: _visible ? 1.0 : 0.0,
      duration: widget.duration,
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.025),
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Subtle spring press scale-down (1.0 -> 0.97) for tactile interactive tiles.
class TactileScaleTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const TactileScaleTap({
    super.key,
    required this.child,
    this.onTap,
  });

  @override
  State<TactileScaleTap> createState() => _TactileScaleTapState();
}

class _TactileScaleTapState extends State<TactileScaleTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: widget.onTap == null || reduceMotion
          ? null
          : (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      onTapCancel: () {
        if (_pressed) setState(() => _pressed = false);
      },
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
