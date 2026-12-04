import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Pure-Flutter 60/120fps 3D perspective-projected Tactile Ripple Orb.
/// Renders a rotating 3D Fibonacci-sphere particle mesh + tilted 3D orbital rings
/// that physically expand and emit shockwaves when [pulseIntensity] > 0.
/// Respects MediaQuery.disableAnimations for accessibility.
class TactileOrb3D extends StatefulWidget {
  const TactileOrb3D({
    super.key,
    this.size = 176,
    this.isUrgent = false,
    this.pulseTrigger = 0,
    this.onTap,
    this.semanticLabel = 'Interactive 3D tactile orb. Tap to feel a HapticLang pulse.',
  });

  final double size;
  final bool isUrgent;
  final int pulseTrigger;
  final VoidCallback? onTap;
  final String semanticLabel;

  @override
  State<TactileOrb3D> createState() => _TactileOrb3DState();
}

class _TactileOrb3DState extends State<TactileOrb3D> with TickerProviderStateMixin {
  late final AnimationController _rotCtrl;
  late final AnimationController _shockCtrl;

  @override
  void initState() {
    super.initState();
    _rotCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
    _shockCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
  }

  @override
  void didUpdateWidget(covariant TactileOrb3D oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulseTrigger != oldWidget.pulseTrigger) {
      _shockCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _rotCtrl.dispose();
    _shockCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = widget.isUrgent ? scheme.error : scheme.primary;

    if (reducedMotion && _rotCtrl.isAnimating) {
      _rotCtrl.stop();
    } else if (!reducedMotion && !_rotCtrl.isAnimating) {
      _rotCtrl.repeat();
    }

    return Semantics(
      label: widget.semanticLabel,
      button: widget.onTap != null,
      child: GestureDetector(
        onTap: () {
          if (!reducedMotion) _shockCtrl.forward(from: 0);
          widget.onTap?.call();
        },
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: Listenable.merge([_rotCtrl, _shockCtrl]),
            builder: (_, _) => CustomPaint(
              painter: _Orb3DPainter(
                angle: reducedMotion ? 0.6 : _rotCtrl.value * math.pi * 2,
                shock: reducedMotion ? 0.0 : _shockCtrl.value,
                primary: primary,
                secondary: scheme.onSurface,
                isDark: isDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Orb3DPainter extends CustomPainter {
  _Orb3DPainter({
    required this.angle,
    required this.shock,
    required this.primary,
    required this.secondary,
    required this.isDark,
  });

  final double angle;
  final double shock;
  final Color primary;
  final Color secondary;
  final bool isDark;

  static final List<(double, double, double)> _spherePoints = _generateFibonacciSphere(84);

  static List<(double, double, double)> _generateFibonacciSphere(int n) {
    final pts = <(double, double, double)>[];
    final goldenAngle = math.pi * (3.0 - math.sqrt(5.0));
    for (var i = 0; i < n; i++) {
      final y = 1.0 - (i / (n - 1)) * 2.0;
      final r = math.sqrt((1.0 - y * y).clamp(0.0, 1.0));
      final theta = goldenAngle * i;
      pts.add((math.cos(theta) * r, y, math.sin(theta) * r));
    }
    return pts;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final baseR = size.shortestSide * 0.30;

    // Physical radial expansion when a vibration shockwave fires
    final shockWave = shock > 0 ? math.sin(shock * math.pi) : 0.0;
    final r = baseR * (1.0 + 0.10 * shockWave);

    // 1. Soft radial core aura
    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          primary.withValues(alpha: isDark ? 0.32 + 0.18 * shockWave : 0.22 + 0.16 * shockWave),
          primary.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: size.shortestSide * 0.48));
    canvas.drawCircle(Offset(cx, cy), size.shortestSide * 0.48, auraPaint);

    // 2. Expanding 3D shockwave rings on pulse
    if (shock > 0.01 && shock < 0.99) {
      for (final offset in [0.0, 0.22]) {
        final t = ((shock - offset) / (1.0 - offset)).clamp(0.0, 1.0);
        if (t <= 0) continue;
        final ringR = baseR * (0.95 + t * 0.72);
        final alpha = (1.0 - t) * (isDark ? 0.65 : 0.55);
        final ringPaint = Paint()
          ..color = primary.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2 * (1.0 - t * 0.5);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: ringR * 2, height: ringR * 1.42),
          ringPaint,
        );
      }
    }

    // 3. Two tilted 3D orbital rings (perspective ellipses)
    final orbitPaint = Paint()
      ..color = primary.withValues(alpha: isDark ? 0.28 : 0.32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(0.42 + math.sin(angle) * 0.12);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 2.55, height: r * 0.88),
      orbitPaint,
    );
    canvas.rotate(-1.05);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 2.35, height: r * 0.76),
      orbitPaint..color = secondary.withValues(alpha: isDark ? 0.16 : 0.18),
    );
    canvas.restore();

    // 4. 3D perspective-projected Fibonacci sphere nodes (depth-sorted back-to-front)
    final cosY = math.cos(angle);
    final sinY = math.sin(angle);
    const tiltX = 0.38;
    final cosX = math.cos(tiltX);
    final sinX = math.sin(tiltX);

    final projected = <(double z, double sx, double sy, double scale)>[];
    for (final (px, py, pz) in _spherePoints) {
      // Rotate around Y
      final rx = px * cosY - pz * sinY;
      final rz1 = px * sinY + pz * cosY;
      // Tilt around X
      final ry = py * cosX - rz1 * sinX;
      final rz = py * sinX + rz1 * cosX;

      // Subtle latitude ripple during shockwave
      final ripple = 1.0 + 0.08 * shockWave * math.sin(py * 6.0 - shock * 10.0);
      final perspective = 2.7 / (2.7 - rz);
      final sx = cx + rx * r * ripple * perspective;
      final sy = cy + ry * r * ripple * perspective;
      projected.add((rz, sx, sy, perspective));
    }
    projected.sort((a, b) => a.$1.compareTo(b.$1));

    for (final (z, sx, sy, scale) in projected) {
      final depthNorm = ((z + 1.0) / 2.0).clamp(0.0, 1.0); // 0=back, 1=front
      final dotRadius = (1.3 + depthNorm * 2.3) * (0.85 + 0.15 * scale);
      final color = Color.lerp(secondary, primary, depthNorm * 0.85 + 0.15)!;
      final alpha = (0.16 + depthNorm * 0.84).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(sx, sy),
        dotRadius,
        Paint()..color = color.withValues(alpha: alpha),
      );
    }

    // 5. Crisp central tactile core
    canvas.drawCircle(
      Offset(cx, cy),
      5.5 + 2.5 * shockWave,
      Paint()..color = primary.withValues(alpha: 0.92),
    );
  }

  @override
  bool shouldRepaint(covariant _Orb3DPainter oldDelegate) =>
      oldDelegate.angle != angle ||
      oldDelegate.shock != shock ||
      oldDelegate.primary != primary ||
      oldDelegate.isDark != isDark;
}
