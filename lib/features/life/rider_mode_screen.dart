import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/evaluator_mode.dart';
import '../../core/providers.dart';
import '../../hapticlang/maps_nav_parser.dart';
import '../../hapticlang/spec.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/touch_wave_canvas.dart';

/// 🏍️ Rider & Commuter Mode — Live Google Maps → Pocket Touch.
/// Plugs straight into Google Maps turn-by-turn notifications (zero extra permissions,
/// zero internet) so two-wheeler riders & pedestrians feel Left / Right / U-Turn / Arrived
/// in their pocket while non-VIP spam is silenced.
class RiderModeScreen extends ConsumerStatefulWidget {
  const RiderModeScreen({super.key});

  @override
  ConsumerState<RiderModeScreen> createState() => _RiderModeScreenState();
}

class _RiderModeScreenState extends ConsumerState<RiderModeScreen> {
  final _parser = const MapsNavParser();
  RiderTurnCue _activeCue = RiderTurnCue.left;
  Urgency _urgency = Urgency.high;
  DistanceBand _distance = DistanceBand.near;
  bool _confirmPulse = true;
  int _activeSlot = -1;
  int _wavePulse = 0;

  Future<void> _play4SlotSequence() async {
    final tier = ref.read(effectiveTierProvider);
    final env = ref.read(environmentContextProvider);
    final envAmp = switch (env) {
      EnvironmentContext.pocket => 1.15,
      EnvironmentContext.walking => 1.10,
      EnvironmentContext.noisy => 1.25,
      EnvironmentContext.quiet => 0.90,
    };
    final urgAmp = switch (_urgency) {
      Urgency.low => 0.56,
      Urgency.normal => 0.80,
      Urgency.high => 1.0,
    };

    int scaleAmp(int base) =>
        tier == HardwareTier.binary ? 255 : (base * urgAmp * envAmp).round().clamp(45, 255);

    final segments = <HapticSegment>[];
    var cursor = 0;
    void add(int gap, int dur, int amp, String prim) {
      cursor += gap;
      segments.add(
        HapticSegment(
          startMs: cursor,
          durationMs: dur,
          amplitude: scaleAmp(amp),
          primitive: tier == HardwareTier.rich ? prim : null,
          primitiveScale: (scaleAmp(amp) / 255.0).clamp(0.25, 1.0),
        ),
      );
      cursor += dur;
    }

    // Slot 1 (Direction) leads with an unmistakable asymmetric signature!
    switch (_activeCue) {
      case RiderTurnCue.left:
        // Rapid double-tick -> Rising Sweep ("tap-tap-WHOOSH left")
        add(0, 40, 135, 'TICK');
        add(68, 40, 175, 'CLICK');
        add(85, 235, 255, 'QUICK_RISE');
      case RiderTurnCue.right:
        // Heavy Anchor -> Falling Double-Tick ("THUD-tick-tick right")
        add(0, 235, 255, 'THUD');
        add(95, 44, 165, 'CLICK');
        add(68, 44, 110, 'LOW_TICK');
      case RiderTurnCue.straight:
        // Single calm, smooth forward glide ("GLIDE straight")
        add(0, 185, 165, 'SPIN');
      case RiderTurnCue.uTurn:
        // Two booming heavy thuds ("BOOM — BOOM u-turn")
        add(0, 265, 255, 'THUD');
        add(130, 265, 255, 'THUD');
      case RiderTurnCue.arrived:
        // Three celebratory ascending chimes ("ding-ding-DING arrived")
        add(0, 55, 110, 'LOW_TICK');
        add(80, 85, 180, 'TICK');
        add(85, 175, 255, 'QUICK_RISE');
    }

    // Slot 2 (Urgency) adds punchy double-click alert when Urgent
    if (_urgency == Urgency.high && _activeCue != RiderTurnCue.arrived) {
      add(125, 42, 255, 'CLICK');
      add(55, 42, 255, 'CLICK');
    }

    // Slot 3 (Distance) adds clearly countable distance taps
    switch (_distance) {
      case DistanceBand.near:
        add(155, 44, 240, 'CLICK');
        add(60, 44, 255, 'CLICK');
        add(60, 44, 255, 'CLICK');
      case DistanceBand.mid:
        add(165, 58, 170, 'TICK');
        add(75, 58, 170, 'TICK');
      case DistanceBand.far:
        add(175, 52, 105, 'LOW_TICK');
    }

    // Slot 4 (Confirmation) adds crisp ascending lock-in pulse
    if (_confirmPulse) {
      add(145, 115, 225, 'QUICK_RISE');
    }

    final pat = HapticPattern(
      tier: tier,
      usage: 'alarm',
      baseUnitMsUsed: kDefaultBaseUnitMs,
      humanDescription:
          '${_activeCue.name} + ${_urgency.name} + ${_distance.name}${_confirmPulse ? " + confirm" : ""}',
      segments: segments,
    );
    setState(() {
      _wavePulse++;
      _activeSlot = 0;
    });

    final stepMs = (pat.totalMs / 4).clamp(140, 380).round();
    Future<void>(() async {
      for (var i = 0; i < 4; i++) {
        if (!mounted) return;
        setState(() => _activeSlot = i);
        await Future<void>.delayed(Duration(milliseconds: stepMs));
      }
      if (mounted) setState(() => _activeSlot = -1);
    });

    await playWithRipple(
      ref,
      pat,
      color: _urgency == Urgency.high ? const Color(0xFFFF2E54) : const Color(0xFF00D68F),
      isImportant: _urgency == Urgency.high,
    );
  }

