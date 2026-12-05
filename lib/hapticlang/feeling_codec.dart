import 'dart:math' as math;

import 'spec.dart';

/// A single tap in a user-recorded Feeling.
class FeelingPulse {
  const FeelingPulse({
    required this.gapBeforeMs,
    required this.durationMs,
    required this.strength, // 1..3 (gentle, medium, strong)
  });

  final int gapBeforeMs;
  final int durationMs;
  final int strength;
}

class FeelingPreset {
  const FeelingPreset({
    required this.id,
    required this.title,
    required this.emoji,
    required this.message,
    required this.pulses,
  });

  final String id;
  final String title;
  final String emoji;
  final String message;
  final List<FeelingPulse> pulses;
}

const List<FeelingPreset> kFeelingPresets = [
  FeelingPreset(
    id: 'hug',
    title: 'Warm Hug',
    emoji: '🤗',
    message: 'Sending you a warm hug',
    pulses: [
      FeelingPulse(gapBeforeMs: 0, durationMs: 180, strength: 1),
      FeelingPulse(gapBeforeMs: 0, durationMs: 280, strength: 3),
      FeelingPulse(gapBeforeMs: 0, durationMs: 180, strength: 2),
    ],
  ),
  FeelingPreset(
    id: 'heartbeat',
    title: 'Heartbeat',
    emoji: '❤️',
    message: 'Thinking of you',
    pulses: [
      FeelingPulse(gapBeforeMs: 0, durationMs: 90, strength: 3),
      FeelingPulse(gapBeforeMs: 90, durationMs: 70, strength: 2),
      FeelingPulse(gapBeforeMs: 280, durationMs: 90, strength: 3),
      FeelingPulse(gapBeforeMs: 90, durationMs: 70, strength: 2),
    ],
  ),
  FeelingPreset(
    id: 'home_safe',
    title: "I'm Home Safe",
    emoji: '🏠',
    message: 'Reached home safely!',
    pulses: [
      FeelingPulse(gapBeforeMs: 0, durationMs: 70, strength: 2),
      FeelingPulse(gapBeforeMs: 90, durationMs: 70, strength: 2),
      FeelingPulse(gapBeforeMs: 120, durationMs: 220, strength: 3),
    ],
  ),
  FeelingPreset(
    id: 'miss_you',
    title: 'Miss You',
    emoji: '💛',
    message: 'Missing you right now',
    pulses: [
      FeelingPulse(gapBeforeMs: 0, durationMs: 140, strength: 2),
      FeelingPulse(gapBeforeMs: 160, durationMs: 140, strength: 2),
      FeelingPulse(gapBeforeMs: 160, durationMs: 260, strength: 3),
    ],
  ),
  FeelingPreset(
    id: 'wake_up',
    title: 'Nudge!',
    emoji: '👋',
    message: 'Hey, check in when you can!',
    pulses: [
      FeelingPulse(gapBeforeMs: 0, durationMs: 80, strength: 3),
      FeelingPulse(gapBeforeMs: 100, durationMs: 80, strength: 3),
      FeelingPulse(gapBeforeMs: 100, durationMs: 80, strength: 3),
    ],
  ),
];

/// Encodes and decodes human-tapped rhythms into **100% invisible zero-width Unicode**
/// embedded inside a clean, warm WhatsApp message — ZERO visible codes or version numbers!
///
/// What friends see in WhatsApp:
///   `💛 Raunak sent you a Warm Hug on Sparsh`
///
/// What Sparsh detects in RAM: invisible base-4 zero-width payload wrapped in `\u2060...\u2060`
/// with an 8-bit checksum, replaying the sender's exact rhythm even with the screen off!
class FeelingCodec {
  const FeelingCodec();

  static const String _marker = '\u2060'; // Invisible Word Joiner
  static const List<String> _zwDigits = [
    '\u200B', // 0: ZERO WIDTH SPACE
    '\u200C', // 1: ZERO WIDTH NON-JOINER
    '\u200D', // 2: ZERO WIDTH JOINER
    '\uFEFF', // 3: ZERO WIDTH NO-BREAK SPACE
  ];
  static final RegExp _zwRegex = RegExp('\u2060([\u200B\u200C\u200D\uFEFF]{8,})\u2060');

