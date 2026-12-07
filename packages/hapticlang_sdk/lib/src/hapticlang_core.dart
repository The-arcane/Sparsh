import 'dart:convert';
import 'dart:math' as math;

const String kHapticLangSchemaVersion = '1.0';
const String kHapticLangIntentAction = 'com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC';
const String kHapticLangPlayedAction = 'com.sparsh.hapticlang.ACTION_PLAYED';
const int kDefaultBaseUnitMs = 70;
const int kMinBaseUnitMs = 45;
const int kMaxBaseUnitMs = 110;
const int kBinaryMinPulseMs = 60;

enum HardwareTier { rich, amplitude, binary, none }

enum MessageCategory { navigation, notification, confirmation }

enum Urgency { low, normal, high }

enum Direction { ahead, left, right, behind }

enum DistanceBand { near, mid, far }

enum NotifyEventType { message, call, calendar, alert }

enum SenderTier { favourite, known, other }

enum EnvironmentContext { quiet, pocket, walking, noisy }

enum PulseKind { short, long }

enum GlyphToken {
  urgLow,
  urgNormal,
  urgHigh,
  dirAhead,
  dirLeft,
  dirRight,
  dirBehind,
  distNear,
  distMid,
  distFar,
  navConfirmNo,
  navConfirmYes,
  evMessage,
  evCall,
  evCalendar,
  evAlert,
  senderFav,
  senderKnown,
  senderOther,
  confirmPositive,
  confirmNegative,
}

class GlyphDef {
  const GlyphDef({
    required this.token,
    required this.label,
    required this.pulses,
    required this.baseIntensity,
    required this.shortPrimitive,
    required this.longPrimitive,
  });

  final GlyphToken token;
  final String label;
  final List<PulseKind> pulses;
  final double baseIntensity;
  final String shortPrimitive;
  final String longPrimitive;

  String get rhythmCode => pulses.map((p) => p == PulseKind.short ? 'S' : 'L').join('-');
}

