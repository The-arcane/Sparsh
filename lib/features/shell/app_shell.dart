import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_pill_nav.dart';
import '../feelings/feelings_screen.dart';
import '../pocket/pocket_mode_screen.dart';
import '../sense/sense_screen.dart';
import '../today/today_screen.dart';
import '../touches/touches_screen.dart';
import '../you/you_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with WidgetsBindingObserver {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkTileLaunch();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkTileLaunch();
  }

  Future<void> _checkTileLaunch() async {
    final target = await ref.read(relayBridgeProvider).consumeLaunchTarget();
    if (target == 'pocket' && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const PocketModeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;

    Widget bodyForTab(int idx) {
      switch (idx) {
        case 0:
          return const TodayScreen();
        case 1:
          return const TouchesScreen();
        case 2:
          return const FeelingsScreen();
        default:
          return const SenseScreen();
      }
    }

    return Scaffold(
      extendBody: false,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.primary,
                boxShadow: [
                  BoxShadow(color: scheme.primary.withValues(alpha: 0.6), blurRadius: 8),
                ],
              ),
            ),
            const SizedBox(width: 9),
            const Text('Sparsh'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: 'You & Settings',
              icon: CircleAvatar(
                radius: 16,
                backgroundColor: scheme.primary.withValues(alpha: 0.18),
                child: Icon(Icons.person_rounded, size: 19, color: scheme.primary),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const YouScreen()),
              ),
            ),
          ),
        ],
      ),
      body: AuroraBackground(
        child: SafeArea(
          bottom: false,
          child: AnimatedSwitcher(
            duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
                ? Duration.zero
                : const Duration(milliseconds: 220),
            child: KeyedSubtree(
              key: ValueKey(_tabIndex),
              child: bodyForTab(_tabIndex),
            ),
          ),
        ),
      ),
      bottomNavigationBar: GlassPillNav(
        selectedIndex: _tabIndex,
        onSelected: (i) => setState(() => _tabIndex = i),
        items: const [
          GlassNavItem(
            icon: Icons.auto_awesome_outlined,
            activeIcon: Icons.auto_awesome_rounded,
            label: 'Today',
          ),
          GlassNavItem(
            icon: Icons.music_note_outlined,
            activeIcon: Icons.music_note_rounded,
            label: 'Touches',
          ),
          GlassNavItem(
            icon: Icons.favorite_border_rounded,
            activeIcon: Icons.favorite_rounded,
            label: 'Feelings',
          ),
          GlassNavItem(
            icon: Icons.hearing_outlined,
            activeIcon: Icons.hearing_rounded,
            label: 'Sense',
          ),
        ],
      ),
    );
  }
}
