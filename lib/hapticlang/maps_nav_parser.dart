import 'spec.dart';

enum RiderTurnCue {
  left,
  right,
  straight,
  uTurn,
  arrived,
}

class ParsedMapsTurn {
  const ParsedMapsTurn({
    required this.cue,
    required this.label,
    required this.feelCue,
  });

  final RiderTurnCue cue;
  final String label;
  final String feelCue;
}

/// Offline Google Maps turn-by-turn notification parser (mirrors Kotlin `RelayListenerService`).
/// Converts real Google Maps directions into unmistakable pocket directional touches.
class MapsNavParser {
  const MapsNavParser();

  ParsedMapsTurn? parse(String rawText) {
    final lower = rawText.toLowerCase();
    if (RegExp(r'\b(arrived|destination|reached)\b').hasMatch(lower)) {
      return const ParsedMapsTurn(
        cue: RiderTurnCue.arrived,
        label: 'You Arrived!',
        feelCue: 'Triple rising wave',
      );
    }
    if (RegExp(r'\b(u-turn|u turn|turn around|make a u)\b').hasMatch(lower)) {
      return const ParsedMapsTurn(
        cue: RiderTurnCue.uTurn,
        label: 'Make a U-Turn',
        feelCue: 'Two heavy pulses',
      );
    }
    if (RegExp(r'\b(left|slight left|sharp left|keep left)\b').hasMatch(lower)) {
      return const ParsedMapsTurn(
        cue: RiderTurnCue.left,
        label: 'Turn Left',
        feelCue: 'Tap → Long Sweep',
      );
    }
    if (RegExp(r'\b(right|slight right|sharp right|keep right)\b').hasMatch(lower)) {
      return const ParsedMapsTurn(
        cue: RiderTurnCue.right,
        label: 'Turn Right',
        feelCue: 'Long Sweep → Tap',
      );
    }
    if (RegExp(r'\b(straight|continue|head north|head south|head east|head west|proceed)\b')
        .hasMatch(lower)) {
      return const ParsedMapsTurn(
        cue: RiderTurnCue.straight,
        label: 'Keep Straight',
        feelCue: 'One firm forward pulse',
      );
    }
    return null;
  }

  HapticPattern compileTurn(RiderTurnCue cue, {HardwareTier tier = HardwareTier.rich}) {
    final List<HapticSegment> segs;
    final String desc;
    switch (cue) {
      case RiderTurnCue.left:
        desc = 'Turn Left';
        segs = const [
          HapticSegment(startMs: 0, durationMs: 65, amplitude: 185),
          HapticSegment(startMs: 140, durationMs: 240, amplitude: 255),
        ];
        break;
      case RiderTurnCue.right:
        desc = 'Turn Right';
        segs = const [
          HapticSegment(startMs: 0, durationMs: 240, amplitude: 255),
          HapticSegment(startMs: 320, durationMs: 65, amplitude: 185),
        ];
        break;
      case RiderTurnCue.straight:
        desc = 'Keep Straight';
        segs = const [
          HapticSegment(startMs: 0, durationMs: 140, amplitude: 215),
          HapticSegment(startMs: 140, durationMs: 100, amplitude: 140),
        ];
        break;
      case RiderTurnCue.uTurn:
        desc = 'U-Turn';
        segs = const [
          HapticSegment(startMs: 0, durationMs: 210, amplitude: 250),
          HapticSegment(startMs: 310, durationMs: 210, amplitude: 250),
        ];
        break;
      case RiderTurnCue.arrived:
        desc = 'Arrived';
        segs = const [
          HapticSegment(startMs: 0, durationMs: 90, amplitude: 150),
          HapticSegment(startMs: 150, durationMs: 110, amplitude: 210),
          HapticSegment(startMs: 320, durationMs: 220, amplitude: 255),
        ];
        break;
    }
    return HapticPattern(
      tier: tier,
      usage: 'alarm',
      segments: segs,
      baseUnitMsUsed: 70,
      humanDescription: desc,
    );
  }
}
