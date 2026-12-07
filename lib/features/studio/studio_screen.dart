import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../widgets/spring_press.dart';
import '../lab/lab_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../status/tactile_status_sheet.dart';
import '../tapback/tapback_screen.dart';

/// Clean hub for advanced HapticLang tools & judge demos so the primary consumer tabs
/// stay serene and uncluttered while keeping every technical capability 1 tap away.
class StudioScreen extends ConsumerWidget {
  const StudioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final caps = ref.watch(capabilitiesProvider).valueOrNull;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Haptic Studio')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Explore how Sparsh turns meaning into touch, test two-way tapping, '
              'or inspect your phone’s vibration motor.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            _StudioTile(
              icon: Icons.science_outlined,
              title: 'Sparsh Lab (Message Composer)',
              subtitle: 'Build any custom message, inspect JSON, waveform & compiled decoding.',
              badge: 'Level B Decode',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SparshLabScreen()),
              ),
            ),
            const SizedBox(height: 10),
            _StudioTile(
              icon: Icons.touch_app_rounded,
              title: 'Two-Way Tap-Back',
              subtitle: 'Tap a rhythm on screen — Sparsh understands it and echoes it back.',
              badge: 'Level C Input',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TapBackDecoderScreen()),
              ),
            ),
            const SizedBox(height: 10),
            _StudioTile(
              icon: Icons.memory_rounded,
              title: 'Hardware Capabilities & Haptic Echo',
              subtitle: caps != null
                  ? '${caps.manufacturer} ${caps.model} · Android ${caps.androidRelease} · ${caps.detectedTier.name.toUpperCase()} tier'
                  : 'Inspect vibration motor capabilities & run live tier tests.',
              badge: caps?.detectedTier.name.toUpperCase() ?? 'PROBE',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const OnboardingScreen(startAtCapabilities: true),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _StudioTile(
              icon: Icons.schedule_rounded,
              title: 'Eyes-Free Time & Battery',
              subtitle: 'Feel the current time or battery level silently in your pocket.',
              badge: 'Daily Utility',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TactileStatusScreen()),
              ),
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.verified_user_outlined, color: scheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '100% on-device processing. Zero cloud servers, zero telemetry, and Airplane-Mode ready.',
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudioTile extends StatelessWidget {
  const _StudioTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SpringPress(
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: scheme.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(title, style: textTheme.titleMedium),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: scheme.outline),
                          ),
                          child: Text(
                            badge,
                            style: textTheme.bodyMedium?.copyWith(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: textTheme.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, color: scheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}
