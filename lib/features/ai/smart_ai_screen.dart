import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers.dart';
import '../../hapticlang/spec.dart';
import '../../hapticlang/urgency_classifier.dart';
import '../../platform/relay_bridge.dart';
import '../../widgets/waveform_view.dart';

class SmartAiScreen extends ConsumerStatefulWidget {
  const SmartAiScreen({super.key});

  @override
  ConsumerState<SmartAiScreen> createState() => _SmartAiScreenState();
}

class _SmartAiScreenState extends ConsumerState<SmartAiScreen> {
  final _ctrl = TextEditingController(text: 'Mom: Call me ASAP stuck outside!');
  final _bridge = RelayBridge();
  OfflineUrgencyClassifier _classifier = OfflineUrgencyClassifier();
  UrgencyPrediction? _pred;
  HapticPattern? _pattern;

  static const _quickSamples = [
    'Mom: Call me ASAP stuck outside!',
    'Bank Alert: Your OTP is 482910 for UPI payment',
    'Team standup reminder at 10 AM tomorrow',
    'Flat 50% off festive sale coupon today only!',
  ];

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  @override
  void dispose() {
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
    final pred = _classifier.predict(text);
    final pat = ref.read(hapticCompilerProvider).compile(
          message: NotificationMessage(
            eventType: NotifyEventType.message,
            senderTier: pred.urgency == Urgency.high ? SenderTier.favourite : SenderTier.known,
            urgency: pred.urgency,
          ),
          tier: ref.read(effectiveTierProvider),
          profile: ref.read(userProfileProvider),
          context: ref.read(environmentContextProvider),
        );
    if (mounted) {
      setState(() {
        _pred = pred;
        _pattern = pat;
      });
    }
    if (play) {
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
    final p = _pred;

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
                    Text('On-Device Notification Priority AI', style: textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      'Multinomial Naive Bayes running 100% offline in RAM (${_classifier.baseDocCount} base + '
                      '${_classifier.userTaughtCount} taught examples · ${_classifier.vocabSize} words · 0 internet). '
                      'Elevates urgent WhatsApp/SMS/OTPs to High Urgency and mutes promo spam automatically.',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('Tap a Real-World Example:', style: textTheme.labelLarge),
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
                labelText: 'Or type any message / notification',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => _runClassify(play: true),
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('Classify & Feel Haptic Cue'),
            ),
            if (p != null && _pattern != null) ...[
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
                          Text(
                            'Predicted: ${p.urgency.name.toUpperCase()}',
                            style: textTheme.titleLarge?.copyWith(
                              color: p.urgency == Urgency.high ? scheme.error : scheme.primary,
                            ),
                          ),
                          Text(
                            '${(p.confidence * 100).round()}% · ${p.latencyMicros} µs',
                            style: textTheme.labelLarge,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _ProbBar('Urgent (High)', p.probabilities[Urgency.high] ?? 0, scheme.error),
                      _ProbBar('Normal', p.probabilities[Urgency.normal] ?? 0, scheme.primary),
                      _ProbBar('Promo / Spam (Low)', p.probabilities[Urgency.low] ?? 0, scheme.outline),
                      if (p.matchedSignals.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('Matched words: ${p.matchedSignals.join(', ')}',
                            style: textTheme.bodyMedium),
                      ],
                      const SizedBox(height: 12),
                      HapticWaveformView(
                        pattern: _pattern!,
                        height: 60,
                        isUrgent: p.urgency == Urgency.high,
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
          LinearProgressIndicator(
            value: prob.clamp(0.0, 1.0),
            minHeight: 7,
            borderRadius: BorderRadius.circular(4),
            color: color,
          ),
        ],
      ),
    );
  }
}