  /// Encodes up to 8 pulses into an invisible zero-width payload wrapped in `\u2060...\u2060`.
  /// Each pulse packs into 8 bits (4 invisible chars):
  ///  - gapStep: 0..7 (3 bits, 55ms steps -> 0..385ms)
  ///  - durStep: 0..7 (3 bits, 45ms steps from 45ms -> 45..360ms)
  ///  - strength: 0..2 (2 bits -> 1..3)
  /// Followed by an 8-bit checksum (4 invisible chars).
  String encodeToken(List<FeelingPulse> pulses) {
    final capped = pulses.take(8).toList();
    if (capped.isEmpty) {
      return encodeToken(kFeelingPresets.first.pulses);
    }

    final bytes = <int>[];
    for (final p in capped) {
      final gapStep = (p.gapBeforeMs / 55).round().clamp(0, 7);
      final durStep = ((p.durationMs - 45) / 45).round().clamp(0, 7);
      final strIdx = (p.strength - 1).clamp(0, 2);
      final b = (gapStep << 5) | (durStep << 2) | strIdx;
      bytes.add(b);
    }
    bytes.add(_checksum(bytes));

    final buf = StringBuffer(_marker);
    for (final b in bytes) {
      buf.write(_zwDigits[(b >> 6) & 3]);
      buf.write(_zwDigits[(b >> 4) & 3]);
      buf.write(_zwDigits[(b >> 2) & 3]);
      buf.write(_zwDigits[b & 3]);
    }
    buf.write(_marker);
    return buf.toString();
  }

  /// Builds a 100% clean, warm WhatsApp message with ZERO visible codes or version numbers!
  String buildShareText({
    required String senderName,
    required String label,
    required List<FeelingPulse> pulses,
  }) {
    final who = senderName.trim().isEmpty ? 'Someone' : senderName.trim();
    final invisible = encodeToken(pulses);
    return '💛$invisible $who sent you "$label" on Sparsh';
  }

  /// Extracts and decodes the invisible zero-width feeling payload; returns null if absent or tampered.
  List<FeelingPulse>? decodeFromText(String rawText) {
    final match = _zwRegex.firstMatch(rawText);
    if (match == null) return null;
    final chars = match.group(1)!;
    if (chars.length < 8 || chars.length % 4 != 0) return null;

    final bytes = <int>[];
    for (var i = 0; i < chars.length; i += 4) {
      final d0 = _zwDigits.indexOf(chars[i]);
      final d1 = _zwDigits.indexOf(chars[i + 1]);
      final d2 = _zwDigits.indexOf(chars[i + 2]);
      final d3 = _zwDigits.indexOf(chars[i + 3]);
      if (d0 < 0 || d1 < 0 || d2 < 0 || d3 < 0) return null;
      bytes.add((d0 << 6) | (d1 << 4) | (d2 << 2) | d3);
    }
    if (bytes.length < 2) return null;
    final payload = bytes.sublist(0, bytes.length - 1);
    final check = bytes.last;
    if (_checksum(payload) != check) return null;

    final pulses = <FeelingPulse>[];
    for (final b in payload) {
      final gapStep = (b >> 5) & 7;
      final durStep = (b >> 2) & 7;
      final strIdx = b & 3;
      if (strIdx > 2) return null;
      pulses.add(
        FeelingPulse(
          gapBeforeMs: gapStep * 55,
          durationMs: 45 + durStep * 45,
          strength: strIdx + 1,
        ),
      );
    }
    return pulses;
  }

  /// Converts decoded pulses into a playable [HapticPattern].
  HapticPattern toPattern(
    List<FeelingPulse> pulses, {
    HardwareTier tier = HardwareTier.rich,
    String label = 'Feeling',
  }) {
    final segments = <HapticSegment>[];
    var cursor = 0;
    for (final p in pulses) {
      cursor += p.gapBeforeMs;
      final amp = tier == HardwareTier.binary
          ? 255
          : (p.strength == 1 ? 95 : (p.strength == 2 ? 185 : 255));
      final dur = tier == HardwareTier.binary ? math.max(60, p.durationMs) : p.durationMs;
      segments.add(HapticSegment(startMs: cursor, durationMs: dur, amplitude: amp));
      cursor += dur;
    }
    return HapticPattern(
      tier: tier,
      usage: 'alarm',
      segments: segments,
      baseUnitMsUsed: 70,
      humanDescription: label,
    );
  }

  int _checksum(List<int> payload) {
    var acc = 42;
    for (final b in payload) {
      acc = (acc * 31 + b) & 0xFF;
    }
    return acc;
  }
}
