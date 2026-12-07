import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/evaluator_mode.dart';
import '../../core/providers.dart';
import '../../core/tour_anchors.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_pill_nav.dart';
import '../../widgets/guided_tour_overlay.dart';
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
    _maybeAutoStartTour();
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

  Future<void> _maybeAutoStartTour() async {
    final prefs = await SharedPreferences.getInstance();
    final onboarded = prefs.getBool('sparsh_v2_setup_done') ?? false;
    final tourDone = prefs.getBool('sparsh_tour_completed') ?? false;
    if (onboarded && !tourDone && mounted) {
      ref.read(activeTourProvider.notifier).state = true;
    }
  }

  Future<void> _finishTour() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sparsh_tour_completed', true);
    if (mounted) {
      ref.read(activeTourProvider.notifier).state = false;
    }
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
    final showTour = ref.watch(activeTourProvider);
    final evaluatorActive = ref.watch(sparshSettingsProvider.select((s) => s.isEvaluatorActive));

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

    return Stack(
      children: [
        Scaffold(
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
                Flexible(
                  child: Text(
                    evaluatorActive ? 'Sparsh' : 'Sparsh · HapticLang',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            actions: [
              if (evaluatorActive)
                Builder(
                  builder: (_) {
                    final testedCount = ref.watch(testedEvaluatorTopicsProvider).length;
                    final totalCount = kEvaluatorGuides.length;
                    final allDone = testedCount >= totalCount;
                    final pillColor = allDone ? const Color(0xFF00D68F) : const Color(0xFFF59E0B);
                    return Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: ActionChip(
                        visualDensity: VisualDensity.compact,
                        backgroundColor: pillColor.withValues(alpha: 0.18),
                        side: BorderSide(color: pillColor),
                        label: Text(
                          'EVAL $testedCount/$totalCount',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: pillColor,
                          ),
                        ),
                        onPressed: () => showEvaluatorQuickMap(
                          context,
                          ref,
                          onJumpToTab: (t) => setState(() => _tabIndex = t),
                        ),
                      ),
                    );
                  },
                ),
              IconButton(
                tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  key: TourAnchors.youAvatar,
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
            items: [
              const GlassNavItem(
                icon: Icons.auto_awesome_outlined,
                activeIcon: Icons.auto_awesome_rounded,
                label: 'Pulse',
              ),
              GlassNavItem(
                icon: Icons.view_in_ar_outlined,
                activeIcon: Icons.view_in_ar_rounded,
                label: '3D Studio',
                anchorKey: TourAnchors.navStudio,
              ),
              GlassNavItem(
                icon: Icons.touch_app_outlined,
                activeIcon: Icons.touch_app_rounded,
                label: 'Canvas',
                anchorKey: TourAnchors.navCanvas,
              ),
              GlassNavItem(
                icon: Icons.radar_outlined,
                activeIcon: Icons.radar_rounded,
                label: 'Radar',
                anchorKey: TourAnchors.navRadar,
              ),
            ],
          ),
        ),
        if (showTour)
          GuidedTourOverlay(
            onSelectTab: (i) {
              if (mounted) setState(() => _tabIndex = i);
            },
            onComplete: _finishTour,
            onOpenProfile: () {
              if (mounted) {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const YouScreen()),
                );
              }
            },
          ),
      ],
    );
  }
}
