import 'spec.dart';

/// Bidirectional symbolic codec: SemanticMessage <-> `List<GlyphToken>`.
/// This represents Decoding Level A (Symbolic Decoding).
class HapticSymbolicCodec {
  const HapticSymbolicCodec();

  List<GlyphToken> encode(SemanticMessage message) {
    final validation = message.validate();
    if (!validation.isValid) {
      throw ArgumentError('Invalid HapticLang message: ${validation.errors.join(', ')}');
    }

    final urg = switch (message.urgency) {
      Urgency.low => GlyphToken.urgLow,
      Urgency.normal => GlyphToken.urgNormal,
      Urgency.high => GlyphToken.urgHigh,
    };

    return switch (message) {
      NavigationMessage m => [
          urg,
          switch (m.direction) {
            Direction.ahead => GlyphToken.dirAhead,
            Direction.left => GlyphToken.dirLeft,
            Direction.right => GlyphToken.dirRight,
            Direction.behind => GlyphToken.dirBehind,
          },
          switch (m.distance) {
            DistanceBand.near => GlyphToken.distNear,
            DistanceBand.mid => GlyphToken.distMid,
            DistanceBand.far => GlyphToken.distFar,
          },
          m.confirm ? GlyphToken.navConfirmYes : GlyphToken.navConfirmNo,
        ],
      NotificationMessage m => [
          urg,
          switch (m.eventType) {
            NotifyEventType.message => GlyphToken.evMessage,
            NotifyEventType.call => GlyphToken.evCall,
            NotifyEventType.calendar => GlyphToken.evCalendar,
            NotifyEventType.alert => GlyphToken.evAlert,
          },
          switch (m.senderTier) {
            SenderTier.favourite => GlyphToken.senderFav,
            SenderTier.known => GlyphToken.senderKnown,
            SenderTier.other => GlyphToken.senderOther,
          },
        ],
      ConfirmationMessage m => [
          urg,
          m.positive ? GlyphToken.confirmPositive : GlyphToken.confirmNegative,
        ],
    };
  }

  /// Symbolic decoding (Level A): inverts [encode].
  SemanticMessage decode(List<GlyphToken> glyphs) {
    if (glyphs.length < 2 || glyphs.length > 4) {
      throw FormatException('Invalid glyph sequence length: ${glyphs.length}');
    }

    final urgency = switch (glyphs[0]) {
      GlyphToken.urgLow => Urgency.low,
      GlyphToken.urgNormal => Urgency.normal,
      GlyphToken.urgHigh => Urgency.high,
      _ => throw FormatException('Invalid urgency preamble glyph: ${glyphs[0]}'),
    };

    if (glyphs.length == 2) {
      final positive = switch (glyphs[1]) {
        GlyphToken.confirmPositive => true,
        GlyphToken.confirmNegative => false,
        _ => throw FormatException('Invalid confirmation glyph: ${glyphs[1]}'),
      };
      return ConfirmationMessage(positive: positive, urgency: urgency);
    }

    if (glyphs.length == 3) {
      final eventType = switch (glyphs[1]) {
        GlyphToken.evMessage => NotifyEventType.message,
        GlyphToken.evCall => NotifyEventType.call,
        GlyphToken.evCalendar => NotifyEventType.calendar,
        GlyphToken.evAlert => NotifyEventType.alert,
        _ => throw FormatException('Invalid event glyph: ${glyphs[1]}'),
      };
      final senderTier = switch (glyphs[2]) {
        GlyphToken.senderFav => SenderTier.favourite,
        GlyphToken.senderKnown => SenderTier.known,
        GlyphToken.senderOther => SenderTier.other,
        _ => throw FormatException('Invalid sender glyph: ${glyphs[2]}'),
      };
      return NotificationMessage(
        eventType: eventType,
        senderTier: senderTier,
        urgency: urgency,
      );
    }

    // length == 4 => NavigationMessage
    final direction = switch (glyphs[1]) {
      GlyphToken.dirAhead => Direction.ahead,
      GlyphToken.dirLeft => Direction.left,
      GlyphToken.dirRight => Direction.right,
      GlyphToken.dirBehind => Direction.behind,
      _ => throw FormatException('Invalid direction glyph: ${glyphs[1]}'),
    };
    final distance = switch (glyphs[2]) {
      GlyphToken.distNear => DistanceBand.near,
      GlyphToken.distMid => DistanceBand.mid,
      GlyphToken.distFar => DistanceBand.far,
      _ => throw FormatException('Invalid distance glyph: ${glyphs[2]}'),
    };
    final confirm = switch (glyphs[3]) {
      GlyphToken.navConfirmYes => true,
      GlyphToken.navConfirmNo => false,
      _ => throw FormatException('Invalid nav confirm glyph: ${glyphs[3]}'),
    };

    return NavigationMessage(
      direction: direction,
      distance: distance,
      urgency: urgency,
      confirm: confirm,
    );
  }
}
