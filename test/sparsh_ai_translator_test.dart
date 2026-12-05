import 'package:flutter_test/flutter_test.dart';
import 'package:sparsh/hapticlang/feeling_codec.dart';
import 'package:sparsh/hapticlang/sparsh_ai_translator.dart';
import 'package:sparsh/hapticlang/spec.dart';
import 'package:sparsh/hapticlang/urgency_classifier.dart';

void main() {
  const translator = SparshAiTranslator();
  final classifier = OfflineUrgencyClassifier();

  group('SparshAiTranslator (On-Device English + Hinglish -> Tactile Waveform)', () {
    test('Translates navigation, Hinglish urgent, UPI, warm emotion, and emergency accurately', () {
      final nav = translator.translate(
        rawInput: 'Turn left in 50m, heavy traffic',
        classifier: classifier,
        tier: HardwareTier.rich,
      );
      expect(nav.intentLabel, contains('Turn Left'));
      expect(nav.pattern.segments, isNotEmpty);

      final hinglish = translator.translate(
        rawInput: 'Bhai jaldi gate pe aa',
        classifier: classifier,
        tier: HardwareTier.rich,
      );
      expect(hinglish.isUrgent, isTrue);
      expect(hinglish.urgencyPercent, greaterThanOrEqualTo(80));

      final upi = translator.translate(
        rawInput: '₹2,450 received on PhonePe',
        classifier: classifier,
        tier: HardwareTier.rich,
      );
      expect(upi.intentLabel, 'UPI Payment');

      final warm = translator.translate(
        rawInput: 'Miss you, sending a warm hug',
        classifier: classifier,
        tier: HardwareTier.rich,
      );
      expect(warm.intentLabel, 'Personal Feeling');
      expect(const FeelingCodec().decodeFromText(warm.invisibleShareText), isNotNull);

      final sos = translator.translate(
        rawInput: 'Fire alarm! Leave building now',
        classifier: classifier,
        tier: HardwareTier.rich,
      );
      expect(sos.intentLabel, 'Emergency Alert');
      expect(sos.urgencyPercent, 99);
    });
  });
}
