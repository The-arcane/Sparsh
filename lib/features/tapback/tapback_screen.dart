import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/compiled_decoder.dart';
import '../../hapticlang/spec.dart';
import '../../hapticlang/vocabulary.dart';
import '../../widgets/waveform_view.dart';

/// Decoding Level C (Interactive Two-Way Tap-Back Rhythm Decoder):
/// Lets a user tap a HapticLang rhythm directly on a large tactile pad
/// (Short tap < 190ms = S, Press-hold >= 190ms = L, Pause > 420ms = new slot)
/// and decodes it through the same [CompiledPatternDecoder].
class TapBackDecoderScreen extends ConsumerStatefulWidget {
  const TapBackDecoderScreen({super.key});

  @override
  ConsumerState<TapBackDecoderScreen> createState() => _TapBackDecoderScreenState();
}

class _TapBackDecoderScreenState extends ConsumerState<TapBackDecoderScreen> {
  static const int _longThresholdMs = 190;
  static const int _slotGapMs = 420;

  final List<List<PulseKind>> _slots = [];
  DateTime? _pressDownAt;
  DateTime? _lastReleaseAt;
  bool _pressing = false;

  SemanticMessage? _decodedMessage;
  HapticPattern? _decodedPattern;
  String? _decodeError;

  void _onPadDown() {
    setState(() {
      _pressing = true;
      _pressDownAt = DateTime.now();
      _decodeError = null;
    });
  }

  void _onPadUp() {
    if (_pressDownAt == null) return;
    final now = DateTime.now();
    final pressMs = now.difference(_pressDownAt!).inMilliseconds;
    final kind = pressMs >= _longThresholdMs ? PulseKind.long : PulseKind.short;

    final startNewSlot = _slots.isEmpty ||
        (_lastReleaseAt != null &&
            _pressDownAt!.difference(_lastReleaseAt!).inMilliseconds >= _slotGapMs);

    setState(() {
      _pressing = false;
      if (startNewSlot) {
        _slots.add([kind]);
      } else {
        _slots.last.add(kind);
      }
      _lastReleaseAt = now;
      _decodedMessage = null;
      _decodedPattern = null;
    });
  }

  void _clear() {
    setState(() {
      _slots.clear();
      _pressDownAt = null;
      _lastReleaseAt = null;
      _decodedMessage = null;
      _decodedPattern = null;
      _decodeError = null;
    });
  }

  Future<void> _decodeTappedRhythm() async {
    if (_slots.isEmpty) return;
    // Synthesise a normalised HapticPattern from the tapped S/L slots and feed it
    // through CompiledPatternDecoder (no symbolic metadata shortcut!).
    const t = kDefaultBaseUnitMs;
    final segments = <HapticSegment>[];
    var cursor = 0;
    for (var sIdx = 0; sIdx < _slots.length; sIdx++) {
      final slot = _slots[sIdx];
      for (var pIdx = 0; pIdx < slot.length; pIdx++) {
        final dur = slot[pIdx] == PulseKind.short ? (t * 0.85).round() : (t * 3.2).round();
        segments.add(HapticSegment(startMs: cursor, durationMs: dur, amplitude: 220));
        cursor += dur;
        if (pIdx < slot.length - 1) cursor += (t * 1.35).round();
      }
      if (sIdx < _slots.length - 1) cursor += (t * 3.6).round();
    }

    final rawPattern = HapticPattern(
      tier: HardwareTier.binary,
      usage: 'notification',
      segments: segments,
      baseUnitMsUsed: t,
      humanDescription: 'Tapped rhythm',
    );

    try {
      final decoded = const CompiledPatternDecoder().decode(rawPattern);
      final compiled = ref.read(hapticCompilerProvider).compile(
            message: decoded,
            tier: ref.read(effectiveTierProvider),
            profile: ref.read(userProfileProvider),
            context: ref.read(environmentContextProvider),
          );
      setState(() {
        _decodedMessage = decoded;
        _decodedPattern = compiled;
        _decodeError = null;
      });
      await ref.read(hapticBridgeProvider).playPattern(compiled);
    } on FormatException catch (e) {
      setState(() {
        _decodedMessage = null;
        _decodedPattern = null;
        _decodeError = 'Not a valid HapticLang phrase yet (${e.message}). Try 2 slots (e.g. L · S-L for Confirm Positive).';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final slotText = _slots.isEmpty
        ? 'Tap below to begin'
        : _slots
            .map((s) => '[${s.map((p) => p == PulseKind.short ? 'S' : 'L').join('-')}]')
            .join('  ·  ');

    return Scaffold(
      appBar: AppBar(title: const Text('Tap-Back Rhythm Decoder')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Two-Way Tactile Input: Short tap = S, hold = L, pause ~0.5s between slots.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Quick Examples to Try:', style: textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      '• Confirm Positive (Normal): [L]  pause  [S-L]\n'
                      '• Confirm Negative (High): [S-S-S]  pause  [L-S]\n'
                      '• Favourite Message (Normal): [L]  pause  [S-S]  pause  [L-S]',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Semantics(
              label: 'Tactile rhythm input pad. Tap short for S, press and hold for L.',
              button: true,
              child: GestureDetector(
                onTapDown: (_) => _onPadDown(),
                onTapUp: (_) => _onPadUp(),
                onTapCancel: _onPadUp,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 90),
                  height: 190,
                  decoration: BoxDecoration(
                    color: _pressing
                        ? scheme.primary.withValues(alpha: 0.25)
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: _pressing ? scheme.primary : scheme.outline,
                      width: _pressing ? 2.5 : 1.2,
                    ),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.touch_app_rounded,
                          size: 48,
                          color: _pressing ? scheme.primary : scheme.onSurface,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _pressing ? 'HOLDING (L)...' : 'TAP (S)  /  HOLD (L)',
                          style: textTheme.titleMedium?.copyWith(
                            color: _pressing ? scheme.primary : scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(slotText, style: textTheme.labelLarge, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _slots.isEmpty ? null : _decodeTappedRhythm,
                    icon: const Icon(Icons.hearing_rounded),
                    label: const Text('Decode & Echo'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: _slots.isEmpty ? null : _clear,
                  icon: const Icon(Icons.clear_rounded),
                  label: const Text('Clear'),
                ),
              ],
            ),
            if (_decodeError != null) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(_decodeError!,
                      style: textTheme.bodyMedium?.copyWith(color: scheme.error)),
                ),
              ),
            ],
            if (_decodedMessage != null && _decodedPattern != null) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.verified_rounded, color: scheme.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text('Decoded Semantic Message', style: textTheme.titleMedium),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(_decodedMessage!.summary, style: textTheme.titleLarge),
                      const SizedBox(height: 10),
                      HapticWaveformView(pattern: _decodedPattern!, height: 60),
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