class HapticVocabulary {
  static const Map<GlyphToken, GlyphDef> defs = {
    GlyphToken.urgLow: GlyphDef(
      token: GlyphToken.urgLow,
      label: 'Low Urgency',
      pulses: [PulseKind.short],
      baseIntensity: 0.45,
      shortPrimitive: 'low_tick',
      longPrimitive: 'low_tick',
    ),
    GlyphToken.urgNormal: GlyphDef(
      token: GlyphToken.urgNormal,
      label: 'Normal Urgency',
      pulses: [PulseKind.long],
      baseIntensity: 0.72,
      shortPrimitive: 'click',
      longPrimitive: 'thud',
    ),
    GlyphToken.urgHigh: GlyphDef(
      token: GlyphToken.urgHigh,
      label: 'High Urgency',
      pulses: [PulseKind.short, PulseKind.short, PulseKind.short],
      baseIntensity: 1.0,
      shortPrimitive: 'click',
      longPrimitive: 'quick_rise',
    ),
    GlyphToken.dirAhead: GlyphDef(
      token: GlyphToken.dirAhead,
      label: 'Ahead',
      pulses: [PulseKind.long],
      baseIntensity: 0.78,
      shortPrimitive: 'click',
      longPrimitive: 'quick_rise',
    ),
    GlyphToken.dirLeft: GlyphDef(
      token: GlyphToken.dirLeft,
      label: 'Left',
      pulses: [PulseKind.short, PulseKind.long],
      baseIntensity: 0.85,
      shortPrimitive: 'tick',
      longPrimitive: 'thud',
    ),
    GlyphToken.dirRight: GlyphDef(
      token: GlyphToken.dirRight,
      label: 'Right',
      pulses: [PulseKind.long, PulseKind.short],
      baseIntensity: 0.85,
      shortPrimitive: 'tick',
      longPrimitive: 'thud',
    ),
    GlyphToken.dirBehind: GlyphDef(
      token: GlyphToken.dirBehind,
      label: 'U-Turn / Behind',
      pulses: [PulseKind.long, PulseKind.long],
      baseIntensity: 0.92,
      shortPrimitive: 'thud',
      longPrimitive: 'thud',
    ),
    GlyphToken.distNear: GlyphDef(
      token: GlyphToken.distNear,
      label: 'Near (<20m)',
      pulses: [PulseKind.short],
      baseIntensity: 0.95,
      shortPrimitive: 'click',
      longPrimitive: 'click',
    ),
    GlyphToken.distMid: GlyphDef(
      token: GlyphToken.distMid,
      label: 'Mid (20-100m)',
      pulses: [PulseKind.short, PulseKind.short],
      baseIntensity: 0.72,
      shortPrimitive: 'tick',
      longPrimitive: 'tick',
    ),
    GlyphToken.distFar: GlyphDef(
      token: GlyphToken.distFar,
      label: 'Far (>100m)',
      pulses: [PulseKind.short, PulseKind.short, PulseKind.short],
      baseIntensity: 0.55,
      shortPrimitive: 'low_tick',
      longPrimitive: 'low_tick',
    ),
    GlyphToken.navConfirmNo: GlyphDef(
      token: GlyphToken.navConfirmNo,
      label: 'In Progress',
      pulses: [PulseKind.short],
      baseIntensity: 0.50,
      shortPrimitive: 'low_tick',
      longPrimitive: 'low_tick',
    ),
    GlyphToken.navConfirmYes: GlyphDef(
      token: GlyphToken.navConfirmYes,
      label: 'Confirmed / Arrived',
      pulses: [PulseKind.short, PulseKind.long],
      baseIntensity: 0.92,
      shortPrimitive: 'tick',
      longPrimitive: 'quick_rise',
    ),
    GlyphToken.evMessage: GlyphDef(
      token: GlyphToken.evMessage,
      label: 'Message',
      pulses: [PulseKind.short, PulseKind.short],
      baseIntensity: 0.72,
      shortPrimitive: 'tick',
      longPrimitive: 'tick',
    ),
    GlyphToken.evCall: GlyphDef(
      token: GlyphToken.evCall,
      label: 'Call',
      pulses: [PulseKind.long, PulseKind.long],
      baseIntensity: 0.95,
      shortPrimitive: 'thud',
      longPrimitive: 'thud',
    ),
    GlyphToken.evCalendar: GlyphDef(
      token: GlyphToken.evCalendar,
      label: 'Calendar',
      pulses: [PulseKind.short, PulseKind.long],
      baseIntensity: 0.78,
      shortPrimitive: 'tick',
      longPrimitive: 'quick_rise',
    ),
    GlyphToken.evAlert: GlyphDef(
      token: GlyphToken.evAlert,
      label: 'Alert',
      pulses: [PulseKind.long, PulseKind.short],
      baseIntensity: 0.90,
      shortPrimitive: 'click',
      longPrimitive: 'thud',
    ),
    GlyphToken.senderFav: GlyphDef(
      token: GlyphToken.senderFav,
      label: 'Favourite',
      pulses: [PulseKind.long, PulseKind.short],
      baseIntensity: 0.92,
      shortPrimitive: 'click',
      longPrimitive: 'quick_rise',
    ),
    GlyphToken.senderKnown: GlyphDef(
      token: GlyphToken.senderKnown,
      label: 'Known',
      pulses: [PulseKind.long],
      baseIntensity: 0.72,
      shortPrimitive: 'click',
      longPrimitive: 'thud',
    ),
    GlyphToken.senderOther: GlyphDef(
      token: GlyphToken.senderOther,
      label: 'Other',
      pulses: [PulseKind.short],
      baseIntensity: 0.50,
      shortPrimitive: 'low_tick',
      longPrimitive: 'low_tick',
    ),
    GlyphToken.confirmPositive: GlyphDef(
      token: GlyphToken.confirmPositive,
      label: 'Confirm Positive',
      pulses: [PulseKind.short, PulseKind.long],
      baseIntensity: 0.85,
      shortPrimitive: 'tick',
      longPrimitive: 'quick_rise',
    ),
    GlyphToken.confirmNegative: GlyphDef(
      token: GlyphToken.confirmNegative,
      label: 'Confirm Negative',
      pulses: [PulseKind.long, PulseKind.short],
      baseIntensity: 0.88,
      shortPrimitive: 'click',
      longPrimitive: 'thud',
    ),
  };

