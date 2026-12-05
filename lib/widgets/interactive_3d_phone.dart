import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Interactive 60/120fps 3D perspective smartphone hardware twin rendered in pure Flutter
/// (Three.js / Spline-style 3D projection with zero WebView & zero internet).
///
/// - Drag horizontally or vertically to rotate the 3D phone freely in space!
/// - Physically micro-shakes and emits volumetric 3D shockwave rings synced to every vibration!
/// - Displays the active app emoji & color glow right on the 3D holographic screen!
class Interactive3DPhone extends StatefulWidget {
  const Interactive3DPhone({
    super.key,
    required this.accentColor,
    required this.badgeEmoji,
    required this.badgeLabel,
    this.pulseTrigger = 0,
    this.isUrgent = false,
    this.height = 246,
    this.onTap,
    this.onLongPress,
    this.onDoubleTap,
  });

  final Color accentColor;
  final String badgeEmoji;
  final String badgeLabel;
  final int pulseTrigger;
  final bool isUrgent;
  final double height;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onDoubleTap;

  @override
  State<Interactive3DPhone> createState() => _Interactive3DPhoneState();
}

class _Interactive3DPhoneState extends State<Interactive3DPhone>
    with TickerProviderStateMixin {
  late final AnimationController _idleCtrl;
  late final AnimationController _pulseCtrl;

  double _dragYaw = 0.0;
  double _dragPitch = 0.0;

  @override
  void initState() {
    super.initState();
    _idleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
  }

  @override
  void didUpdateWidget(covariant Interactive3DPhone oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulseTrigger != oldWidget.pulseTrigger && widget.pulseTrigger > 0) {
      _pulseCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _idleCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      button: true,
      label: 'Interactive 3D phone preview. Tap to feel touch, drag to rotate in 3D.',
      child: GestureDetector(
        onTap: widget.onTap,
        onDoubleTap: widget.onDoubleTap,
        onLongPress: widget.onLongPress,
        onPanUpdate: (d) {
          setState(() {
            _dragYaw = (_dragYaw + d.delta.dx * 0.012).clamp(-0.95, 0.95);
            _dragPitch = (_dragPitch - d.delta.dy * 0.009).clamp(-0.55, 0.55);
          });
        },
        onPanEnd: (_) {
          // Gently ease back toward showcase angle
          setState(() {
            _dragYaw *= 0.45;
            _dragPitch *= 0.45;
          });
        },
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([_idleCtrl, _pulseCtrl]),
              builder: (_, _) {
                final t = disableAnim ? 0.0 : _idleCtrl.value * math.pi * 2;
                final p = disableAnim ? 0.0 : _pulseCtrl.value;
                final burst = _pulseCtrl.isAnimating ? math.sin(p * math.pi) : 0.0;
                // Micro haptic shake while vibrating
                final shakeX = _pulseCtrl.isAnimating && !disableAnim
                    ? math.sin(p * math.pi * (widget.isUrgent ? 18 : 10)) *
                        (widget.isUrgent ? 5.5 : 3.0) *
                        (1.0 - p)
                    : 0.0;

                final yaw = _dragYaw + math.sin(t) * 0.24;
                final pitch = _dragPitch + math.cos(t * 0.7) * 0.10 + 0.12;
                final floatY = math.sin(t * 1.2) * 5.0;

                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // 1. Volumetric 3D shockwaves & orbital halo behind phone
                    CustomPaint(
                      size: Size(double.infinity, widget.height),
                      painter: _Phone3DFieldPainter(
                        phase: t,
                        pulseProgress: _pulseCtrl.isAnimating ? p : 0.0,
                        burst: burst,
                        color: widget.accentColor,
                        isDark: isDark,
                        isUrgent: widget.isUrgent,
                      ),
                    ),

                    // 2. True 3D perspective-transformed Metallic Glass Smartphone
                    Transform.translate(
                      offset: Offset(shakeX, floatY),
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0018) // true 3D perspective depth
                          ..rotateX(pitch)
                          ..rotateY(yaw),
                        child: _SmartphoneBody3D(
                          accent: widget.accentColor,
                          emoji: widget.badgeEmoji,
                          label: widget.badgeLabel,
                          burst: burst,
                          isDark: isDark,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SmartphoneBody3D extends StatelessWidget {
  const _SmartphoneBody3D({
    required this.accent,
    required this.emoji,
    required this.label,
    required this.burst,
    required this.isDark,
  });

  final Color accent;
  final String emoji;
  final String label;
  final double burst;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 112,
      height: 196,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color(0xFF2B3558),
                  const Color(0xFF0E1324),
                  const Color(0xFF1A223D),
                ]
              : [
                  const Color(0xFF39415A),
                  const Color(0xFF1A1F33),
                  const Color(0xFF2B334D),
                ],
        ),
        border: Border.all(
          color: Color.lerp(
            Colors.white.withValues(alpha: 0.35),
            accent,
            (0.45 + burst * 0.55).clamp(0.0, 1.0),
          )!,
          width: 2.0,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: (0.28 + burst * 0.45).clamp(0.0, 0.85)),
            blurRadius: 28 + burst * 20,
            spreadRadius: 2 + burst * 5,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.65 : 0.25),
            blurRadius: 24,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: RadialGradient(
              center: const Alignment(0, -0.15),
              radius: 1.0,
              colors: [
                accent.withValues(alpha: (0.34 + burst * 0.36).clamp(0.0, 0.8)),
                const Color(0xFF090C18),
              ],
            ),
          ),
          child: Column(
            children: [
              const SizedBox(height: 8),
              // Camera pill notch
              Container(
                width: 28,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const Spacer(),
              // Glowing tactile motor core inside the 3D screen
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.22 + burst * 0.22),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.85),
                    width: 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.55 + burst * 0.35),
                      blurRadius: 16 + burst * 10,
                    ),
                  ],
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 25)),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const Spacer(),
              // Bottom gesture bar
              Container(
                width: 34,
                height: 3,
                margin: const EdgeInsets.only(bottom: 7),
                decoration: BoxDecoration(
                  color: Colors.white30,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Phone3DFieldPainter extends CustomPainter {
  const _Phone3DFieldPainter({
    required this.phase,
    required this.pulseProgress,
    required this.burst,
    required this.color,
    required this.isDark,
    required this.isUrgent,
  });

  final double phase;
  final double pulseProgress;
  final double burst;
  final Color color;
  final bool isDark;
  final bool isUrgent;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // 1. Ambient holographic floor grid / orbital ellipse under phone
    for (var i = 0; i < 3; i++) {
      final rx = 86.0 + i * 32.0;
      final ry = 26.0 + i * 10.0;
      final rect = Rect.fromCenter(center: Offset(cx, cy + 72), width: rx * 2, height: ry * 2);
      canvas.drawOval(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == 0 ? 1.5 : 1.0
          ..color = color.withValues(alpha: (isDark ? 0.24 : 0.20) * (1.0 - i * 0.26)),
      );
    }

    // 2. Orbiting 3D glowing particles around the smartphone
    const particleCount = 16;
    for (var i = 0; i < particleCount; i++) {
      final a = (i / particleCount) * math.pi * 2 + phase * (i.isEven ? 0.8 : -0.6);
      final orbitR = 92.0 + (i % 3) * 24.0 + burst * 14.0;
      final px = cx + math.cos(a) * orbitR;
      final py = cy + math.sin(a) * (orbitR * 0.36) + math.sin(a * 2 + phase) * 14.0;
      final depth = (math.sin(a) + 1.0) / 2.0; // 0 back .. 1 front
      final r = 1.6 + depth * 2.8 + burst * 1.4;
      canvas.drawCircle(
        Offset(px, py),
        r,
        Paint()..color = color.withValues(alpha: (0.18 + depth * 0.65).clamp(0.0, 0.9)),
      );
    }

    // 3. Expanding volumetric 3D shockwave rings on vibration
    if (pulseProgress > 0.01 && pulseProgress < 0.99) {
      final count = isUrgent ? 3 : 2;
      for (var i = 0; i < count; i++) {
        final p = ((pulseProgress - i * 0.16) / 0.84).clamp(0.0, 1.0);
        if (p <= 0 || p >= 1) continue;
        final eased = Curves.easeOutCubic.transform(p);
        final rx = 56 + eased * (size.width * 0.44);
        final ry = 42 + eased * (size.height * 0.44);
        final alpha = (1.0 - p) * (isUrgent ? 0.65 : 0.48);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (3.4 - p * 2.0).clamp(1.0, 3.5)
            ..color = color.withValues(alpha: alpha),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Phone3DFieldPainter old) =>
      old.phase != phase ||
      old.pulseProgress != pulseProgress ||
      old.burst != burst ||
      old.color != color ||
      old.isDark != isDark;
}
