import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers.dart';
import '../../core/sparsh_neural_core.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_card.dart';
import '../ai/sparsh_touch_ai_sheet.dart';
import '../calibration/calibration_screen.dart';
import '../insights/insights_screen.dart';
import '../lab/lab_screen.dart';
import '../labs/labs_screen.dart';
import '../measure/measure_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../setup/guided_setup_screen.dart';
import '../story/story_mode_screen.dart';
import '../tapback/tapback_screen.dart';
import '../test/recognition_test_screen.dart';

/// Everyday "You" screen — clean personal preferences on top,
/// and an optional Expert Mode toggle (OFF by default) housing all research & judge tools.
class YouScreen extends ConsumerStatefulWidget {
  const YouScreen({super.key});

  @override
  ConsumerState<YouScreen> createState() => _YouScreenState();
}

class _YouScreenState extends ConsumerState<YouScreen> {
  late final TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: ref.read(sparshSettingsProvider).userName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _deleteEverything() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete all local data?'),
        content: const Text(
          'This erases your alert history, saved places, VIP list, and preferences from this phone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(databaseProvider).deleteAllData();
    await ref.read(relayBridgeProvider).clearNativeEvents();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await ref.read(sparshSettingsProvider.notifier).resetAll();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All local data erased.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sparshSettingsProvider);
    final notifier = ref.read(sparshSettingsProvider.notifier);
    final themeMode = ref.watch(themeModeProvider);
    final participant = ref.watch(activeParticipantIdProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('You')),
      body: AuroraBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            // 1. Story Mode Highlight (for judges & first-time friends)
            GlassCard(
              accentColor: scheme.primary,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StoryModeScreen()),
              ),
              child: Row(
                children: [
                  const Text('🎬', style: TextStyle(fontSize: 30)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('60-Second Story Mode', style: textTheme.titleMedium),
                        Text(
                          'Hand your phone to a friend or judge so they can feel Sparsh in one minute.',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.play_circle_filled_rounded, color: scheme.primary, size: 30),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 2. Personal Profile & Appearance
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Personal', style: textTheme.titleMedium),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Your name',
                      isDense: true,
                      filled: true,
                      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (v) => notifier.update(settings.copyWith(userName: v.trim())),
                  ),
                  const SizedBox(height: 14),
                  Text('Appearance', style: textTheme.bodyMedium),
                  const SizedBox(height: 6),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                      ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                      ButtonSegment(value: ThemeMode.system, label: Text('Auto')),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (s) =>
                        ref.read(themeModeProvider.notifier).setMode(s.first),
                  ),
                  const SizedBox(height: 14),
                  Text('Home Hero Style', style: textTheme.bodyMedium),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final opt in const [
                        ('core', '🌀 3D Core'),
                        ('shield', '🛡️ Touch Dial'),
                        ('spam', '🚫 Spam Shield'),
                        ('ai', '✨ AI Studio'),
                      ])
                        ChoiceChip(
                          label: Text(opt.$2),
                          selected: settings.heroStyle == opt.$1,
                          onSelected: (_) =>
                              notifier.update(settings.copyWith(heroStyle: opt.$1)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    switch (settings.heroStyle) {
                      'shield' =>
                        '🛡️ Touch Dial: Watch-style live dial showing Urgent, Normal & Quiet alerts at a glance.',
                      'spam' =>
                        '🚫 Spam Shield: Live promo-blocker dial showing how many marketing alerts Sparsh auto-silenced.',
                      'ai' =>
                        '✨ AI Studio: Inline English & Hinglish AI Translator right on home — feel any sentence offline.',
                      _ =>
                        '🌀 3D Core: Interactive 3D tactile orb that ripples to every pulse, with quick Turn, UPI & Hug pills.',
                    },
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Text('Touch Strength', style: textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  SegmentedButton<double>(
                    segments: const [
                      ButtonSegment(value: 0.55, label: Text('Soft')),
                      ButtonSegment(value: 0.95, label: Text('Medium')),
                      ButtonSegment(value: 1.25, label: Text('Strong')),
                    ],
                    selected: {
                      settings.strengthScale <= 0.7
                          ? 0.55
                          : (settings.strengthScale >= 1.1 ? 1.25 : 0.95),
                    },
                    onSelectionChanged: (sel) async {
                      final v = sel.first;
                      await notifier.update(settings.copyWith(strengthScale: v));
                      final pat = ref.read(iconicCompilerProvider).compile(
                            touch: IconicTouchId.chaChing,
                            tier: ref.read(effectiveTierProvider),
                            strengthScale: v,
                          );
                      await playWithRipple(
                        ref,
                        pat,
                        color: v <= 0.7
                            ? const Color(0xFF2DD4BF)
                            : (v >= 1.1 ? const Color(0xFFFF4D6D) : scheme.primary),
                        isImportant: v >= 1.1,
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 3. VIP People & Quiet Hours
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text('VIP People (Warm Hug)', style: textTheme.titleMedium),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final name = await ref.read(relayBridgeProvider).pickContact();
                          if (name != null) await notifier.addVip(name);
                        },
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                  if (settings.favourites.isEmpty)
                    Text(
                      'No VIPs yet — add Mom, Dad, or close friends without sharing your contact list.',
                      style: textTheme.bodyMedium,
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final vip in settings.favourites)
                          InputChip(
                            label: Text('🤗 $vip'),
                            onDeleted: () => notifier.removeVip(vip),
                          ),
                      ],
                    ),
                  const Divider(height: 24),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Silence Promos & Offers'),
                    subtitle: const Text('Smart on-device filter mutes coupon spam'),
                    value: settings.mutePromos,
                    onChanged: (v) => notifier.update(settings.copyWith(mutePromos: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Quiet Hours (11 PM – 7 AM)'),
                    subtitle: const Text('Only Important & VIP alerts buzz while you sleep'),
                    value: settings.quietEnabled,
                    onChanged: (v) => notifier.update(settings.copyWith(quietEnabled: v)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 4. Offline Touch AI, Privacy & Setup
            GlassCard(
              child: Column(
                children: [
                  Builder(builder: (context) {
                    final core = ref.watch(sparshNeuralCoreProvider);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.auto_awesome_rounded,
                        color: core.isNeuralLoaded
                            ? const Color(0xFF00D68F)
                            : const Color(0xFF8B5CF6),
                      ),
                      title: const Text('Offline Touch Engine'),
                      subtitle: Text(
                        '${core.activeCoreTitle} · Zero INTERNET permission',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SparshNeuralCoreHubScreen(),
                        ),
                      ),
                    );
                  }),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.shield_outlined),
                    title: const Text('100% Offline & Private'),
                    subtitle: const Text(
                      'Zero internet permission · Zero contacts permission · Messages stay in memory only.',
                    ),
                    trailing: const Icon(Icons.info_outline_rounded, size: 20),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Privacy & Data Safety'),
                        content: const Text(
                          'Sparsh HapticLang is built with ZERO internet permission and zero cloud servers.\n\n'
                          '• Data collected: None\n'
                          '• Data shared with third parties: None\n'
                          '• Notifications & Sound Sense audio: Processed live in phone memory only, never uploaded.\n'
                          '• Study CSV Export: Strictly manual & voluntary via Android Share Sheet.\n'
                          '• One-tap wipe: Delete Everything erases all local preferences and history immediately.',
                        ),
                        actions: [
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Got it'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.explore_outlined),
                    title: const Text('Guided App Walkthrough'),
                    subtitle: const Text('Step-by-step tour of every screen & touch'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      ref.read(activeTourProvider.notifier).state = true;
                      Navigator.of(context).pop();
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.auto_fix_high_rounded),
                    title: const Text('Run Guided Setup Again'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const GuidedSetupScreen()),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_outline_rounded, color: scheme.error),
                    title: Text('Delete Everything', style: TextStyle(color: scheme.error)),
                    onTap: _deleteEverything,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            if (kEnableEvaluatorModeOption) ...[
              GlassCard(
                accentColor: settings.evaluatorMode ? const Color(0xFFF59E0B) : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Research & Demo Overlays'),
                      subtitle: const Text(
                        'Optional subtle info guides across screens for live demos & walkthroughs',
                      ),
                      value: settings.evaluatorMode,
                      onChanged: (v) => notifier.update(settings.copyWith(evaluatorMode: v)),
                    ),
                    if (settings.evaluatorMode) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Orange "i" badges are now live on Pulse, 3D Studio, Canvas, Radar, and all 6 daily modes. Tap the EVAL pill in the top bar for the full feature map.',
                        style: textTheme.bodySmall?.copyWith(color: const Color(0xFFF59E0B)),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // 5. Expert Mode (OFF by default — keeps consumer UI 100% jargon-free while giving judges 1-tap access!)
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Expert Mode'),
                    subtitle: const Text('Show developer lab, study tests, and hardware check'),
                    value: settings.expertMode,
                    onChanged: (v) => notifier.update(settings.copyWith(expertMode: v)),
                  ),
                  if (settings.expertMode) ...[
                    const Divider(height: 18),
                    Text('Study Participant', style: textTheme.bodyMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final pid in kParticipantIds)
                          ChoiceChip(
                            label: Text(pid),
                            selected: participant == pid,
                            onSelected: (_) =>
                                ref.read(activeParticipantIdProvider.notifier).state = pid,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _ExpertRow(
                      icon: Icons.sensors_rounded,
                      title: 'Research, SDK & Self-Decode Hub',
                      subtitle: '60s blind challenge, 200Hz self-decode, JND, SDK Intent log & 3-condition CSV',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('Research & SDK Hub')),
                            body: const MeasureScreen(),
                          ),
                        ),
                      ),
                    ),
                    _ExpertRow(
                      icon: Icons.code_rounded,
                      title: 'Waveform Exporters & Labs',
                      subtitle: 'Apple AHAP, ISO/IEC 23090-31, Haptic.js exporters & companion tools',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('Exporters & Labs')),
                            body: const LabsScreen(),
                          ),
                        ),
                      ),
                    ),
                    _ExpertRow(
                      icon: Icons.science_rounded,
                      title: 'Sparsh Lab',
                      subtitle: 'Compose messages, inspect schema & fallback tiers',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SparshLabScreen()),
                      ),
                    ),
                    _ExpertRow(
                      icon: Icons.quiz_rounded,
                      title: 'Official Recognition Test',
                      subtitle: '16-trial blind assessment for P01–P04 study',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RecognitionTestScreen(practiceMode: false),
                        ),
                      ),
                    ),
                    _ExpertRow(
                      icon: Icons.insights_rounded,
                      title: 'Insights & CSV Export',
                      subtitle: 'Confusion heatmap, Wilson CI & Shannon IT bits',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('Insights')),
                            body: InsightsScreen(
                              onOpenTest: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const RecognitionTestScreen(practiceMode: false),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    _ExpertRow(
                      icon: Icons.touch_app_rounded,
                      title: 'Two-Way Tap-Back',
                      subtitle: 'Tap rhythms to decode & echo back',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const TapBackDecoderScreen()),
                      ),
                    ),
                    _ExpertRow(
                      icon: Icons.tune_rounded,
                      title: 'Adaptive Tempo Calibration',
                      subtitle: '2-down-1-up psychophysical staircase',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CalibrationScreen()),
                      ),
                    ),
                    _ExpertRow(
                      icon: Icons.memory_rounded,
                      title: 'Phone Vibration Check',
                      subtitle: 'Inspect motor capabilities & Haptic Echo check',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const OnboardingScreen(startAtCapabilities: true),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpertRow extends StatelessWidget {
  const _ExpertRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
