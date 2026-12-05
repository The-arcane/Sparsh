import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/haptic_bridge.dart';
import '../../core/evaluator_mode.dart';
import '../../core/providers.dart';
import '../../hapticlang/spec.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/touch_wave_canvas.dart';

/// ⏰ Silent Tactile Wake-Up Alarm (Hostel, Shared Room & Deaf Users).
/// Wakes ONLY you via a progressive 3-stage Sunrise Vibration Ramp with ZERO sound —
/// never wakes your roommate!
class SilentAlarmScreen extends ConsumerStatefulWidget {
  const SilentAlarmScreen({super.key});

  @override
  ConsumerState<SilentAlarmScreen> createState() => _SilentAlarmScreenState();
}

class _SilentAlarmScreenState extends ConsumerState<SilentAlarmScreen> {
  late final HapticBridge _haptics;
  TimeOfDay _wakeTime = const TimeOfDay(hour: 7, minute: 0);
  bool _armed = false;
  bool _ringing = false;
  int _stage = 0; // 1 = Gentle Sunrise, 2 = Warm Heartbeat, 3 = Firm Wake
  int _wavePulse = 0;
  Timer? _checkTimer;
  Timer? _rampTimer;

  @override
  void initState() {
    super.initState();
    _haptics = ref.read(hapticBridgeProvider);
  }

  @override
  void dispose() {
    _checkTimer?.cancel();
    _rampTimer?.cancel();
    _haptics.cancel();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _wakeTime);
    if (picked != null && mounted) {
      setState(() => _wakeTime = picked);
    }
  }

  void _toggleArmed() {
    if (_armed) {
      _checkTimer?.cancel();
      setState(() => _armed = false);
      return;
    }
    setState(() => _armed = true);
    _checkTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      final now = TimeOfDay.now();
      if (now.hour == _wakeTime.hour && now.minute == _wakeTime.minute && !_ringing) {
        _startWakeRamp();
      }
    });
  }

  Future<void> _startWakeRamp() async {
    _rampTimer?.cancel();
    setState(() {
      _ringing = true;
      _stage = 1;
    });
    await _fireStage(1);
    _rampTimer = Timer.periodic(const Duration(seconds: 3), (t) {
      if (!mounted || !_ringing) {
        t.cancel();
        return;
      }
      final nextStage = (_stage < 3) ? _stage + 1 : 3;
      setState(() => _stage = nextStage);
      _fireStage(nextStage);
    });
  }

  Future<void> _fireStage(int stage) async {
    final List<HapticSegment> segs;
    if (stage == 1) {
      // Gentle sunrise wave
      segs = const [
        HapticSegment(startMs: 0, durationMs: 140, amplitude: 55),
        HapticSegment(startMs: 140, durationMs: 160, amplitude: 95),
        HapticSegment(startMs: 300, durationMs: 140, amplitude: 60),
      ];
    } else if (stage == 2) {
      // Warm heartbeat
      segs = const [
        HapticSegment(startMs: 0, durationMs: 110, amplitude: 175),
        HapticSegment(startMs: 185, durationMs: 90, amplitude: 130),
        HapticSegment(startMs: 480, durationMs: 110, amplitude: 185),
        HapticSegment(startMs: 665, durationMs: 90, amplitude: 135),
      ];
    } else {
      // Firm wake pulse
      segs = const [
        HapticSegment(startMs: 0, durationMs: 260, amplitude: 255),
        HapticSegment(startMs: 350, durationMs: 260, amplitude: 255),
        HapticSegment(startMs: 700, durationMs: 320, amplitude: 255),
      ];
    }
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'alarm',
      segments: segs,
      baseUnitMsUsed: 70,
      humanDescription: 'Silent Wake Stage $stage',
    );
    setState(() => _wavePulse++);
    await playWithRipple(
      ref,
      pat,
      color: const Color(0xFFFF5A1F),
      isImportant: stage == 3,
    );
  }

  void _dismissWake() {
    _rampTimer?.cancel();
    ref.read(hapticBridgeProvider).cancel();
    setState(() {
      _ringing = false;
      _stage = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final formatted = _wakeTime.format(context);
    final accent = _ringing ? const Color(0xFFFF2E54) : const Color(0xFFFF5A1F);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Silent Alarm'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 14),
            child: Center(child: EvaluatorInfoButton(topic: EvaluatorTopic.silentAlarm)),
          ),
        ],
      ),
      body: AuroraBackground(
        accentColor: accent,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _ringing
                            ? 'SUNRISE WAKE · STAGE $_stage OF 3'
                            : (_armed ? 'SILENT ALARM ARMED' : 'WAKE ONLY YOURSELF'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: _ringing ? null : _pickTime,
                        child: Text(
                          formatted,
                          style: TextStyle(
                            fontSize: 58,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -2,
                            color: isDark ? Colors.white : const Color(0xFF111114),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _ringing
                            ? 'Zero sound · ramping from gentle wave to firm wake'
                            : 'Tap time to change · progressive sunrise vibration with zero noise',
                        style: textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 22),
                      TouchWaveCanvas(
                        color: accent,
                        intensity: _ringing ? (0.4 + _stage * 0.25) : 0.45,
                        pulseTrigger: _wavePulse,
                        height: 76,
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF111117) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border(
                    top: BorderSide(
                      color: isDark ? const Color(0xFF262633) : const Color(0xFFE0DDD4),
                    ),
                  ),
                ),
                child: _ringing
                    ? SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFFF2E54),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _dismissWake,
                          icon: const Icon(Icons.wb_sunny_rounded),
                          label: const Text("I'm Awake — Dismiss"),
                        ),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _startWakeRamp,
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Test Wake Ramp'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _toggleArmed,
                              icon: Icon(_armed ? Icons.alarm_off_rounded : Icons.alarm_on_rounded),
                              label: Text(_armed ? 'Turn Off' : 'Arm Alarm'),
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
