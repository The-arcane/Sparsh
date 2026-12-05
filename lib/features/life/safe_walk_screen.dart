import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/evaluator_mode.dart';
import '../../core/providers.dart';
import '../../hapticlang/feeling_codec.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/touch_wave_canvas.dart';

/// 🆘 Safe Walk — Discreet tactile safety check-in & 1-tap GPS WhatsApp SOS.
/// Works 100% offline in Sparsh (uses Android Share Sheet to send GPS link + invisible
/// urgent Sparsh pulse to trusted family).
class SafeWalkScreen extends ConsumerStatefulWidget {
  const SafeWalkScreen({super.key});

  @override
  ConsumerState<SafeWalkScreen> createState() => _SafeWalkScreenState();
}

class _SafeWalkScreenState extends ConsumerState<SafeWalkScreen> {
  bool _walking = false;
  int _checkInsDone = 0;
  int _secondsToNextCheck = 120;
  int _wavePulse = 0;
  String? _gpsStatus;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _toggleSafeWalk() async {
    if (_walking) {
      _timer?.cancel();
      setState(() {
        _walking = false;
        _secondsToNextCheck = 120;
      });
      return;
    }

    setState(() {
      _walking = true;
      _secondsToNextCheck = 120;
      _wavePulse++;
    });
    await _pulseCheckIn();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsToNextCheck <= 1) {
        setState(() => _secondsToNextCheck = 120);
        _pulseCheckIn();
      } else {
        setState(() => _secondsToNextCheck--);
      }
    });
  }

  Future<void> _pulseCheckIn() async {
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: IconicTouchId.heartbeat,
          importance: AlertImportance.normal,
          tier: ref.read(effectiveTierProvider),
          strengthScale: ref.read(sparshSettingsProvider).strengthScale,
        );
    setState(() => _wavePulse++);
    await playWithRipple(ref, pat, color: const Color(0xFFFF4D6D));
  }

  Future<void> _confirmSafe() async {
    final pat = ref.read(iconicCompilerProvider).compileSentConfirmation(
          tier: ref.read(effectiveTierProvider),
        );
    setState(() {
      _checkInsDone++;
      _secondsToNextCheck = 120;
      _wavePulse++;
    });
    await playWithRipple(ref, pat, color: const Color(0xFF34D399));
  }

  Future<void> _shareSafetyLocation({required bool urgent}) async {
    setState(() => _gpsStatus = 'Getting your GPS location…');
    String locPart = '';
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.always || perm == LocationPermission.whileInUse) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
        );
        locPart =
            '\n📍 My live spot: https://maps.google.com/?q=${pos.latitude.toStringAsFixed(5)},${pos.longitude.toStringAsFixed(5)}';
      }
    } catch (_) {}

    final who = ref.read(sparshSettingsProvider).userName.trim();
    final name = who.isEmpty ? 'I' : who;
    final invisible = const FeelingCodec().encodeToken(
      urgent ? kFeelingPresets.last.pulses : kFeelingPresets[2].pulses,
    );
    final text = urgent
        ? '🆘$invisible $name need help right now — please call me!$locPart'
        : '🏠$invisible $name checking in safely on Sparsh!$locPart';

    if (mounted) setState(() => _gpsStatus = null);
    await ref.read(relayBridgeProvider).shareFeeling(text);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Safe Walk'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 14),
            child: Center(child: EvaluatorInfoButton(topic: EvaluatorTopic.safeWalk)),
          ),
        ],
      ),
      body: AuroraBackground(
        accentColor: const Color(0xFFFF4D6D),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              GlassCard(
                accentColor: const Color(0xFFFF4D6D),
                child: Column(
                  children: [
                    const Text('🛡️', style: TextStyle(fontSize: 44)),
                    const SizedBox(height: 8),
                    Text(
                      _walking ? 'Safe Walk Active' : 'Silent Safety Companion',
                      style: textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _walking
                          ? 'Next discreet heartbeat check in $_secondsToNextCheck s · $_checkInsDone confirmed'
                          : 'Walking alone or in a cab? Sparsh sends a discreet heartbeat check in your pocket every 2 minutes.',
                      style: textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    TouchWaveCanvas(
                      color: const Color(0xFFFF4D6D),
                      intensity: _walking ? 0.9 : 0.45,
                      pulseTrigger: _wavePulse,
                      height: 64,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _toggleSafeWalk,
                            icon: Icon(_walking ? Icons.stop_rounded : Icons.directions_walk_rounded),
                            label: Text(_walking ? 'End Walk' : 'Start Safe Walk'),
                          ),
                        ),
                        if (_walking) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _confirmSafe,
                              icon: const Icon(Icons.check_circle_outline_rounded),
                              label: const Text("I'm Safe ✓"),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('1-Tap Family Check-In (WhatsApp)', style: textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      'Shares your live GPS spot plus an invisible urgent touch that buzzes your family’s Sparsh phone even with their screen off.',
                      style: textTheme.bodyMedium,
                    ),
                    if (_gpsStatus != null) ...[
                      const SizedBox(height: 8),
                      Text(_gpsStatus!, style: textTheme.bodyMedium),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _shareSafetyLocation(urgent: false),
                            icon: const Icon(Icons.home_outlined, size: 18),
                            label: const Text("I'm Safe"),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFFF4D6D),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => _shareSafetyLocation(urgent: true),
                            icon: const Icon(Icons.sos_rounded, size: 18),
                            label: const Text('Send SOS'),
                          ),
                        ),
                      ],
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
