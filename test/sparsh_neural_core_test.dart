import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sparsh/core/providers.dart';
import 'package:sparsh/core/sparsh_neural_core.dart';
import 'package:sparsh/core/theme.dart';
import 'package:sparsh/features/ai/sparsh_touch_ai_sheet.dart';
import 'package:sparsh/features/today/today_screen.dart';
import 'package:sparsh/hapticlang/iconic_touches.dart';
import 'package:sparsh/hapticlang/spec.dart';
import 'package:sparsh/platform/relay_bridge.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'sparsh_v2_setup_done': true,
      'sparsh_tour_completed': true,
    });
  });

  group('Sparsh AI 2.0 Core, Autopilot, Adaptive Challenge & Single Environment Bar', () {
    test('Verified Guard blocks invented numbers and prompt leakage', () {
      expect(
        SparshNeuralCoreNotifier.verifyGroundedOutput(
          generated: 'Adjusted pace from 70 ms to 82 ms across 3 rounds.',
          allowedContext: '3 70 82 rounds',
        ),
        isTrue,
      );
      expect(
        SparshNeuralCoreNotifier.verifyGroundedOutput(
          generated: 'You had 99 missed alerts from Rahul.',
          allowedContext: '0 alerts in Quiet Room',
        ),
        isFalse,
      );
    });

    test('Hinglish Autopilot executes multi-action command cleanly', () async {
      final core = SparshNeuralCoreNotifier();
      final res = await core.executeAutopilotCommand(
        command: 'Bike chala raha hu, Swiggy promo band kar aur Rider Mode on kar',
        current: const SparshSettings(),
        tier: HardwareTier.rich,
      );
      expect(res.didChange, isTrue);
      expect(res.updatedSettings.riderModeEnabled, isTrue);
      expect(res.updatedSettings.mutePromos, isTrue);
      expect(res.updatedSettings.appRules['in.swiggy.android']?.level, 'mute');
      expect(res.executedSteps.length, greaterThanOrEqualTo(2));
      core.dispose();
    });

    test('30-Sec Blind Challenge evaluates accuracy and tunes UserProfile', () async {
      final core = SparshNeuralCoreNotifier();
      final base = UserProfile.defaults();
      final result = await core.evaluateChallengeAndTuneProfile(
        rounds: const [
          BlindChallengeRound(
            target: NavigationMessage(
              direction: Direction.left,
              distance: DistanceBand.near,
              urgency: Urgency.high,
              confirm: true,
            ),
            guessedDirection: Direction.right,
            guessedUrgency: Urgency.high,
          ),
          BlindChallengeRound(
            target: NavigationMessage(
              direction: Direction.right,
              distance: DistanceBand.mid,
              urgency: Urgency.normal,
              confirm: true,
            ),
            guessedDirection: Direction.right,
            guessedUrgency: Urgency.normal,
          ),
        ],
        previousProfile: base,
        tier: HardwareTier.rich,
        envContext: EnvironmentContext.quiet,
      );
      expect(result.accuracyPercent, 50);
      expect(result.tunedProfile.baseUnitMs, greaterThan(base.baseUnitMs));
      expect(result.tunedProfile.contrastBoosts.containsKey(GlyphToken.dirLeft.name), isTrue);
      expect(result.afterPattern.totalMs, greaterThan(0));
      core.dispose();
    });

    test('Buzz Info explains real local event accurately', () async {
      final core = SparshNeuralCoreNotifier();
      final info = await core.explainBuzz(
        event: const NativeRelayEvent(
          alertId: 'a1',
          timestampIso: '2026-12-07T19:00:00Z',
          pkg: 'com.whatsapp',
          sourceLabel: 'WhatsApp',
          eventType: NotifyEventType.message,
          urgency: Urgency.high,
          senderTier: SenderTier.favourite,
          touch: IconicTouchId.heartbeat,
          reason: 'VIP message',
        ),
        settings: const SparshSettings(),
        tier: HardwareTier.rich,
        envContext: EnvironmentContext.pocket,
      );
      expect(info.headline, contains('WhatsApp'));
      expect(info.breakdown, contains('In Pocket'));
      expect(info.replayPattern.totalMs, greaterThan(0));
      core.dispose();
    });

    testWidgets('TodayScreen renders Environment ONCE with live "Now:" status readout',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: SparshTheme.dark(),
            home: const Scaffold(body: TodayScreen()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Environment'), findsOneWidget);
      expect(find.textContaining('Now:'), findsOneWidget);
    });

    testWidgets('Offline Touch AI Hub renders cleanly with single curated model & zero jargon',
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
      expect(find.text('Instant Tactile Engine'), findsWidgets);
      expect(find.text('Sparsh Neural Core'), findsOneWidget);
      expect(find.text('Import Local Model File'), findsOneWidget);
      expect(find.textContaining('GGUF'), findsNothing);
      expect(find.textContaining('Q4_K_M'), findsNothing);
      expect(find.textContaining('Smriti'), findsNothing);
    });
  });
}
