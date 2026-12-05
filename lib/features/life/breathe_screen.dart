import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/haptic_bridge.dart';
import '../../core/evaluator_mode.dart';
import '../../core/providers.dart';
import '../../hapticlang/spec.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/breathing_torus_3d.dart';
import '../../widgets/glass_card.dart';

class _BreathPreset {
  const _BreathPreset({
    required this.name,
    required this.subtitle,
    required this.inhaleSec,
    required this.holdSec,
    required this.exhaleSec,
    required this.restSec,
    required this.color,
  });

  final String name;
  final String subtitle;
  final int inhaleSec;
  final int holdSec;
  final int exhaleSec;
  final int restSec;
  final Color color;
}

const _presets = [
  _BreathPreset(
    name: 'Box Calm',
    subtitle: '4s in · 4s hold · 4s out · 2s rest',
    inhaleSec: 4,
    holdSec: 4,
    exhaleSec: 4,
    restSec: 2,
    color: Color(0xFF2DD4BF),
  ),
  _BreathPreset(
    name: 'Deep Sleep',
    subtitle: '4s in · 7s hold · 8s out · 2s rest',
    inhaleSec: 4,
    holdSec: 7,
    exhaleSec: 8,
    restSec: 2,
    color: Color(0xFF8B5CF6),
  ),
  _BreathPreset(
    name: 'Quick Reset',
    subtitle: '3s in · 2s hold · 5s out · 2s rest',
    inhaleSec: 3,
    holdSec: 2,
    exhaleSec: 5,
    restSec: 2,
    color: Color(0xFF38BDF8),
  ),
];

enum _BreathPhase { ready, inhale, hold, exhale, rest }

/// 🧘 Breathe by Touch — Eyes-closed tactile breathing guide with 3D Plasma Torus.
/// 4 unmistakably distinct tactile phases so you never need to open your eyes:
///   1. Inhale  → crisp double-whisper start + smooth rising swell
///   2. Hold    → complete stillness (motor cancelled cleanly)
///   3. Exhale  → smooth falling wave ending cleanly before Rest
///   4. Rest    → 2 seconds of pure stillness before the next cycle begins
class BreatheScreen extends ConsumerStatefulWidget {
  const BreatheScreen({super.key});

  @override
  ConsumerState<BreatheScreen> createState() => _BreatheScreenState();
}

class _BreatheScreenState extends ConsumerState<BreatheScreen> {
  late final HapticBridge _haptics;
  int _presetIdx = 0;
  bool _active = false;
  _BreathPhase _phase = _BreathPhase.ready;
  String _phaseLabel = 'Ready to breathe';
  int _phaseSecLeft = 0;
  double _expansion = 0.22;
  int _cyclesDone = 0;
  Timer? _tick;
  int _elapsedMs = 0;
  _BreathPhase _lastTriggeredPhase = _BreathPhase.ready;

  _BreathPreset get _preset => _presets[_presetIdx];

  @override
  void initState() {
    super.initState();
    _haptics = ref.read(hapticBridgeProvider);
  }

  @override
  void dispose() {
    _tick?.cancel();
    _haptics.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_active) {
      _tick?.cancel();
      _haptics.cancel();
      setState(() {
        _active = false;
        _phase = _BreathPhase.ready;
        _phaseLabel = 'Paused';
        _phaseSecLeft = 0;
        _expansion = 0.22;
        _lastTriggeredPhase = _BreathPhase.ready;
      });
      return;
    }

    setState(() {
      _active = true;
      _elapsedMs = 0;
      _cyclesDone = 0;
      _lastTriggeredPhase = _BreathPhase.ready;
    });

