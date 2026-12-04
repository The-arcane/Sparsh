import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers.dart';
import '../../hapticlang/intent_parser.dart';
import '../../hapticlang/spec.dart';
import '../../hapticlang/urgency_classifier.dart';
import '../../platform/relay_bridge.dart';
import '../../widgets/waveform_view.dart';

class SmartAiScreen extends ConsumerStatefulWidget {
  const SmartAiScreen({super.key});

  @override
  ConsumerState<SmartAiScreen> createState() => _SmartAiScreenState();
}

class _SmartAiScreenState extends ConsumerState<SmartAiScreen>
    with SingleTickerProviderStateMixin {
  final _ctrl = TextEditingController(text: 'Mom: Call me ASAP stuck outside!');
  final _bridge = RelayBridge();
  late final AnimationController _playhead;

  OfflineUrgencyClassifier _classifier = OfflineUrgencyClassifier();
  ParsedIntentResult? _parsed;
  HapticPattern? _pattern;

  static const _quickSamples = [
    'Mom: Call me ASAP stuck outside!',
    'Turn left in 15 meters, urgent!',
    'Bank Alert: OTP 482910 for UPI',
    'Team standup reminder at 10 AM tomorrow',
    'Flat 50% off festive sale coupon today only!',
  ];

  @override
  void initState() {
    super.initState();
    _playhead = AnimationController(vsync: this);
    _loadModel();
  }

  @override
  void dispose() {
    _playhead.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _loadModel() async {
    final prefs = await SharedPreferences.getInstance();
    final taughtRaw = prefs.getString('sparsh_ai_taught');
    if (taughtRaw != null) {
      try {
        final decoded = (jsonDecode(taughtRaw) as List)
            .map((e) => UserTaughtExample.fromJson((e as Map).cast<String, dynamic>()))
            .toList();
        _classifier = OfflineUrgencyClassifier(userExamples: decoded);
      } catch (_) {}
    }
    _runClassify(play: false);
  }

  Future<void> _runClassify({bool play = true}) async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    final parsed = OfflineIntentParser(_classifier).parse(text);
    final pat = ref.read(hapticCompilerProvider).compile(
          message: parsed.message,
          tier: ref.read(effectiveTierProvider),
          profile: ref.read(userProfileProvider),
          context: ref.read(environmentContextProvider),
        );
    if (mounted) {
      setState(() {
        _parsed = parsed;
        _pattern = pat;
      });
    }
    if (play) {
      _playhead.duration = Duration(milliseconds: pat.totalMs.clamp(250, 4000));
      _playhead.forward(from: 0);
      await ref.read(hapticBridgeProvider).playPattern(pat);
    }
  }

  Future<void> _syncModelToRelay() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'sparsh_ai_taught',
      jsonEncode(_classifier.userExamples.map((e) => e.toJson()).toList()),
    );
    await _bridge.syncRelayTable(
      compiler: ref.read(hapticCompilerProvider),
      tier: ref.read(effectiveTierProvider),
      profile: ref.read(userProfileProvider),
      context: ref.read(environmentContextProvider),
      enabled: prefs.getBool('sparsh_relay_active') ?? false,
      favourites: prefs.getStringList('sparsh_relay_favs') ?? const [],
      allowCalls: prefs.getBool('sparsh_relay_calls') ?? true,
      allowMessages: prefs.getBool('sparsh_relay_msgs') ?? true,
      allowCalendar: prefs.getBool('sparsh_relay_cal') ?? true,
      allowAlerts: prefs.getBool('sparsh_relay_alerts') ?? false,
      aiUrgencyEnabled: prefs.getBool('sparsh_relay_ai') ?? true,
      muteLowPromo: prefs.getBool('sparsh_relay_mute_promo') ?? true,
      classifier: _classifier,
    );
  }

  Future<void> _teach(Urgency label) async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _classifier.teachExample(text, label);
    await _syncModelToRelay();
    await _runClassify(play: true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Learned as ${label.name.toUpperCase()} & synced to background Relay!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final parsed = _parsed;
    final p = parsed?.urgencyPrediction;

    return Scaffold(
      appBar: AppBar(title: const Text('Smart Offline AI')),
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
                    Text('Why This Matters in Your Pocket', style: textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      'When your screen is off, Sparsh reads incoming alerts in RAM (<1 ms, 0 internet, never saved) — '
                      'silently muting 50% off spam while buzzing urgently for emergencies, VIPs & OTPs.',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Model: Multinomial Naive Bayes (${_classifier.baseDocCount} base + '
                      '${_classifier.userTaughtCount} taught · ${_classifier.vocabSize} words) + Intent Parser',
                      style: textTheme.bodyMedium?.copyWith(color: scheme.primary),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('Try a Real-World Sentence:', style: textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final sample in _quickSamples)
                  ActionChip(
                    label: Text(sample, overflow: TextOverflow.ellipsis),
                    onPressed: () {
                      _ctrl.text = sample;
                      _runClassify(play: true);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Type any message or direction',
                hintText: 'e.g. Turn left in 15m urgent, or UPI OTP',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => _runClassify(play: true),
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('Understand & Feel Haptic Cue'),
            ),
            if (parsed != null && p != null && _pattern != null) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              parsed.message.summary,
                              style: textTheme.titleMedium?.copyWith(
                                color: parsed.message.urgency == Urgency.high
                                    ? scheme.error
                                    : scheme.primary,
                              ),
                            ),
                          ),
                          Text(
                            '${p.latencyMicros} µs',
                            style: textTheme.labelLarge,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final h in parsed.extractedHints) Chip(label: Text(h)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _ProbBar('Urgent (High)', p.probabilities[Urgency.high] ?? 0, scheme.error),
                      _ProbBar('Normal', p.probabilities[Urgency.normal] ?? 0, scheme.primary),
                      _ProbBar('Promo / Spam (Low)', p.probabilities[Urgency.low] ?? 0, scheme.outline),
                      const SizedBox(height: 12),
                      AnimatedBuilder(
                        animation: _playhead,
                        builder: (_, _) => HapticWaveformView(
                          pattern: _pattern!,
                          progress: _playhead.isAnimating ? _playhead.value : null,
                          height: 60,
                          isUrgent: parsed.message.urgency == Urgency.high,
                        ),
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
                      Text('Teach Your Phone Live (On-Device Learning)',
                          style: textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        'Want Sparsh to treat a personal word (like "hostel" or "viva") as Urgent or Spam? '
                        'Tap below — it retrains instantly and updates background Relay.',
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () => _teach(Urgency.high),
                            child: const Text('Teach: Urgent'),
                          ),
                          OutlinedButton(
                            onPressed: () => _teach(Urgency.normal),
                            child: const Text('Teach: Normal'),
                          ),
                          OutlinedButton(
                            onPressed: () => _teach(Urgency.low),
                            child: const Text('Teach: Spam'),
                          ),
                          if (_classifier.userTaughtCount > 0)
                            TextButton(
                              onPressed: () async {
                                _classifier.clearUserExamples();
                                await _syncModelToRelay();
                                await _runClassify(play: false);
                              },
                              child: const Text('Reset Taught'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProbBar extends StatelessWidget {
  const _ProbBar(this.label, this.prob, this.color);
  final String label;
  final double prob;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              Text('${(prob * 100).round()}%', style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: prob.clamp(0.0, 1.0)),
            duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
                ? Duration.zero
                : const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
            builder: (_, val, _) => LinearProgressIndicator(
              value: val,
              minHeight: 7,
              borderRadius: BorderRadius.circular(4),
              color: color,
              backgroundColor:
                  Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}
