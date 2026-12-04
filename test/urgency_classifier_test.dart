import 'package:flutter_test/flutter_test.dart';
import 'package:sparsh/hapticlang/spec.dart';
import 'package:sparsh/hapticlang/urgency_classifier.dart';

void main() {
  final classifier = OfflineUrgencyClassifier();

  group('OfflineUrgencyClassifier (On-Device Multinomial Naive Bayes)', () {
    test('Accurately classifies held-out unseen urgent, normal, and promotional notifications', () {
      const heldOut = <(String, Urgency)>[
        ('Mom: please call me asap emergency outside', Urgency.high),
        ('Bank alert: your OTP is 912304 for payment', Urgency.high),
        ('Flight gate closing now hurry', Urgency.high),
        ('Hey are we meeting for dinner at 8 pm', Urgency.normal),
        ('Project slides and feedback sent to your email', Urgency.normal),
        ('Calendar reminder standup tomorrow morning', Urgency.normal),
        ('Mega festive sale 50 percent discount coupon today only', Urgency.low),
        ('Claim your daily bonus coins and exclusive cashback deal', Urgency.low),
        ('Weekly newsletter recommended videos for you', Urgency.low),
      ];

      var correct = 0;
      for (final (text, expected) in heldOut) {
        final pred = classifier.predict(text);
        expect(pred.latencyMicros, lessThan(20000)); // well under 20 ms
        expect(pred.probabilities.values.reduce((a, b) => a + b), closeTo(1.0, 1e-6));
        if (pred.urgency == expected) correct++;
      }
      expect(correct, equals(heldOut.length));
    });

    test('Exports complete JSON weights for Kotlin zero-isolate execution', () {
      final weights = classifier.exportWeightsJson();
      expect(weights.containsKey('logPrior'), isTrue);
      expect(weights.containsKey('unseenLogLikelihood'), isTrue);
      expect(weights.containsKey('logLikelihood'), isTrue);
    });
  });
}
