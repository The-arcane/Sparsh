import 'dart:convert';

import 'hapticlang_core.dart';

/// Prior-art waveform export adapters positioning HapticLang as a semantic layer
/// *above* low-level waveform representations (ISO/IEC 23090-31, Apple AHAP,
/// Android VibrationEffect, and Haptic.js).
class HapticLangExporters {
  const HapticLangExporters();

  /// 1. Android `VibrationEffect.createWaveform(timings, amplitudes, -1)` JSON.
  Map<String, dynamic> toAndroidVibrationEffect(HapticPattern pattern) {
    final timings = <int>[];
    final amplitudes = <int>[];
    var cursor = 0;

    for (final s in pattern.segments) {
      final gap = (s.startMs - cursor).clamp(0, 10000);
      if (timings.isEmpty || gap > 0) {
        timings.add(gap);
        amplitudes.add(0);
      }
      timings.add(s.durationMs);
      amplitudes.add(pattern.tier == HardwareTier.binary ? 255 : s.amplitude);
      cursor = s.endMs;
    }

    return {
      'format': 'android.os.VibrationEffect',
      'tier': pattern.tier.name,
      'usage': pattern.usage,
      'timingsMs': timings,
      'amplitudes': amplitudes,
      'repeatIndex': -1,
    };
  }

  /// 2. Apple Core Haptics AHAP v1.0 JSON (`.ahap`).
  Map<String, dynamic> toAppleAhap(HapticPattern pattern) {
    final events = <Map<String, dynamic>>[];
    for (final s in pattern.segments) {
      final intensity = (s.amplitude / 255.0).clamp(0.1, 1.0);
      final isShort = s.durationMs <= (pattern.baseUnitMsUsed * 1.4);
      events.add({
        'Event': {
          'Time': double.parse((s.startMs / 1000.0).toStringAsFixed(3)),
          'EventType': isShort ? 'HapticTransient' : 'HapticContinuous',
          if (!isShort)
            'EventDuration': double.parse((s.durationMs / 1000.0).toStringAsFixed(3)),
          'EventParameters': [
            {
              'ParameterID': 'HapticIntensity',
              'ParameterValue': double.parse(intensity.toStringAsFixed(3)),
            },
            {
              'ParameterID': 'HapticSharpness',
              'ParameterValue': isShort ? 0.85 : 0.40,
            },
          ],
        },
      });
    }
    return {
      'Version': 1.0,
      'Metadata': {
        'Project': 'Sparsh HapticLang',
        'Description': pattern.humanDescription,
      },
      'Pattern': events,
    };
  }

  /// 3. ISO/IEC 23090-31 (MPEG-I Coded Haptic Media) aligned semantic-to-band descriptor.
  Map<String, dynamic> toIso23090Descriptor(
    SemanticMessage message,
    HapticPattern pattern,
  ) {
    return {
      'standardAlignment': 'ISO/IEC 23090-31 (MPEG-I Haptics) Semantic Extension',
      'semanticEnvelope': message.toJson(),
      'perceptionModality': 'vibrotactile',
      'carrierFrequencyHz': pattern.tier == HardwareTier.rich ? 150.0 : 175.0,
      'bandCount': 1,
      'keyframes': [
        for (final s in pattern.segments)
          {
            'timeSec': double.parse((s.startMs / 1000.0).toStringAsFixed(3)),
            'durationSec': double.parse((s.durationMs / 1000.0).toStringAsFixed(3)),
            'amplitudeNorm': double.parse((s.amplitude / 255.0).toStringAsFixed(3)),
          },
      ],
    };
  }

  /// 4. Haptic.js-style compact string pattern notation (`"."` short, `"-"` long, `" "` slot gap).
  String toHapticJsPattern(HapticPattern pattern) {
    if (pattern.segments.isEmpty) return '';
    final buf = StringBuffer();
    final slotGap = pattern.baseUnitMsUsed * 2.5;
    final longThresh = pattern.baseUnitMsUsed * 1.9;

    for (var i = 0; i < pattern.segments.length; i++) {
      final s = pattern.segments[i];
      if (i > 0) {
        final gap = s.startMs - pattern.segments[i - 1].endMs;
        buf.write(gap >= slotGap ? ' | ' : ' ');
      }
      buf.write(s.durationMs >= longThresh ? '-' : '.');
    }
    return buf.toString();
  }

  String toPrettyJson(Map<String, dynamic> map) =>
      const JsonEncoder.withIndent('  ').convert(map);
}