  static GlyphDef of(GlyphToken token) => defs[token]!;
}

sealed class SemanticMessage {
  const SemanticMessage({required this.urgency});

  final Urgency urgency;
  MessageCategory get category;
  Map<String, dynamic> toJson();

  String toJsonString({bool pretty = false}) => pretty
      ? const JsonEncoder.withIndent('  ').convert(toJson())
      : jsonEncode(toJson());

  /// Builds an Android Intent payload map ready for `com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC`.
  Map<String, dynamic> toAndroidIntentPayload({
    String callerApp = 'external_client',
    EnvironmentContext? envOverride,
  }) =>
      {
        'action': kHapticLangIntentAction,
        'extra_json': toJsonString(),
        'caller_app': callerApp,
        if (envOverride != null) 'env': envOverride.name,
      };

  static SemanticMessage fromJson(Map<String, dynamic> json) {
    final version = json['schemaVersion'] as String?;
    if (version != kHapticLangSchemaVersion) {
      throw FormatException('Unsupported HapticLang schemaVersion: $version');
    }
    final catName = json['category'] as String?;
    final urgName = json['urgency'] as String?;
    final urgency = Urgency.values.byName(urgName ?? '');
    final fields = (json['fields'] as Map?)?.cast<String, dynamic>() ?? const {};

    switch (catName) {
      case 'navigation':
        return NavigationMessage(
          direction: Direction.values.byName(fields['direction'] as String),
          distance: DistanceBand.values.byName(fields['distanceBand'] as String),
          urgency: urgency,
          confirm: (fields['confirm'] as bool?) ?? false,
        );
      case 'notification':
        return NotificationMessage(
          eventType: NotifyEventType.values.byName(fields['eventType'] as String),
          senderTier: SenderTier.values.byName(fields['senderTier'] as String),
          urgency: urgency,
        );
      case 'confirmation':
        return ConfirmationMessage(
          positive: fields['positive'] as bool,
          urgency: urgency,
        );
      default:
        throw FormatException('Unknown HapticLang category: $catName');
    }
  }
}

class NavigationMessage extends SemanticMessage {
  const NavigationMessage({
    required this.direction,
    required this.distance,
    required super.urgency,
    this.confirm = false,
  });

  final Direction direction;
  final DistanceBand distance;
  final bool confirm;

  @override
  MessageCategory get category => MessageCategory.navigation;

  @override
  Map<String, dynamic> toJson() => {
        'schemaVersion': kHapticLangSchemaVersion,
        'category': 'navigation',
        'urgency': urgency.name,
        'fields': {
          'direction': direction.name,
          'distanceBand': distance.name,
          'confirm': confirm,
        },
      };

  @override
  bool operator ==(Object other) =>
      other is NavigationMessage &&
      other.direction == direction &&
      other.distance == distance &&
      other.urgency == urgency &&
      other.confirm == confirm;

  @override
  int get hashCode => Object.hash(direction, distance, urgency, confirm);
}

class NotificationMessage extends SemanticMessage {
  const NotificationMessage({
    required this.eventType,
    required this.senderTier,
    required super.urgency,
  });

  final NotifyEventType eventType;
  final SenderTier senderTier;

  @override
  MessageCategory get category => MessageCategory.notification;

