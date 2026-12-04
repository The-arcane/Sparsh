import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers.dart';
import 'core/theme.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SparshApp()));
}

class SparshApp extends ConsumerWidget {
  const SparshApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final onboarded = ref.watch(onboardingCompleteProvider);

    return MaterialApp(
      title: 'Sparsh',
      debugShowCheckedModeBanner: false,
      theme: SparshTheme.light(),
      darkTheme: SparshTheme.dark(),
      themeMode: themeMode,
      home: onboarded ? const AppShell() : const OnboardingScreen(),
    );
  }
}
