import 'package:flutter_test/flutter_test.dart';
import 'package:sparsh/hapticlang/intent_parser.dart';
import 'package:sparsh/hapticlang/spec.dart';
import 'package:sparsh/hapticlang/urgency_classifier.dart';

void main() {
  final parser = OfflineIntentParser(OfflineUrgencyClassifier());

  group('OfflineIntentParser (Natural Sentence -> HapticLang)', () {
    test('Parses navigation sentence with direction, meters, and urgency', () {
      final res = parser.parse('Turn left in 15 meters, urgent!');
      expect(res.message, isA<NavigationMessage>());
      final nav = res.message as NavigationMessage;
      expect(nav.direction, Direction.left);
      expect(nav.distance, DistanceBand.near);
      expect(nav.urgency, Urgency.high);
      expect(nav.confirm, isFalse);
    });

    test('Parses arrival confirmation sentence', () {
      final res = parser.parse('Arrived straight ahead');
      expect(res.message, isA<NavigationMessage>());
      final nav = res.message as NavigationMessage;
      expect(nav.direction, Direction.ahead);
      expect(nav.confirm, isTrue);
    });

    test('Parses VIP emergency call sentence', () {
      final res = parser.parse('Mom calling asap emergency');
      expect(res.message, isA<NotificationMessage>());
      final n = res.message as NotificationMessage;
      expect(n.eventType, NotifyEventType.call);
      expect(n.senderTier, SenderTier.favourite);
      expect(n.urgency, Urgency.high);
    });

    test('Parses promotional sale notification as low-urgency alert', () {
      final res = parser.parse('Flat 50% off festive sale coupon today');
      expect(res.message, isA<NotificationMessage>());
      final n = res.message as NotificationMessage;
      expect(n.eventType, NotifyEventType.alert);
      expect(n.urgency, Urgency.low);
    });

    test('Parses standalone positive confirmation', () {
      final res = parser.parse('Yes confirmed done');
      expect(res.message, isA<ConfirmationMessage>());
      final c = res.message as ConfirmationMessage;
      expect(c.positive, isTrue);
    });
  });
}
