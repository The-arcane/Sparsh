import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sparsh/core/evaluator_mode.dart';
import 'package:sparsh/core/theme.dart';
import 'package:sparsh/widgets/guided_tour_overlay.dart';
import 'package:sparsh/features/feelings/feelings_screen.dart';
import 'package:sparsh/features/life/breathe_screen.dart';
import 'package:sparsh/features/life/focus_shield_screen.dart';
import 'package:sparsh/features/life/rider_mode_screen.dart';
import 'package:sparsh/features/life/safe_walk_screen.dart';
import 'package:sparsh/features/life/silent_alarm_screen.dart';
import 'package:sparsh/features/pocket/pocket_mode_screen.dart';
import 'package:sparsh/features/sense/sense_screen.dart';
import 'package:sparsh/features/setup/guided_setup_screen.dart';
import 'package:sparsh/features/shell/app_shell.dart';
import 'package:sparsh/features/story/story_mode_screen.dart';
import 'package:sparsh/features/today/today_screen.dart';
import 'package:sparsh/features/touches/touches_screen.dart';
import 'package:sparsh/features/you/you_screen.dart';
import 'package:sparsh/widgets/breathing_torus_3d.dart';
import 'package:sparsh/widgets/tactile_core_hero.dart';
import 'package:sparsh/widgets/cinematic_intro.dart';
import 'package:sparsh/widgets/interactive_3d_phone.dart';

Widget _wrap(
  Widget child, {
  ThemeMode mode = ThemeMode.dark,
  double textScale = 1.0,
  bool disableAnimations = false,
}) {
  return ProviderScope(
    child: MaterialApp(
      theme: SparshTheme.light(),
      darkTheme: SparshTheme.dark(),
      themeMode: mode,
      builder: (context, widget) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
        child: widget!,
      ),
      home: child,
    ),
  );
}

