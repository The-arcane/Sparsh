import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers.dart';
import '../../hapticlang/spec.dart';
import '../../widgets/aurora_background.dart';

/// ⚡ Tactile Lab — Healthy, addictive daily haptic playground powered by Sparsh's
/// native USAGE_ALARM LRA engine (works crisply even when system touch-feedback is muted):
///   1. Zen Fidget: Scroll-locked Mechanical 3D Rotary Crown (24 ratchet ticks/rotation)
///      + Infinite 4×4 Plasma Bubble-Wrap
///   2. Beat Reflex: Blind tactile rhythm memory game with Combo Multiplier & High Score
///   3. Daily Streak: Persists your daily tactile mindfulness streak!
class TactileArcadeScreen extends ConsumerStatefulWidget {
  const TactileArcadeScreen({super.key});

  @override
  ConsumerState<TactileArcadeScreen> createState() => _TactileArcadeScreenState();
}

class _TactileArcadeScreenState extends ConsumerState<TactileArcadeScreen> {
  int _tab = 0; // 0 = Zen Fidget, 1 = Beat Reflex

  // Zen Fidget state
  double _dialAngle = 0;
  int _lastDetent = 0;
  int _dialClicks = 0;
  bool _draggingCrown = false;
  DateTime _lastTickAt = DateTime.fromMillisecondsSinceEpoch(0);
  List<bool> _popped = List<bool>.filled(16, false);
  int _boardsCleared = 0;

  // Beat Reflex state
  final _rng = math.Random();
  bool _playingBeat = false;
  bool _awaitingTaps = false;
  int _targetPulses = 0;
  int _userTaps = 0;
  int _combo = 0;
  int _highScore = 0;
  int _dailyStreak = 1;
  String _beatPrompt = 'Tap "Play Secret Beat" and feel carefully!';
  Timer? _evalTimer;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  @override
  void dispose() {
    _evalTimer?.cancel();
    super.dispose();
  }

