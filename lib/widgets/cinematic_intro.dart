import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/providers.dart';
import '../hapticlang/spec.dart';

/// Flagship Cinematic Tactile Boot Sequence:
///  - Returning users: snappy 2.15s Obsidian Void -> 3D Gyroscopic Resonance -> S P A R S H
///  - First-time users: immersive 10.8s 4-Act Cinematic Premiere introducing Sparsh & HapticLang
///    with synchronized native LRA tactile beats + a clean top-right Skip pill.
/// Automatically skipped when MediaQuery.disableAnimations is enabled.
class CinematicIntroScreen extends ConsumerStatefulWidget {
  const CinematicIntroScreen({
    super.key,
    required this.onFinished,
    this.isFirstLaunch,
  });

  final VoidCallback onFinished;
  final bool? isFirstLaunch;

  @override
  ConsumerState<CinematicIntroScreen> createState() => _CinematicIntroScreenState();
}

class _CinematicIntroScreenState extends ConsumerState<CinematicIntroScreen>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrl;
  bool _done = false;
  bool _premiere = false;
  bool _ready = false;
  int _lastCueFired = -1;

  @override
  void initState() {
    super.initState();
    _initSequence();
  }

  Future<void> _initSequence() async {
    var firstTime = widget.isFirstLaunch;
    if (firstTime == null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        firstTime = prefs.getBool('sparsh_v2_setup_done') != true;
      } catch (_) {
        firstTime = false;
      }
    }
    if (!mounted || _done) return;

    _premiere = firstTime;
    final ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _premiere ? 18500 : 2150),
    );
    ctrl.addListener(_onFrame);
    ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) _finish();
    });
    setState(() {
      _ctrl = ctrl;
      _ready = true;
    });
    unawaited(ctrl.forward());
  }

  void _fireLra(List<HapticSegment> segs, String desc) {
    try {
      final pat = HapticPattern(
        tier: ref.read(effectiveTierProvider),
        usage: 'alarm',
        segments: segs,
        baseUnitMsUsed: 65,
        humanDescription: desc,
      );
      unawaited(ref.read(hapticBridgeProvider).playPattern(pat));
    } catch (_) {
      HapticFeedback.mediumImpact();
    }
  }

  void _onFrame() {
    final ctrl = _ctrl;
    if (ctrl == null) return;
    final t = ctrl.value;

    if (!_premiere) {
      if (_lastCueFired < 1 && t >= 0.18) {
        _lastCueFired = 1;
        _fireLra(
          const [HapticSegment(startMs: 0, durationMs: 36, amplitude: 185)],
          'Intro ignition',
        );
      }
      if (_lastCueFired < 2 && t >= 0.44) {
        _lastCueFired = 2;
        _fireLra(
          const [
            HapticSegment(startMs: 0, durationMs: 48, amplitude: 215),
            HapticSegment(startMs: 85, durationMs: 75, amplitude: 255),
          ],
          'Intro lock-in',
        );
      }
      return;
    }

    // 18.5s 4-Act Premiere LRA choreography:
    // Act 1: 0.00-0.23 (4.2s) | Act 2: 0.23-0.46 (4.2s) | Act 3: 0.46-0.77 (5.8s) | Act 4: 0.77-1.00 (4.3s)
    if (_lastCueFired < 1 && t >= 0.03) {
      _lastCueFired = 1;
      // Act 1: scattered notification noise
      _fireLra(
        const [
          HapticSegment(startMs: 0, durationMs: 30, amplitude: 160),
          HapticSegment(startMs: 110, durationMs: 25, amplitude: 140),
          HapticSegment(startMs: 210, durationMs: 35, amplitude: 175),
        ],
        'Act 1 noise',
      );
    } else if (_lastCueFired < 2 && t >= 0.24) {
      _lastCueFired = 2;
      // Act 2: calm warm heartbeat shockwave
      _fireLra(
        const [
          HapticSegment(startMs: 0, durationMs: 85, amplitude: 210),
          HapticSegment(startMs: 160, durationMs: 65, amplitude: 155),
          HapticSegment(startMs: 420, durationMs: 85, amplitude: 230),
          HapticSegment(startMs: 580, durationMs: 65, amplitude: 165),
        ],
        'Act 2 heartbeat',
      );
    } else if (_lastCueFired < 3 && t >= 0.48) {
      _lastCueFired = 3;
      // Act 3: 3 crisp feature reveals
      _fireLra(
        const [
          HapticSegment(startMs: 0, durationMs: 35, amplitude: 190),
          HapticSegment(startMs: 170, durationMs: 45, amplitude: 215),
          HapticSegment(startMs: 340, durationMs: 60, amplitude: 245),
        ],
        'Act 3 pillars',
      );
    } else if (_lastCueFired < 4 && t >= 0.78) {
      _lastCueFired = 4;
      // Act 4: flagship Sparsh resonance bloom
      _fireLra(
        const [
          HapticSegment(startMs: 0, durationMs: 60, amplitude: 180),
          HapticSegment(startMs: 95, durationMs: 120, amplitude: 255),
        ],
        'Act 4 Sparsh reveal',
      );
    }
  }

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _ctrl?.removeListener(_onFrame);
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reducedMotion) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      return const SizedBox.shrink();
    }

    if (!_ready || _ctrl == null) {
      return const Scaffold(backgroundColor: Color(0xFF06060A));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF06060A),
      body: AnimatedBuilder(
        animation: _ctrl!,
        builder: (_, _) => _premiere
            ? _buildFirstTimePremiere(_ctrl!.value)
            : _buildQuickIntro(_ctrl!.value),
      ),
    );
  }

  /// Snappy 2.15s boot for returning users.
  Widget _buildQuickIntro(double t) {
    final emblemScale = Curves.easeOutBack.transform(((t - 0.08) / 0.42).clamp(0.0, 1.0));
    final textReveal = Curves.easeOutCubic.transform(((t - 0.36) / 0.32).clamp(0.0, 1.0));
    final exitFade = t > 0.85 ? (1.0 - ((t - 0.85) / 0.15)).clamp(0.0, 1.0) : 1.0;

    return GestureDetector(
      onTap: _finish,
      child: Opacity(
        opacity: exitFade,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _IntroResonancePainter(progress: t)),
            Center(
              child: _SparshBrandLockup(
                progress: t,
                emblemScale: emblemScale,
                textReveal: textReveal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Immersive 18.5s 4-Act Cinematic Premiere for first-time users (hold to pause).
  Widget _buildFirstTimePremiere(double t) {
    final exitFade = t > 0.95 ? (1.0 - ((t - 0.95) / 0.05)).clamp(0.0, 1.0) : 1.0;

    // Comfortably readable Act envelopes:
    // Act 1: 0.00 - 0.23 (4.2s) | Act 2: 0.23 - 0.46 (4.2s) | Act 3: 0.46 - 0.77 (5.8s) | Act 4: 0.77 - 1.00 (4.3s)
    double actOpacity(double start, double end) {
      if (t < start || t > end) return 0.0;
      final fadeIn = ((t - start) / 0.032).clamp(0.0, 1.0);
      final fadeOut = end >= 1.0 ? 1.0 : ((end - t) / 0.032).clamp(0.0, 1.0);
      return math.min(fadeIn, fadeOut);
    }

    final a1 = actOpacity(0.00, 0.235);
    final a2 = actOpacity(0.225, 0.465);
    final a3 = actOpacity(0.455, 0.775);
    final a4 = actOpacity(0.765, 1.00);
    final a4Local = ((t - 0.765) / 0.235).clamp(0.0, 1.0);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (_) => _ctrl?.stop(),
      onLongPressEnd: (_) {
        if (!_done) _ctrl?.forward();
      },
      child: Opacity(
        opacity: exitFade,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _IntroResonancePainter(
                progress: t < 0.23 ? t * 1.4 : (t - 0.18).clamp(0.0, 1.0),
                chaoticNoise: t < 0.235,
              ),
            ),

          // ACT 1: The Problem
          if (a1 > 0.01)
            Opacity(
              opacity: a1,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF43F5E).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: const Color(0xFFF43F5E).withValues(alpha: 0.5),
                          ),
                        ),
                        child: const Text(
                          '150+ SCREEN CHECKS EVERY DAY',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.8,
                            color: Color(0xFFFF7A90),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Your phone steals your eyes\nall day long.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          height: 1.22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Every ping feels identical — spam, OTPs, and the people who actually matter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: Color(0xFFB5B5C7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ACT 2: The Breakthrough
          if (a2 > 0.01)
            Opacity(
              opacity: a2,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('✨', style: TextStyle(fontSize: 40)),
                      const SizedBox(height: 16),
                      ShaderMask(
                        shaderCallback: (b) => const LinearGradient(
                          colors: [Colors.white, Color(0xFFFFD166), Color(0xFFFF5A1F)],
                        ).createShader(b),
                        child: const Text(
                          'What if you could FEEL\nwhat matters…',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 30,
                            height: 1.2,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Without ever looking down at your screen.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFD6D6E4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ACT 3: Meet HapticLang — 3 Pillars
          if (a3 > 0.01)
            Opacity(
              opacity: a3,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'INTRODUCING HAPTICLANG',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.0,
                          color: Color(0xFF2DD4BF),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'A touch language built\nfor real life.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 22),
                      _PremierePillarRow(
                        emoji: '🛡️',
                        title: 'VIP Pulse & Promo Shield',
                        subtitle: 'Know who texted in your pocket — spam stays silent.',
                        color: const Color(0xFFFF5A1F),
                      ),
                      const SizedBox(height: 10),
                      _PremierePillarRow(
                        emoji: '🏍️',
                        title: 'Rider Maps & Acoustic Radar',
                        subtitle: 'Feel Google Maps turns, fire alarms & doorbells.',
                        color: const Color(0xFF38BDF8),
                      ),
                      const SizedBox(height: 10),
                      _PremierePillarRow(
                        emoji: '🔒',
                        title: '100% Offline · Zero Internet',
                        subtitle: 'On-device AI & Tactile Lab. Nothing leaves your phone.',
                        color: const Color(0xFF00D68F),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ACT 4: Flagship Emblem & Tagline Lock-in
          if (a4 > 0.01)
            Opacity(
              opacity: a4,
              child: Center(
                child: _SparshBrandLockup(
                  progress: a4Local,
                  emblemScale: Curves.easeOutBack.transform((a4Local * 1.45).clamp(0.0, 1.0)),
                  textReveal: Curves.easeOutCubic.transform(((a4Local - 0.18) / 0.45).clamp(0.0, 1.0)),
                ),
              ),
            ),

          // Top-right Skip pill + subtle bottom cinematic progress bar
          SafeArea(
            child: Stack(
              children: [
                Positioned(
                  top: 12,
                  right: 16,
                  child: TextButton(
                    onPressed: _finish,
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      foregroundColor: Colors.white70,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
                      ),
                    ),
                    child: const Text(
                      'Skip →',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                Positioned(
                  left: 28,
                  right: 28,
                  bottom: 22,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: t,
                      minHeight: 3,
                      color: const Color(0xFFFF5A1F),
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }
}

class _PremierePillarRow extends StatelessWidget {
  const _PremierePillarRow({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB5B5C7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SparshBrandLockup extends StatelessWidget {
  const _SparshBrandLockup({
    required this.progress,
    required this.emblemScale,
    required this.textReveal,
  });

  final double progress;
  final double emblemScale;
  final double textReveal;

  @override
  Widget build(BuildContext context) {
    return Column(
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
              painter: _SparshEmblemPainter(progress: progress),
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
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
    );
  }
}

class _IntroResonancePainter extends CustomPainter {
  const _IntroResonancePainter({
    required this.progress,
    this.chaoticNoise = false,
  });
  final double progress;
  final bool chaoticNoise;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.43);

    // Warm obsidian-to-orange (or crimson noise in Act 1) atmospheric glow
    final glowR = size.width * (0.45 + progress * 0.35);
    canvas.drawCircle(
      c,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (chaoticNoise ? const Color(0xFFF43F5E) : const Color(0xFFFF5A1F))
                .withValues(alpha: 0.24 * (1 - progress * 0.25)),
            const Color(0xFF8B5CF6).withValues(alpha: 0.09 * (1 - progress * 0.25)),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: glowR)),
    );

    // 3 expanding shockwave rings
    for (var i = 0; i < 3; i++) {
      final local = ((progress - 0.10 - i * 0.16) / 0.55).clamp(0.0, 1.0);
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

    // 16 subtle stardust particles drifting outward
    for (var i = 0; i < 16; i++) {
      final angle = (i / 16.0) * math.pi * 2 + progress * (chaoticNoise ? 1.8 : 0.7);
      final dist = 54 + progress * (70 + (i % 4) * 34);
      final p = Offset(c.dx + math.cos(angle) * dist, c.dy + math.sin(angle) * dist);
      final alpha = (math.sin(progress * math.pi) * 0.75).clamp(0.0, 0.8);
      canvas.drawCircle(
        p,
        i % 3 == 0 ? 2.4 : 1.5,
        Paint()
          ..color = (chaoticNoise
                  ? const Color(0xFFF43F5E)
                  : (i % 2 == 0 ? const Color(0xFFFFD166) : const Color(0xFF00D68F)))
              .withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _IntroResonancePainter old) =>
      old.progress != progress || old.chaoticNoise != chaoticNoise;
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
