import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers.dart';
import '../../hapticlang/spec.dart';
import '../../platform/relay_bridge.dart';
import '../calibration/calibration_screen.dart';
import '../onboarding/onboarding_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const _contextChannel = EventChannel('com.sparsh.app/context');
  bool _liveSensors = false;
  StreamSubscription<dynamic>? _ctxSub;
  String _sensorReadout = 'Manual mode active';

  @override
  void dispose() {
    _ctxSub?.cancel();
    super.dispose();
  }

  void _toggleLiveSensors(bool enable) {
    _ctxSub?.cancel();
    setState(() => _liveSensors = enable);
    if (!enable) {
      setState(() => _sensorReadout = 'Manual mode active');
      return;
    }
    _ctxSub = _contextChannel.receiveBroadcastStream().listen((event) {
      if (event is Map && mounted) {
        final proxNear = event['proximityNear'] == true;
        final lux = (event['lightLux'] as num?)?.toDouble() ?? 100.0;
        final motion = (event['motionEnergy'] as num?)?.toDouble() ?? 0.0;
        final inferred = (proxNear && lux < 10.0)
            ? EnvironmentContext.pocket
            : (motion > 1.8 ? EnvironmentContext.walking : EnvironmentContext.quiet);
        ref.read(environmentContextProvider.notifier).state = inferred;
        setState(() {
          _sensorReadout =
              'Live foreground sensors → ${inferred.name.toUpperCase()} (prox=${proxNear ? 'near' : 'far'}, light=${lux.round()} lx, motion=${motion.toStringAsFixed(1)})';
        });
      }
    });
  }

  Future<void> _deleteAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete All Local Data?'),
        content: const Text(
          'This permanently erases all recognition trials, saved beacons, haptic history, '
          'lesson progress, and calibration profiles from this phone.',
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
    await RelayBridge().clearNativeEvents();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await ref.read(userProfileProvider.notifier).resetToDefaults();
    ref.invalidate(allTrialsProvider);
    ref.invalidate(savedBeaconsProvider);
    ref.invalidate(completedLessonsProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All local Sparsh data deleted.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final participantId = ref.watch(activeParticipantIdProvider);
    final envCtx = ref.watch(environmentContextProvider);
    final themeMode = ref.watch(themeModeProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings · Privacy · Help')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Active Profile ($participantId)', style: textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final pid in kParticipantIds)
                          ChoiceChip(
                            label: Text(pid),
                            selected: participantId == pid,
                            onSelected: (_) =>
                                ref.read(activeParticipantIdProvider.notifier).state = pid,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Base Tempo T: ${profile.baseUnitMs} ms', style: textTheme.labelLarge),
                    Slider(
                      value: profile.baseUnitMs.toDouble(),
                      min: kMinBaseUnitMs.toDouble(),
                      max: kMaxBaseUnitMs.toDouble(),
                      divisions: 13,
                      onChanged: (v) => ref
                          .read(userProfileProvider.notifier)
                          .update(profile.copyWith(baseUnitMs: v.round())),
                    ),
                    Text('Intensity Floor: ${(profile.intensityFloor * 100).round()}%',
                        style: textTheme.labelLarge),
                    Slider(
                      value: profile.intensityFloor,
                      min: 0.15,
                      max: 0.75,
                      divisions: 12,
                      onChanged: (v) => ref
                          .read(userProfileProvider.notifier)
                          .update(profile.copyWith(intensityFloor: v)),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const CalibrationScreen()),
                          ),
                          child: const Text('Recalibrate'),
                        ),
                        OutlinedButton(
                          onPressed: () =>
                              ref.read(userProfileProvider.notifier).resetToDefaults(),
                          child: const Text('Restore Defaults'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Environmental Context Adaptation', style: textTheme.titleMedium),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Live Foreground Sensors'),
                      subtitle: Text(_sensorReadout),
                      value: _liveSensors,
                      onChanged: _toggleLiveSensors,
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final c in EnvironmentContext.values)
                          ChoiceChip(
                            label: Text(c.name.toUpperCase()),
                            selected: envCtx == c,
                            onSelected: (_) {
                              if (_liveSensors) _toggleLiveSensors(false);
                              ref.read(environmentContextProvider.notifier).state = c;
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: SwitchListTile(
                title: const Text('Dark Mode'),
                subtitle: const Text('Switch between crisp Dark and warm Light themes'),
                value: themeMode == ThemeMode.dark,
                onChanged: (dark) => ref
                    .read(themeModeProvider.notifier)
                    .setMode(dark ? ThemeMode.dark : ThemeMode.light),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Privacy & Accessibility Transparency', style: textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      '• 100% Offline: Release APK contains NO android.permission.INTERNET.\n'
                      '• Zero Cloud / Zero Tracking: No accounts, servers, or analytics SDKs.\n'
                      '• Notification Privacy: Message text is never persisted; only category & timestamp metadata.\n'
                      '• Accessibility Limitation: TalkBack covers audio/screen-reader navigation, '
                      'which alone does not cover all deafblind needs without a Braille display. '
                      'Co-design with deafblind users is a planned post-hackathon phase.',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const OnboardingScreen(startAtCapabilities: true),
                            ),
                          ),
                          icon: const Icon(Icons.memory_rounded),
                          label: const Text('Hardware Probe'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _deleteAllData,
                          icon: const Icon(Icons.delete_forever_rounded),
                          label: const Text('Delete All Data'),
                        ),
                      ],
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
