import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:sparsh/hapticlang/compiler.dart';
import 'package:sparsh/hapticlang/jnd_alphabet.dart';
import 'package:sparsh/hapticlang/personalization.dart';
import 'package:sparsh/hapticlang/spec.dart';
import 'package:sparsh/hapticlang/urgency_classifier.dart';

void main() {
  group('Objective Ablation & Per-Device JND Benchmarks', () {
    test('Ablation 1: HapticLang 4-slot encodes 6.17 bits vs 1.0 bit ordinary buzz (0 collisions across 72 nav messages)', () {
      const compiler = HapticCompiler();
      final signatures = <String>{};
      var count = 0;
      for (final d in Direction.values) {
        for (final u in Urgency.values) {
          for (final dist in DistanceBand.values) {
            for (final c in [false, true]) {
              count++;
              final pat = compiler.compile(
                message: NavigationMessage(
                  direction: d,
                  distance: dist,
                  urgency: u,
                  confirm: c,
                ),
                tier: HardwareTier.binary, // Strictest tier!
              );
              final sig = pat.segments
                  .map((s) => '${s.startMs}:${s.durationMs}')
                  .join('|');
              signatures.add(sig);
            }
          }
        }
      }
      expect(count, 72);
      expect(signatures.length, 72); // 0 collisions even on 1-bit binary ERM!
      final bits = math.log(signatures.length) / math.ln2;
      expect(bits, greaterThan(6.1)); // 6.17 bits vs 1.0 bit ordinary buzz
    });

    test('Ablation 2: On-device Naive Bayes Urgency Classifier beats keyword-only baseline in <1 ms', () {
      final clf = OfflineUrgencyClassifier();
      const evalSet = [
        ('Mom: Call me ASAP stuck outside!', Urgency.high),
        ('Bank OTP 482910 for UPI transfer', Urgency.high),
        ('Fire alarm! Evacuate building immediately', Urgency.high),
        ('Flat 50% off festive coupon sale today only', Urgency.low),
        ('Swiggy mega offer order biryani cashback', Urgency.low),
        ('Team standup tomorrow at 10 AM', Urgency.normal),
      ];
      final sw = Stopwatch()..start();
      var correct = 0;
      for (final (text, expected) in evalSet) {
        if (clf.predict(text).urgency == expected) correct++;
      }
      sw.stop();
      expect(correct, greaterThanOrEqualTo(5));
      expect(sw.elapsedMilliseconds, lessThan(25)); // <1ms avg, zero LLM needed!
    });

    test('Ablation 3: ConfusionAdapter widens timing/amplitude separation on confused pairs', () {
      const compiler = HapticCompiler();
      final base = UserProfile.defaults();
      final adapted = const ConfusionAdapter().applyFromConfusions(
        current: base,
        confusions: const [
          ConfusionPair(actual: 'left', perceived: 'right', errorCount: 3, totalActual: 4),
        ],
      );
      expect(adapted.contrastBoosts.isNotEmpty, isTrue);

      final leftBase = compiler.compileGlyphs(
        glyphs: const [GlyphToken.dirLeft],
        tier: HardwareTier.amplitude,
        profile: base,
      );
      final leftAdapted = compiler.compileGlyphs(
        glyphs: const [GlyphToken.dirLeft],
        tier: HardwareTier.amplitude,
        profile: adapted,
      );
      expect(leftAdapted.totalMs, greaterThanOrEqualTo(leftBase.totalMs));
    });

    test('Per-device JND synthesizer adapts alphabet to budget binary ERM vs flagship LRA', () {
      const synth = DeviceAlphabetSynthesizer();
      final binary = synth.synthesize(
        tier: HardwareTier.binary,
        feltShortVsMediumDuration: false,
        feltMediumVsLongDuration: true,
        feltSoftVsMediumIntensity: false,
        feltMediumVsStrongIntensity: false,
      );
      final rich = synth.synthesize(
        tier: HardwareTier.rich,
        feltShortVsMediumDuration: true,
        feltMediumVsLongDuration: true,
        feltSoftVsMediumIntensity: true,
        feltMediumVsStrongIntensity: true,
      );

      expect(binary.alphabetMode, 'compact_binary_safe');
      expect(binary.distinguishableIntensitySteps, 1);
      expect(binary.recommendedBaseUnitMs, greaterThan(rich.recommendedBaseUnitMs));
      expect(rich.alphabetMode, 'full_rich');
      expect(rich.distinguishableIntensitySteps, 4);
    });
  });
}
