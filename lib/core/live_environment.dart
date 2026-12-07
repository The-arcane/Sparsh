import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../hapticlang/spec.dart';
import 'providers.dart';

/// Live hardware-sensed environment snapshot streamed from Android's
/// Proximity + Ambient Light + Linear Acceleration sensors (zero extra permissions).
class LiveSensorEnvironment {
  const LiveSensorEnvironment({
    required this.detectedContext,
    required this.reason,
    required this.proximityNear,
    required this.lightLux,
    required this.motionEnergy,
    this.ambientDb = -1.0,
    this.isLiveHardware = false,
  });

  factory LiveSensorEnvironment.fromPlatformMap(Map<dynamic, dynamic> map) {
    final envStr = (map['detectedEnv'] as String?) ?? 'quiet';
    final ctx = switch (envStr) {
      'pocket' => EnvironmentContext.pocket,
      'walking' => EnvironmentContext.walking,
      'noisy' => EnvironmentContext.noisy,
      _ => EnvironmentContext.quiet,
    };
    return LiveSensorEnvironment(
      detectedContext: ctx,
      reason: (map['reason'] as String?) ?? 'Still',
      proximityNear: (map['proximityNear'] as bool?) ?? false,
      lightLux: (map['lightLux'] as num?)?.toDouble() ?? 120.0,
      motionEnergy: (map['motionEnergy'] as num?)?.toDouble() ?? 0.0,
      ambientDb: (map['ambientDb'] as num?)?.toDouble() ?? -1.0,
      isLiveHardware: true,
    );
  }

  static const fallback = LiveSensorEnvironment(
    detectedContext: EnvironmentContext.quiet,
    reason: 'Still · Desk',
    proximityNear: false,
    lightLux: 120.0,
    motionEnergy: 0.0,
    ambientDb: -1.0,
    isLiveHardware: false,
  );

  final EnvironmentContext detectedContext;
  final String reason;
  final bool proximityNear;
  final double lightLux;
  final double motionEnergy;
  final double ambientDb;
  final bool isLiveHardware;

  bool get hasLiveNoiseMeter => ambientDb >= 0.0;
}

const EventChannel _kContextEventChannel = EventChannel('com.sparsh.app/context');

/// Streams real hardware environment classifications from `SensorBridge.kt`.
/// Safely falls back to `LiveSensorEnvironment.fallback` in headless widget tests.
final liveSensorEnvironmentProvider = StreamProvider<LiveSensorEnvironment>((ref) {
  final controller = StreamController<LiveSensorEnvironment>();
  controller.add(LiveSensorEnvironment.fallback);

  StreamSubscription<dynamic>? sub;
  try {
    sub = _kContextEventChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is Map) {
          controller.add(LiveSensorEnvironment.fromPlatformMap(event));
        }
      },
      onError: (_) {
        // Ignore MissingPluginException in widget tests / non-Android hosts.
      },
    );
  } catch (_) {
    // Keep fallback snapshot.
  }

  ref.onDispose(() {
    unawaited(sub?.cancel());
    unawaited(controller.close());
  });

  return controller.stream;
});

/// Effective [EnvironmentContext] used across Sparsh:
/// - If user selected `'auto'`, dynamically uses live Android sensors.
/// - Otherwise respects manual selection (`quiet` | `pocket` | `walking` | `noisy`).
final effectiveEnvironmentContextProvider = Provider<EnvironmentContext>((ref) {
  final settings = ref.watch(sparshSettingsProvider);
  if (settings.envContext == 'auto') {
    final sensed = ref.watch(liveSensorEnvironmentProvider).valueOrNull;
    return sensed?.detectedContext ?? EnvironmentContext.quiet;
  }
  return settings.resolvedEnvironmentContext;
});

/// Human-friendly display details for any [EnvironmentContext].
({String emoji, String label, String boostSummary}) describeEnvironment(
  EnvironmentContext ctx,
) =>
    switch (ctx) {
      EnvironmentContext.quiet => (
          emoji: '🤫',
          label: 'Quiet Room',
          boostSummary: '0.85× gentle',
        ),
      EnvironmentContext.pocket => (
          emoji: '👖',
          label: 'In Pocket',
          boostSummary: '+20% strength · +15% pace',
        ),
      EnvironmentContext.walking => (
          emoji: '🚶',
          label: 'Walking',
          boostSummary: '+15% strength · +12% pace',
        ),
      EnvironmentContext.noisy => (
          emoji: '📢',
          label: 'Noisy Street',
          boostSummary: '+25% max strength',
        ),
    };
