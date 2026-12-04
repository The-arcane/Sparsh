import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../beacon/beacon_screen.dart';
import '../insights/insights_screen.dart';
import '../lab/lab_screen.dart';
import '../learn/learn_screen.dart';
import '../relay/relay_screen.dart';
import '../settings/settings_screen.dart';
import '../test/recognition_test_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final tierOverride = ref.watch(developerTierOverrideProvider);
    final scheme = Theme.of(context).colorScheme;

    const titles = ['Learn', 'Relay', 'Beacon', 'Insights'];

    Widget bodyForTab(int idx) {
      switch (idx) {
        case 0:
          return LearnScreen(
            onOpenPractice: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const RecognitionTestScreen(practiceMode: true),
              ),
            ),
            onOpenAssessment: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const RecognitionTestScreen(practiceMode: false),
              ),
            ),
            onOpenLab: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SparshLabScreen()),
            ),
          );
        case 1:
          return const RelayScreen();
        case 2:
          return const BeaconScreen();
        default:
          return InsightsScreen(
            onOpenTest: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const RecognitionTestScreen(practiceMode: false),
              ),
            ),
          );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Sparsh · ${titles[_tabIndex]}'),
        actions: [
          IconButton(
            tooltip: 'Sparsh Lab (Semantic Composer)',
            icon: const Icon(Icons.science_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SparshLabScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Settings, Privacy & Help',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (tierOverride != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: scheme.primary.withValues(alpha: 0.16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Developer Fallback Preview: ${tierOverride.name.toUpperCase()} tier (simulated)',
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(color: scheme.primary),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        ref.read(developerTierOverrideProvider.notifier).state = null,
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ),
          Expanded(child: bodyForTab(_tabIndex)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school_rounded),
            label: 'Learn',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_active_outlined),
            selectedIcon: Icon(Icons.notifications_active_rounded),
            label: 'Relay',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Beacon',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'Insights',
          ),
        ],
      ),
    );
  }
}
