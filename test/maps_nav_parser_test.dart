import 'package:flutter_test/flutter_test.dart';
import 'package:sparsh/hapticlang/maps_nav_parser.dart';

void main() {
  group('MapsNavParser (Live Google Maps -> Pocket Touch)', () {
    const parser = MapsNavParser();

    test('Parses Turn Left, Turn Right, U-Turn, Straight, and Arrived accurately', () {
      expect(parser.parse('Turn left in 100 m onto MG Road')?.cue, RiderTurnCue.left);
      expect(parser.parse('Slight right toward Ring Road')?.cue, RiderTurnCue.right);
      expect(parser.parse('Make a U-turn in 50 meters')?.cue, RiderTurnCue.uTurn);
      expect(parser.parse('Continue straight for 1.2 km')?.cue, RiderTurnCue.straight);
      expect(parser.parse('You have arrived at your destination')?.cue, RiderTurnCue.arrived);
      expect(parser.parse('Random promotional offer')?.cue, isNull);
    });

    test('Compiles every directional cue into alarm-usage multi-segment pattern', () {
      for (final cue in RiderTurnCue.values) {
        final pat = parser.compileTurn(cue);
        expect(pat.usage, 'alarm');
        expect(pat.segments.length, greaterThanOrEqualTo(2));
        expect(pat.totalMs, lessThan(1500));
      }
    });
  });
}