    _onTick(0);
    _tick = Timer.periodic(const Duration(milliseconds: 80), (_) {
      if (!mounted) return;
      _elapsedMs += 80;
      _onTick(_elapsedMs);
    });
  }

  void _onTick(int elapsedMs) {
    final inMs = _preset.inhaleSec * 1000;
    final holdMs = _preset.holdSec * 1000;
    final outMs = _preset.exhaleSec * 1000;
    final restMs = _preset.restSec * 1000;
    final totalMs = inMs + holdMs + outMs + restMs;
    final completedCycles = elapsedMs ~/ totalMs;
    final pos = elapsedMs % totalMs;

    if (pos < inMs) {
      final t = pos / inMs;
      final secLeft = ((inMs - pos) / 1000).ceil().clamp(1, _preset.inhaleSec);
      if (_lastTriggeredPhase != _BreathPhase.inhale) {
        _lastTriggeredPhase = _BreathPhase.inhale;
        _playInhaleWave(inMs);
      }
      setState(() {
        _cyclesDone = completedCycles;
        _phase = _BreathPhase.inhale;
        _phaseLabel = 'Breathe In…';
        _phaseSecLeft = secLeft;
        _expansion = 0.16 + t * 0.84;
      });
    } else if (pos < inMs + holdMs) {
      final secLeft = ((inMs + holdMs - pos) / 1000).ceil().clamp(1, _preset.holdSec);
      if (_lastTriggeredPhase != _BreathPhase.hold) {
        _lastTriggeredPhase = _BreathPhase.hold;
        _haptics.cancel();
      }
      setState(() {
        _cyclesDone = completedCycles;
        _phase = _BreathPhase.hold;
        _phaseLabel = 'Hold Still…';
        _phaseSecLeft = secLeft;
        _expansion = 1.0;
      });
    } else if (pos < inMs + holdMs + outMs) {
      final outPos = pos - inMs - holdMs;
      final t = outPos / outMs;
      final secLeft = ((outMs - outPos) / 1000).ceil().clamp(1, _preset.exhaleSec);
      if (_lastTriggeredPhase != _BreathPhase.exhale) {
        _lastTriggeredPhase = _BreathPhase.exhale;
        _playExhaleWave(outMs);
      }
      setState(() {
        _cyclesDone = completedCycles;
        _phase = _BreathPhase.exhale;
        _phaseLabel = 'Breathe Out…';
        _phaseSecLeft = secLeft;
        _expansion = 1.0 - t * 0.84;
      });
    } else {
      final restPos = pos - inMs - holdMs - outMs;
      final secLeft = ((restMs - restPos) / 1000).ceil().clamp(1, _preset.restSec);
      if (_lastTriggeredPhase != _BreathPhase.rest) {
        _lastTriggeredPhase = _BreathPhase.rest;
        _haptics.cancel();
      }
      setState(() {
        _cyclesDone = completedCycles;
        _phase = _BreathPhase.rest;
        _phaseLabel = 'Rest…';
        _phaseSecLeft = secLeft;
        _expansion = 0.16;
      });
    }
  }

  /// Rising swell for Inhale: crisp gentle start cue + smooth rise ending 320ms
  /// before Hold so the motor stops cleanly before stillness begins.
  Future<void> _playInhaleWave(int totalMs) async {
    final scale = ref.read(sparshSettingsProvider).strengthScale;
    final activeMs = (totalMs - 320).clamp(1200, totalMs);
    const steps = 8;
    // Gentle 45ms whisper cue + 85ms breath gap so Cycle 2 start is unmistakable!
    const cueMs = 45;
    const gapMs = 85;
    final swellStart = cueMs + gapMs;
    final swellMs = (activeMs - swellStart).clamp(900, activeMs);
    final stepMs = (swellMs / steps).round();

    final segs = <HapticSegment>[
      HapticSegment(
        startMs: 0,
        durationMs: cueMs,
        amplitude: (68 * scale).round().clamp(30, 140),
      ),
      for (var i = 0; i < steps; i++)
        HapticSegment(
          startMs: swellStart + i * stepMs,
          durationMs: stepMs,
          amplitude: ((34 + (i / (steps - 1)) * 155) * scale).round().clamp(24, 240),
        ),
    ];
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'alarm',
      segments: segs,
      baseUnitMsUsed: 70,
      humanDescription: 'Inhale swell',
    );
    await _haptics.playPattern(pat);
  }

  /// Falling tide for Exhale: starts warm and smoothly fades to silence 380ms
  /// before Rest so there is a wide, unmistakable silent boundary before Cycle 2.
  Future<void> _playExhaleWave(int totalMs) async {
    final scale = ref.read(sparshSettingsProvider).strengthScale;
    final activeMs = (totalMs - 380).clamp(1200, totalMs);
    const steps = 8;
    final stepMs = (activeMs / steps).round();

    final segs = <HapticSegment>[
      for (var i = 0; i < steps; i++)
        HapticSegment(
          startMs: i * stepMs,
          durationMs: stepMs,
          amplitude: ((156 - (i / (steps - 1)) * 130) * scale).round().clamp(22, 220),
        ),
    ];
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'alarm',
      segments: segs,
      baseUnitMsUsed: 70,
      humanDescription: 'Exhale fade',
    );
    await _haptics.playPattern(pat);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Breathe by Touch'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 14),
            child: Center(child: EvaluatorInfoButton(topic: EvaluatorTopic.breathe3d)),
          ),
        ],
      ),
      body: AuroraBackground(
        accentColor: _preset.color,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < _presets.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(_presets[i].name),
                            selected: i == _presetIdx,
                            onSelected: _active
                                ? null
                                : (_) => setState(() => _presetIdx = i),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (ctx, box) {
                      final torusSize = (box.maxHeight * 0.56).clamp(160.0, 248.0);
                      return Center(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  BreathingTorus3D(
                                    expansion: _expansion,
                                    color: _preset.color,
                                    size: torusSize,
                                  ),
                                  if (_active && _phaseSecLeft > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: (isDark ? const Color(0xFF0A0A0E) : Colors.white)
                                            .withValues(alpha: 0.72),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        '${_phaseSecLeft}s',
                                        style: textTheme.titleLarge?.copyWith(
                                          color: _preset.color,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(_phaseLabel, style: textTheme.headlineMedium),
                              const SizedBox(height: 8),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _PhasePill(
                                    label: 'Inhale',
                                    active: _phase == _BreathPhase.inhale,
                                    color: _preset.color,
                                  ),
                                  _PhasePill(
                                    label: 'Hold',
                                    active: _phase == _BreathPhase.hold,
                                    color: _preset.color,
                                  ),
                                  _PhasePill(
                                    label: 'Exhale',
                                    active: _phase == _BreathPhase.exhale,
                                    color: _preset.color,
                                  ),
                                  _PhasePill(
                                    label: 'Rest',
                                    active: _phase == _BreathPhase.rest,
                                    color: _preset.color,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _active
                                    ? 'Close your eyes · rising = in · still = hold · falling = out · calm pause = rest'
                                    : '${_preset.subtitle} · Zero screen needed once started',
                                style: textTheme.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                              if (_cyclesDone > 0) ...[
                                const SizedBox(height: 6),
                                Text(
                                  '✨ $_cyclesDone calm cycle${_cyclesDone == 1 ? '' : 's'} completed',
                                  style: textTheme.labelLarge?.copyWith(color: _preset.color),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _toggle,
                      icon: Icon(_active ? Icons.stop_rounded : Icons.play_arrow_rounded),
                      label: Text(_active ? 'Stop Session' : 'Start Eyes-Closed Breathing'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhasePill extends StatelessWidget {
  const _PhasePill({
    required this.label,
    required this.active,
    required this.color,
  });

  final String label;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active
            ? color.withValues(alpha: 0.22)
            : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04)),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active ? color : Colors.transparent,
          width: 1.2,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: active ? FontWeight.w800 : FontWeight.w600,
          color: active
              ? color
              : (isDark ? Colors.white54 : Colors.black54),
        ),
      ),
    );
  }
}
