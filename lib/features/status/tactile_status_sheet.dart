import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/spec.dart';
import '../../widgets/waveform_view.dart';

/// Eyes-Free Tactile Status: lets users feel current Time or real Battery level
/// in a dark room, meeting, or without visual/audio output.
class TactileStatusScreen extends ConsumerStatefulWidget {
  const TactileStatusScreen({super.key});

  @override
  ConsumerState<TactileStatusScreen> createState() => _TactileStatusScreenState();
}

class _TactileStatusScreenState extends ConsumerState<TactileStatusScreen> {
  int? _batteryPct;
  HapticPattern? _lastPattern;
  String? _lastLabel;

  @override
  void initState() {
    super.initState();
    _loadBattery();
  }

  Future<void> _loadBattery() async {
    final pct = await ref.read(hapticBridgeProvider).getBatteryPercent();
    if (mounted) setState(() => _batteryPct = pct);
  }

  Future<void> _feelTime() async {
    final now = DateTime.now();
    final hour12 = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final quarter = now.minute ~/ 15; // 0..3
    final t = ref.read(userProfileProvider).baseUnitMs;
    final tier = ref.read(effectiveTierProvider);

    // Compact tactile clock: tens-of-hours (long) + single-hours (short, max 5) + gap + quarter pulses
    final segments = <HapticSegment>[];
    var cursor = 0;

    final fiveBlocks = hour12 ~/ 5;
    final remHours = hour12 % 5;

    for (var i = 0; i < fiveBlocks; i++) {
      final dur = (t * 2.4).round();
      segments.add(HapticSegment(startMs: cursor, durationMs: dur, amplitude: 210, primitive: tier == HardwareTier.rich ? 'click' : null));
      cursor += dur + t;
    }
    for (var i = 0; i < remHours; i++) {
      segments.add(HapticSegment(startMs: cursor, durationMs: t, amplitude: 185, primitive: tier == HardwareTier.rich ? 'tick' : null));
      cursor += t + t;
    }
    if (quarter > 0) {
      cursor += (t * 3.0).round();
      for (var i = 0; i < quarter; i++) {
        segments.add(HapticSegment(startMs: cursor, durationMs: t, amplitude: 150, primitive: tier == HardwareTier.rich ? 'low_tick' : null));
        cursor += t + t;
      }
    }

    final timeStr =
        '${hour12.toString()}:${now.minute.toString().padLeft(2, '0')} ${now.hour >= 12 ? 'PM' : 'AM'}';
    final pattern = HapticPattern(
      tier: tier,
      usage: 'notification',
      segments: segments,
      baseUnitMsUsed: t,
      humanDescription:
          'Time $timeStr: $fiveBlocks×5h long + $remHours×1h short + $quarter×15m quarter taps',
    );
    setState(() {
      _lastPattern = pattern;
      _lastLabel = 'Time: $timeStr ($fiveBlocks long [5h], $remHours short [1h], $quarter quarter taps)';
    });
    await ref.read(hapticBridgeProvider).playPattern(pattern);
  }

  Future<void> _feelBattery() async {
    await _loadBattery();
    final pct = _batteryPct;
    if (pct == null) return;

    final tier = ref.read(effectiveTierProvider);
    final profile = ref.read(userProfileProvider);
    final ctx = ref.read(environmentContextProvider);

    // Map real battery % to HapticLang Confirmation/Urgency band
    final (SemanticMessage msg, String bandLabel) = switch (pct) {
      <= 15 => (
          const ConfirmationMessage(positive: false, urgency: Urgency.high),
          'Critical ($pct%) — High Urgency Warning',
        ),
      <= 40 => (
          const ConfirmationMessage(positive: false, urgency: Urgency.normal),
          'Low ($pct%) — Normal Caution',
        ),
      <= 75 => (
          const ConfirmationMessage(positive: true, urgency: Urgency.normal),
          'Good ($pct%) — Normal Positive',
        ),
      _ => (
          const ConfirmationMessage(positive: true, urgency: Urgency.low),
          'Full ($pct%) — Gentle Positive',
        ),
    };

    final pattern = ref.read(hapticCompilerProvider).compile(
          message: msg,
          tier: tier,
          profile: profile,
          context: ctx,
        );
    setState(() {
      _lastPattern = pattern;
      _lastLabel = 'Battery: $bandLabel';
    });
    await ref.read(hapticBridgeProvider).playPattern(pattern);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Eyes-Free Status Cues')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Check the time or battery level silently in a dark room, class, or meeting — without turning on sound or reading the screen.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _feelTime,
              icon: const Icon(Icons.schedule_rounded),
              label: const Text('Feel Current Time'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _feelBattery,
              icon: const Icon(Icons.battery_std_rounded),
              label: Text(
                _batteryPct != null ? 'Feel Battery Level ($_batteryPct%)' : 'Feel Battery Level',
              ),
            ),
            if (_lastPattern != null && _lastLabel != null) ...[
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_lastLabel!, style: textTheme.titleMedium),
                      const SizedBox(height: 10),
                      HapticWaveformView(pattern: _lastPattern!, height: 68),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
