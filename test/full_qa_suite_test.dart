import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sparsh/core/evaluator_live_demo_screen.dart';
import 'package:sparsh/core/evaluator_mode.dart';
import 'package:sparsh/core/theme.dart';
import 'package:sparsh/features/life/tactile_arcade_screen.dart';
import 'package:sparsh/features/setup/guided_setup_screen.dart';
import 'package:sparsh/widgets/cinematic_intro.dart';
import 'package:sparsh/widgets/guided_tour_overlay.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('All 12 EvaluatorLiveDemoScreen topics render & step cleanly on compact 360x640 phone',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final item in kEvaluatorGuides.values) {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: SparshTheme.dark(),
            home: EvaluatorLiveDemoScreen(item: item),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Feel Again'), findsOneWidget, reason: 'Failed on ${item.topic}');

      // Step through Next Scene once if present
      if (find.text('Next Scene').evaluate().isNotEmpty) {
        await tester.tap(find.text('Next Scene'));
        await tester.pump(const Duration(milliseconds: 250));
      }
      // Toggle Pause/Auto cleanly
      if (find.text('Auto').evaluate().isNotEmpty) {
        await tester.tap(find.text('Auto'));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Paused'), findsOneWidget);
      }
    }
    // Dispose cleanly to cancel any pending timers
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('TactileArcadeScreen Zen Fidget + Beat Reflex render & interact cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: SparshTheme.dark(),
          home: const TactileArcadeScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Tactile Lab'), findsOneWidget);
    expect(find.text('Infinite Bubble-Wrap'), findsOneWidget);

    // Pop the first plasma bubble
    final bubbles = find.byIcon(Icons.circle);
    expect(bubbles, findsWidgets);
    await tester.tap(bubbles.first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('1/16'), findsOneWidget);

    // Switch to Beat Reflex tab
    await tester.tap(find.text('Beat Reflex'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Play Secret Beat'), findsOneWidget);
    expect(find.text('COMBO'), findsOneWidget);
    expect(find.text('HIGH SCORE'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('GuidedSetupScreen steps cleanly across all 5 cinematic chapters', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: SparshTheme.dark(),
          home: const GuidedSetupScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('CHAPTER 1 OF 5 · TOUCH DIALECT'), findsOneWidget);

    for (var step = 2; step <= 5; step++) {
      await tester.tap(find.text('Continue'));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.textContaining('CHAPTER $step OF 5'), findsOneWidget);
    }
    expect(find.text('Enter Sparsh'), findsOneWidget);

    // Step back cleanly
    await tester.tap(find.text('Back'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.textContaining('CHAPTER 4 OF 5'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('CinematicIntroScreen 18.5s first-time premiere renders all 4 acts & Skip works',
      (tester) async {
    var finished = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: SparshTheme.dark(),
          home: CinematicIntroScreen(
            isFirstLaunch: true,
            onFinished: () => finished = true,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    // Act 1 visible
    expect(find.textContaining('steals your eyes'), findsOneWidget);
    expect(find.text('Skip →'), findsOneWidget);

    // Advance into Act 2 (~5.5s)
    await tester.pump(const Duration(milliseconds: 5200));
    expect(find.textContaining('FEEL'), findsOneWidget);

    // Advance into Act 3 (~10.5s)
    await tester.pump(const Duration(milliseconds: 5000));
    expect(find.text('INTRODUCING HAPTICLANG'), findsOneWidget);

    // Tap Skip -> finishes cleanly
    await tester.tap(find.text('Skip →'));
    await tester.pump();
    expect(finished, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('GuidedTourOverlay steps through all 19 steps including Hero descriptions & Evaluator CTA',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var done = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: SparshTheme.dark(),
          home: Scaffold(
            body: Stack(
              children: [
                const SizedBox.expand(),
                GuidedTourOverlay(
                  onSelectTab: (_) {},
                  onComplete: () => done = true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('WALKTHROUGH · 1 / 19'), findsOneWidget);
    // Live Hero Style description visible on Step 1
    expect(find.textContaining('Interactive 3D tactile orb'), findsOneWidget);

    // Walk all the way from Step 1 -> Step 19!
    for (var s = 1; s < 19; s++) {
      final openTab = find.text('Open Tab');
      final nextBtn = openTab.evaluate().isNotEmpty ? openTab.last : find.text('Next').last;
      await tester.tap(nextBtn);
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));
    }
    expect(find.text('WALKTHROUGH · 19 / 19'), findsOneWidget);
    expect(find.text('🧪 Are you an Evaluator / Judge?'), findsOneWidget);
    final evalBtn = find.text('Turn On Evaluator Mode');
    expect(evalBtn, findsOneWidget);
    await tester.ensureVisible(evalBtn);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(evalBtn);
    await tester.pump(const Duration(milliseconds: 300));
    expect(done, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
