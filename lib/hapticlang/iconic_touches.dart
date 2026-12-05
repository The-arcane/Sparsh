import 'dart:math' as math;

import 'spec.dart';

/// Iconic Touch Ringtone IDs — HapticLang v1.1 "Iconic Dialect".
/// Each touch uses a distinct amplitude envelope & temporal rhythm so normal humans
/// recognise apps by feel in under a minute (zero Morse-code memorisation).
enum IconicTouchId {
  ringRing,
  bubblePop,
  envelopeWave,
  heartbeat,
  chaChing,
  doorbell,
  tickTock,
  arrow,
  knock,
  hug,
  whisper,
  sos,
}

enum AlertImportance {
  important,
  normal,
  ignore,
}

class IconicTouchSpec {
  const IconicTouchSpec({
    required this.id,
    required this.name,
    required this.emoji,
    required this.feelLine,
    required this.usedByHint,
    required this.accentHex,
    required this.pulses,
  });

  final IconicTouchId id;
  final String name;
  final String emoji;
  final String feelLine;
  final String usedByHint;
  final int accentHex;

  /// Raw canonical pulses: (startMs, durationMs, amplitude 1..255).
  final List<(int, int, int)> pulses;
}

/// Complete library of 12 distinct real-world iconic touches.
const List<IconicTouchSpec> kIconicTouches = [
  IconicTouchSpec(
    id: IconicTouchId.ringRing,
    name: 'Ring-Ring',
    emoji: '📞',
    feelLine: 'Two long phone rings, repeated',
    usedByHint: 'Phone calls & WhatsApp calls',
    accentHex: 0xFF34D399,
    pulses: [
      (0, 260, 245),
      (340, 260, 245),
      (760, 260, 255),
      (1100, 260, 255),
    ],
  ),
  IconicTouchSpec(
    id: IconicTouchId.bubblePop,
    name: 'Bubble Pop',
    emoji: '💬',
    feelLine: 'Two quick, bouncy chat pops',
    usedByHint: 'WhatsApp, Telegram & Messages',
    accentHex: 0xFF25D366,
    pulses: [
      (0, 55, 175),
      (115, 75, 225),
    ],
  ),
  IconicTouchSpec(
    id: IconicTouchId.envelopeWave,
    name: 'Envelope Wave',
    emoji: '✉️',
    feelLine: 'Slow gentle swell, then soft fade',
    usedByHint: 'Gmail & Outlook',
    accentHex: 0xFFEA4335,
    pulses: [
      (0, 120, 95),
      (120, 160, 180),
      (280, 170, 235),
      (450, 140, 130),
    ],
  ),
  IconicTouchSpec(
    id: IconicTouchId.heartbeat,
    name: 'Heartbeat',
    emoji: '❤️',
    feelLine: 'Warm lub-dub, pause, lub-dub',
    usedByHint: 'Instagram & Snapchat',
    accentHex: 0xFFE1306C,
    pulses: [
      (0, 85, 235),
      (145, 65, 155),
      (460, 85, 240),
      (605, 65, 155),
    ],
  ),
  IconicTouchSpec(
    id: IconicTouchId.chaChing,
    name: 'Cha-Ching',
    emoji: '💰',
    feelLine: 'Three bright rising coin taps',
    usedByHint: 'PhonePe, GPay, Paytm & Bank OTPs',
    accentHex: 0xFF8B5CF6,
    pulses: [
      (0, 50, 130),
      (110, 55, 195),
      (225, 130, 255),
    ],
  ),
  IconicTouchSpec(
    id: IconicTouchId.doorbell,
    name: 'Doorbell',
    emoji: '🔔',
    feelLine: 'Strong ding, then soft lingering dong',
    usedByHint: 'Swiggy, Zomato, Amazon & Blinkit',
    accentHex: 0xFFFB923C,
    pulses: [
      (0, 140, 250),
      (250, 320, 145),
    ],
  ),
  IconicTouchSpec(
    id: IconicTouchId.tickTock,
    name: 'Tick-Tock',
    emoji: '⏰',
    feelLine: 'Four steady, crisp clock ticks',
    usedByHint: 'Calendar, Clock & Reminders',
    accentHex: 0xFF38BDF8,
    pulses: [
      (0, 45, 175),
      (165, 45, 135),
      (330, 45, 175),
      (495, 45, 135),
    ],
  ),
  IconicTouchSpec(
    id: IconicTouchId.arrow,
    name: 'Arrow',
    emoji: '🧭',
    feelLine: 'Two light taps into a forward swoosh',
    usedByHint: 'Maps, Uber, Ola & Rapido',
    accentHex: 0xFF2DD4BF,
    pulses: [
      (0, 45, 150),
      (105, 45, 180),
      (220, 240, 245),
    ],
  ),
  IconicTouchSpec(
    id: IconicTouchId.knock,
    name: 'Knock',
    emoji: '💼',
    feelLine: 'Two firm, crisp door knocks',
    usedByHint: 'Slack, Teams & LinkedIn',
    accentHex: 0xFF60A5FA,
    pulses: [
      (0, 100, 240),
      (220, 100, 240),
    ],
  ),
  IconicTouchSpec(
    id: IconicTouchId.hug,
    name: 'Hug',
    emoji: '🤗',
    feelLine: 'Long, warm, rising squeeze',
    usedByHint: 'Your VIP people (Mom, Dad, close friends)',
    accentHex: 0xFFF59E0B,
    pulses: [
      (0, 150, 120),
      (150, 210, 195),
      (360, 260, 255),
      (620, 170, 150),
    ],
  ),
  IconicTouchSpec(
    id: IconicTouchId.whisper,
    name: 'Whisper',
    emoji: '✨',
    feelLine: 'One gentle, unhurried tap',
    usedByHint: 'Other everyday apps',
    accentHex: 0xFF94A3B8,
    pulses: [
      (0, 80, 125),
    ],
  ),
  IconicTouchSpec(
    id: IconicTouchId.sos,
    name: 'SOS Alarm',
    emoji: '🚨',
    feelLine: 'Three urgent long pulses — look right away',
    usedByHint: 'Smoke / fire alarms & sirens',
    accentHex: 0xFFF43F5E,
    pulses: [
      (0, 220, 255),
      (310, 220, 255),
      (620, 340, 255),
    ],
  ),
];

