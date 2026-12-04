import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 60fps 3D-perspective concentric sonar radar for Beacon active guidance.
/// Respects MediaQuery.disableAnimations.
class BeaconRadar3D extends StatefulWidget {
  const BeaconRadar3D({
    super.key,
    required this.relativeAngleDeg,
    this.isArrived = false,
    this.size = 160,
  });

  final double? relativeAngleDeg;
  final bool isArrived;
  final double size;

  @override
  State<BeaconRadar3D> createState() => _BeaconRadar3DState();
}

class _BeaconRadar3DState extends State<BeaconRadar3D>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final scheme = Theme.of(context).colorScheme;
    final color = widget.isArrived ? scheme.error : scheme.primary;

    if (reducedMotion && _pulseCtrl.isAnimating) {
      _pulseCtrl.stop();
    } else if (!reducedMotion && !_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat();
    }

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulseCtrl,
            builder: (_, _) => CustomPaint(
              size: Size.square(widget.size),
              painter: _RadarPainter(
                phase: reducedMotion ? 0.35 : _pulseCtrl.value,
                color: color,
                outline: scheme.outline,
              ),
            ),
          ),
          if (widget.relativeAngleDeg != null)
            Transform.rotate(
              angle: widget.relativeAngleDeg! * math.pi / 180.0,
              child: Icon(Icons.navigation_rounded, size: 54, color: color),
            )
          else
            const CircularProgressIndicator(),
        ],
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  const _RadarPainter({
    required this.phase,
    required this.color,
    required this.outline,
  });

  final double phase;
  final Color color;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final maxR = size.shortestSide * 0.46;

    // 3D-tilted static perspective rings
    for (final factor in [0.45, 0.72, 1.0]) {
      final r = maxR * factor;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: r * 2, height: r * 1.55),
        Paint()
          ..color = outline.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }

    // Two expanding sonar pulses
    for (final offset in [0.0, 0.5]) {
      final t = (phase + offset) % 1.0;
      final r = maxR * (0.25 + t * 0.78);
      final alpha = (1.0 - t) * 0.6;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: r * 2, height: r * 1.55),
        Paint()
          ..color = color.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * (1.0 - t * 0.4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.color != color;
}
