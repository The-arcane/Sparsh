import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/feeling_codec.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/touch_wave_canvas.dart';

/// Tab 3: Send a Feeling — tap a rhythm or pick a preset, share a 100% CLEAN
/// WhatsApp message (touch hidden in invisible zero-width Unicode — ZERO ugly codes!),
/// and your friend's Sparsh phone plays that exact touch automatically even with screen off!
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
  int _wavePulse = 0;

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  void _onPadDown() {
    HapticFeedback.mediumImpact();
    setState(() {
      _pressing = true;
      _downAt = DateTime.now();
      _wavePulse++;
    });
  }

  void _onPadUp() {
    if (!_pressing || _downAt == null) return;
    final now = DateTime.now();
    final dur = now.difference(_downAt!).inMilliseconds.clamp(50, 360);
    final gap = _lastUpAt == null
        ? 0
        : _downAt!.difference(_lastUpAt!).inMilliseconds.clamp(35, 385);
    final strength = dur > 210 ? 3 : (dur > 110 ? 2 : 1);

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
    setState(() => _wavePulse++);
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

  Future<void> _testInvisibleDecode(List<FeelingPulse> pulses, String title) async {
    final userName = ref.read(sparshSettingsProvider).userName;
    final msg = _codec.buildShareText(
      senderName: userName.isEmpty ? 'Your friend' : userName,
      label: title,
      pulses: pulses,
    );
    final decoded = _codec.decodeFromText(msg);
    if (decoded != null) {
      await _playPulses(decoded, title, const Color(0xFFFFB020));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Decoded ${decoded.length} invisible pulses from clean text: "$msg"',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sparshSettingsProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final who = settings.userName.trim().isEmpty ? 'Your friend' : settings.userName.trim();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 108),
      children: [
        Text('Send a Feeling', style: textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Share a clean message on WhatsApp — the touch is woven invisibly inside, so your friend’s phone plays it in their pocket.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 14),

        // Live Kinetic Feeling Canvas (Tap Your Own)
        GlassCard(
          accentColor: scheme.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('✨', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Tap Your Own Feeling', style: textTheme.titleMedium),
                  ),
                  if (_recorded.isNotEmpty)
                    TextButton(
                      onPressed: () => setState(() {
                        _recorded.clear();
                        _lastUpAt = null;
                      }),
                      child: const Text('Clear'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TouchWaveCanvas(
                color: scheme.primary,
                intensity: _pressing ? 1.1 : 0.65,
                pulseTrigger: _wavePulse,
                height: 64,
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTapDown: (_) => _onPadDown(),
                onTapUp: (_) => _onPadUp(),
                onTapCancel: _onPadUp,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 110),
                  width: double.infinity,
                  height: 124,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _pressing
                          ? [
                              scheme.primary.withValues(alpha: 0.35),
                              scheme.secondary.withValues(alpha: 0.25),
                            ]
                          : [
                              scheme.surfaceContainerHighest.withValues(alpha: 0.55),
                              scheme.surfaceContainerHighest.withValues(alpha: 0.25),
                            ],
                    ),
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
                        size: 36,
                        color: _pressing ? scheme.primary : textTheme.bodyMedium?.color,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _recorded.isEmpty
                            ? 'Tap or hold here to record your rhythm'
                            : '${_recorded.length} pulse${_recorded.length == 1 ? '' : 's'} recorded',
                        style: textTheme.titleMedium,
                      ),
                      Text(
                        'Quick tap = soft · Hold = warm squeeze',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _labelCtrl,
                decoration: InputDecoration(
                  labelText: 'Message label',
                  isDense: true,
                  filled: true,
                  fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              // Clean WhatsApp Preview (shows ZERO ugly codes!)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF25D366).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF25D366).withValues(alpha: 0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '💛 $who sent you "${_labelCtrl.text.trim().isEmpty ? 'a Feeling' : _labelCtrl.text.trim()}" on Sparsh',
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Clean message · touch hidden invisibly inside (no ugly codes)',
                      style: textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF25D366),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (_recorded.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _playPulses(_recorded, _labelCtrl.text, scheme.primary),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Feel'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () =>
                          _testInvisibleDecode(_recorded, _labelCtrl.text.trim()),
                      child: const Text('Test'),
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: () => _sharePulses(_recorded, _labelCtrl.text),
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text('Send'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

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
      ],
    );
  }
}