  /// Fires a crisp, zero-lag native LRA impulse via USAGE_ALARM so it never gets
  /// silenced by OS touch-feedback toggles.
  Future<void> _fireNativePulse(int durationMs, int amplitude) async {
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'alarm',
      segments: [
        HapticSegment(
          startMs: 0,
          durationMs: durationMs,
          amplitude: amplitude.clamp(1, 255),
        ),
      ],
      baseUnitMsUsed: 60,
      humanDescription: 'Tactile Lab impulse',
    );
    await ref.read(hapticBridgeProvider).playPattern(pat);
  }

  Future<void> _loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final lastDay = prefs.getString('sparsh_streak_last_day');
    var streak = prefs.getInt('sparsh_streak_days') ?? 0;
    if (lastDay != today) {
      streak = streak + 1;
      await prefs.setString('sparsh_streak_last_day', today);
      await prefs.setInt('sparsh_streak_days', streak);
    }
    if (mounted) {
      setState(() {
        _highScore = prefs.getInt('sparsh_beat_highscore') ?? 0;
        _boardsCleared = prefs.getInt('sparsh_fidget_boards') ?? 0;
        _dailyStreak = streak;
      });
    }
  }

  Future<void> _saveHighScore(int score) async {
    if (score <= _highScore) return;
    _highScore = score;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sparsh_beat_highscore', score);
  }

  void _onDialPointer(Offset localPos, Size size, {bool forceClick = false}) {
    final center = Offset(size.width / 2, size.height / 2);
    final angle = math.atan2(localPos.dy - center.dy, localPos.dx - center.dx);
    final detent = (angle / (math.pi / 12)).round(); // 24 crisp clicks per rotation!
    final now = DateTime.now();
    if (detent != _lastDetent || forceClick) {
      _lastDetent = detent;
      if (now.difference(_lastTickAt).inMilliseconds >= 34) {
        _lastTickAt = now;
        final isMajor = detent % 6 == 0;
        _fireNativePulse(isMajor ? 28 : 18, isMajor ? 240 : 185);
      }
      setState(() {
        _dialAngle = angle;
        _dialClicks++;
      });
    } else {
      setState(() => _dialAngle = angle);
    }
  }

  Future<void> _popBubble(int index) async {
    if (_popped[index]) return;
    setState(() => _popped[index] = true);
    unawaited(_fireNativePulse(30, 235));

    if (_popped.every((p) => p)) {
      _boardsCleared++;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('sparsh_fidget_boards', _boardsCleared);
      final celebrate = HapticPattern(
        tier: ref.read(effectiveTierProvider),
        usage: 'alarm',
        segments: const [
          HapticSegment(startMs: 0, durationMs: 60, amplitude: 165),
          HapticSegment(startMs: 95, durationMs: 75, amplitude: 215),
          HapticSegment(startMs: 205, durationMs: 130, amplitude: 255),
        ],
        baseUnitMsUsed: 70,
        humanDescription: 'Board cleared',
      );
      await playWithRipple(ref, celebrate, color: const Color(0xFF00D68F));
      await Future<void>.delayed(const Duration(milliseconds: 380));
      if (mounted) {
        setState(() => _popped = List<bool>.filled(16, false));
      }
    }
  }

  Future<void> _playSecretBeat() async {
    if (_playingBeat) return;
    _evalTimer?.cancel();
    final maxPulses = (_combo >= 6) ? 5 : (_combo >= 3 ? 4 : 3);
    final count = 2 + _rng.nextInt(maxPulses - 1); // 2..5 pulses
    setState(() {
      _playingBeat = true;
      _awaitingTaps = false;
      _targetPulses = count;
      _userTaps = 0;
      _beatPrompt = 'Close your eyes & count the pulses…';
    });

    final gap = _combo >= 4 ? 240 : 290;
    final segs = <HapticSegment>[
      for (var i = 0; i < count; i++)
        HapticSegment(
          startMs: i * gap,
          durationMs: 85,
          amplitude: (210 + (i * 12)).clamp(210, 255),
        ),
    ];
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'alarm',
      segments: segs,
      baseUnitMsUsed: 70,
      humanDescription: 'Secret beat ($count)',
    );
    await playWithRipple(ref, pat, color: const Color(0xFFFF5A1F));
    await Future<void>.delayed(Duration(milliseconds: pat.totalMs + 220));
    if (!mounted) return;
    setState(() {
      _playingBeat = false;
      _awaitingTaps = true;
      _beatPrompt = 'Now tap back the exact number of pulses!';
    });
  }

  void _onBeatPadTap() {
    if (!_awaitingTaps) return;
    unawaited(_fireNativePulse(26, 215));
    setState(() => _userTaps++);
    _evalTimer?.cancel();
    _evalTimer = Timer(const Duration(milliseconds: 950), _evaluateBeat);
  }

  Future<void> _evaluateBeat() async {
    if (!mounted || !_awaitingTaps) return;
    final ok = _userTaps == _targetPulses;
    if (ok) {
      final nextCombo = _combo + 1;
      await _saveHighScore(nextCombo);
      setState(() {
        _combo = nextCombo;
        _awaitingTaps = false;
        _beatPrompt = '🔥 Spot on ($nextCombo combo)! Tap Next Beat!';
      });
      final winPat = HapticPattern(
        tier: ref.read(effectiveTierProvider),
        usage: 'alarm',
        segments: const [
          HapticSegment(startMs: 0, durationMs: 55, amplitude: 185),
          HapticSegment(startMs: 95, durationMs: 110, amplitude: 255),
        ],
        baseUnitMsUsed: 70,
        humanDescription: 'Combo win',
      );
      await playWithRipple(ref, winPat, color: const Color(0xFF00D68F));
    } else {
      final wasTarget = _targetPulses;
      final tapped = _userTaps;
      setState(() {
        _combo = 0;
        _awaitingTaps = false;
        _beatPrompt = 'Almost! Felt $wasTarget pulses (you tapped $tapped). Try again!';
      });
      final missPat = HapticPattern(
        tier: ref.read(effectiveTierProvider),
        usage: 'alarm',
        segments: const [
          HapticSegment(startMs: 0, durationMs: 90, amplitude: 220),
          HapticSegment(startMs: 130, durationMs: 140, amplitude: 160),
        ],
        baseUnitMsUsed: 70,
        humanDescription: 'Beat miss',
      );
      await playWithRipple(ref, missPat, color: const Color(0xFFF43F5E));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = _tab == 0 ? const Color(0xFF2DD4BF) : const Color(0xFFFF5A1F);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tactile Lab'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF5A1F).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFFF5A1F).withValues(alpha: 0.5)),
                ),
                child: Text(
                  '🔥 $_dailyStreak-Day Streak',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFFF5A1F),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: AuroraBackground(
        accentColor: accent,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(
                        value: 0,
                        icon: Icon(Icons.bubble_chart_rounded, size: 17),
                        label: Text('Zen Fidget'),
                      ),
                      ButtonSegment(
                        value: 1,
                        icon: Icon(Icons.bolt_rounded, size: 17),
                        label: Text('Beat Reflex'),
                      ),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (s) {
                      unawaited(_fireNativePulse(20, 190));
                      setState(() => _tab = s.first);
                    },
                  ),
                ),
              ),
              Expanded(
                child: _tab == 0
                    ? _buildZenFidget(textTheme, isDark)
                    : _buildBeatReflex(textTheme, isDark),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildZenFidget(TextTheme textTheme, bool isDark) {
    final poppedCount = _popped.where((p) => p).length;
    return SingleChildScrollView(
      physics: _draggingCrown
          ? const NeverScrollableScrollPhysics()
          : const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Scroll-locked Mechanical 3D Rotary Crown Dial
          Center(
            child: Column(
              children: [
                Text(
                  'MECHANICAL CROWN · $_dialClicks CLICKS',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: Color(0xFF2DD4BF),
                  ),
                ),
                const SizedBox(height: 10),
                Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (e) {
                    setState(() => _draggingCrown = true);
                    _onDialPointer(e.localPosition, const Size(192, 192), forceClick: true);
                  },
                  onPointerMove: (e) {
                    _onDialPointer(e.localPosition, const Size(192, 192));
                  },
                  onPointerUp: (_) => setState(() => _draggingCrown = false),
                  onPointerCancel: (_) => setState(() => _draggingCrown = false),
                  child: SizedBox(
                    width: 192,
                    height: 192,
                    child: CustomPaint(
                      painter: _CrownDialPainter(
                        angle: _dialAngle,
                        isDark: isDark,
                        active: _draggingCrown,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.rotate_right_rounded,
                              size: 28,
                              color: Color(0xFF2DD4BF),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _draggingCrown ? 'Spinning!' : 'Drag around',
                              style: textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: _draggingCrown ? const Color(0xFF2DD4BF) : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // 2. Infinite Plasma Bubble-Wrap Matrix
          Row(
            children: [
              Expanded(
                child: Text('Infinite Bubble-Wrap', style: textTheme.titleLarge),
              ),
              if (poppedCount > 0)
                TextButton(
                  onPressed: () {
                    unawaited(_fireNativePulse(22, 180));
                    setState(() => _popped = List<bool>.filled(16, false));
                  },
                  child: const Text('Reset'),
                ),
              Text(
                '$_boardsCleared cleared',
                style: textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF2DD4BF),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Pop all 16 plasma orbs ($poppedCount/16) for a haptic celebration wave',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 16,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemBuilder: (_, i) {
              final popped = _popped[i];
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => _popBubble(i),
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 140),
                  scale: popped ? 0.76 : 1.0,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: popped
                          ? null
                          : const RadialGradient(
                              center: Alignment(-0.3, -0.3),
                              colors: [Color(0xFF5EEAD4), Color(0xFF0D9488)],
                            ),
                      color: popped
                          ? (isDark ? Colors.white10 : Colors.black12)
                          : null,
                      border: Border.all(
                        color: popped
                            ? Colors.transparent
                            : const Color(0xFF2DD4BF).withValues(alpha: 0.75),
                        width: 1.5,
                      ),
                      boxShadow: popped
                          ? null
                          : [
                              BoxShadow(
                                color: const Color(0xFF2DD4BF).withValues(alpha: 0.35),
                                blurRadius: 12,
                              ),
                            ],
                    ),
                    child: Center(
                      child: Icon(
                        popped ? Icons.check_rounded : Icons.circle,
                        size: popped ? 18 : 8,
                        color: popped ? Colors.white38 : Colors.white70,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBeatReflex(TextTheme textTheme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _StatPill(
                  label: 'COMBO',
                  value: '🔥 x$_combo',
                  color: const Color(0xFFFF5A1F),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatPill(
                  label: 'HIGH SCORE',
                  value: '🏆 $_highScore',
                  color: const Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
          const Spacer(),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) {
              if (_awaitingTaps) {
                _onBeatPadTap();
              } else if (!_playingBeat) {
                _playSecretBeat();
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 214,
              height: 214,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: _awaitingTaps
                      ? [const Color(0xFF00D68F), const Color(0xFF065F46)]
                      : (_playingBeat
                          ? [const Color(0xFFFFD166), const Color(0xFFFF5A1F)]
                          : [const Color(0xFFFF7A3D), const Color(0xFFB42318)]),
                ),
                boxShadow: [
                  BoxShadow(
                    color: (_awaitingTaps
                            ? const Color(0xFF00D68F)
                            : const Color(0xFFFF5A1F))
                        .withValues(alpha: _playingBeat ? 0.65 : 0.42),
                    blurRadius: _playingBeat ? 46 : 34,
                  ),
                ],
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _awaitingTaps
                          ? '$_userTaps'
                          : (_playingBeat ? '⚡' : 'PLAY'),
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      _awaitingTaps
                          ? 'Tap the beat!'
                          : (_playingBeat ? 'Feel closely…' : 'Secret Beat'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            _beatPrompt,
            style: textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Hand your phone to a friend — see who gets the highest blind touch combo!',
            style: textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _playingBeat ? null : _playSecretBeat,
              icon: const Icon(Icons.vibration_rounded),
              label: Text(_combo > 0 ? 'Play Next Beat' : 'Play Secret Beat'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF12121A) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _CrownDialPainter extends CustomPainter {
  const _CrownDialPainter({
    required this.angle,
    required this.isDark,
    required this.active,
  });
  final double angle;
  final bool isDark;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 12;

    if (active) {
      canvas.drawCircle(
        c,
        r + 6,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF2DD4BF).withValues(alpha: 0.25),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r + 6)),
      );
    }

    // 24 mechanical ratchet notches
    const notches = 24;
    for (var i = 0; i < notches; i++) {
      final a = (i / notches) * math.pi * 2 + angle;
      final isMajor = i % 6 == 0;
      final r1 = r - (isMajor ? 11 : 6);
      final r2 = r + 2;
      canvas.drawLine(
        Offset(c.dx + math.cos(a) * r1, c.dy + math.sin(a) * r1),
        Offset(c.dx + math.cos(a) * r2, c.dy + math.sin(a) * r2),
        Paint()
          ..strokeWidth = isMajor ? 2.8 : 1.5
          ..strokeCap = StrokeCap.round
          ..color = isMajor
              ? const Color(0xFF2DD4BF)
              : (isDark ? Colors.white24 : Colors.black26),
      );
    }

    canvas.drawCircle(
      c,
      r - 16,
      Paint()
        ..color = isDark ? const Color(0xFF14141F) : Colors.white
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      c,
      r - 16,
      Paint()
        ..color = const Color(0xFF2DD4BF).withValues(alpha: active ? 0.95 : 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 2.4 : 1.8,
    );

    // Glowing indicator dot on the dial rim
    final dot = Offset(
      c.dx + math.cos(angle) * (r - 25),
      c.dy + math.sin(angle) * (r - 25),
    );
    canvas.drawCircle(dot, 6.0, Paint()..color = const Color(0xFF2DD4BF));
  }

  @override
  bool shouldRepaint(covariant _CrownDialPainter old) =>
      old.angle != angle || old.isDark != isDark || old.active != active;
}
