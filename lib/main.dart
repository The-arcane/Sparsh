import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers.dart';
import 'core/theme.dart';
import 'features/setup/guided_setup_screen.dart';
import 'features/shell/app_shell.dart';
import 'widgets/cinematic_intro.dart';
import 'widgets/feel_ripple_overlay.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SparshApp()));
}

class SparshApp extends ConsumerStatefulWidget {
  const SparshApp({super.key});

  @override
  ConsumerState<SparshApp> createState() => _SparshAppState();
}

class _SparshAppState extends ConsumerState<SparshApp> {
  bool _introFinished = false;

  @override
  Widget build(BuildContext context) {
    final onboarded = ref.watch(onboardingCompleteProvider);
    final themeMode = ref.watch(themeModeProvider);

    Widget home;
    if (!_introFinished) {
      home = CinematicIntroScreen(
        onFinished: () {
          if (mounted) setState(() => _introFinished = true);
        },
      );
    } else if (onboarded) {
      home = const AppShell();
    } else {
      home = const GuidedSetupScreen();
    }

    return MaterialApp(
      title: 'Sparsh',
      debugShowCheckedModeBanner: false,
      theme: SparshTheme.light(),
      darkTheme: SparshTheme.dark(),
      themeMode: themeMode,
      builder: (context, child) => FeelRippleOverlay(
        child: child ?? const SizedBox.shrink(),
      ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: KeyedSubtree(
          key: ValueKey('intro:$_introFinished|onboarded:$onboarded'),
          child: home,
        ),
      ),
    );
  }
}
