import 'package:flutter_test/flutter_test.dart';
import 'package:sparsh/hapticlang/spec.dart';
import 'package:sparsh/hapticlang/tactile_choreographer.dart';
import 'package:sparsh/hapticlang/urgency_classifier.dart';

void main() {
  const choreographer = TactileChoreographer();
  final classifier = OfflineUrgencyClassifier();

  group('TactileChoreographer Generative Waveforms', () {
    test('Synthesizes distinct multi-beat waveforms for creative sensations', () {
      final rain = choreographer.composeProcedural(
        prompt: 'Raindrops falling on a window, then a sudden thunderclap',
        tier: HardwareTier.rich,
        envContext: EnvironmentContext.quiet,
        profile: UserProfile.defaults(),
        strengthScale: 1.0,
        classifier: classifier,
      );
      final purr = choreographer.composeProcedural(
        prompt: 'A cat purring softly in my palm',
        tier: HardwareTier.rich,
        envContext: EnvironmentContext.quiet,
        profile: UserProfile.defaults(),
        strengthScale: 1.0,
        classifier: classifier,
      );
      final hinglish = choreographer.composeProcedural(
        prompt: 'Bhai coffee peene chalte hain!',
        tier: HardwareTier.rich,
        envContext: EnvironmentContext.noisy,
        profile: UserProfile.defaults(),
        strengthScale: 1.0,
        classifier: classifier,
      );

      expect(rain.title, 'Rain & Thunder');
      expect(rain.pattern.segments.length, greaterThanOrEqualTo(6));
      expect(purr.title, 'Velvet Cat Purr');
      expect(purr.pattern.segments.length, greaterThanOrEqualTo(5));
      expect(hinglish.pattern.segments.length, greaterThanOrEqualTo(4));
      expect(hinglish.invisibleShareText, isNotEmpty);
    });

    test('Parses and clamps neural JSON waveform safely', () {
      const sampleJson =
          '[{"ms":0,"dur":60,"amp":120,"kind":"tick"},{"ms":140,"dur":220,"amp":400,"kind":"thud"}]';
      final pat = choreographer.tryParseNeuralWaveformJson(
        rawJsonText: sampleJson,
        tier: HardwareTier.rich,
        envContext: EnvironmentContext.pocket,
        strengthScale: 1.0,
      );
      expect(pat, isNotNull);
      expect(pat!.segments.length, 2);
      expect(pat.segments[1].amplitude, lessThanOrEqualTo(255));
      expect(pat.segments[1].primitive, 'THUD');
    });

    test('Remix transforms scale strength, tempo, and reverse order', () {
      final base = choreographer.composeProcedural(
        prompt: 'Motorcycle revving up',
        tier: HardwareTier.rich,
        envContext: EnvironmentContext.quiet,
        profile: UserProfile.defaults(),
        strengthScale: 1.0,
        classifier: classifier,
      );
      final faster = choreographer.remix(base, TactileRemixMode.faster);
      final slower = choreographer.remix(base, TactileRemixMode.slower);
      final reversed = choreographer.remix(base, TactileRemixMode.reverse);

      expect(faster.pattern.totalMs, lessThan(base.pattern.totalMs));
      expect(slower.pattern.totalMs, greaterThan(base.pattern.totalMs));
      expect(reversed.pattern.segments.length, base.pattern.segments.length);
    });
  });
}