/// Consumer-visible touches (excludes emergency SOS from everyday app picker).
List<IconicTouchSpec> get kSelectableIconicTouches =>
    kIconicTouches.where((t) => t.id != IconicTouchId.sos).toList();

IconicTouchSpec iconicTouchById(IconicTouchId id) =>
    kIconicTouches.firstWhere((t) => t.id == id, orElse: () => kIconicTouches.last);

IconicTouchId iconicTouchFromName(String? name) {
  if (name == null) return IconicTouchId.whisper;
  for (final id in IconicTouchId.values) {
    if (id.name == name) return id;
  }
  return IconicTouchId.whisper;
}

/// Compiles an Iconic Touch Ringtone + optional Importance header into a hardware-ready
/// [HapticPattern] that plays identically across Rich, Amplitude, and Binary tiers.
class IconicTouchCompiler {
  const IconicTouchCompiler();

  HapticPattern compile({
    required IconicTouchId touch,
    AlertImportance importance = AlertImportance.normal,
    HardwareTier tier = HardwareTier.rich,
    double strengthScale = 1.0, // 0.55 (softer) .. 1.25 (stronger)
    String usage = 'notification',
  }) {
    if (importance == AlertImportance.ignore) {
      return HapticPattern(
        tier: tier,
        usage: usage,
        segments: const [],
        baseUnitMsUsed: 70,
        humanDescription: 'Silenced',
      );
    }

    final spec = iconicTouchById(touch);
    final segments = <HapticSegment>[];
    var offsetMs = 0;

    // Importance header: 3 fast attention knocks before the app's touch
    if (importance == AlertImportance.important && touch != IconicTouchId.sos) {
      const knocks = [(0, 60, 255), (125, 60, 255), (250, 60, 255)];
      for (final (s, d, a) in knocks) {
        segments.add(
          HapticSegment(
            startMs: s,
            durationMs: _clampDuration(d, tier),
            amplitude: _scaleAmp(a, strengthScale, boostImportant: true, tier: tier),
          ),
        );
      }
      offsetMs = 490; // crisp 180ms breath before app signature
    }

    // Scale both duration & amplitude dramatically across Whisper Soft / Balanced / Pocket Strong
    // so the difference is physically unmistakable on real LRA motors (e.g. OnePlus 10R).
    final durFactor = strengthScale <= 0.7
        ? 0.65
        : (strengthScale >= 1.1 ? 1.42 : 1.0);

    for (final (s, d, a) in spec.pulses) {
      final scaledStart = (s * durFactor).round();
      final scaledDur = _clampDuration((d * durFactor).round(), tier);
      segments.add(
        HapticSegment(
          startMs: offsetMs + scaledStart,
          durationMs: scaledDur,
          amplitude: _scaleAmp(
            a,
            strengthScale,
            boostImportant: importance == AlertImportance.important,
            tier: tier,
          ),
        ),
      );
    }

    final effectiveUsage =
        (importance == AlertImportance.important || touch == IconicTouchId.sos)
            ? 'alarm'
            : usage;

    return HapticPattern(
      tier: tier,
      usage: effectiveUsage,
      segments: segments,
      baseUnitMsUsed: 70,
      humanDescription: importance == AlertImportance.important
          ? 'Important · ${spec.name}'
          : spec.name,
    );
  }

