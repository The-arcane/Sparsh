import 'dart:math' as math;

import 'compiled_decoder.dart';
import 'spec.dart';

class MeasuredPulse {
  const MeasuredPulse({
    required this.startMs,
    required this.durationMs,
    required this.peakAccelMs2,
  });

  factory MeasuredPulse.fromMap(Map<dynamic, dynamic> m) => MeasuredPulse(
        startMs: (m['startMs'] as num?)?.toInt() ?? 0,
        durationMs: (m['durationMs'] as num?)?.toInt() ?? 0,
        peakAccelMs2: (m['peakAccelMs2'] as num?)?.toDouble() ?? 0.0,
      );

  final int startMs;
  final int durationMs;
  final double peakAccelMs2;
}

/// Objective, zero-human physical decode benchmark result:
/// scores physically measured accelerometer bursts against intended HapticLang semantics.
class PhysicalSelfDecodeResult {
  const PhysicalSelfDecodeResult({
    required this.supported,
    required this.intendedMessage,
    required this.intendedPattern,
    required this.measuredPulses,
    required this.sampleCount,
    required this.baselinePeakMs2,
    required this.vibrationPeakMs2,
    required this.snrRatio,
    required this.timingMaeMs,
    required this.fidelityPercent,
    required this.decodedMessage,
    required this.semanticMatch,
    this.errorNote,
  });

  final bool supported;
  final SemanticMessage intendedMessage;
  final HapticPattern intendedPattern;
  final List<MeasuredPulse> measuredPulses;
  final int sampleCount;
  final double baselinePeakMs2;
  final double vibrationPeakMs2;
  final double snrRatio;
  final double timingMaeMs;
  final int fidelityPercent;
  final SemanticMessage? decodedMessage;
  final bool semanticMatch;
  final String? errorNote;
}

class PhysicalSelfDecoder {
  const PhysicalSelfDecoder({this.decoder = const CompiledPatternDecoder()});

  final CompiledPatternDecoder decoder;

  PhysicalSelfDecodeResult evaluate({
    required SemanticMessage intendedMessage,
    required HapticPattern intendedPattern,
    required Map<dynamic, dynamic> nativeResult,
  }) {
    final supported = (nativeResult['supported'] as bool?) == true;
    if (!supported) {
      return PhysicalSelfDecodeResult(
        supported: false,
        intendedMessage: intendedMessage,
        intendedPattern: intendedPattern,
        measuredPulses: const [],
        sampleCount: 0,
        baselinePeakMs2: 0,
        vibrationPeakMs2: 0,
        snrRatio: 0,
        timingMaeMs: 0,
        fidelityPercent: 0,
        decodedMessage: null,
        semanticMatch: false,
        errorNote: (nativeResult['reason'] as String?) ?? 'Accelerometer unavailable',
      );
    }

    final rawList = (nativeResult['measuredSegments'] as List?) ?? const [];
    final pulses = rawList
        .whereType<Map>()
        .map(MeasuredPulse.fromMap)
        .toList();

    final sampleCount = (nativeResult['sampleCount'] as num?)?.toInt() ?? 0;
    final baseline = (nativeResult['baselinePeakMs2'] as num?)?.toDouble() ?? 0.0;
    final peak = (nativeResult['vibrationPeakMs2'] as num?)?.toDouble() ?? 0.0;
    final snr = (nativeResult['snrRatio'] as num?)?.toDouble() ?? 0.0;

    if (pulses.isEmpty) {
      return PhysicalSelfDecodeResult(
        supported: true,
        intendedMessage: intendedMessage,
        intendedPattern: intendedPattern,
        measuredPulses: const [],
        sampleCount: sampleCount,
        baselinePeakMs2: baseline,
        vibrationPeakMs2: peak,
        snrRatio: snr,
        timingMaeMs: 999,
        fidelityPercent: 0,
        decodedMessage: null,
        semanticMatch: false,
        errorNote: 'No physical vibration bursts detected — lay phone flat on a hard table and retry.',
      );
    }

    // Re-zero measured start times relative to first burst for fair phase alignment
    final offsetMs = pulses.first.startMs;
    final reconstructedSegs = [
      for (final p in pulses)
        HapticSegment(
          startMs: math.max(0, p.startMs - offsetMs),
          durationMs: p.durationMs,
          amplitude: ((p.peakAccelMs2 / math.max(0.5, peak)) * 255).round().clamp(60, 255),
        ),
    ];

    final reconstructedPat = HapticPattern(
      tier: intendedPattern.tier,
      usage: intendedPattern.usage,
      segments: reconstructedSegs,
      baseUnitMsUsed: intendedPattern.baseUnitMsUsed,
      humanDescription: 'Measured accelerometer waveform (${pulses.length} bursts)',
    );

    SemanticMessage? decoded;
    String? err;
    try {
      decoded = decoder.decode(reconstructedPat);
    } catch (e) {
      err = e.toString();
    }

    // Compute mean absolute timing error on overlapping bursts
    final intendedSegs = intendedPattern.segments;
    final pairCount = math.min(intendedSegs.length, reconstructedSegs.length);
    var errSum = 0.0;
    for (var i = 0; i < pairCount; i++) {
      errSum += (intendedSegs[i].durationMs - reconstructedSegs[i].durationMs).abs();
    }
    final mae = pairCount == 0 ? 999.0 : errSum / pairCount;

    final countScore = intendedSegs.isEmpty
        ? 0.0
        : (1.0 - ((intendedSegs.length - pulses.length).abs() / intendedSegs.length))
            .clamp(0.0, 1.0);
    final timingScore = (1.0 - (mae / 120.0)).clamp(0.0, 1.0);
    final match = decoded != null && decoded.toJson().toString() == intendedMessage.toJson().toString();
    final fidelity = ((countScore * 0.45 + timingScore * 0.35 + (match ? 0.20 : 0.0)) * 100)
        .round()
        .clamp(0, 100);

    return PhysicalSelfDecodeResult(
      supported: true,
      intendedMessage: intendedMessage,
      intendedPattern: intendedPattern,
      measuredPulses: pulses,
      sampleCount: sampleCount,
      baselinePeakMs2: baseline,
      vibrationPeakMs2: peak,
      snrRatio: snr,
      timingMaeMs: double.parse(mae.toStringAsFixed(1)),
      fidelityPercent: fidelity,
      decodedMessage: decoded,
      semanticMatch: match,
      errorNote: err,
    );
  }
}
