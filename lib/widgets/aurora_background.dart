import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Subtle precision radial ambient lighting (Obsidian Pulse in Dark, Swiss Paper in Light).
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
      duration: const Duration(seconds: 22),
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
              painter: _AmbientPainter(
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

class _AmbientPainter extends CustomPainter {
  const _AmbientPainter({
    required this.phase,
    required this.isDark,
    this.accent,
  });

  final double phase;
  final bool isDark;
  final Color? accent;

  @override
  void paint(Canvas canvas, Size size) {
    final baseBg = isDark ? const Color(0xFF060609) : const Color(0xFFF5F4F0);
    canvas.drawRect(Offset.zero & size, Paint()..color = baseBg);

    final angle = phase * math.pi * 2;
    final topGlow = Offset(
      size.width * (0.5 + 0.16 * math.cos(angle)),
      size.height * 0.08,
    );
    final primary = accent ?? const Color(0xFFFF5A1F);
    canvas.drawCircle(
      topGlow,
      size.width * 0.72,
      Paint()
        ..shader = RadialGradient(
          colors: [
            primary.withValues(alpha: isDark ? 0.14 : 0.07),
            primary.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: topGlow, radius: size.width * 0.72)),
    );
  }

  @override
  bool shouldRepaint(covariant _AmbientPainter old) =>
      old.phase != phase || old.isDark != isDark || old.accent != accent;
}
