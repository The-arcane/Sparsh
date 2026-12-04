import 'package:flutter_test/flutter_test.dart';
import 'package:sparsh/hapticlang/spec.dart';
import 'package:sparsh/hapticlang/urgency_classifier.dart';

void main() {
  group('OfflineUrgencyClassifier (On-Device Multinomial Naive Bayes)', () {
    test('Evaluates accurately on 18 unseen held-out Indian mobile notifications', () {
      final classifier = OfflineUrgencyClassifier();
      const heldOut = <(String, Urgency)>[
        ('Mom: please call me asap emergency outside', Urgency.high),
        ('Bank alert: your OTP is 912304 for payment', Urgency.high),
        ('UPI Rs 8500 debited unauthorized card payment block now', Urgency.high),
        ('Cab driver arrived waiting outside main gate', Urgency.high),
        ('Exam hall viva starting hurry up', Urgency.high),
        ('Flight gate closing boarding now', Urgency.high),
        ('Hey are we meeting for dinner at 8 pm', Urgency.normal),
        ('Project slides and feedback sent to your email', Urgency.normal),
        ('Calendar reminder standup tomorrow morning', Urgency.normal),
        ('Class rescheduled to room 204 today', Urgency.normal),
        ('Your package is out for delivery today', Urgency.normal),
        ('Reached home safely talk later', Urgency.normal),
        ('Mega festive sale 50 percent discount coupon today only', Urgency.low),
        ('Claim your daily bonus coins and exclusive cashback deal', Urgency.low),
        ('Weekly newsletter recommended videos for you', Urgency.low),
        ('Craving biryani order now flat 125 off coupon', Urgency.low),
        ('Someone liked your reel story', Urgency.low),
        ('Limited time flash sale extra discount shop now', Urgency.low),
      ];

      var correct = 0;
      for (final (text, expected) in heldOut) {
        final pred = classifier.predict(text);
        expect(pred.latencyMicros, lessThan(20000));
        expect(pred.probabilities.values.reduce((a, b) => a + b), closeTo(1.0, 1e-6));
        if (pred.urgency == expected) correct++;
      }
      expect(correct / heldOut.length, greaterThanOrEqualTo(0.90));
    });

    test('On-device online learning adapts immediately to new personal vocabulary', () {
      final classifier = OfflineUrgencyClassifier();
      classifier.teachExample('warden hostel curfew check', Urgency.high);
      final pred = classifier.predict('warden hostel check');
      expect(pred.urgency, equals(Urgency.high));
      expect(classifier.userTaughtCount, equals(1));
    });

    test('Exports complete JSON weights for Kotlin zero-isolate execution', () {
      final weights = OfflineUrgencyClassifier().exportWeightsJson();
      expect(weights.containsKey('logPrior'), isTrue);
      expect(weights.containsKey('unseenLogLikelihood'), isTrue);
      expect(weights.containsKey('logLikelihood'), isTrue);
    });
  });
}
