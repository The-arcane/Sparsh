import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sparsh/core/theme.dart';
import 'package:sparsh/features/ai/smart_ai_screen.dart';
import 'package:sparsh/features/beacon/beacon_radar_painter.dart';
import 'package:sparsh/features/lab/lab_screen.dart';
import 'package:sparsh/features/onboarding/onboarding_screen.dart';
import 'package:sparsh/features/settings/settings_screen.dart';
import 'package:sparsh/features/shell/app_shell.dart';
import 'package:sparsh/features/status/tactile_status_sheet.dart';
import 'package:sparsh/features/studio/studio_screen.dart';
import 'package:sparsh/features/tapback/tapback_screen.dart';
import 'package:sparsh/widgets/cinematic_intro.dart';
import 'package:sparsh/widgets/tactile_orb_3d.dart';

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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'sparsh_onboarding_done': true});
  });

  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    testWidgets('Renders all flagship screens cleanly in ${mode.name} mode', (tester) async {
      await tester.pumpWidget(_wrap(const AppShell(), mode: mode));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Sparsh · Learn'), findsOneWidget);
      expect(find.text('Start Test'), findsOneWidget);
      expect(find.text('Smart AI'), findsOneWidget);
      expect(find.byType(TactileOrb3D), findsOneWidget);

      await tester.pumpWidget(_wrap(const StudioScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Haptic Studio'), findsOneWidget);
      expect(find.text('Sparsh Lab (Message Composer)'), findsOneWidget);

      await tester.pumpWidget(_wrap(const SmartAiScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Smart Offline AI'), findsOneWidget);

      await tester.pumpWidget(_wrap(const SparshLabScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Sparsh Lab · Composer'), findsOneWidget);

      await tester.pumpWidget(_wrap(const TapBackDecoderScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Tap-Back Rhythm Decoder'), findsOneWidget);

      await tester.pumpWidget(_wrap(const TactileStatusScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Eyes-Free Status Cues'), findsOneWidget);

      await tester.pumpWidget(_wrap(const OnboardingScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Feel who, what and where — without looking.'), findsOneWidget);

      await tester.pumpWidget(_wrap(const SettingsScreen(), mode: mode));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Settings · Privacy · Help'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(const Scaffold(body: Center(child: BeaconRadar3D(relativeAngleDeg: 45))), mode: mode),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(BeaconRadar3D), findsOneWidget);
    });
  }

  testWidgets('CinematicIntroScreen auto-skips cleanly when disableAnimations is true', (tester) async {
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

  testWidgets('AppShell renders cleanly at 200% accessibility text scale in Light Mode', (tester) async {
    await tester.pumpWidget(_wrap(const AppShell(), mode: ThemeMode.light, textScale: 2.0));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Learn'), findsWidgets);
  });
}
