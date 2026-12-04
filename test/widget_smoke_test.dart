import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sparsh/core/theme.dart';
import 'package:sparsh/features/ai/smart_ai_screen.dart';
import 'package:sparsh/features/lab/lab_screen.dart';
import 'package:sparsh/features/onboarding/onboarding_screen.dart';
import 'package:sparsh/features/settings/settings_screen.dart';
import 'package:sparsh/features/shell/app_shell.dart';
import 'package:sparsh/features/status/tactile_status_sheet.dart';
import 'package:sparsh/features/tapback/tapback_screen.dart';

Widget _wrap(Widget child, {ThemeMode mode = ThemeMode.dark, double textScale = 1.0}) {
  return ProviderScope(
    child: MaterialApp(
      theme: SparshTheme.light(),
      darkTheme: SparshTheme.dark(),
      themeMode: mode,
      builder: (context, widget) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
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
    testWidgets('Renders core screens cleanly in ${mode.name} mode without errors', (tester) async {
      await tester.pumpWidget(_wrap(const AppShell(), mode: mode));
      await tester.pumpAndSettle();
      expect(find.text('Sparsh · Learn'), findsOneWidget);
      expect(find.text('Start Recognition Test'), findsOneWidget);
      expect(find.text('Smart AI'), findsOneWidget);

      await tester.pumpWidget(_wrap(const SmartAiScreen(), mode: mode));
      await tester.pumpAndSettle();
      expect(find.text('Smart Offline AI'), findsOneWidget);

      await tester.pumpWidget(_wrap(const SparshLabScreen(), mode: mode));
      await tester.pumpAndSettle();
      expect(find.text('Sparsh Lab · Composer'), findsOneWidget);

      await tester.pumpWidget(_wrap(const TapBackDecoderScreen(), mode: mode));
      await tester.pumpAndSettle();
      expect(find.text('Tap-Back Rhythm Decoder'), findsOneWidget);

      await tester.pumpWidget(_wrap(const TactileStatusScreen(), mode: mode));
      await tester.pumpAndSettle();
      expect(find.text('Eyes-Free Status Cues'), findsOneWidget);

      await tester.pumpWidget(_wrap(const OnboardingScreen(), mode: mode));
      await tester.pumpAndSettle();
      expect(find.text('Feel who, what and where — without looking.'), findsOneWidget);

      await tester.pumpWidget(_wrap(const SettingsScreen(), mode: mode));
      await tester.pumpAndSettle();
      expect(find.text('Settings · Privacy · Help'), findsOneWidget);
    });
  }

  testWidgets('AppShell renders cleanly at 200% accessibility text scale', (tester) async {
    await tester.pumpWidget(_wrap(const AppShell(), mode: ThemeMode.light, textScale: 2.0));
    await tester.pumpAndSettle();
    expect(find.text('Learn'), findsWidgets);
  });
}