  @override
  Map<String, dynamic> toJson() => {
        'schemaVersion': kHapticLangSchemaVersion,
        'category': 'notification',
        'urgency': urgency.name,
        'fields': {
          'eventType': eventType.name,
          'senderTier': senderTier.name,
        },
      };

  @override
  bool operator ==(Object other) =>
      other is NotificationMessage &&
      other.eventType == eventType &&
      other.senderTier == senderTier &&
      other.urgency == urgency;

  @override
  int get hashCode => Object.hash(eventType, senderTier, urgency);
}

class ConfirmationMessage extends SemanticMessage {
  const ConfirmationMessage({
    required this.positive,
    required super.urgency,
  });

  final bool positive;

  @override
  MessageCategory get category => MessageCategory.confirmation;

  @override
  Map<String, dynamic> toJson() => {
        'schemaVersion': kHapticLangSchemaVersion,
        'category': 'confirmation',
        'urgency': urgency.name,
        'fields': {
          'positive': positive,
        },
      };

  @override
  bool operator ==(Object other) =>
      other is ConfirmationMessage && other.positive == positive && other.urgency == urgency;

  @override
  int get hashCode => Object.hash(positive, urgency);
}

class HapticSegment {
  const HapticSegment({
    required this.startMs,
    required this.durationMs,
    required this.amplitude,
    this.primitive,
    this.primitiveScale = 0.8,
  });

  final int startMs;
  final int durationMs;
  final int amplitude;
  final String? primitive;
  final double primitiveScale;

  int get endMs => startMs + durationMs;

  Map<String, dynamic> toMap() => {
        'startMs': startMs,
        'durationMs': durationMs,
        'amplitude': amplitude,
        if (primitive != null) 'primitive': primitive,
        'primitiveScale': primitiveScale,
      };
}

class HapticPattern {
  const HapticPattern({
    required this.tier,
    required this.usage,
    required this.segments,
    required this.baseUnitMsUsed,
    required this.humanDescription,
  });

  final HardwareTier tier;
  final String usage;
  final List<HapticSegment> segments;
  final int baseUnitMsUsed;
  final String humanDescription;

  int get totalMs => segments.isEmpty ? 0 : segments.last.endMs;
}

class HapticLangCodec {
  const HapticLangCodec();

  List<GlyphToken> encode(SemanticMessage message) {
    final urg = switch (message.urgency) {
      Urgency.low => GlyphToken.urgLow,
      Urgency.normal => GlyphToken.urgNormal,
      Urgency.high => GlyphToken.urgHigh,
    };
    if (message is NavigationMessage) {
      return [
        urg,
        switch (message.direction) {
          Direction.ahead => GlyphToken.dirAhead,
          Direction.left => GlyphToken.dirLeft,
          Direction.right => GlyphToken.dirRight,
          Direction.behind => GlyphToken.dirBehind,
        },
        switch (message.distance) {
          DistanceBand.near => GlyphToken.distNear,
          DistanceBand.mid => GlyphToken.distMid,
          DistanceBand.far => GlyphToken.distFar,
        },
        message.confirm ? GlyphToken.navConfirmYes : GlyphToken.navConfirmNo,
      ];
    }
    if (message is NotificationMessage) {
      return [
        urg,
        switch (message.eventType) {
          NotifyEventType.message => GlyphToken.evMessage,
          NotifyEventType.call => GlyphToken.evCall,
          NotifyEventType.calendar => GlyphToken.evCalendar,
          NotifyEventType.alert => GlyphToken.evAlert,
        },
        switch (message.senderTier) {
          SenderTier.favourite => GlyphToken.senderFav,
          SenderTier.known => GlyphToken.senderKnown,
          SenderTier.other => GlyphToken.senderOther,
        },
      ];
    }
    final c = message as ConfirmationMessage;
    return [urg, c.positive ? GlyphToken.confirmPositive : GlyphToken.confirmNegative];
  }

