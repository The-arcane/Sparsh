import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Frameless sculptural 3D Tactile Core Hero for Sparsh Pulse.
/// Zero chatbox clutter — pure Nothing / Teenage Engineering inspired
/// interactive 3D harmonic sphere that ripples & morphs color on every touch.
class TactileCoreHero extends StatefulWidget {
  const TactileCoreHero({
    super.key,
    required this.accentColor,
    required this.statusTag,
    required this.headline,
    required this.subtitle,
    required this.pulseTrigger,
    required this.onTapCore,
  });

  final Color accentColor;
  final String statusTag;
  final String headline;
  final String subtitle;
  final int pulseTrigger;
  final VoidCallback onTapCore;

  @override
  State<TactileCoreHero> createState() => _TactileCoreHeroState();
}

class _TactileCoreHeroState extends State<TactileCoreHero>
    with TickerProviderStateMixin {
  late final AnimationController _orbitCtrl;
  late final AnimationController _rippleCtrl;

  @override
  void initState() {
    super.initState();
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didUpdateWidget(covariant TactileCoreHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulseTrigger != oldWidget.pulseTrigger) {
      _rippleCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _orbitCtrl.dispose();
    _rippleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () {
            _rippleCtrl.forward(from: 0);
            widget.onTapCore();
          },
          child: SizedBox(
            width: 214,
            height: 214,
            child: Stack(
              alignment: Alignment.center,
              children: [
                RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_orbitCtrl, _rippleCtrl]),
                    builder: (_, _) => CustomPaint(
                      size: const Size(214, 214),
                      painter: _TactileCorePainter(
                        orbit: _orbitCtrl.value,
                        ripple: _rippleCtrl.value,
                        accent: widget.accentColor,
                        isDark: isDark,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(28),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.statusTag.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                            color: widget.accentColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.headline,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                            color: isDark ? Colors.white : const Color(0xFF111114),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Tap to feel',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white54 : Colors.black45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Text(
            widget.subtitle,
            key: ValueKey(widget.subtitle),
            style: textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _TactileCorePainter extends CustomPainter {
  const _TactileCorePainter({
    required this.orbit,
    required this.ripple,
    required this.accent,
    required this.isDark,
  });

  final double orbit;
  final double ripple;
  final Color accent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final baseR = size.width * 0.36;
    final breathe = math.sin(orbit * math.pi * 2) * 3.0;
    final r = baseR + breathe;

    // Soft ambient radial glow behind the 3D core
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: isDark ? 0.34 : 0.22),
          accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: c, radius: size.width * 0.50));
    canvas.drawCircle(c, size.width * 0.50, glowPaint);

    // Expanding shockwave ring when tapped
    if (ripple > 0.01 && ripple < 0.99) {
      final rr = baseR + ripple * (size.width * 0.16);
      canvas.drawCircle(
        c,
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6 * (1 - ripple)
          ..color = accent.withValues(alpha: (1 - ripple) * 0.85),
      );
    }

    // Precision outer bezel ticks (subtle tactile instrument feel)
    const ticks = 40;
    final tickPaint = Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.14)
          : Colors.black.withValues(alpha: 0.12);
    for (var i = 0; i < ticks; i++) {
      final a = (i / ticks) * math.pi * 2 + orbit * math.pi * 0.2;
      final isMajor = i % 10 == 0;
      final r1 = baseR + (isMajor ? 14 : 17);
      final r2 = baseR + 21;
      canvas.drawLine(
        Offset(c.dx + math.cos(a) * r1, c.dy + math.sin(a) * r1),
        Offset(c.dx + math.cos(a) * r2, c.dy + math.sin(a) * r2),
        tickPaint,
      );
    }

    // 3D Tilted Orbital Rings (Gyroscope effect)
    for (var ring = 0; ring < 3; ring++) {
      final angle = orbit * math.pi * 2 * (ring.isEven ? 1 : -1) + ring * 1.05;
      final tiltY = 0.38 + ring * 0.16;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      canvas.scale(1.0, tiltY);
      canvas.drawCircle(
        Offset.zero,
        r + 6 + ring * 3,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ring == 0 ? 1.8 : 1.1
          ..color = accent.withValues(alpha: ring == 0 ? 0.65 : 0.28),
      );
      canvas.restore();
    }

    // Inner glass core sphere
    final spherePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.35),
        colors: isDark
            ? [
                accent.withValues(alpha: 0.28),
                const Color(0xFF14141F),
              ]
            : [
                Colors.white,
                accent.withValues(alpha: 0.12),
              ],
      ).createShader(Rect.fromCircle(center: c, radius: r * 0.88));
    canvas.drawCircle(c, r * 0.88, spherePaint);

    // Crisp rim highlight
    canvas.drawCircle(
      c,
      r * 0.88,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = accent.withValues(alpha: 0.72),
    );
  }

  @override
  bool shouldRepaint(covariant _TactileCorePainter old) =>
      old.orbit != orbit ||
      old.ripple != ripple ||
      old.accent != accent ||
      old.isDark != isDark;
}
