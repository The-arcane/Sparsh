import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Flagship 2.1s cinematic tactile boot sequence:
/// Obsidian Void -> Ignition Spark -> 3D Gyroscopic Plasma Shockwaves synced to
/// physical LRA pulses -> S P A R S H + "Feel what matters. Never look down."
/// Automatically skipped when MediaQuery.disableAnimations is enabled, and skippable on tap.
class CinematicIntroScreen extends StatefulWidget {
  const CinematicIntroScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<CinematicIntroScreen> createState() => _CinematicIntroScreenState();
}

class _CinematicIntroScreenState extends State<CinematicIntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _done = false;
  bool _haptic1 = false;
  bool _haptic2 = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2150),
    );
    _ctrl.addListener(_onFrame);
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) _finish();
    });
    _ctrl.forward();
  }

  void _onFrame() {
    if (!_haptic1 && _ctrl.value >= 0.18) {
      _haptic1 = true;
      HapticFeedback.mediumImpact();
    }
    if (!_haptic2 && _ctrl.value >= 0.44) {
      _haptic2 = true;
      HapticFeedback.heavyImpact();
    }
  }

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onFrame);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reducedMotion) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: _finish,
      child: Scaffold(
        backgroundColor: const Color(0xFF06060A),
        body: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) {
            final t = _ctrl.value;
            final emblemScale = Curves.easeOutBack.transform(
              ((t - 0.08) / 0.42).clamp(0.0, 1.0),
            );
            final textReveal = Curves.easeOutCubic.transform(
              ((t - 0.36) / 0.32).clamp(0.0, 1.0),
            );
            final exitFade = t > 0.85
                ? (1.0 - ((t - 0.85) / 0.15)).clamp(0.0, 1.0)
                : 1.0;

            return Opacity(
              opacity: exitFade,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Full-screen synchronized plasma shockwaves + stardust
                  CustomPaint(
                    painter: _IntroResonancePainter(progress: t),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0014)
                            ..rotateX((1.0 - emblemScale.clamp(0.0, 1.0)) * 0.45)
                            ..scaleByDouble(
                              emblemScale.clamp(0.01, 1.2),
                              emblemScale.clamp(0.01, 1.2),
                              1.0,
                              1.0,
                            ),
                          child: SizedBox(
                            width: 176,
                            height: 176,
                            child: CustomPaint(
                              painter: _SparshEmblemPainter(progress: t),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Opacity(
                          opacity: textReveal,
                          child: Transform.translate(
                            offset: Offset(0, (1.0 - textReveal) * 18),
                            child: Column(
                              children: [
                                ShaderMask(
                                  shaderCallback: (bounds) => const LinearGradient(
                                    colors: [Colors.white, Color(0xFFFFD166), Color(0xFFFF5A1F)],
                                  ).createShader(bounds),
                                  child: const Text(
                                    'S P A R S H',
                                    style: TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 8.0,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Feel what matters. Never look down.',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.6,
                                    color: Color(0xFFD0D0DC),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF5A1F).withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: const Color(0xFFFF5A1F).withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: const Text(
                                    '100% OFFLINE · TACTILE INTELLIGENCE',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.8,
                                      color: Color(0xFFFF9F68),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _IntroResonancePainter extends CustomPainter {
  const _IntroResonancePainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.43);

    // Warm obsidian-to-orange atmospheric glow
    final glowR = size.width * (0.45 + progress * 0.35);
    canvas.drawCircle(
      c,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFF5A1F).withValues(alpha: 0.24 * (1 - progress * 0.3)),
            const Color(0xFF8B5CF6).withValues(alpha: 0.08 * (1 - progress * 0.3)),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: glowR)),
    );

    // 3 expanding shockwave rings
    for (var i = 0; i < 3; i++) {
      final local = ((progress - 0.12 - i * 0.16) / 0.55).clamp(0.0, 1.0);
      if (local <= 0 || local >= 1) continue;
      final radius = 24 + local * size.width * 0.62;
      final alpha = (1.0 - local) * 0.55;
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * (1.0 - local)
          ..color = (i == 1 ? const Color(0xFFFFD166) : const Color(0xFFFF5A1F))
              .withValues(alpha: alpha),
      );
    }

    // 14 subtle stardust particles drifting outward
    for (var i = 0; i < 14; i++) {
      final angle = (i / 14.0) * math.pi * 2 + progress * 0.7;
      final dist = 54 + progress * (70 + (i % 4) * 34);
      final p = Offset(c.dx + math.cos(angle) * dist, c.dy + math.sin(angle) * dist);
      final alpha = (math.sin(progress * math.pi) * 0.75).clamp(0.0, 0.8);
      canvas.drawCircle(
        p,
        i % 3 == 0 ? 2.4 : 1.5,
        Paint()
          ..color = (i % 2 == 0 ? const Color(0xFFFFD166) : const Color(0xFF00D68F))
              .withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _IntroResonancePainter old) => old.progress != progress;
}

class _SparshEmblemPainter extends CustomPainter {
  const _SparshEmblemPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.42;

    // 3 gyroscopic orbital rings
    for (var i = 0; i < 3; i++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(progress * math.pi * 1.4 * (i.isEven ? 1 : -1) + i * 1.05);
      canvas.scale(1.0, 0.40 + i * 0.16);
      canvas.drawCircle(
        Offset.zero,
        r - i * 4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == 0 ? 2.4 : 1.4
          ..color = (i == 0 ? const Color(0xFFFF5A1F) : const Color(0xFFFFD166))
              .withValues(alpha: i == 0 ? 0.9 : 0.48),
      );
      canvas.restore();
    }

    // Core glowing sphere
    final coreR = size.width * 0.19;
    canvas.drawCircle(
      c,
      coreR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.35),
          colors: [Color(0xFFFFD166), Color(0xFFFF5A1F), Color(0xFFB42318)],
        ).createShader(Rect.fromCircle(center: c, radius: coreR)),
    );
    canvas.drawCircle(
      c,
      coreR * 0.34,
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );
  }

  @override
  bool shouldRepaint(covariant _SparshEmblemPainter old) => old.progress != progress;
}
