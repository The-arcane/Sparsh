import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sparsh/core/providers.dart';
import 'package:sparsh/core/sparsh_neural_core.dart';
import 'package:sparsh/core/theme.dart';
import 'package:sparsh/features/ai/sparsh_touch_ai_sheet.dart';
import 'package:sparsh/hapticlang/compiler.dart';
import 'package:sparsh/hapticlang/iconic_touches.dart';
import 'package:sparsh/hapticlang/spec.dart';
import 'package:sparsh/platform/relay_bridge.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SparshNeuralCore Verified Guard & Tactile Director', () {
    test('Verified Guard blocks invented numbers and prompt leakage', () {
      expect(
        SparshNeuralCoreNotifier.verifyGroundedOutput(
          generated: 'This turn left cue plays in 740 ms for Noisy Street.',
          allowedContext: 'Turn Left 740 ms Noisy Street',
        ),
        isTrue,
      );
      expect(
        SparshNeuralCoreNotifier.verifyGroundedOutput(
          generated: 'You received 47 messages from Rahul at 980 ms.',
          allowedContext: 'You have 0 urgent alerts in Quiet Room.',
        ),
        isFalse,
      );
      expect(
        SparshNeuralCoreNotifier.verifyGroundedOutput(
          generated: 'VERIFIED TOUCH FACTS: As an AI language model...',
          allowedContext: 'Turn Left 740 ms',
        ),
        isFalse,
      );
    });

    test('Semantic-to-Haptic Director compiles 4-slot sequence adapted to env & profile', () async {
      final core = SparshNeuralCoreNotifier();
      final res = await core.composeSentenceToTouch(
        rawInput: 'Turn sharp left in 30m urgent!',
        settings: const SparshSettings(envContext: 'noisy'),
        tier: HardwareTier.rich,
        profile: UserProfile.defaults().copyWith(baseUnitMs: 90),
        envContext: EnvironmentContext.noisy,
        compiler: const HapticCompiler(),
      );
      expect(res.slots.length, 4);
      expect(res.slots[0].label, 'Direction');
      expect(res.slots[1].label, 'Urgency');
      expect(res.slots[2].label, 'Distance');
      expect(res.slots[3].label, 'Confirm');
      expect(res.isUrgent, isTrue);
      expect(res.environmentLabel, 'Noisy Street');
      expect(res.pattern.totalMs, greaterThan(0));
      core.dispose();
    });

    test('Pocket Brief strictly reports real local alert counts', () async {
      final core = SparshNeuralCoreNotifier();
      final brief = await core.generatePocketBrief(
        events: const [
          NativeRelayEvent(
            alertId: 'a1',
            timestampIso: '2026-12-07T18:00:00Z',
            pkg: 'com.whatsapp',
            sourceLabel: 'WhatsApp',
            eventType: NotifyEventType.message,
            urgency: Urgency.high,
            senderTier: SenderTier.favourite,
            silenced: false,
            touch: IconicTouchId.heartbeat,
            reason: 'VIP message',
            canReply: true,
          ),
          NativeRelayEvent(
            alertId: 'a2',
            timestampIso: '2026-12-07T18:01:00Z',
            pkg: 'in.swiggy.android',
            sourceLabel: 'Swiggy',
            eventType: NotifyEventType.alert,
            urgency: Urgency.low,
            senderTier: SenderTier.other,
            silenced: true,
            touch: IconicTouchId.whisper,
            reason: 'Promo silenced',
            canReply: false,
          ),
        ],
        settings: const SparshSettings(),
        tier: HardwareTier.rich,
      );
      expect(brief.urgentCount, 1);
      expect(brief.silencedCount, 1);
      expect(brief.summary, contains('WhatsApp'));
      expect(brief.summaryPattern.totalMs, greaterThan(0));
      core.dispose();
    });

    testWidgets('Offline Touch AI Hub renders cleanly with single curated model & BYO import',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: SparshTheme.dark(),
            home: const SparshNeuralCoreHubScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Offline Touch AI'), findsOneWidget);
      expect(find.text('Instant Reflex Engine'), findsWidgets);
      expect(find.text('Sparsh Neural Core'), findsOneWidget);
      expect(find.text('Import Local Model File'), findsOneWidget);
      // Verify zero consumer jargon (no GGUF, Q4_K_M, Smriti)
      expect(find.textContaining('GGUF'), findsNothing);
      expect(find.textContaining('Q4_K_M'), findsNothing);
      expect(find.textContaining('Smriti'), findsNothing);
    });
  });
}
