import 'spec.dart';

/// Pulse kind inside a glyph's rhythm signature.
/// S = short (1.0 × T), L = long (2.4 × T, or up to 3.1 × T when contrast-boosted).
enum PulseKind { short, long }

class GlyphDefinition {
  const GlyphDefinition({
    required this.token,
    required this.label,
    required this.description,
    required this.pulses,
    required this.baseIntensity,
    required this.richPrimitiveShort,
    required this.richPrimitiveLong,
  });

  final GlyphToken token;
  final String label;
  final String description;
  final List<PulseKind> pulses;
  final double baseIntensity; // 0.0..1.0 within user [floor, ceiling]
  final String richPrimitiveShort;
  final String richPrimitiveLong;

  String get rhythmCode => pulses.map((p) => p == PulseKind.short ? 'S' : 'L').join('-');
}

/// Formal HapticLang v1 vocabulary.
/// Design grounded in Tactons (Brewster & Brown): ≤4 orthogonal values per slot,
/// distinct pulse counts / long-short rhythms so Binary tier preserves 100% of meaning.
class HapticVocabulary {
  static const Map<GlyphToken, GlyphDefinition> glyphs = {
    // Slot 0: Urgency preamble (3 values: S, L, S-S-S)
    GlyphToken.urgLow: GlyphDefinition(
      token: GlyphToken.urgLow,
      label: 'Low Urgency',
      description: 'One gentle short tap',
      pulses: [PulseKind.short],
      baseIntensity: 0.25,
      richPrimitiveShort: 'tick',
      richPrimitiveLong: 'low_tick',
    ),
    GlyphToken.urgNormal: GlyphDefinition(
      token: GlyphToken.urgNormal,
      label: 'Normal Urgency',
      description: 'One steady long pulse',
      pulses: [PulseKind.long],
      baseIntensity: 0.65,
      richPrimitiveShort: 'click',
      richPrimitiveLong: 'click',
    ),
    GlyphToken.urgHigh: GlyphDefinition(
      token: GlyphToken.urgHigh,
      label: 'High Urgency',
      description: 'Three rapid sharp bursts',
      pulses: [PulseKind.short, PulseKind.short, PulseKind.short],
      baseIntensity: 1.0,
      richPrimitiveShort: 'quick_rise',
      richPrimitiveLong: 'thud',
    ),

    // Nav Slot 1: Direction (4 values: L, S-L, L-S, L-L)
    GlyphToken.dirAhead: GlyphDefinition(
      token: GlyphToken.dirAhead,
      label: 'Ahead',
      description: 'One firm forward pulse (Long)',
      pulses: [PulseKind.long],
      baseIntensity: 0.75,
      richPrimitiveShort: 'click',
      richPrimitiveLong: 'click',
    ),
    GlyphToken.dirLeft: GlyphDefinition(
      token: GlyphToken.dirLeft,
      label: 'Left',
      description: 'Short tap then long sweep (Short-Long)',
      pulses: [PulseKind.short, PulseKind.long],
      baseIntensity: 0.75,
      richPrimitiveShort: 'tick',
      richPrimitiveLong: 'click',
    ),
    GlyphToken.dirRight: GlyphDefinition(
      token: GlyphToken.dirRight,
      label: 'Right',
      description: 'Long sweep then short tap (Long-Short)',
      pulses: [PulseKind.long, PulseKind.short],
      baseIntensity: 0.75,
      richPrimitiveShort: 'tick',
      richPrimitiveLong: 'click',
    ),
    GlyphToken.dirBehind: GlyphDefinition(
      token: GlyphToken.dirBehind,
      label: 'Behind',
      description: 'Two heavy pulses (Long-Long)',
      pulses: [PulseKind.long, PulseKind.long],
      baseIntensity: 0.85,
      richPrimitiveShort: 'thud',
      richPrimitiveLong: 'thud',
    ),

    // Nav Slot 2: Distance band (3 values: S, S-S, S-S-S)
    GlyphToken.distNear: GlyphDefinition(
      token: GlyphToken.distNear,
      label: 'Near (<20m)',
      description: 'One short pulse',
      pulses: [PulseKind.short],
      baseIntensity: 0.85,
      richPrimitiveShort: 'click',
      richPrimitiveLong: 'click',
    ),
    GlyphToken.distMid: GlyphDefinition(
      token: GlyphToken.distMid,
      label: 'Medium (20–100m)',
      description: 'Two short pulses',
      pulses: [PulseKind.short, PulseKind.short],
      baseIntensity: 0.65,
      richPrimitiveShort: 'tick',
      richPrimitiveLong: 'click',
    ),
    GlyphToken.distFar: GlyphDefinition(
      token: GlyphToken.distFar,
      label: 'Far (>100m)',
      description: 'Three short pulses',
      pulses: [PulseKind.short, PulseKind.short, PulseKind.short],
      baseIntensity: 0.45,
      richPrimitiveShort: 'tick',
      richPrimitiveLong: 'tick',
    ),

    // Nav Slot 3: Confirmation / Arrival terminator (2 values: S, S-L)
    GlyphToken.navConfirmNo: GlyphDefinition(
      token: GlyphToken.navConfirmNo,
      label: 'In Progress',
      description: 'Single short end marker',
      pulses: [PulseKind.short],
      baseIntensity: 0.45,
      richPrimitiveShort: 'tick',
      richPrimitiveLong: 'tick',
    ),
    GlyphToken.navConfirmYes: GlyphDefinition(
      token: GlyphToken.navConfirmYes,
      label: 'Arrived / Confirmed',
      description: 'Rising short-long confirmation',
      pulses: [PulseKind.short, PulseKind.long],
      baseIntensity: 0.95,
      richPrimitiveShort: 'click',
      richPrimitiveLong: 'quick_rise',
    ),

    // Notify Slot 1: Event type (4 values: S-S, L-L, S-L, L-S)
    GlyphToken.evMessage: GlyphDefinition(
      token: GlyphToken.evMessage,
      label: 'Message',
      description: 'Two crisp taps (Short-Short)',
      pulses: [PulseKind.short, PulseKind.short],
      baseIntensity: 0.70,
      richPrimitiveShort: 'click',
      richPrimitiveLong: 'click',
    ),
    GlyphToken.evCall: GlyphDefinition(
      token: GlyphToken.evCall,
      label: 'Call',
      description: 'Two strong rings (Long-Long)',
      pulses: [PulseKind.long, PulseKind.long],
      baseIntensity: 0.95,
      richPrimitiveShort: 'thud',
      richPrimitiveLong: 'thud',
    ),
    GlyphToken.evCalendar: GlyphDefinition(
      token: GlyphToken.evCalendar,
      label: 'Calendar / Reminder',
      description: 'Short-Long chime feel',
      pulses: [PulseKind.short, PulseKind.long],
      baseIntensity: 0.70,
      richPrimitiveShort: 'tick',
      richPrimitiveLong: 'quick_rise',
    ),
    GlyphToken.evAlert: GlyphDefinition(
      token: GlyphToken.evAlert,
      label: 'System / Alert',
      description: 'Long-Short warning feel',
      pulses: [PulseKind.long, PulseKind.short],
      baseIntensity: 0.90,
      richPrimitiveShort: 'click',
      richPrimitiveLong: 'thud',
    ),

    // Notify Slot 2: Sender tier (3 values: L-S, L, S)
    GlyphToken.senderFav: GlyphDefinition(
      token: GlyphToken.senderFav,
      label: 'Favourite Sender',
      description: 'Prominent Long-Short signature',
      pulses: [PulseKind.long, PulseKind.short],
      baseIntensity: 0.95,
      richPrimitiveShort: 'click',
      richPrimitiveLong: 'quick_rise',
    ),
    GlyphToken.senderKnown: GlyphDefinition(
      token: GlyphToken.senderKnown,
      label: 'Known App / Contact',
      description: 'Single steady Long pulse',
      pulses: [PulseKind.long],
      baseIntensity: 0.65,
      richPrimitiveShort: 'click',
      richPrimitiveLong: 'click',
    ),
    GlyphToken.senderOther: GlyphDefinition(
      token: GlyphToken.senderOther,
      label: 'Other / General',
      description: 'Single light Short tap',
      pulses: [PulseKind.short],
      baseIntensity: 0.40,
      richPrimitiveShort: 'tick',
      richPrimitiveLong: 'tick',
    ),

    // Standalone Confirmation Slot 1 (2 values: S-L, L-S)
    GlyphToken.confirmPositive: GlyphDefinition(
      token: GlyphToken.confirmPositive,
      label: 'Positive Confirmation',
      description: 'Rising Short-Long tap',
      pulses: [PulseKind.short, PulseKind.long],
      baseIntensity: 0.85,
      richPrimitiveShort: 'tick',
      richPrimitiveLong: 'quick_rise',
    ),
    GlyphToken.confirmNegative: GlyphDefinition(
      token: GlyphToken.confirmNegative,
      label: 'Negative / Error',
      description: 'Falling Long-Short thud',
      pulses: [PulseKind.long, PulseKind.short],
      baseIntensity: 0.85,
      richPrimitiveShort: 'tick',
      richPrimitiveLong: 'thud',
    ),
  };

  static GlyphDefinition of(GlyphToken token) => glyphs[token]!;
}
