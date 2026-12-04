import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers.dart';
import 'core/theme.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/app_shell.dart';
import 'widgets/cinematic_intro.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SparshApp()));
}

class SparshApp extends ConsumerStatefulWidget {
  const SparshApp({super.key, this.skipIntro = false});

  final bool skipIntro;

  @override
  ConsumerState<SparshApp> createState() => _SparshAppState();
}

class _SparshAppState extends ConsumerState<SparshApp> {
  late bool _showIntro;

  @override
  void initState() {
    super.initState();
    _showIntro = !widget.skipIntro;
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final onboarded = ref.watch(onboardingCompleteProvider);

    return MaterialApp(
      title: 'Sparsh',
      debugShowCheckedModeBanner: false,
      theme: SparshTheme.light(),
      darkTheme: SparshTheme.dark(),
      themeMode: themeMode,
      themeAnimationDuration: const Duration(milliseconds: 260),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        child: _showIntro
            ? CinematicIntroScreen(
                key: const ValueKey('intro'),
                onFinished: () {
                  if (mounted) setState(() => _showIntro = false);
                },
              )
            : (onboarded
                ? const AppShell(key: ValueKey('shell'))
                : const OnboardingScreen(key: ValueKey('onboarding'))),
      ),
    );
  }
}
