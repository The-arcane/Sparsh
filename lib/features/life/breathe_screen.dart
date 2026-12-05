import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    required this.color,
  });

  final String name;
  final String subtitle;
  final int inhaleSec;
  final int holdSec;
  final int exhaleSec;
  final Color color;
}

const _presets = [
  _BreathPreset(
    name: 'Box Calm',
    subtitle: '4s in · 4s hold · 4s out',
    inhaleSec: 4,
    holdSec: 4,
    exhaleSec: 4,
    color: Color(0xFF2DD4BF),
  ),
  _BreathPreset(
    name: 'Deep Sleep',
    subtitle: '4s in · 7s hold · 8s out',
    inhaleSec: 4,
    holdSec: 7,
    exhaleSec: 8,
    color: Color(0xFF8B5CF6),
  ),
  _BreathPreset(
    name: 'Quick Reset',
    subtitle: '3s in · 2s hold · 5s out',
    inhaleSec: 3,
    holdSec: 2,
    exhaleSec: 5,
    color: Color(0xFF38BDF8),
  ),
];

/// 🧘 Breathe by Touch — Eyes-closed tactile breathing guide with 3D Plasma Torus.
/// Hold the phone against your palm or chest in the dark: feel a continuous rising
/// vibration swell on Inhale, gentle stillness on Hold, and slow falling fade on Exhale!
class BreatheScreen extends ConsumerStatefulWidget {
  const BreatheScreen({super.key});

  @override
  ConsumerState<BreatheScreen> createState() => _BreatheScreenState();
}

class _BreatheScreenState extends ConsumerState<BreatheScreen> {
  int _presetIdx = 0;
  bool _active = false;
  String _phaseLabel = 'Ready to breathe';
  double _expansion = 0.25;
  int _cyclesDone = 0;
  Timer? _tick;
  int _elapsedMs = 0;
  String _lastTriggeredPhase = '';

  _BreathPreset get _preset => _presets[_presetIdx];

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_active) {
      _tick?.cancel();
      ref.read(hapticBridgeProvider).cancel();
      setState(() {
        _active = false;
        _phaseLabel = 'Paused';
        _expansion = 0.25;
        _lastTriggeredPhase = '';
      });
      return;
    }

    setState(() {
      _active = true;
      _elapsedMs = 0;
      _lastTriggeredPhase = '';
    });

    _tick = Timer.periodic(const Duration(milliseconds: 80), (_) {
      if (!mounted) return;
      _elapsedMs += 80;
      final inMs = _preset.inhaleSec * 1000;
      final holdMs = _preset.holdSec * 1000;
      final outMs = _preset.exhaleSec * 1000;
      final totalMs = inMs + holdMs + outMs;
      final pos = _elapsedMs % totalMs;

      if (pos < inMs) {
        final t = pos / inMs;
        if (_lastTriggeredPhase != 'in') {
          _lastTriggeredPhase = 'in';
          _playInhaleWave(inMs);
        }
        setState(() {
          _phaseLabel = 'Breathe In…';
          _expansion = 0.15 + t * 0.85;
        });
      } else if (pos < inMs + holdMs) {
        if (_lastTriggeredPhase != 'hold') {
          _lastTriggeredPhase = 'hold';
        }
        setState(() {
          _phaseLabel = 'Hold gently…';
          _expansion = 1.0;
        });
      } else {
        final t = (pos - inMs - holdMs) / outMs;
        if (_lastTriggeredPhase != 'out') {
          _lastTriggeredPhase = 'out';
          _playExhaleWave(outMs);
        }
        if (pos + 80 >= totalMs) {
          _cyclesDone++;
        }
        setState(() {
          _phaseLabel = 'Breathe Out…';
          _expansion = 1.0 - t * 0.85;
        });
      }
    });
  }

  Future<void> _playInhaleWave(int totalMs) async {
    const steps = 8;
    final stepMs = (totalMs / steps).round();
    final segs = <HapticSegment>[
      for (var i = 0; i < steps; i++)
        HapticSegment(
          startMs: i * stepMs,
          durationMs: stepMs,
          amplitude: (26 + (i / (steps - 1)) * 145).round(),
        ),
    ];
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'notification',
      segments: segs,
      baseUnitMsUsed: 70,
      humanDescription: 'Inhale swell',
    );
    await ref.read(hapticBridgeProvider).playPattern(pat);
  }

  Future<void> _playExhaleWave(int totalMs) async {
    const steps = 8;
    final stepMs = (totalMs / steps).round();
    final segs = <HapticSegment>[
      for (var i = 0; i < steps; i++)
        HapticSegment(
          startMs: i * stepMs,
          durationMs: stepMs,
          amplitude: (150 - (i / (steps - 1)) * 124).round().clamp(24, 180),
        ),
    ];
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'notification',
      segments: segs,
      baseUnitMsUsed: 70,
      humanDescription: 'Exhale fade',
    );
    await ref.read(hapticBridgeProvider).playPattern(pat);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Breathe by Touch')),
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
                const Spacer(),
                BreathingTorus3D(
                  expansion: _expansion,
                  color: _preset.color,
                  size: 256,
                ),
                const SizedBox(height: 16),
                Text(_phaseLabel, style: textTheme.headlineMedium),
                const SizedBox(height: 6),
                Text(
                  _active
                      ? 'Close your eyes — rest your phone on your palm or chest'
                      : '${_preset.subtitle} · Zero screen needed once started',
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                if (_cyclesDone > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    '✨ $_cyclesDone calm cycle${_cyclesDone == 1 ? '' : 's'} completed',
                    style: textTheme.labelLarge?.copyWith(color: _preset.color),
                  ),
                ],
                const Spacer(),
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
