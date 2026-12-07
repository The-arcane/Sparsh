import 'spec.dart';

/// Per-device psychophysical Just-Noticeable-Difference (JND) measurement.
class DeviceJndProfile {
  const DeviceJndProfile({
    required this.tier,
    required this.minDistinguishableDurationDeltaMs,
    required this.distinguishableIntensitySteps,
    required this.alphabetMode,
    required this.recommendedBaseUnitMs,
    required this.recommendedFloor,
    required this.recommendedCeiling,
    required this.summary,
  });

  final HardwareTier tier;
  final int minDistinguishableDurationDeltaMs;
  final int distinguishableIntensitySteps;
  final String alphabetMode; // 'full_rich' | 'amplitude_adaptive' | 'compact_binary_safe'
  final int recommendedBaseUnitMs;
  final double recommendedFloor;
  final double recommendedCeiling;
  final String summary;

  UserProfile applyTo(UserProfile base) {
    final boosts = Map<String, ContrastBoost>.from(base.contrastBoosts);
    if (alphabetMode == 'compact_binary_safe') {
      // Weak/binary ERM motors need stronger temporal separation on short vs long glyphs
      boosts[GlyphToken.dirLeft.name] = const ContrastBoost(
        intraGapFactor: 1.28,
        longDurationFactor: 1.22,
      );
      boosts[GlyphToken.dirRight.name] = const ContrastBoost(
        intraGapFactor: 1.28,
        longDurationFactor: 1.22,
      );
    }
    return base.copyWith(
      baseUnitMs: recommendedBaseUnitMs,
      intensityFloor: recommendedFloor,
      intensityCeiling: recommendedCeiling,
      contrastBoosts: boosts,
      isCalibrated: true,
    );
  }
}

/// Synthesizes a per-device symbol alphabet from 2-choice (Same vs Different) JND responses.
/// Weak/binary motors receive wider temporal separation & compact spacing automatically.
class DeviceAlphabetSynthesizer {
  const DeviceAlphabetSynthesizer();

  DeviceJndProfile synthesize({
    required HardwareTier tier,
    required bool feltShortVsMediumDuration, // 60ms vs 115ms
    required bool feltMediumVsLongDuration, // 60ms vs 175ms
    required bool feltSoftVsMediumIntensity, // amp 90 vs 175
    required bool feltMediumVsStrongIntensity, // amp 175 vs 255
  }) {
    final durationDeltaMs = feltShortVsMediumDuration
        ? 55
        : (feltMediumVsLongDuration ? 115 : 160);

    final intensitySteps = tier == HardwareTier.binary
        ? 1
        : 1 +
            (feltSoftVsMediumIntensity ? 1 : 0) +
            (feltMediumVsStrongIntensity ? 1 : 0) +
            (tier == HardwareTier.rich && feltSoftVsMediumIntensity && feltMediumVsStrongIntensity
                ? 1
                : 0);

    if (tier == HardwareTier.binary || intensitySteps <= 1) {
      final t = (durationDeltaMs >= 115 ? 92 : 80).clamp(kMinBaseUnitMs, kMaxBaseUnitMs);
      return DeviceJndProfile(
        tier: tier,
        minDistinguishableDurationDeltaMs: durationDeltaMs,
        distinguishableIntensitySteps: 1,
        alphabetMode: 'compact_binary_safe',
        recommendedBaseUnitMs: t,
        recommendedFloor: 1.0,
        recommendedCeiling: 1.0,
        summary:
            'On/Off motor detected (1 intensity level, $durationDeltaMs ms duration JND) → Synthesized High-Separation Timing Alphabet (T = $t ms).',
      );
    }

    if (intensitySteps >= 4 && durationDeltaMs <= 60) {
      return DeviceJndProfile(
        tier: tier,
        minDistinguishableDurationDeltaMs: durationDeltaMs,
        distinguishableIntensitySteps: intensitySteps,
        alphabetMode: 'full_rich',
        recommendedBaseUnitMs: 65,
        recommendedFloor: 0.28,
        recommendedCeiling: 0.96,
        summary:
            'High-resolution LRA verified ($intensitySteps intensity levels, $durationDeltaMs ms duration JND) → Full 4-Slot Rich Alphabet synthesized (T = 65 ms).',
      );
    }

    final t = (durationDeltaMs <= 60 ? 72 : 86).clamp(kMinBaseUnitMs, kMaxBaseUnitMs);
    return DeviceJndProfile(
      tier: tier,
      minDistinguishableDurationDeltaMs: durationDeltaMs,
      distinguishableIntensitySteps: intensitySteps,
      alphabetMode: 'amplitude_adaptive',
      recommendedBaseUnitMs: t,
      recommendedFloor: feltSoftVsMediumIntensity ? 0.35 : 0.50,
      recommendedCeiling: 0.98,
      summary:
          'Amplitude motor calibrated ($intensitySteps intensity levels, $durationDeltaMs ms JND) → Adaptive Envelope Alphabet synthesized (T = $t ms).',
    );
  }
}
