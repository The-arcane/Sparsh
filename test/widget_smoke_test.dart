import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sparsh/core/theme.dart';
import 'package:sparsh/features/feelings/feelings_screen.dart';
import 'package:sparsh/features/pocket/pocket_mode_screen.dart';
import 'package:sparsh/features/sense/sense_screen.dart';
import 'package:sparsh/features/setup/guided_setup_screen.dart';
import 'package:sparsh/features/shell/app_shell.dart';
import 'package:sparsh/features/story/story_mode_screen.dart';
import 'package:sparsh/features/today/today_screen.dart';
import 'package:sparsh/features/touches/touches_screen.dart';
import 'package:sparsh/features/you/you_screen.dart';
import 'package:sparsh/widgets/cinematic_intro.dart';
import 'package:sparsh/widgets/constellation_orb.dart';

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

/// Collects all visible Text widget strings in the current tree.
List<String> _allVisibleTexts(WidgetTester tester) {
  return tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? '')
      .where((s) => s.isNotEmpty)
      .toList();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'sparsh_v2_setup_done': true});
  });

  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    testWidgets('Renders all Sparsh 2.0 consumer screens cleanly in ${mode.name} mode',
        (tester) async {
      await tester.pumpWidget(_wrap(const AppShell(), mode: mode));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Touches'), findsOneWidget);
      expect(find.text('Feelings'), findsOneWidget);
      expect(find.text('Sense'), findsOneWidget);
      expect(find.byType(ConstellationOrb), findsOneWidget);

      await tester.pumpWidget(_wrap(const Scaffold(body: TouchesScreen()), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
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
      await tester.drag(find.byType(ListView), const Offset(0, -700));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Expert Mode'), findsOneWidget);
      // Expert Mode is OFF by default so research tools are hidden from everyday users
      expect(find.text('Sparsh Lab'), findsNothing);
    });
  }

  testWidgets('Automated NO-JARGON audit across all consumer screens', (tester) async {
    final banned = RegExp(
      r'\b(HapticLang|Naive|Bayes|Level B|Relay|Beacon|P01|P02|Calibrate|Assessment)\b|µs',
      caseSensitive: false,
    );

    final screens = <String, Widget>{
      'TodayScreen': const Scaffold(body: TodayScreen()),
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
    expect(find.text('Today'), findsOneWidget);
  });
}
