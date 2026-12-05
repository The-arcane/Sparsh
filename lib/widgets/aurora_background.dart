import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Drifting 60fps Aurora ambient backdrop (Night Aurora in Dark, Sunrise in Light).
/// Automatically freezes smoothly when `MediaQuery.disableAnimations` is true.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({
    super.key,
    required this.child,
    this.accentColor,
  });

  final Widget child;
  final Color? accentColor;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, _) => CustomPaint(
              painter: _AuroraPainter(
                phase: disableAnim ? 0.25 : _ctrl.value,
                isDark: isDark,
                accent: widget.accentColor,
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter({
    required this.phase,
    required this.isDark,
    this.accent,
  });

  final double phase;
  final bool isDark;
  final Color? accent;

  @override
  void paint(Canvas canvas, Size size) {
    final baseBg = isDark ? const Color(0xFF070913) : const Color(0xFFFAF6F0);
    canvas.drawRect(Offset.zero & size, Paint()..color = baseBg);

    final angle = phase * math.pi * 2;

    // Cloud 1: Warm amber / saffron glow (top-right drift)
    final c1 = Offset(
      size.width * (0.78 + 0.12 * math.cos(angle)),
      size.height * (0.14 + 0.06 * math.sin(angle)),
    );
    _drawGlow(
      canvas,
      c1,
      size.width * 0.85,
      (accent ?? const Color(0xFFFFB020)).withValues(alpha: isDark ? 0.16 : 0.14),
    );

    // Cloud 2: Violet / sunrise rose glow (mid-left drift)
    final c2 = Offset(
      size.width * (0.18 + 0.10 * math.sin(angle * 0.8)),
      size.height * (0.42 + 0.08 * math.cos(angle * 0.7)),
    );
    _drawGlow(
      canvas,
      c2,
      size.width * 0.80,
      (isDark ? const Color(0xFF8B5CF6) : const Color(0xFFFB7185))
          .withValues(alpha: isDark ? 0.14 : 0.10),
    );

    // Cloud 3: Teal / sky glow (bottom-right drift)
    final c3 = Offset(
      size.width * (0.72 + 0.12 * math.sin(angle + 1.5)),
      size.height * (0.86 + 0.05 * math.cos(angle + 1.5)),
    );
    _drawGlow(
      canvas,
      c3,
      size.width * 0.75,
      (isDark ? const Color(0xFF2DD4BF) : const Color(0xFFF59E0B))
          .withValues(alpha: isDark ? 0.10 : 0.09),
    );
  }

  void _drawGlow(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0.0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter old) =>
      old.phase != phase || old.isDark != isDark || old.accent != accent;
}
