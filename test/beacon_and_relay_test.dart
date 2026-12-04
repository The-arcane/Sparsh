import 'package:flutter_test/flutter_test.dart';
import 'package:sparsh/features/beacon/beacon_math.dart';
import 'package:sparsh/hapticlang/spec.dart';
import 'package:sparsh/platform/relay_bridge.dart';

void main() {
  group('BeaconMath directional & safety tests', () {
    test('Maps 4 relative heading sectors accurately', () {
      expect(BeaconMath.relativeDirection(90, 85), Direction.ahead);
      expect(BeaconMath.relativeDirection(90, 0), Direction.right);
      expect(BeaconMath.relativeDirection(270, 0), Direction.left);
      expect(BeaconMath.relativeDirection(180, 5), Direction.behind);
      expect(BeaconMath.relativeDirection(10, 355), Direction.ahead);
    });

    test('Distance bands classify <20m, 20-100m, >100m correctly', () {
      expect(BeaconMath.distanceToBand(12), DistanceBand.near);
      expect(BeaconMath.distanceToBand(45), DistanceBand.mid);
      expect(BeaconMath.distanceToBand(180), DistanceBand.far);
    });

    test('Mandatory safety rule: suppresses arrival when GPS accuracy > 30m', () {
      expect(BeaconMath.isSafeArrival(distanceMeters: 5, gpsAccuracyMeters: 45), isFalse);
      expect(BeaconMath.isSafeArrival(distanceMeters: 8, gpsAccuracyMeters: 10), isTrue);
      expect(BeaconMath.isSafeArrival(distanceMeters: 25, gpsAccuracyMeters: 10), isFalse);
    });
  });

  group('Relay metadata event parsing', () {
    test('Parses metadata-only native relay event without message text', () {
      final ev = NativeRelayEvent.fromJson({
        'timestampIso': '2026-12-05T10:00:00Z',
        'sourceLabel': 'WhatsApp',
        'eventType': 'message',
        'senderTier': 'favourite',
        'urgency': 'high',
      });
      final msg = ev.toMessage();
      expect(msg.eventType, NotifyEventType.message);
      expect(msg.senderTier, SenderTier.favourite);
      expect(msg.urgency, Urgency.high);
    });
  });
}
