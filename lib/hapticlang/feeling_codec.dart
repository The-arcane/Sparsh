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
      FeelingPulse(gapBeforeMs: 0, durationMs: 220, strength: 1),
      FeelingPulse(gapBeforeMs: 40, durationMs: 320, strength: 3),
      FeelingPulse(gapBeforeMs: 40, durationMs: 200, strength: 2),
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
      FeelingPulse(gapBeforeMs: 300, durationMs: 90, strength: 3),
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
      FeelingPulse(gapBeforeMs: 180, durationMs: 140, strength: 2),
      FeelingPulse(gapBeforeMs: 180, durationMs: 260, strength: 3),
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

/// Encodes and decodes human-tapped rhythms into a compact WhatsApp-safe token:
/// `✦SP1·<base62_payload><2_char_checksum>✦`
/// When another phone with Sparsh receives this token inside any notification,
/// `RelayListenerService` detects it in RAM and plays the exact touch automatically!
class FeelingCodec {
  const FeelingCodec();

  static const String _alphabet =
      '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
  static final RegExp _tokenRegex = RegExp(r'✦SP1·([0-9A-Za-z]{4,36})✦');

  /// Encodes up to 8 pulses into a compact checksummed `✦SP1·...✦` token.
  String encodeToken(List<FeelingPulse> pulses) {
    final capped = pulses.take(8).toList();
    if (capped.isEmpty) {
      return encodeToken(kFeelingPresets.first.pulses);
    }

    // Pack each pulse into 2 base62 chars (12 bits of info):
    // gapStep (0..15, 35ms steps, max 525ms) * 240 + durStep (0..11, 35ms steps, min 45ms) * 3 + strength (0..2)
    // Wait: 16 * 12 * 3 = 576 <= 62*62 (3844). Super clean & lossless!
    final buf = StringBuffer();
    for (final p in capped) {
      final gapStep = (p.gapBeforeMs / 35).round().clamp(0, 15);
      final durStep = ((p.durationMs - 45) / 35).round().clamp(0, 11);
      final strIdx = (p.strength - 1).clamp(0, 2);
      final code = gapStep * 36 + durStep * 3 + strIdx; // 0..575
      buf.write(_alphabet[code ~/ 62]);
      buf.write(_alphabet[code % 62]);
    }
    final payload = buf.toString();
    final check = _checksum(payload);
    return '✦SP1·$payload$check✦';
  }

  /// Builds a warm, ready-to-share message for WhatsApp / SMS / Share Sheet.
  String buildShareText({
    required String senderName,
    required String label,
    required List<FeelingPulse> pulses,
  }) {
    final who = senderName.trim().isEmpty ? 'Someone' : senderName.trim();
    final token = encodeToken(pulses);
    return '💛 $who sent you "$label" on Sparsh $token';
  }

  /// Extracts and decodes a `✦SP1·...✦` token from any text; returns null if absent or corrupted.
  List<FeelingPulse>? decodeFromText(String rawText) {
    final match = _tokenRegex.firstMatch(rawText);
    if (match == null) return null;
    final body = match.group(1)!;
    if (body.length < 4 || body.length.isOdd) return null;
    final payload = body.substring(0, body.length - 2);
    final check = body.substring(body.length - 2);
    if (_checksum(payload) != check) return null;

    final pulses = <FeelingPulse>[];
    for (var i = 0; i < payload.length; i += 2) {
      final hi = _alphabet.indexOf(payload[i]);
      final lo = _alphabet.indexOf(payload[i + 1]);
      if (hi < 0 || lo < 0) return null;
      final code = hi * 62 + lo;
      if (code > 575) return null;
      final gapStep = code ~/ 36;
      final rem = code % 36;
      final durStep = rem ~/ 3;
      final strIdx = rem % 3;
      pulses.add(
        FeelingPulse(
          gapBeforeMs: gapStep * 35,
          durationMs: 45 + durStep * 35,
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
          : (p.strength == 1 ? 125 : (p.strength == 2 ? 195 : 255));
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

  String _checksum(String payload) {
    var acc = 17;
    for (var i = 0; i < payload.length; i++) {
      acc = (acc * 31 + payload.codeUnitAt(i)) % 3844;
    }
    return '${_alphabet[acc ~/ 62]}${_alphabet[acc % 62]}';
  }
}