List<String> _allVisibleTexts(WidgetTester tester) {
  return tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? '')
      .where((s) => s.isNotEmpty)
      .toList();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'sparsh_v2_setup_done': true,
      'sparsh_tour_completed': true,
    });
  });

  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    testWidgets('Renders all Sparsh 4.0 bespoke spatial screens cleanly in ${mode.name} mode',
        (tester) async {
      await tester.pumpWidget(_wrap(const AppShell(), mode: mode));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Pulse'), findsOneWidget);
      expect(find.text('3D Studio'), findsOneWidget);
      expect(find.text('Canvas'), findsOneWidget);
      expect(find.text('Radar'), findsOneWidget);
      expect(find.byType(TactileCoreHero), findsOneWidget);

      await tester.pumpWidget(_wrap(const RiderModeScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Rider Maps'), findsOneWidget);

      await tester.pumpWidget(_wrap(const SilentAlarmScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Silent Alarm'), findsOneWidget);

      await tester.pumpWidget(_wrap(const FocusShieldScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Focus Shield'), findsOneWidget);

      await tester.pumpWidget(_wrap(const BreatheScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Breathe by Touch'), findsOneWidget);
      expect(find.byType(BreathingTorus3D), findsOneWidget);

      await tester.pumpWidget(_wrap(const SafeWalkScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Safe Walk'), findsOneWidget);

      await tester.pumpWidget(_wrap(const Scaffold(body: TouchesScreen()), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(Interactive3DPhone), findsOneWidget);
      expect(find.text('Your Feel Style'), findsOneWidget);

      await tester.pumpWidget(_wrap(const Scaffold(body: FeelingsScreen()), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Send a Feeling'), findsOneWidget);

      await tester.pumpWidget(_wrap(const Scaffold(body: SenseScreen()), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Sound Sense'), findsOneWidget);

      await tester.pumpWidget(_wrap(const GuidedSetupScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('How should alerts feel?'), findsOneWidget);

      await tester.pumpWidget(_wrap(const PocketModeScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('POCKET MODE'), findsOneWidget);

      await tester.pumpWidget(_wrap(const StoryModeScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Close your eyes.'), findsOneWidget);

      await tester.pumpWidget(_wrap(const YouScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('60-Second Story Mode'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Expert Mode'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Expert Mode'), findsOneWidget);
      expect(find.text('Sparsh Lab'), findsNothing);
    });
  }

  testWidgets('Automated NO-JARGON audit across all 13 consumer screens', (tester) async {
    final banned = RegExp(
      r'\b(Naive|Bayes|Level B|Relay|Beacon|P01|P02|Calibrate|Assessment|GGUF|Q4_K_M)\b|µs',
      caseSensitive: false,
    );

    final screens = <String, Widget>{
      'TodayScreen': const Scaffold(body: TodayScreen()),
      'RiderModeScreen': const RiderModeScreen(),
      'SilentAlarmScreen': const SilentAlarmScreen(),
      'FocusShieldScreen': const FocusShieldScreen(),
      'BreatheScreen': const BreatheScreen(),
      'SafeWalkScreen': const SafeWalkScreen(),
      'TouchesScreen': const Scaffold(body: TouchesScreen()),
      'FeelingsScreen': const Scaffold(body: FeelingsScreen()),
      'SenseScreen': const Scaffold(body: SenseScreen()),
      'GuidedSetupScreen': const GuidedSetupScreen(),
      'PocketModeScreen': const PocketModeScreen(),
      'StoryModeScreen': const StoryModeScreen(),
      'YouScreen': const YouScreen(),
    };

    for (final entry in screens.entries) {
      await tester.pumpWidget(_wrap(entry.value));
      await tester.pump(const Duration(milliseconds: 250));
      final texts = _allVisibleTexts(tester);
      for (final txt in texts) {
        expect(
          banned.hasMatch(txt),
          isFalse,
          reason: 'Found banned tech jargon "$txt" on ${entry.key}',
        );
      }
    }
  });

  testWidgets('CinematicIntroScreen auto-skips cleanly when disableAnimations is true',
      (tester) async {
    var finished = false;
    await tester.pumpWidget(
      _wrap(
        CinematicIntroScreen(onFinished: () => finished = true),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(finished, isTrue);
  });

  testWidgets('AppShell renders cleanly at 200% accessibility text scale in Light Mode',
      (tester) async {
    await tester.pumpWidget(_wrap(const AppShell(), mode: ThemeMode.light, textScale: 2.0));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Pulse'), findsOneWidget);
  });

  testWidgets('BreatheScreen runs 4 distinct phases (Inhale -> Hold -> Exhale -> Rest -> Cycle 2)',
      (tester) async {
    await tester.pumpWidget(_wrap(const BreatheScreen()));
    await tester.pump();
    expect(find.text('Ready to breathe'), findsOneWidget);

    await tester.tap(find.text('Start Eyes-Closed Breathing'));
    await tester.pump(const Duration(milliseconds: 160));
    expect(find.text('Breathe In…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 4200));
    expect(find.text('Hold Still…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 4200));
    expect(find.text('Breathe Out…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 4200));
    expect(find.text('Rest…'), findsOneWidget);

    // Advances cleanly into Cycle 2 Inhale after the 2s silent Rest pause
    await tester.pump(const Duration(milliseconds: 2000));
    expect(find.text('Breathe In…'), findsOneWidget);
    expect(find.textContaining('1 calm cycle completed'), findsOneWidget);

    // Stop cleanly so no pending timers remain
    await tester.tap(find.text('Stop Session'));
    await tester.pump();
  });

  testWidgets('GuidedTourOverlay steps through Next, Back, and Skip/End cleanly', (tester) async {
    int selectedTab = -1;
    var completed = false;
    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: Stack(
            children: [
              const SizedBox.expand(),
              GuidedTourOverlay(
                onSelectTab: (i) => selectedTab = i,
                onComplete: () => completed = true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('WALKTHROUGH · 1 / 19'), findsOneWidget);
    expect(selectedTab, 0);

    await tester.tap(find.text('Next'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('WALKTHROUGH · 2 / 19'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('WALKTHROUGH · 1 / 19'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(completed, isTrue);
  });

  testWidgets('Evaluator Mode hides i-badges by default and opens guide sheet when enabled',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: SparshTheme.dark(),
          home: const Scaffold(
            body: Center(
              child: EvaluatorInfoButton(topic: EvaluatorTopic.pulseShield),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    // Hidden by default when Evaluator Mode is OFF
    expect(find.text('i'), findsNothing);

    // Enable Evaluator Mode via persisted preference and verify badge appears & opens guide sheet
    SharedPreferences.setMockInitialValues({'sparsh_evaluator_mode': true});
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        child: MaterialApp(
          theme: SparshTheme.dark(),
          home: const Scaffold(
            body: Center(
              child: EvaluatorInfoButton(topic: EvaluatorTopic.pulseShield),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    expect(find.text('i'), findsOneWidget);
    await tester.tap(find.text('i'));
    await tester.pumpAndSettle();
    expect(find.text('Sparsh On-Device AI & Customizable Hero'), findsOneWidget);
    expect(find.text('10-SECOND LIVE TEST'), findsOneWidget);
  });
}
