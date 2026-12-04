import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/spec.dart';
import '../../widgets/tactile_orb_3d.dart';
import '../../widgets/waveform_view.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.startAtCapabilities = false});

  final bool startAtCapabilities;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late int _step;
  String? _lastPlayStatus;
  bool _bgTestScheduled = false;
  bool _echoRunning = false;
  String? _echoSummary;
  int _orbPulse = 0;

  @override
  void initState() {
    super.initState();
    _step = widget.startAtCapabilities ? 1 : 0;
  }

  Future<void> _playSample(SemanticMessage msg, {HardwareTier? forceTier}) async {
    final HardwareTier tier = forceTier ?? ref.read(effectiveTierProvider);
    final profile = ref.read(userProfileProvider);
    final ctx = ref.read(environmentContextProvider);
    final pattern = ref.read(hapticCompilerProvider).compile(
          message: msg,
          tier: tier,
          profile: profile,
          context: ctx,
        );
    final res = await ref.read(hapticBridgeProvider).playPattern(pattern);
    if (mounted) {
      setState(() {
        _lastPlayStatus = res.played
            ? 'Played via ${res.mode} (${pattern.totalMs} ms)'
            : 'Playback failed: ${res.reason}';
      });
    }
  }

  Future<void> _scheduleScreenOffTest() async {
    final tier = ref.read(effectiveTierProvider);
    final pattern = ref.read(hapticCompilerProvider).compile(
          message: const NotificationMessage(
            eventType: NotifyEventType.message,
            senderTier: SenderTier.favourite,
            urgency: Urgency.high,
          ),
          tier: tier,
          usage: 'notification',
        );
    final ok = await ref.read(hapticBridgeProvider).scheduleDelayedTest(
          delayMs: 5000,
          pattern: pattern,
        );
    if (mounted) {
      setState(() {
        _bgTestScheduled = ok;
        _lastPlayStatus = ok
            ? 'Scheduled in 5s with USAGE_NOTIFICATION — lock screen now to test!'
            : 'Failed to schedule delayed test.';
      });
    }
  }

  Future<void> _runHapticEcho() async {
    setState(() {
      _echoRunning = true;
      _echoSummary = 'Hold phone steady — measuring actuator pulse...';
    });
    final res = await ref.read(hapticBridgeProvider).runHapticEchoCheck();
    if (!mounted) return;
    if (res['supported'] == true) {
      final detected = res['detected'] == true;
      final base = res['baselinePeakMs2'];
      final vib = res['vibrationPeakMs2'];
      final samples = res['sampleCount'];
      setState(() {
        _echoRunning = false;
        _echoSummary = detected
            ? 'Haptic Echo Verified (Level C): baseline $base m/s² → vibration $vib m/s² ($samples sensor samples).'
            : 'Haptic Echo inconclusive: baseline $base m/s² vs vibration $vib m/s² ($samples samples). Place phone flat or hold steady.';
      });
    } else {
      setState(() {
        _echoRunning = false;
        _echoSummary = 'Haptic Echo unavailable: ${res['reason']}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final capsAsync = ref.watch(capabilitiesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.startAtCapabilities ? 'Hardware Capabilities' : 'Sparsh'),
        actions: [
          if (!widget.startAtCapabilities)
            TextButton(
              onPressed: () => ref.read(onboardingCompleteProvider.notifier).complete(),
              child: const Text('Skip'),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_step == 0) ...[
              const SizedBox(height: 8),
              Center(
                child: TactileOrb3D(
                  size: 164,
                  pulseTrigger: _orbPulse,
                  onTap: () {
                    setState(() => _orbPulse++);
                    _playSample(
                      const NavigationMessage(
                        direction: Direction.right,
                        distance: DistanceBand.near,
                        urgency: Urgency.normal,
                        confirm: true,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Feel who, what and where — without looking.',
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(
                'Sparsh turns ordinary phone vibrations into HapticLang: a learnable, '
                'hardware-adaptive touch language that runs 100% offline on your device.',
                style: textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              Builder(builder: (context) {
                const welcomeMsg = NavigationMessage(
                  direction: Direction.right,
                  distance: DistanceBand.near,
                  urgency: Urgency.normal,
                  confirm: true,
                );
                final preview = ref.read(hapticCompilerProvider).compile(
                      message: welcomeMsg,
                      tier: ref.watch(effectiveTierProvider),
                    );
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Your first HapticLang message', style: textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(welcomeMsg.summary, style: textTheme.bodyMedium),
                        const SizedBox(height: 12),
                        HapticWaveformView(pattern: preview),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _playSample(welcomeMsg),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Feel This Message'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (_lastPlayStatus != null) ...[
                const SizedBox(height: 12),
                Text(_lastPlayStatus!, style: textTheme.bodyMedium),
              ],
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => setState(() => _step = 1),
                  child: const Text('Inspect Device Hardware'),
                ),
              ),
            ] else ...[
              Text('Detected Vibration Hardware', style: textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Real capabilities queried from Android Vibrator APIs on this phone.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              capsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Capability probe error: $e'),
                  ),
                ),
                data: (caps) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _CapRow('Device', '${caps.manufacturer} ${caps.model}'),
                            _CapRow('Android', 'Android ${caps.androidRelease} (API ${caps.sdkInt})'),
                            _CapRow('Detected Tier', caps.detectedTier.name.toUpperCase(),
                                highlight: true),
                            _CapRow('Vibration Motor', caps.hasVibrator ? 'Yes' : 'No'),
                            _CapRow('Amplitude Control', caps.hasAmplitudeControl ? 'Supported' : 'Not supported'),
                            _CapRow('Composition API', caps.supportsComposition ? 'Supported' : 'Not supported'),
                            _CapRow(
                              'Primitives',
                              caps.supportedPrimitives.entries
                                  .where((e) => e.value)
                                  .map((e) => e.key)
                                  .join(', ')
                                  .ifEmpty('None'),
                            ),
                            _CapRow(
                              'Envelope Effects (API 36+)',
                              caps.areEnvelopeEffectsSupported ? 'Supported' : 'Not supported',
                            ),
                            const Divider(height: 24),
                            Text(caps.frequencyDisclosure, style: textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Live Hardware Verification', style: textTheme.titleMedium),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final t in [
                                  HardwareTier.rich,
                                  HardwareTier.amplitude,
                                  HardwareTier.binary,
                                ])
                                  OutlinedButton(
                                    onPressed: () => _playSample(
                                      const NavigationMessage(
                                        direction: Direction.left,
                                        distance: DistanceBand.mid,
                                        urgency: Urgency.normal,
                                      ),
                                      forceTier: t,
                                    ),
                                    child: Text('Test ${t.name.toUpperCase()}'),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _scheduleScreenOffTest,
                                icon: const Icon(Icons.screen_lock_portrait_rounded),
                                label: Text(_bgTestScheduled
                                    ? 'Lock Screen Now (Fires in 5s)'
                                    : 'Screen-Off Test (Fires After 5s Delay)'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _echoRunning ? null : _runHapticEcho,
                                icon: const Icon(Icons.sensors_rounded),
                                label: Text(_echoRunning
                                    ? 'Measuring Actuator Pulse...'
                                    : 'Haptic Echo (Actuator Sensor Check)'),
                              ),
                            ),
                            if (_echoSummary != null) ...[
                              const SizedBox(height: 8),
                              Text(_echoSummary!, style: textTheme.bodyMedium),
                            ],
                            if (_lastPlayStatus != null) ...[
                              const SizedBox(height: 10),
                              Text(_lastPlayStatus!,
                                  style: textTheme.bodyMedium?.copyWith(color: scheme.primary)),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (!widget.startAtCapabilities)
                      FilledButton(
                        onPressed: () =>
                            ref.read(onboardingCompleteProvider.notifier).complete(),
                        child: const Text('Continue to Sparsh'),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CapRow extends StatelessWidget {
  const _CapRow(this.label, this.value, {this.highlight = false});
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: highlight ? scheme.primary : scheme.onSurface,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

extension _EmptyFallback on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
