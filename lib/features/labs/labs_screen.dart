import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hapticlang_sdk/hapticlang_sdk.dart' as sdk;

import '../../core/providers.dart';
import '../../core/tour_anchors.dart';
import '../../widgets/glass_card.dart';
import '../ai/sparsh_touch_ai_sheet.dart';
import '../feelings/feelings_screen.dart';
import '../life/breathe_screen.dart';
import '../life/focus_shield_screen.dart';
import '../life/safe_walk_screen.dart';
import '../life/silent_alarm_screen.dart';
import '../life/tactile_arcade_screen.dart';
import '../pocket/pocket_mode_screen.dart';
import '../sense/sense_screen.dart';

/// Tab 4 · LABS — Example Applications built on top of the Sparsh HapticLang Layer.
/// Keeps the core language experience uncluttered while preserving every companion mode
/// plus live Prior-Art Exporters (Android VibrationEffect, Apple AHAP, ISO-23090-31, Haptic.js).
class LabsScreen extends ConsumerWidget {
  const LabsScreen({super.key});

  Future<void> _showExportersSheet(BuildContext context) async {
    const msg = sdk.NavigationMessage(
      direction: sdk.Direction.left,
      distance: sdk.DistanceBand.near,
      urgency: sdk.Urgency.high,
      confirm: true,
    );
    const compiler = sdk.HapticLangCompiler();
    const exporters = sdk.HapticLangExporters();
    final pat = compiler.compile(message: msg, tier: sdk.HardwareTier.rich);

    final ahap = exporters.toPrettyJson(exporters.toAppleAhap(pat));
    final iso = exporters.toPrettyJson(exporters.toIso23090Descriptor(msg, pat));
    final hapticJs = exporters.toHapticJsPattern(pat);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Text('Prior-Art Waveform Exporters', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'HapticLang encodes meaning above waveform formats and compiles cleanly to Haptic.js, Apple AHAP, Android VibrationEffect, and ISO/IEC 23090-31 descriptors.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Text('Haptic.js Pattern Notation', style: Theme.of(ctx).textTheme.titleSmall),
            const SizedBox(height: 4),
            SelectableText(hapticJs, style: const TextStyle(fontFamily: 'monospace')),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text('Apple Core Haptics (.ahap)', style: Theme.of(ctx).textTheme.titleSmall),
                ),
                TextButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: ahap));
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('Copied AHAP JSON ✓')),
                    );
                  },
                  child: const Text('Copy'),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(ahap, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
            ),
            const SizedBox(height: 12),
            Text('ISO/IEC 23090-31 Semantic Extension', style: Theme.of(ctx).textTheme.titleSmall),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(iso, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final showResearchTools = ref.watch(
      sparshSettingsProvider.select((s) => s.expertMode || s.isEvaluatorActive),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
      children: [
        Text('Explore Modes', style: textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Everyday eyes-free utilities built on Sparsh.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 14),
        if (showResearchTools)
          _LabItem(
            emoji: '📤',
            title: 'Waveform Exporters (AHAP · ISO · Haptic.js)',
            subtitle: 'Inspect & copy standard waveform outputs compiled from semantic JSON.',
            color: const Color(0xFF00D68F),
            onTap: () => _showExportersSheet(context),
          ),
        KeyedSubtree(
          key: TourAnchors.labsHub,
          child: Column(
            children: [
              _LabItem(
                emoji: '🎛️',
                title: 'Touch Studio & Autopilot',
                subtitle: 'Create custom vibration patterns or run English/Hinglish shortcuts offline.',
                color: const Color(0xFF8B5CF6),
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => const SparshTouchAiStudioSheet(events: []),
                ),
              ),
              _LabItem(
                emoji: '📡',
                title: 'Sound Radar & Find My Way',
                subtitle: 'Offline fire alarm, doorbell & baby cry vibration alerts plus compass homing.',
                color: const Color(0xFF38BDF8),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('Sound Radar & Wayfinding')),
                      body: const SenseScreen(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        _LabItem(
          emoji: '✨',
          title: 'Secret Touch Canvas',
          subtitle: 'Draw a hug or heartbeat and send it silently inside any WhatsApp or SMS text.',
          color: const Color(0xFFFF4D6D),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => Scaffold(
                appBar: AppBar(title: const Text('Feelings Canvas')),
                body: const FeelingsScreen(),
              ),
            ),
          ),
        ),
        _LabItem(
          emoji: '⚡',
          title: 'Tactile Playground (Crown, Bubbles & Reflex)',
          subtitle: 'Spin the tactile dial, pop bubble wrap, and test your Beat Reflex streak.',
          color: const Color(0xFF2DD4BF),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TactileArcadeScreen()),
          ),
        ),
        _LabItem(
          emoji: '🧘',
          title: 'Breathe 3D',
          subtitle: 'Eyes-closed 4-phase tactile breathing synced to a calm 3D ring.',
          color: const Color(0xFF00C2FF),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BreatheScreen()),
          ),
        ),
        _LabItem(
          emoji: '⏰',
          title: 'Silent Alarm · Focus Shield · Safe Walk · Pocket Mode',
          subtitle: 'Gentle wake-ups, distraction blocker, safe walk check-ins & pocket lock.',
          color: const Color(0xFFF59E0B),
          onTap: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            builder: (ctx) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.alarm_rounded),
                    title: const Text('Silent Alarm'),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SilentAlarmScreen()),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.timer_outlined),
                    title: const Text('Focus Shield'),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const FocusShieldScreen()),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.health_and_safety_outlined),
                    title: const Text('Safe Walk'),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SafeWalkScreen()),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.visibility_off_outlined),
                    title: const Text('Safe Pocket Mode'),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const PocketModeScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LabItem extends StatelessWidget {
  const _LabItem({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        accentColor: color,
        onTap: onTap,
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color),
          ],
        ),
      ),
    );
  }
}
