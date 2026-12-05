import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Pure-Flutter 60/120fps 3D parametric Plasma Torus particle mesh for
/// **Breathe by Touch** (eyes-closed haptic 4-7-8 & Box Breathing).
/// Physically expands on Inhale, shimmers on Hold, and contracts on Exhale!
class BreathingTorus3D extends StatefulWidget {
  const BreathingTorus3D({
    super.key,
    required this.expansion, // 0.0 (exhaled) .. 1.0 (full inhale)
    required this.color,
    this.size = 240,
  });

  final double expansion;
  final Color color;
  final double size;

  @override
  State<BreathingTorus3D> createState() => _BreathingTorus3DState();
}

class _BreathingTorus3DState extends State<BreathingTorus3D>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinCtrl;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _spinCtrl,
          builder: (_, _) => CustomPaint(
            painter: _TorusPainter(
              spin: disableAnim ? 0.3 : _spinCtrl.value * math.pi * 2,
              expansion: widget.expansion.clamp(0.0, 1.0),
              color: widget.color,
            ),
          ),
        ),
      ),
    );
  }
}

class _TorusPainter extends CustomPainter {
  const _TorusPainter({
    required this.spin,
    required this.expansion,
    required this.color,
  });

  final double spin;
  final double expansion;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final scale = 0.62 + expansion * 0.42;
    final majorR = size.width * 0.29 * scale;
    final minorR = size.width * 0.115 * (0.85 + expansion * 0.35);

    // Ambient core halo
    canvas.drawCircle(
      Offset(cx, cy),
      majorR * 1.45,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.22 + expansion * 0.18),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: majorR * 1.45)),
    );

    final cosY = math.cos(spin);
    final sinY = math.sin(spin);
    final cosX = math.cos(0.55 + math.sin(spin * 0.5) * 0.25);
    final sinX = math.sin(0.55 + math.sin(spin * 0.5) * 0.25);

    const rings = 18;
    const segs = 12;
    final projected = <(double z, double x, double y, double r, double a)>[];

    for (var i = 0; i < rings; i++) {
      final u = (i / rings) * math.pi * 2;
      final cu = math.cos(u);
      final su = math.sin(u);
      for (var j = 0; j < segs; j++) {
        final v = (j / segs) * math.pi * 2 + spin * 1.5;
        final cv = math.cos(v);
        final sv = math.sin(v);

        final x0 = (majorR + minorR * cv) * cu;
        final y0 = (majorR + minorR * cv) * su;
        final z0 = minorR * sv;

        // Rotate Y then X
        final x1 = x0 * cosY + z0 * sinY;
        final z1 = -x0 * sinY + z0 * cosY;
        final y2 = y0 * cosX - z1 * sinX;
        final z2 = y0 * sinX + z1 * cosX;

        final perspective = 280.0 / (280.0 - z2);
        final px = cx + x1 * perspective;
        final py = cy + y2 * perspective;
        final depth = ((z2 / (majorR + minorR)) + 1.0) / 2.0;
        final pr = (1.3 + depth * 2.6) * perspective;
        final pa = (0.16 + depth * 0.78).clamp(0.08, 0.95);
        projected.add((z2, px, py, pr, pa));
      }
    }

    projected.sort((a, b) => a.$1.compareTo(b.$1));
    final paint = Paint();
    for (final pt in projected) {
      paint.color = color.withValues(alpha: pt.$5);
      canvas.drawCircle(Offset(pt.$2, pt.$3), pt.$4, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TorusPainter old) =>
      old.spin != spin || old.expansion != expansion || old.color != color;
}
