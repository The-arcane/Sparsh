import 'package:flutter_test/flutter_test.dart';
import 'package:sparsh/hapticlang/codec.dart';
import 'package:sparsh/hapticlang/compiled_decoder.dart';
import 'package:sparsh/hapticlang/compiler.dart';
import 'package:sparsh/hapticlang/personalization.dart';
import 'package:sparsh/hapticlang/spec.dart';
import 'package:sparsh/metrics/metrics.dart';

List<SemanticMessage> _allSupportedMessages() {
  final list = <SemanticMessage>[];
  for (final u in Urgency.values) {
    for (final d in Direction.values) {
      for (final dist in DistanceBand.values) {
        for (final conf in [false, true]) {
          list.add(NavigationMessage(
            direction: d,
            distance: dist,
            urgency: u,
            confirm: conf,
          ));
        }
      }
    }
    for (final ev in NotifyEventType.values) {
      for (final s in SenderTier.values) {
        list.add(NotificationMessage(
          eventType: ev,
          senderTier: s,
          urgency: u,
        ));
      }
    }
    for (final pos in [true, false]) {
      list.add(ConfirmationMessage(positive: pos, urgency: u));
    }
  }
  return list;
}

void main() {
  const codec = HapticSymbolicCodec();
  const compiler = HapticCompiler();
  const compiledDecoder = CompiledPatternDecoder();

  group('HapticLang v1 Schema & Symbolic Codec (Decoding Level A)', () {
    test('JSON round-trip succeeds for all 114 supported messages', () {
      final messages = _allSupportedMessages();
      expect(messages.length, 114);
      for (final msg in messages) {
        final restored = SemanticMessage.fromJson(msg.toJson());
        expect(restored, equals(msg));
      }
    });

    test('Rejects unsupported schema version', () {
      expect(
        () => SemanticMessage.fromJson({'schemaVersion': '9.9', 'category': 'navigation'}),
        throwsFormatException,
      );
    });

    test('Symbolic encode -> decode inverts cleanly for all 114 messages', () {
      for (final msg in _allSupportedMessages()) {
        final glyphs = codec.encode(msg);
        final decoded = codec.decode(glyphs);
        expect(decoded, equals(msg));
      }
    });
  });

  group('Hardware-Adaptive Compiler & Compiled-Pattern Decoding (Decoding Level B)', () {
    test('Compiled-pattern decoder reconstructs ALL 114 messages across ALL 3 tiers & 4 contexts', () {
      final messages = _allSupportedMessages();
      const tiers = [HardwareTier.rich, HardwareTier.amplitude, HardwareTier.binary];
      for (final tier in tiers) {
        for (final ctx in EnvironmentContext.values) {
          for (final msg in messages) {
            final pattern = compiler.compile(
              message: msg,
              tier: tier,
              context: ctx,
            );
            final decoded = compiledDecoder.decode(pattern);
            expect(decoded, equals(msg),
                reason: 'Failed compiled decode for $msg on $tier / $ctx');
          }
        }
      }
    });

    test('Default pattern duration stays within 3000 ms cap for all 114 messages', () {
      for (final msg in _allSupportedMessages()) {
        final pattern = compiler.compile(
          message: msg,
          tier: HardwareTier.rich,
          profile: UserProfile.defaults(),
          context: EnvironmentContext.quiet,
        );
        expect(pattern.totalMs, lessThanOrEqualTo(kMaxDefaultPatternDurationMs),
            reason: 'Pattern too long (${pattern.totalMs}ms) for $msg');
      }
    });

    test('Zero pairwise compiled signature collisions across all 114 messages', () {
      final seenSignatures = <String, SemanticMessage>{};
      for (final msg in _allSupportedMessages()) {
        final pattern = compiler.compile(message: msg, tier: HardwareTier.binary);
        final sig = pattern.segments.map((s) => '${s.startMs}:${s.durationMs}').join('|');
        expect(seenSignatures.containsKey(sig), isFalse,
            reason: 'Collision between $msg and ${seenSignatures[sig]}');
        seenSignatures[sig] = msg;
      }
    });

    test('Binary tier enforces >=60 ms minimum pulse even when user baseUnitMs is 45 ms', () {
      final fastProfile = UserProfile.defaults().copyWith(baseUnitMs: 45);
      final pattern = compiler.compile(
        message: const NavigationMessage(
          direction: Direction.left,
          distance: DistanceBand.mid,
          urgency: Urgency.high,
        ),
        tier: HardwareTier.binary,
        profile: fastProfile,
      );
      for (final seg in pattern.segments) {
        expect(seg.durationMs, greaterThanOrEqualTo(kBinaryMinPulseMs));
        expect(seg.amplitude, equals(255));
        expect(seg.primitive, isNull);
      }
      expect(compiledDecoder.decode(pattern), isA<NavigationMessage>());
    });
  });

  group('Personalisation & Confusion-Aware Adaptation', () {
    test('Algorithm unit test (simulated observer): 2-down-1-up staircase converges <=16 trials', () {
      final staircase = TempoStaircase(startUnitMs: 85);
      // Simulated observer whose true threshold is 60 ms
      while (!staircase.isComplete) {
        staircase.recordResponse(correct: staircase.currentUnitMs >= 60);
      }
      expect(staircase.trialCount, lessThanOrEqualTo(16));
      expect(staircase.recommendedBaseUnitMs, inInclusiveRange(55, 75));
    });

    test('ConfusionAdapter boosts only confused pairs and preserves compiled-pattern decodability', () {
      const adapter = ConfusionAdapter();
      final base = UserProfile.defaults();
      final adapted = adapter.applyFromConfusions(
        current: base,
        confusions: const [
          ConfusionPair(actual: 'dirLeft', perceived: 'dirRight', errorCount: 3, totalActual: 6),
          ConfusionPair(actual: 'dirAhead', perceived: 'dirBehind', errorCount: 1, totalActual: 8), // below threshold
        ],
      );

      expect(adapted.contrastBoosts.containsKey('dirLeft'), isTrue);
      expect(adapted.contrastBoosts.containsKey('dirAhead'), isFalse);
      expect(adapted.changeLog.length, 1);

      // Verify compiled-pattern decoding still succeeds for every message under adapted profile
      for (final msg in _allSupportedMessages()) {
        for (final tier in [HardwareTier.rich, HardwareTier.amplitude, HardwareTier.binary]) {
          final pattern = compiler.compile(message: msg, tier: tier, profile: adapted);
          expect(compiledDecoder.decode(pattern), equals(msg));
        }
      }
    });
  });

  group('Recognition Metrics (Wilson CI & Information Transfer)', () {
    test('Perfect 4x4 confusion matrix yields 100% accuracy and exactly 2.00 bits IT', () {
      const labels = ['ahead', 'left', 'right', 'behind'];
      final pairs = [
        for (var i = 0; i < 4; i++)
          for (final l in labels) (l, l),
      ];
      final res = RecognitionMetrics.computeConfusionMatrix(labels: labels, pairs: pairs);
      expect(res.accuracy, closeTo(1.0, 1e-9));
      expect(res.informationTransferBits, closeTo(2.0, 1e-9));
      expect(res.maxTheoreticalBits, closeTo(2.0, 1e-9));
    });

    test('Uniformly random 4x4 confusion matrix yields 0.00 bits IT', () {
      const labels = ['ahead', 'left', 'right', 'behind'];
      final pairs = [
        for (final a in labels)
          for (final p in labels) (a, p),
      ];
      final res = RecognitionMetrics.computeConfusionMatrix(labels: labels, pairs: pairs);
      expect(res.accuracy, closeTo(0.25, 1e-9));
      expect(res.informationTransferBits, closeTo(0.0, 1e-9));
    });

    test('Wilson 95% CI computes valid bounds for 12/16', () {
      final ci = RecognitionMetrics.wilson95(12, 16);
      expect(ci.point, closeTo(0.75, 1e-9));
      expect(ci.lower, closeTo(0.505, 0.01));
      expect(ci.upper, closeTo(0.898, 0.01));
    });
  });
}