  /// Crisp rising double-tap confirmation when a gesture reply is sent.
  HapticPattern compileSentConfirmation({HardwareTier tier = HardwareTier.rich}) {
    return HapticPattern(
      tier: tier,
      usage: 'notification',
      segments: [
        HapticSegment(startMs: 0, durationMs: _clampDuration(55, tier), amplitude: 170),
        HapticSegment(startMs: 115, durationMs: _clampDuration(110, tier), amplitude: 250),
      ],
      baseUnitMsUsed: 70,
      humanDescription: 'Reply sent',
    );
  }

  int _clampDuration(int ms, HardwareTier tier) =>
      tier == HardwareTier.binary ? math.max(60, ms) : math.max(24, ms);

  int _scaleAmp(
    int raw,
    double scale, {
    required bool boostImportant,
    required HardwareTier tier,
  }) {
    if (tier == HardwareTier.binary) return 255;
    if (boostImportant) {
      return (raw * 1.15).round().clamp(210, 255);
    }
    if (scale <= 0.7) {
      // Whisper Soft: genuinely feather-light on 150 Hz LRA
      return (raw * 0.28).round().clamp(22, 74);
    }
    if (scale >= 1.1) {
      // Pocket Strong: punchy, felt through jeans
      return (raw * 1.18).round().clamp(225, 255);
    }
    // Balanced: crisp everyday feel
    return (raw * 0.72).round().clamp(85, 185);
  }
}

/// Formal template decoder for the HapticLang v1.1 Iconic Dialect.
/// Reconstructs which [IconicTouchId] was rendered strictly from raw timing/amplitude
/// segments (proving formal distinctness & decodability across the touch library).
class IconicTouchDecoder {
  const IconicTouchDecoder();

  static const int _bins = 32;

  IconicTouchId decode(List<HapticSegment> segments) {
    if (segments.isEmpty) return IconicTouchId.whisper;

    // Strip the 3-fast-knock importance header if present
    final body = _stripImportanceHeader(segments);
    final queryVec = _envelopeVector(body);

    IconicTouchId bestId = IconicTouchId.whisper;
    double bestDist = double.infinity;

    for (final spec in kIconicTouches) {
      final refSegs = [
        for (final (s, d, a) in spec.pulses)
          HapticSegment(startMs: s, durationMs: d, amplitude: a),
      ];
      final dist = distanceBetween(queryVec, _envelopeVector(refSegs), body, refSegs);
      if (dist < bestDist) {
        bestDist = dist;
        bestId = spec.id;
      }
    }
    return bestId;
  }

  /// Computes normalized perceptual distance between two iconic touches (0 = identical, >0.25 = distinct).
  double pairwiseDistance(IconicTouchSpec a, IconicTouchSpec b) {
    final segA = [for (final (s, d, amp) in a.pulses) HapticSegment(startMs: s, durationMs: d, amplitude: amp)];
    final segB = [for (final (s, d, amp) in b.pulses) HapticSegment(startMs: s, durationMs: d, amplitude: amp)];
    return distanceBetween(_envelopeVector(segA), _envelopeVector(segB), segA, segB);
  }

  List<HapticSegment> _stripImportanceHeader(List<HapticSegment> segs) {
    if (segs.length >= 4) {
      final first3Short = segs[0].durationMs <= 75 &&
          segs[1].durationMs <= 75 &&
          segs[2].durationMs <= 75 &&
          (segs[3].startMs - segs[2].endMs) >= 140;
      if (first3Short) {
        final shift = segs[3].startMs;
        return [
          for (final s in segs.sublist(3))
            HapticSegment(
              startMs: s.startMs - shift,
              durationMs: s.durationMs,
              amplitude: s.amplitude,
            ),
        ];
      }
    }
    return segs;
  }

  List<double> _envelopeVector(List<HapticSegment> segs) {
    final total = math.max(1, segs.last.endMs);
    final vec = List<double>.filled(_bins, 0.0);
    for (var i = 0; i < _bins; i++) {
      final t = (i + 0.5) / _bins * total;
      for (final s in segs) {
        if (t >= s.startMs && t <= s.endMs) {
          vec[i] = s.amplitude / 255.0;
          break;
        }
      }
    }
    return vec;
  }

  double distanceBetween(
    List<double> va,
    List<double> vb,
    List<HapticSegment> sa,
    List<HapticSegment> sb,
  ) {
    var sumSq = 0.0;
    for (var i = 0; i < _bins; i++) {
      final d = va[i] - vb[i];
      sumSq += d * d;
    }
    final shapeDist = math.sqrt(sumSq / _bins);
    final countPenalty = (sa.length - sb.length).abs() * 0.14;
    final durA = sa.isEmpty ? 0 : sa.last.endMs;
    final durB = sb.isEmpty ? 0 : sb.last.endMs;
    final durPenalty = (durA - durB).abs() / 1200.0;
    return shapeDist + countPenalty + durPenalty;
  }
}