  SemanticMessage decodeTokens(List<GlyphToken> tokens) {
    if (tokens.length < 2 || tokens.length > 4) {
      throw FormatException('Invalid token count: ${tokens.length}');
    }
    final urgency = switch (tokens[0]) {
      GlyphToken.urgLow => Urgency.low,
      GlyphToken.urgNormal => Urgency.normal,
      GlyphToken.urgHigh => Urgency.high,
      _ => throw FormatException('Invalid urgency token: ${tokens[0]}'),
    };
    if (tokens.length == 2) {
      return ConfirmationMessage(
        positive: tokens[1] == GlyphToken.confirmPositive,
        urgency: urgency,
      );
    }
    if (tokens.length == 3) {
      return NotificationMessage(
        eventType: switch (tokens[1]) {
          GlyphToken.evMessage => NotifyEventType.message,
          GlyphToken.evCall => NotifyEventType.call,
          GlyphToken.evCalendar => NotifyEventType.calendar,
          GlyphToken.evAlert => NotifyEventType.alert,
          _ => throw FormatException('Invalid event token: ${tokens[1]}'),
        },
        senderTier: switch (tokens[2]) {
          GlyphToken.senderFav => SenderTier.favourite,
          GlyphToken.senderKnown => SenderTier.known,
          GlyphToken.senderOther => SenderTier.other,
          _ => throw FormatException('Invalid sender token: ${tokens[2]}'),
        },
        urgency: urgency,
      );
    }
    return NavigationMessage(
      direction: switch (tokens[1]) {
        GlyphToken.dirAhead => Direction.ahead,
        GlyphToken.dirLeft => Direction.left,
        GlyphToken.dirRight => Direction.right,
        GlyphToken.dirBehind => Direction.behind,
        _ => throw FormatException('Invalid direction token: ${tokens[1]}'),
      },
      distance: switch (tokens[2]) {
        GlyphToken.distNear => DistanceBand.near,
        GlyphToken.distMid => DistanceBand.mid,
        GlyphToken.distFar => DistanceBand.far,
        _ => throw FormatException('Invalid distance token: ${tokens[2]}'),
      },
      urgency: urgency,
      confirm: tokens[3] == GlyphToken.navConfirmYes,
    );
  }
}

class HapticLangCompiler {
  const HapticLangCompiler({this.codec = const HapticLangCodec()});

  final HapticLangCodec codec;

  static (double tempoMult, double ampMult) envMultipliers(EnvironmentContext ctx) => switch (ctx) {
        EnvironmentContext.quiet => (1.0, 0.85),
        EnvironmentContext.pocket => (1.15, 1.20),
        EnvironmentContext.walking => (1.12, 1.15),
        EnvironmentContext.noisy => (1.08, 1.25),
      };

  HapticPattern compile({
    required SemanticMessage message,
    required HardwareTier tier,
    int baseUnitMs = kDefaultBaseUnitMs,
    EnvironmentContext context = EnvironmentContext.quiet,
    String usage = 'alarm',
  }) {
    final glyphs = codec.encode(message);
    final (tempoMult, ampMult) = envMultipliers(context);
    var effectiveT = (baseUnitMs * tempoMult).round();
    if (tier == HardwareTier.binary) {
      effectiveT = math.max(effectiveT, kBinaryMinPulseMs);
    }
    final interFieldGapMs = (effectiveT * 3.6).round();
    final intraGapMs = (effectiveT * 1.35).round();
    final segments = <HapticSegment>[];
    final desc = <String>[];
    var cursor = 0;

    for (var gi = 0; gi < glyphs.length; gi++) {
      final def = HapticVocabulary.of(glyphs[gi]);
      desc.add('${def.label} (${def.rhythmCode})');
      for (var pi = 0; pi < def.pulses.length; pi++) {
        final kind = def.pulses[pi];
        final shortMs = math.max(
          (effectiveT * 0.85).round(),
          tier == HardwareTier.binary ? kBinaryMinPulseMs : 45,
        );
        final durMs = kind == PulseKind.short ? shortMs : (effectiveT * 3.2).round();
        final norm = 0.25 + def.baseIntensity * 0.75;
        final rawAmp = ((norm * ampMult).clamp(0.15, 1.0) * 255).round().clamp(35, 255);
        final amp = tier == HardwareTier.binary ? 255 : rawAmp;
        segments.add(
          HapticSegment(
            startMs: cursor,
            durationMs: durMs,
            amplitude: amp,
            primitive: tier == HardwareTier.rich
                ? (kind == PulseKind.short ? def.shortPrimitive : def.longPrimitive)
                : null,
            primitiveScale: (amp / 255.0).clamp(0.2, 1.0),
          ),
        );
        cursor += durMs;
        if (pi < def.pulses.length - 1) cursor += intraGapMs;
      }
      if (gi < glyphs.length - 1) cursor += interFieldGapMs;
    }

    return HapticPattern(
      tier: tier,
      usage: usage,
      segments: segments,
      baseUnitMsUsed: effectiveT,
      humanDescription: desc.join(' · '),
    );
  }

