import 'package:flutter_test/flutter_test.dart';
import 'package:sparsh/hapticlang/app_catalog.dart';
import 'package:sparsh/hapticlang/feeling_codec.dart';
import 'package:sparsh/hapticlang/iconic_touches.dart';
import 'package:sparsh/hapticlang/rule_parser.dart';
import 'package:sparsh/hapticlang/smart_reply.dart';
import 'package:sparsh/hapticlang/spec.dart';

void main() {
  group('HapticLang v1.1 Iconic Dialect (Touch Ringtones)', () {
    const compiler = IconicTouchCompiler();
    const decoder = IconicTouchDecoder();

    test('All 12 iconic touches decode back cleanly across Normal & Important', () {
      for (final spec in kIconicTouches) {
        final normalPat = compiler.compile(
          touch: spec.id,
          importance: AlertImportance.normal,
          tier: HardwareTier.rich,
        );
        expect(decoder.decode(normalPat.segments), spec.id,
            reason: 'Normal ${spec.name} should decode to itself');

        if (spec.id != IconicTouchId.sos) {
          final impPat = compiler.compile(
            touch: spec.id,
            importance: AlertImportance.important,
            tier: HardwareTier.rich,
          );
          expect(decoder.decode(impPat.segments), spec.id,
              reason: 'Important ${spec.name} should strip 3-knock header and decode cleanly');
        }
      }
    });

    test('Every pair of selectable Touch Ringtones has strong perceptual separation (>0.18)', () {
      final list = kSelectableIconicTouches;
      for (var i = 0; i < list.length; i++) {
        for (var j = i + 1; j < list.length; j++) {
          final dist = decoder.pairwiseDistance(list[i], list[j]);
          expect(
            dist,
            greaterThan(0.18),
            reason: '${list[i].name} vs ${list[j].name} too close ($dist)',
          );
        }
      }
    });

    test('Binary tier enforces >=60 ms minimum pulse on all iconic touches', () {
      for (final spec in kIconicTouches) {
        final pat = compiler.compile(touch: spec.id, tier: HardwareTier.binary);
        for (final seg in pat.segments) {
          expect(seg.durationMs, greaterThanOrEqualTo(60));
        }
      }
    });
  });

  group('App Catalog (Per-App Signatures)', () {
    test('Gmail, WhatsApp, Instagram, PhonePe, and Swiggy all get distinct touches & colors', () {
      final apps = [
        lookupApp('com.google.android.gm'),
        lookupApp('com.whatsapp'),
        lookupApp('com.instagram.android'),
        lookupApp('com.phonepe.app'),
        lookupApp('in.swiggy.android'),
      ];
      final touches = apps.map((a) => a.defaultTouch).toSet();
      final colors = apps.map((a) => a.color.toARGB32()).toSet();
      expect(touches.length, 5);
      expect(colors.length, 5);
    });
  });

  group('Send a Feeling Codec (Invisible Zero-Width Unicode)', () {
    const codec = FeelingCodec();

    test('Round-trips all built-in presets invisibly with ZERO ugly visible codes', () {
      for (final preset in kFeelingPresets) {
        final msg = codec.buildShareText(
          senderName: 'Raunak',
          label: preset.title,
          pulses: preset.pulses,
        );
        // Must NOT contain any ugly visible code or version tag
        expect(msg.contains('SP1'), isFalse);
        expect(msg.contains('✦'), isFalse);
        final decoded = codec.decodeFromText(msg);
        expect(decoded, isNotNull);
        expect(decoded!.length, preset.pulses.length);
        final pat = codec.toPattern(decoded);
        expect(pat.segments.length, preset.pulses.length);
      }
    });

    test('Rejects corrupted invisible feeling checksum', () {
      final valid = codec.encodeToken(kFeelingPresets.first.pulses);
      // Flip one zero-width digit inside the checksum
      final lastDigit = valid[valid.length - 2];
      final flipped = lastDigit == '\u200B' ? '\u200C' : '\u200B';
      final tampered = '${valid.substring(0, valid.length - 2)}$flipped${valid[valid.length - 1]}';
      expect(codec.decodeFromText('hello $tampered'), isNull);
    });
  });

  group('Offline Smart Reply Engine', () {
    const engine = SmartReplyEngine();

    test('Maps everyday incoming messages to privacy-safe reply categories', () {
      expect(engine.classifyInMemory('Where are you? kahan pahunche'), SmartReplyCategory.location);
      expect(engine.classifyInMemory('Please call me ASAP'), SmartReplyCategory.urgentHelp);
      expect(engine.classifyInMemory('Call me when free'), SmartReplyCategory.callRequest);
      expect(engine.classifyInMemory('Are you done?'), SmartReplyCategory.yesNo);
      expect(engine.classifyInMemory('Thanks so much!'), SmartReplyCategory.thanks);
    });
  });

  group('Tell Sparsh Rule Parser', () {
    final parser = TellRuleParser();

    test('Parses mute app, change touch, add VIP, and quiet hours offline', () {
      final r1 = parser.parse('Ignore Swiggy offers');
      expect(r1.type, TellActionType.setAppLevel);
      expect(r1.appProfile?.name, 'Swiggy');
      expect(r1.level, 'mute');

      final r2 = parser.parse('Make Gmail feel like a heartbeat');
      expect(r2.type, TellActionType.setAppTouch);
      expect(r2.appProfile?.name, 'Gmail');
      expect(r2.touch, IconicTouchId.heartbeat);

      final r3 = parser.parse('Buzz strongly when Mom messages');
      expect(r3.type, TellActionType.addVip);
      expect(r3.vipName, 'Mom');

      final r4 = parser.parse('Quiet from 11pm to 7am');
      expect(r4.type, TellActionType.setQuietHours);
      expect(r4.quietStartHour, 23);
      expect(r4.quietEndHour, 7);
    });
  });
}