  Future<void> _testCue(RiderTurnCue cue) async {
    final pat = _parser.compileTurn(cue, tier: ref.read(effectiveTierProvider));
    setState(() {
      _activeCue = cue;
      _wavePulse++;
    });
    await playWithRipple(
      ref,
      pat,
      color: const Color(0xFF00D68F),
      isImportant: cue == RiderTurnCue.arrived || cue == RiderTurnCue.uTurn,
    );
  }

  IconData _iconFor(RiderTurnCue cue) {
    switch (cue) {
      case RiderTurnCue.left:
        return Icons.turn_left_rounded;
      case RiderTurnCue.right:
        return Icons.turn_right_rounded;
      case RiderTurnCue.straight:
        return Icons.straight_rounded;
      case RiderTurnCue.uTurn:
        return Icons.u_turn_left_rounded;
      case RiderTurnCue.arrived:
        return Icons.flag_rounded;
    }
  }

  String _titleFor(RiderTurnCue cue) {
    switch (cue) {
      case RiderTurnCue.left:
        return 'Turn Left · Tap → Long Sweep';
      case RiderTurnCue.right:
        return 'Turn Right · Long Sweep → Tap';
      case RiderTurnCue.straight:
        return 'Keep Straight · Firm Forward Pulse';
      case RiderTurnCue.uTurn:
        return 'U-Turn · Two Heavy Pulses';
      case RiderTurnCue.arrived:
        return 'Arrived · Triple Rising Wave';
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sparshSettingsProvider);
    final active = settings.riderModeEnabled;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = active ? const Color(0xFF00D68F) : const Color(0xFFFF5A1F);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rider Maps'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 14),
            child: Center(child: EvaluatorInfoButton(topic: EvaluatorTopic.riderMaps)),
          ),
        ],
      ),
      body: AuroraBackground(
        accentColor: accent,
        child: SafeArea(
          child: Column(
            children: [
              // Top full-bleed directional stage
              Expanded(
                flex: 3,
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.14),
                            border: Border.all(color: accent, width: 2),
                          ),
                          child: Icon(_iconFor(_activeCue), size: 48, color: accent),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _titleFor(_activeCue),
                          style: textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          active
                              ? 'Live Google Maps turns buzz in your pocket · spam silenced'
                              : 'Start Google Maps navigation — Sparsh translates turns into touch',
                          style: textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        TouchWaveCanvas(
                          color: accent,
                          intensity: active ? 0.9 : 0.55,
                          pulseTrigger: _wavePulse,
                          height: 46,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom machined control deck (4-Slot Standardized Tactile Sequence + Live Rider Toggle)
              Expanded(
                flex: 5,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF111117) : Colors.white,
                      border: Border(
                        top: BorderSide(
                          color: isDark ? const Color(0xFF262633) : const Color(0xFFE0DDD4),
                        ),
                      ),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '4-Slot Touch Sequence',
                                style: textTheme.titleMedium,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _play4SlotSequence,
                              icon: const Icon(Icons.vibration_rounded, size: 17),
                              label: const Text('Feel All 4'),
                            ),
                          ],
                        ),
                        Text(
                          'Instead of a generic buzz: Direction + Urgency + Distance + Confirmation',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        // Animated 4-Slot Sequence Indicator Strip
                        Row(
                          children: [
                            for (final slot in [
                              (0, '1. DIR', _activeCue.name.toUpperCase(), const Color(0xFF00D68F)),
                              (1, '2. URG', _urgency.name.toUpperCase(), const Color(0xFFFF2E54)),
                              (2, '3. DIST', _distance.name.toUpperCase(), const Color(0xFF38BDF8)),
                              (3, '4. CONF', _confirmPulse ? 'LOCK' : 'SOFT', const Color(0xFFA855F7)),
                            ])
                              Expanded(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  margin: EdgeInsets.only(right: slot.$1 < 3 ? 6 : 0),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: slot.$4.withValues(
                                      alpha: _activeSlot == slot.$1 ? 0.3 : 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: slot.$4.withValues(
                                        alpha: _activeSlot == slot.$1 ? 1.0 : 0.45,
                                      ),
                                      width: _activeSlot == slot.$1 ? 1.8 : 1.0,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        slot.$2,
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: slot.$4,
                                        ),
                                      ),
                                      Text(
                                        slot.$3,
                                        style: textTheme.bodySmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 10.5,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final entry in const [
                              (RiderTurnCue.left, 'Left'),
                              (RiderTurnCue.right, 'Right'),
                              (RiderTurnCue.straight, 'Straight'),
                              (RiderTurnCue.uTurn, 'U-Turn'),
                              (RiderTurnCue.arrived, 'Arrived'),
                            ])
                              ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(entry.$2),
                                selected: _activeCue == entry.$1,
                                onSelected: (_) {
                                  setState(() => _activeCue = entry.$1);
                                  _play4SlotSequence();
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final u in const [
                              (Urgency.low, 'Gentle'),
                              (Urgency.normal, 'Normal'),
                              (Urgency.high, 'Urgent'),
                            ])
                              ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(u.$2),
                                selected: _urgency == u.$1,
                                onSelected: (_) {
                                  setState(() => _urgency = u.$1);
                                  _play4SlotSequence();
                                },
                              ),
                            for (final d in const [
                              (DistanceBand.far, '400m'),
                              (DistanceBand.mid, '150m'),
                              (DistanceBand.near, '30m'),
                            ])
                              ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(d.$2),
                                selected: _distance == d.$1,
                                onSelected: (_) {
                                  setState(() => _distance = d.$1);
                                  _play4SlotSequence();
                                },
                              ),
                            FilterChip(
                              visualDensity: VisualDensity.compact,
                              label: const Text('Confirm Pulse'),
                              selected: _confirmPulse,
                              onSelected: (v) {
                                setState(() => _confirmPulse = v);
                                _play4SlotSequence();
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: active ? const Color(0xFF041A12) : Colors.white,
                            ),
                            onPressed: () async {
                              final next = !active;
                              await ref
                                  .read(sparshSettingsProvider.notifier)
                                  .update(settings.copyWith(riderModeEnabled: next));
                              await _testCue(next ? RiderTurnCue.straight : RiderTurnCue.arrived);
                            },
                            icon: Icon(
                              active ? Icons.stop_rounded : Icons.two_wheeler_rounded,
                            ),
                            label: Text(active ? 'Turn Off Rider Mode' : 'Activate Rider Mode'),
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
      ),
    );
  }
}