  /// Level-B Compiled-Pattern Decoder (reconstructs semantics from raw timings only).
  SemanticMessage decodePattern(HapticPattern pattern) {
    if (pattern.segments.isEmpty) {
      throw const FormatException('Cannot decode empty pattern');
    }
    final sorted = List<HapticSegment>.from(pattern.segments)
      ..sort((a, b) => a.startMs.compareTo(b.startMs));
    final t = pattern.baseUnitMsUsed.toDouble();
    final slotGapThreshold = t * 2.5;
    final longThreshold = t * 1.9;

    final groups = <List<PulseKind>>[];
    var cur = <PulseKind>[];
    for (var i = 0; i < sorted.length; i++) {
      if (i > 0 && (sorted[i].startMs - sorted[i - 1].endMs) >= slotGapThreshold) {
        groups.add(cur);
        cur = <PulseKind>[];
      }
      cur.add(sorted[i].durationMs >= longThreshold ? PulseKind.long : PulseKind.short);
    }
    if (cur.isNotEmpty) groups.add(cur);

    GlyphToken match(List<PulseKind> obs, List<GlyphToken> cands) {
      for (final c in cands) {
        final exp = HapticVocabulary.of(c).pulses;
        if (exp.length == obs.length &&
            Iterable<int>.generate(exp.length).every((i) => exp[i] == obs[i])) {
          return c;
        }
      }
      throw FormatException('Unrecognized pulse signature: $obs');
    }

    final tokens = <GlyphToken>[
      match(groups[0], const [GlyphToken.urgLow, GlyphToken.urgNormal, GlyphToken.urgHigh]),
    ];
    if (groups.length == 2) {
      tokens.add(match(groups[1], const [GlyphToken.confirmPositive, GlyphToken.confirmNegative]));
    } else if (groups.length == 3) {
      tokens.add(match(groups[1], const [
        GlyphToken.evMessage,
        GlyphToken.evCall,
        GlyphToken.evCalendar,
        GlyphToken.evAlert,
      ]));
      tokens.add(match(groups[2], const [
        GlyphToken.senderFav,
        GlyphToken.senderKnown,
        GlyphToken.senderOther,
      ]));
    } else if (groups.length == 4) {
      tokens.add(match(groups[1], const [
        GlyphToken.dirAhead,
        GlyphToken.dirLeft,
        GlyphToken.dirRight,
        GlyphToken.dirBehind,
      ]));
      tokens.add(match(groups[2], const [
        GlyphToken.distNear,
        GlyphToken.distMid,
        GlyphToken.distFar,
      ]));
      tokens.add(match(groups[3], const [
        GlyphToken.navConfirmNo,
        GlyphToken.navConfirmYes,
      ]));
    } else {
      throw FormatException('Unexpected slot count: ${groups.length}');
    }
    return codec.decodeTokens(tokens);
  }
}
