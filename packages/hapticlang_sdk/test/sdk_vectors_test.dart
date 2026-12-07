import 'dart:convert';
import 'dart:io';

import 'package:hapticlang_sdk/hapticlang_sdk.dart';
import 'package:test/test.dart';

void main() {
  const codec = HapticLangCodec();
  const compiler = HapticLangCompiler();
  const exporters = HapticLangExporters();

  test('All golden test vectors pass schema parse, encode, 3-tier compile, Level-B decode & exporters', () {
    final file = File('../../spec/test-vectors-v1.0.json');
    expect(file.existsSync(), isTrue);
    final root = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final vectors = (root['vectors'] as List).cast<Map<String, dynamic>>();
    expect(vectors.length, greaterThanOrEqualTo(8));

    for (final v in vectors) {
      final msg = SemanticMessage.fromJson((v['message'] as Map).cast<String, dynamic>());
      final tokens = codec.encode(msg);
      expect(tokens.map((t) => t.name).toList(), v['expectedTokens']);

      for (final tier in [HardwareTier.rich, HardwareTier.amplitude, HardwareTier.binary]) {
        for (final env in EnvironmentContext.values) {
          final pat = compiler.compile(message: msg, tier: tier, context: env);
          expect(pat.totalMs, greaterThan(0));
          expect(pat.totalMs, lessThanOrEqualTo(3500));

          // Level-B decode strictly from raw timings
          final decoded = compiler.decodePattern(pat);
          expect(decoded, msg);

          // Prior-art export adapters
          final android = exporters.toAndroidVibrationEffect(pat);
          expect((android['timingsMs'] as List).length, (android['amplitudes'] as List).length);
          final ahap = exporters.toAppleAhap(pat);
          expect(ahap['Version'], 1.0);
          expect((ahap['Pattern'] as List).length, pat.segments.length);
          final iso = exporters.toIso23090Descriptor(msg, pat);
          expect(iso['standardAlignment'], contains('ISO/IEC 23090-31'));
          final hapticJs = exporters.toHapticJsPattern(pat);
          expect(hapticJs, v['expectedHapticJs']);
        }
      }
    }
  });

  test('Android Intent payload uses official layer contract action', () {
    const msg = NavigationMessage(
      direction: Direction.left,
      distance: DistanceBand.near,
      urgency: Urgency.high,
      confirm: true,
    );
    final payload = msg.toAndroidIntentPayload(callerApp: 'PocketPilot');
    expect(payload['action'], kHapticLangIntentAction);
    expect(payload['caller_app'], 'PocketPilot');
    expect(payload['extra_json'], contains('"direction":"left"'));
  });
}
