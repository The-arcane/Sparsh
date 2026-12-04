import 'dart:math' as math;

import 'codec.dart';
import 'spec.dart';
import 'vocabulary.dart';

class ContextModifier {
  const ContextModifier({
    required this.tempoMultiplier,
    required this.amplitudeMultiplier,
    required this.label,
  });

  final double tempoMultiplier;
  final double amplitudeMultiplier;
  final String label;

  static ContextModifier forContext(EnvironmentContext ctx) => switch (ctx) {
        EnvironmentContext.quiet => const ContextModifier(
            tempoMultiplier: 1.0,
            amplitudeMultiplier: 0.85,
            label: 'Quiet (standard tempo, softer intensity)',
          ),
        EnvironmentContext.pocket => const ContextModifier(
            tempoMultiplier: 1.15,
            amplitudeMultiplier: 1.20,
            label: 'In Pocket (stronger intensity, +15% slower tempo)',
          ),
        EnvironmentContext.walking => const ContextModifier(
            tempoMultiplier: 1.12,
            amplitudeMultiplier: 1.15,
            label: 'Walking (boosted intensity, +12% slower tempo)',
          ),
        EnvironmentContext.noisy => const ContextModifier(
            tempoMultiplier: 1.08,
            amplitudeMultiplier: 1.25,
            label: 'Noisy Environment (maximum intensity, +8% slower tempo)',
          ),
      };
}

/// Deterministic hardware-adaptive compiler:
/// SemanticMessage -> Glyphs -> Personalisation -> Context -> Tier HapticPattern.
class HapticCompiler {
  const HapticCompiler({this.codec = const HapticSymbolicCodec()});

  final HapticSymbolicCodec codec;

  HapticPattern compile({
    required SemanticMessage message,
    required HardwareTier tier,
    UserProfile? profile,
    EnvironmentContext context = EnvironmentContext.quiet,
    String usage = 'notification',
  }) {
    final glyphs = codec.encode(message);
    return compileGlyphs(
      glyphs: glyphs,
      tier: tier,
      profile: profile ?? UserProfile.defaults(),
      context: context,
      usage: usage,
    );
  }

  HapticPattern compileGlyphs({
    required List<GlyphToken> glyphs,
    required HardwareTier tier,
    required UserProfile profile,
    EnvironmentContext context = EnvironmentContext.quiet,
    String usage = 'notification',
  }) {
    final ctxMod = ContextModifier.forContext(context);
    var effectiveT = (profile.baseUnitMs * ctxMod.tempoMultiplier).round();
    if (tier == HardwareTier.binary) {
      effectiveT = math.max(effectiveT, kBinaryMinPulseMs);
    }

    final interFieldGapMs = (effectiveT * 3.6).round();
    final segments = <HapticSegment>[];
    final descParts = <String>[];

    var cursorMs = 0;

    for (var gIdx = 0; gIdx < glyphs.length; gIdx++) {
      final token = glyphs[gIdx];
      final def = HapticVocabulary.of(token);
      final boost = profile.contrastBoosts[token.name] ?? const ContrastBoost();
      descParts.add('${def.label} (${def.rhythmCode})');

      final intraGapMs = (effectiveT * 1.35 * boost.intraGapFactor.clamp(1.0, 1.35)).round();

      for (var pIdx = 0; pIdx < def.pulses.length; pIdx++) {
        final kind = def.pulses[pIdx];
        final shortMs = math.max(
          (effectiveT * 0.85).round(),
          tier == HardwareTier.binary ? kBinaryMinPulseMs : 45,
        );
        final durMs = kind == PulseKind.short
            ? shortMs
            : (effectiveT * 3.2 * boost.longDurationFactor.clamp(1.0, 1.25)).round();

        final normIntensity = profile.intensityFloor +
            def.baseIntensity * (profile.intensityCeiling - profile.intensityFloor);
        final ctxIntensity = (normIntensity * ctxMod.amplitudeMultiplier).clamp(0.15, 1.0);
        final rawAmp = ((ctxIntensity * 255).round() + boost.amplitudeDelta).clamp(30, 255);
        final finalAmp = tier == HardwareTier.binary ? 255 : rawAmp;

        final primitive = tier == HardwareTier.rich
            ? (kind == PulseKind.short ? def.richPrimitiveShort : def.richPrimitiveLong)
            : null;

        segments.add(
          HapticSegment(
            startMs: cursorMs,
            durationMs: durMs,
            amplitude: finalAmp,
            primitive: primitive,
            primitiveScale: (finalAmp / 255.0).clamp(0.2, 1.0),
          ),
        );

        cursorMs += durMs;
        if (pIdx < def.pulses.length - 1) {
          cursorMs += intraGapMs;
        }
      }

      if (gIdx < glyphs.length - 1) {
        cursorMs += interFieldGapMs;
      }
    }

    return HapticPattern(
      tier: tier,
      usage: usage,
      segments: segments,
      baseUnitMsUsed: effectiveT,
      humanDescription: descParts.join(' · '),
    );
  }
}
