import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/evaluator_mode.dart';
import '../../core/providers.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../hapticlang/spec.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/touch_wave_canvas.dart';

/// 🎯 Focus Shield — Real-life daily killer feature for students & deep workers.
/// Silences all distracting app alerts while letting VIP emergencies & OTPs break through,
/// with eyes-free tactile pace cues so you never check the clock.
class FocusShieldScreen extends ConsumerStatefulWidget {
  const FocusShieldScreen({super.key});

  @override
  ConsumerState<FocusShieldScreen> createState() => _FocusShieldScreenState();
}

class _FocusShieldScreenState extends ConsumerState<FocusShieldScreen> {
  int _selectedMinutes = 25;
  int _secondsLeft = 25 * 60;
  bool _running = false;
  bool _prevQuiet = false;
  int _wavePulse = 0;
  int _silencedCount = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadSilencedCount();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadSilencedCount() async {
    final events = await ref.read(relayBridgeProvider).getNativeEvents();
    if (mounted) {
      setState(() => _silencedCount = events.where((e) => e.silenced).length);
    }
  }

  Future<void> _startSession() async {
    final settings = ref.read(sparshSettingsProvider);
    _prevQuiet = settings.quietEnabled;
    // Turn on real native Quiet Shield so distracting alerts are silenced while VIPs & OTPs break through!
    await ref.read(sparshSettingsProvider.notifier).update(
          settings.copyWith(quietEnabled: true, mutePromos: true),
        );

    final startPat = ref.read(iconicCompilerProvider).compile(
          touch: IconicTouchId.envelopeWave,
          tier: ref.read(effectiveTierProvider),
          strengthScale: settings.strengthScale,
        );
    setState(() {
      _running = true;
      _secondsLeft = _selectedMinutes * 60;
      _wavePulse++;
    });
    await playWithRipple(ref, startPat, color: const Color(0xFF8B5CF6));

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        _finishSession();
      } else {
        setState(() => _secondsLeft--);
        // Gentle pace pulse every 5 minutes
        if (_secondsLeft % 300 == 0 && _secondsLeft > 0) {
          _feelPaceCue();
        }
      }
    });
  }

  Future<void> _feelPaceCue() async {
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'notification',
      segments: const [
        HapticSegment(startMs: 0, durationMs: 65, amplitude: 90),
        HapticSegment(startMs: 140, durationMs: 65, amplitude: 90),
      ],
      baseUnitMsUsed: 70,
      humanDescription: 'Focus pace cue',
    );
    setState(() => _wavePulse++);
    await playWithRipple(ref, pat, color: const Color(0xFF8B5CF6));
  }

  Future<void> _finishSession() async {
    _timer?.cancel();
    final settings = ref.read(sparshSettingsProvider);
    await ref.read(sparshSettingsProvider.notifier).update(
          settings.copyWith(quietEnabled: _prevQuiet),
        );
    final donePat = ref.read(iconicCompilerProvider).compile(
          touch: IconicTouchId.chaChing,
          tier: ref.read(effectiveTierProvider),
          strengthScale: settings.strengthScale,
        );
    setState(() {
      _running = false;
      _wavePulse++;
    });
    await playWithRipple(ref, donePat, color: const Color(0xFF34D399));
    await _loadSilencedCount();
  }

  Future<void> _stopEarly() async {
    _timer?.cancel();
    final settings = ref.read(sparshSettingsProvider);
    await ref.read(sparshSettingsProvider.notifier).update(
          settings.copyWith(quietEnabled: _prevQuiet),
        );
    if (mounted) {
      setState(() {
        _running = false;
        _secondsLeft = _selectedMinutes * 60;
      });
    }
  }

  String _fmt(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final progress = _running
        ? 1.0 - (_secondsLeft / (_selectedMinutes * 60)).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus Shield'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 14),
            child: Center(child: EvaluatorInfoButton(topic: EvaluatorTopic.focusShield)),
          ),
        ],
      ),
      body: AuroraBackground(
        accentColor: const Color(0xFF8B5CF6),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              GlassCard(
                accentColor: const Color(0xFF8B5CF6),
                child: Column(
                  children: [
                    Text(
                      _running ? 'SHIELD ACTIVE · VIPs ONLY' : 'DEEP FOCUS BY TOUCH',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                        color: Color(0xFFA78BFA),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: 196,
                      height: 196,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 188,
                            height: 188,
                            child: CircularProgressIndicator(
                              value: _running ? progress : 1.0,
                              strokeWidth: 8,
                              color: _running
                                  ? const Color(0xFF8B5CF6)
                                  : const Color(0xFF8B5CF6).withValues(alpha: 0.25),
                              backgroundColor: Colors.white12,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _fmt(_secondsLeft),
                                style: const TextStyle(
                                  fontSize: 42,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1,
                                ),
                              ),
                              Text(
                                _running ? 'Face-down safe' : 'Ready to focus',
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TouchWaveCanvas(
                      color: const Color(0xFF8B5CF6),
                      intensity: _running ? 0.55 : 0.35,
                      pulseTrigger: _wavePulse,
                      height: 54,
                    ),
                    const SizedBox(height: 14),
                    if (!_running) ...[
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final mins in const [15, 25, 45, 60])
                            ChoiceChip(
                              label: Text('$mins min'),
                              selected: _selectedMinutes == mins,
                              onSelected: (_) => setState(() {
                                _selectedMinutes = mins;
                                _secondsLeft = mins * 60;
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _startSession,
                          icon: const Icon(Icons.shield_rounded),
                          label: Text('Start $_selectedMinutes-Min Focus Shield'),
                        ),
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _feelPaceCue,
                              icon: const Icon(Icons.vibration_rounded, size: 18),
                              label: const Text('Feel Pace'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _stopEarly,
                              icon: const Icon(Icons.stop_rounded, size: 18),
                              label: const Text('End Shield'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Why people use Focus Shield daily', style: textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      'Put your phone face-down while studying or working. Sparsh silences all noisy apps, lets only your VIP people & emergencies break through with a Hug, and gives a soft 5-minute pace tap so you never unlock your phone.',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '🔕 $_silencedCount distracting alerts silenced today',
                      style: textTheme.labelLarge?.copyWith(color: const Color(0xFFA78BFA)),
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
