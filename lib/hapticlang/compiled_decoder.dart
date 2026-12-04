import 'codec.dart';
import 'spec.dart';
import 'vocabulary.dart';

/// Decoding Level B (Compiled-Pattern Decoding):
/// Reconstructs a [SemanticMessage] strictly from raw compiled timing segments
/// (startMs, durationMs) WITHOUT reading any symbolic or glyph metadata.
class CompiledPatternDecoder {
  const CompiledPatternDecoder({this.codec = const HapticSymbolicCodec()});

  final HapticSymbolicCodec codec;

  SemanticMessage decode(HapticPattern pattern) {
    if (pattern.segments.isEmpty) {
      throw const FormatException('Cannot decode an empty HapticPattern');
    }

    final sorted = List<HapticSegment>.from(pattern.segments)
      ..sort((a, b) => a.startMs.compareTo(b.startMs));

    final t = pattern.baseUnitMsUsed > 0
        ? pattern.baseUnitMsUsed.toDouble()
        : sorted.map((s) => s.durationMs).reduce((a, b) => a < b ? a : b).toDouble();

    final interFieldGapThreshold = t * 2.5;
    final longPulseThreshold = t * 1.9;

    // 1. Segment raw pulses into slot groups based on silent gaps
    final slotGroups = <List<PulseKind>>[];
    var currentSlot = <PulseKind>[];

    for (var i = 0; i < sorted.length; i++) {
      final seg = sorted[i];
      if (i > 0) {
        final gapMs = seg.startMs - sorted[i - 1].endMs;
        if (gapMs >= interFieldGapThreshold) {
          slotGroups.add(currentSlot);
          currentSlot = <PulseKind>[];
        }
      }
      final kind = seg.durationMs >= longPulseThreshold
          ? PulseKind.long
          : PulseKind.short;
      currentSlot.add(kind);
    }
    if (currentSlot.isNotEmpty) {
      slotGroups.add(currentSlot);
    }

    // 2. Map slot pulse signatures back to GlyphTokens using slot grammar
    final tokens = <GlyphToken>[];
    if (slotGroups.length < 2 || slotGroups.length > 4) {
      throw FormatException('Unexpected slot count in compiled pattern: ${slotGroups.length}');
    }

    // Slot 0: Urgency
    tokens.add(_matchSlot(slotGroups[0], const [
      GlyphToken.urgLow,
      GlyphToken.urgNormal,
      GlyphToken.urgHigh,
    ]));

    if (slotGroups.length == 2) {
      tokens.add(_matchSlot(slotGroups[1], const [
        GlyphToken.confirmPositive,
        GlyphToken.confirmNegative,
      ]));
    } else if (slotGroups.length == 3) {
      tokens.add(_matchSlot(slotGroups[1], const [
        GlyphToken.evMessage,
        GlyphToken.evCall,
        GlyphToken.evCalendar,
        GlyphToken.evAlert,
      ]));
      tokens.add(_matchSlot(slotGroups[2], const [
        GlyphToken.senderFav,
        GlyphToken.senderKnown,
        GlyphToken.senderOther,
      ]));
    } else {
      // length == 4 => Navigation
      tokens.add(_matchSlot(slotGroups[1], const [
        GlyphToken.dirAhead,
        GlyphToken.dirLeft,
        GlyphToken.dirRight,
        GlyphToken.dirBehind,
      ]));
      tokens.add(_matchSlot(slotGroups[2], const [
        GlyphToken.distNear,
        GlyphToken.distMid,
        GlyphToken.distFar,
      ]));
      tokens.add(_matchSlot(slotGroups[3], const [
        GlyphToken.navConfirmNo,
        GlyphToken.navConfirmYes,
      ]));
    }

    return codec.decode(tokens);
  }

  GlyphToken _matchSlot(List<PulseKind> observed, List<GlyphToken> candidates) {
    for (final token in candidates) {
      final expected = HapticVocabulary.of(token).pulses;
      if (_pulseListEquals(observed, expected)) {
        return token;
      }
    }
    final sig = observed.map((p) => p == PulseKind.short ? 'S' : 'L').join('-');
    throw FormatException('Unrecognised compiled pulse signature "$sig" for candidates $candidates');
  }

  bool _pulseListEquals(List<PulseKind> a, List<PulseKind> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
