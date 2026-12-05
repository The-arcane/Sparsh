import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/evaluator_mode.dart';
import '../../core/providers.dart';
import '../../hapticlang/maps_nav_parser.dart';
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
  int _wavePulse = 0;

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
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.withValues(alpha: 0.14),
                          border: Border.all(color: accent, width: 2),
                        ),
                        child: Icon(_iconFor(_activeCue), size: 58, color: accent),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _titleFor(_activeCue),
                        style: textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        active
                            ? 'Live Google Maps turns buzz in your pocket · spam silenced'
                            : 'Start Google Maps navigation — Sparsh translates turns into touch',
                        style: textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      TouchWaveCanvas(
                        color: accent,
                        intensity: active ? 0.9 : 0.55,
                        pulseTrigger: _wavePulse,
                        height: 54,
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom machined control deck (no repetitive pastel boxes)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF111117) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border(
                    top: BorderSide(
                      color: isDark ? const Color(0xFF262633) : const Color(0xFFE0DDD4),
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Try a turn cue in your hand:', style: textTheme.titleMedium),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in const [
                          (RiderTurnCue.left, 'Left'),
                          (RiderTurnCue.right, 'Right'),
                          (RiderTurnCue.straight, 'Straight'),
                          (RiderTurnCue.uTurn, 'U-Turn'),
                          (RiderTurnCue.arrived, 'Arrived'),
                        ])
                          ChoiceChip(
                            label: Text(entry.$2),
                            selected: _activeCue == entry.$1,
                            onSelected: (_) => _testCue(entry.$1),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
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
            ],
          ),
        ),
      ),
    );
  }
}
