import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/feeling_codec.dart';
import '../../widgets/glass_card.dart';

/// Tab 3: Send a Feeling — tap a rhythm or pick a preset, share via WhatsApp,
/// and your friend's Sparsh phone plays that exact touch automatically (even screen off!).
class FeelingsScreen extends ConsumerStatefulWidget {
  const FeelingsScreen({super.key});

  @override
  ConsumerState<FeelingsScreen> createState() => _FeelingsScreenState();
}

class _FeelingsScreenState extends ConsumerState<FeelingsScreen> {
  final _codec = const FeelingCodec();
  final _labelCtrl = TextEditingController(text: 'Thinking of you');
  final List<FeelingPulse> _recorded = [];
  DateTime? _downAt;
  DateTime? _lastUpAt;
  bool _pressing = false;

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  void _onPadDown() {
    setState(() {
      _pressing = true;
      _downAt = DateTime.now();
    });
  }

  void _onPadUp() {
    if (!_pressing || _downAt == null) return;
    final now = DateTime.now();
    final dur = now.difference(_downAt!).inMilliseconds.clamp(50, 420);
    final gap = _lastUpAt == null
        ? 0
        : _downAt!.difference(_lastUpAt!).inMilliseconds.clamp(35, 520);
    final strength = dur > 220 ? 3 : (dur > 110 ? 2 : 1);

    setState(() {
      _pressing = false;
      _lastUpAt = now;
      if (_recorded.length < 8) {
        _recorded.add(
          FeelingPulse(gapBeforeMs: gap, durationMs: dur, strength: strength),
        );
      }
    });
  }

  Future<void> _playPulses(List<FeelingPulse> pulses, String title, Color color) async {
    final pat = _codec.toPattern(
      pulses,
      tier: ref.read(effectiveTierProvider),
      label: title,
    );
    await playWithRipple(ref, pat, color: color, isImportant: true);
  }

  Future<void> _sharePulses(List<FeelingPulse> pulses, String title) async {
    final userName = ref.read(sparshSettingsProvider).userName;
    final shareText = _codec.buildShareText(
      senderName: userName.isEmpty ? 'Your friend' : userName,
      label: title,
      pulses: pulses,
    );
    await ref.read(relayBridgeProvider).shareFeeling(shareText);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 108),
      children: [
        Text('Send a Feeling', style: textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Share a touch over WhatsApp — your friend’s phone plays it automatically, even in their pocket.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),

        // Quick Emotional Presets
        Text('Ready-to-Send Feelings', style: textTheme.titleLarge),
        const SizedBox(height: 10),
        for (final preset in kFeelingPresets)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              accentColor: scheme.primary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Text(preset.emoji, style: const TextStyle(fontSize: 30)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(preset.title, style: textTheme.titleMedium),
                        Text(preset.message, style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Feel ${preset.title}',
                    onPressed: () => _playPulses(preset.pulses, preset.title, scheme.primary),
                    icon: const Icon(Icons.play_arrow_rounded),
                  ),
                  FilledButton.tonal(
                    onPressed: () => _sharePulses(preset.pulses, preset.title),
                    child: const Text('Send'),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),

        // Record Your Own Custom Rhythm
        Text('Tap Your Own Feeling', style: textTheme.titleLarge),
        const SizedBox(height: 10),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _labelCtrl,
                decoration: InputDecoration(
                  labelText: 'Name this feeling',
                  isDense: true,
                  filled: true,
                  fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTapDown: (_) => _onPadDown(),
                onTapUp: (_) => _onPadUp(),
                onTapCancel: _onPadUp,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: double.infinity,
                  height: 140,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    color: _pressing
                        ? scheme.primary.withValues(alpha: 0.28)
                        : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    border: Border.all(
                      color: _pressing ? scheme.primary : scheme.outline,
                      width: _pressing ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.touch_app_rounded,
                        size: 38,
                        color: _pressing ? scheme.primary : textTheme.bodyMedium?.color,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _recorded.isEmpty
                            ? 'Tap or hold here to record up to 8 pulses'
                            : '${_recorded.length} pulse${_recorded.length == 1 ? '' : 's'} recorded',
                        style: textTheme.titleMedium,
                      ),
                      Text(
                        'Quick tap = gentle · Hold = warm squeeze',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              if (_recorded.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in _recorded)
                      Container(
                        width: p.durationMs > 180 ? 34 : 16,
                        height: 12,
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(
                            alpha: p.strength == 3 ? 1.0 : (p.strength == 2 ? 0.7 : 0.45),
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => setState(() {
                        _recorded.clear();
                        _lastUpAt = null;
                      }),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Clear'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => _playPulses(_recorded, _labelCtrl.text, scheme.primary),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Feel'),
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: () => _sharePulses(_recorded, _labelCtrl.text),
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text('Share'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
