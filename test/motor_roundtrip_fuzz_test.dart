import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sparsh/hapticlang/compiled_decoder.dart';
import 'package:sparsh/hapticlang/compiler.dart';
import 'package:sparsh/hapticlang/spec.dart';

/// Simulates real physical motor impulse response (spin-up lag, coast-down ring,
/// timing jitter, and binary amplitude clipping) across RICH, AMPLITUDE, and budget BINARY ERM.
HapticPattern simulatePhysicalMotor(
  HapticPattern intended, {
  required Random rng,
}) {
  final (jitterMs, spinLagMs, ringMs) = switch (intended.tier) {
    HardwareTier.rich => (6, 4, 5),
    HardwareTier.amplitude => (11, 10, 12),
    HardwareTier.binary || HardwareTier.none => (14, 18, 20),
  };

  final simulated = <HapticSegment>[];
  for (final s in intended.segments) {
    final jStart = rng.nextInt(jitterMs * 2 + 1) - jitterMs;
    final jDur = rng.nextInt(jitterMs * 2 + 1) - jitterMs;
    // Physical duration = intended - spinUpLag + coastDownRing + jitter
    final physStart = max(0, s.startMs + spinLagMs + jStart);
    final physDur = max(25, s.durationMs - spinLagMs + ringMs + jDur);
    final physAmp = intended.tier == HardwareTier.binary ? 255 : s.amplitude;
    simulated.add(
      HapticSegment(
        startMs: physStart,
        durationMs: physDur,
        amplitude: physAmp,
      ),
    );
  }
  return HapticPattern(
    tier: intended.tier,
    usage: intended.usage,
    segments: simulated,
    baseUnitMsUsed: intended.baseUnitMsUsed,
    humanDescription: 'Simulated physical motor (${intended.tier.name})',
  );
}

void main() {
  const compiler = HapticCompiler();
  const decoder = CompiledPatternDecoder();

  test('500-case Motor-Physics Round-Trip Fuzz Test across RICH, AMPLITUDE & budget BINARY ERM', () {
    final rng = Random(20260402);
    const totalCases = 500;
    var recovered = 0;
    final perTierTotal = <HardwareTier, int>{};
    final perTierPass = <HardwareTier, int>{};

    for (var i = 0; i < totalCases; i++) {
      final tier = [HardwareTier.rich, HardwareTier.amplitude, HardwareTier.binary][i % 3];
      final env = EnvironmentContext.values[rng.nextInt(EnvironmentContext.values.length)];
      final baseT = 55 + rng.nextInt(46); // 55..100ms
      final profile = UserProfile.defaults().copyWith(baseUnitMs: baseT);

      final SemanticMessage msg = switch (i % 3) {
        0 => NavigationMessage(
            direction: Direction.values[rng.nextInt(Direction.values.length)],
            distance: DistanceBand.values[rng.nextInt(DistanceBand.values.length)],
            urgency: Urgency.values[rng.nextInt(Urgency.values.length)],
            confirm: rng.nextBool(),
          ),
        1 => NotificationMessage(
            eventType: NotifyEventType.values[rng.nextInt(NotifyEventType.values.length)],
            senderTier: SenderTier.values[rng.nextInt(SenderTier.values.length)],
            urgency: Urgency.values[rng.nextInt(Urgency.values.length)],
          ),
        _ => ConfirmationMessage(
            positive: rng.nextBool(),
            urgency: Urgency.values[rng.nextInt(Urgency.values.length)],
          ),
      };

      final compiled = compiler.compile(
        message: msg,
        tier: tier,
        profile: profile,
        context: env,
      );
      final physical = simulatePhysicalMotor(compiled, rng: rng);
      perTierTotal[tier] = (perTierTotal[tier] ?? 0) + 1;

      try {
        final decoded = decoder.decode(physical);
        if (decoded.toJson().toString() == msg.toJson().toString()) {
          recovered++;
          perTierPass[tier] = (perTierPass[tier] ?? 0) + 1;
        }
      } catch (_) {}
    }

    // Must achieve >=99% round-trip semantic recovery even under ERM motor physics noise!
    expect(recovered, greaterThanOrEqualTo(495));
    for (final tier in [HardwareTier.rich, HardwareTier.amplitude, HardwareTier.binary]) {
      final rate = (perTierPass[tier] ?? 0) / (perTierTotal[tier] ?? 1);
      expect(rate, greaterThanOrEqualTo(0.98), reason: 'Tier $tier round-trip rate dropped: $rate');
    }
  });
}
