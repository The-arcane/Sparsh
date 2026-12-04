import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/codec.dart';
import '../../hapticlang/compiled_decoder.dart';
import '../../hapticlang/spec.dart';
import '../../hapticlang/vocabulary.dart';
import '../../widgets/waveform_view.dart';

class SparshLabScreen extends ConsumerStatefulWidget {
  const SparshLabScreen({super.key});

  @override
  ConsumerState<SparshLabScreen> createState() => _SparshLabScreenState();
}

class _SparshLabScreenState extends ConsumerState<SparshLabScreen> {
  MessageCategory _category = MessageCategory.navigation;
  Urgency _urgency = Urgency.normal;
  Direction _direction = Direction.right;
  DistanceBand _distance = DistanceBand.mid;
  bool _confirm = false;
  NotifyEventType _eventType = NotifyEventType.message;
  SenderTier _senderTier = SenderTier.favourite;
  bool _positive = true;
  String? _lastPlaybackInfo;

  SemanticMessage _buildMessage() => switch (_category) {
        MessageCategory.navigation => NavigationMessage(
            direction: _direction,
            distance: _distance,
            urgency: _urgency,
            confirm: _confirm,
          ),
        MessageCategory.notification => NotificationMessage(
            eventType: _eventType,
            senderTier: _senderTier,
            urgency: _urgency,
          ),
        MessageCategory.confirmation => ConfirmationMessage(
            positive: _positive,
            urgency: _urgency,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final msg = _buildMessage();
    final codec = const HapticSymbolicCodec();
    final glyphs = codec.encode(msg);
    final tier = ref.watch(effectiveTierProvider);
    final tierOverride = ref.watch(developerTierOverrideProvider);
    final profile = ref.watch(userProfileProvider);
    final ctx = ref.watch(environmentContextProvider);

    final pattern = ref.read(hapticCompilerProvider).compile(
          message: msg,
          tier: tier,
          profile: profile,
          context: ctx,
        );
    final compiledDecoded = const CompiledPatternDecoder().decode(pattern);
    final roundTripOk = compiledDecoded == msg;

    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Sparsh Lab · Composer')),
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
                    Text('1. Construct Semantic Message', style: textTheme.titleMedium),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final c in MessageCategory.values)
                          ChoiceChip(
                            label: Text(c.name.toUpperCase()),
                            selected: _category == c,
                            onSelected: (_) => setState(() => _category = c),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Urgency', style: textTheme.bodyMedium),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final u in Urgency.values)
                          ChoiceChip(
                            label: Text(u.name.toUpperCase()),
                            selected: _urgency == u,
                            onSelected: (_) => setState(() => _urgency = u),
                          ),
                      ],
                    ),
                    if (_category == MessageCategory.navigation) ...[
                      const SizedBox(height: 12),
                      Text('Direction', style: textTheme.bodyMedium),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final d in Direction.values)
                            ChoiceChip(
                              label: Text(d.name.toUpperCase()),
                              selected: _direction == d,
                              onSelected: (_) => setState(() => _direction = d),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('Distance Band', style: textTheme.bodyMedium),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final dist in DistanceBand.values)
                            ChoiceChip(
                              label: Text(dist.name.toUpperCase()),
                              selected: _distance == dist,
                              onSelected: (_) => setState(() => _distance = dist),
                            ),
                        ],
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Arrival Confirmation'),
                        value: _confirm,
                        onChanged: (v) => setState(() => _confirm = v),
                      ),
                    ] else if (_category == MessageCategory.notification) ...[
                      const SizedBox(height: 12),
                      Text('Event Type', style: textTheme.bodyMedium),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final ev in NotifyEventType.values)
                            ChoiceChip(
                              label: Text(ev.name.toUpperCase()),
                              selected: _eventType == ev,
                              onSelected: (_) => setState(() => _eventType = ev),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('Sender Tier', style: textTheme.bodyMedium),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final s in SenderTier.values)
                            ChoiceChip(
                              label: Text(s.name.toUpperCase()),
                              selected: _senderTier == s,
                              onSelected: (_) => setState(() => _senderTier = s),
                            ),
                        ],
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Positive Confirmation'),
                        value: _positive,
                        onChanged: (v) => setState(() => _positive = v),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('2. Context & Hardware Tier', style: textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final c in EnvironmentContext.values)
                          ChoiceChip(
                            label: Text(c.name.toUpperCase()),
                            selected: ctx == c,
                            onSelected: (_) =>
                                ref.read(environmentContextProvider.notifier).state = c,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          label: const Text('Detected Hardware'),
                          selected: tierOverride == null,
                          onSelected: (_) =>
                              ref.read(developerTierOverrideProvider.notifier).state = null,
                        ),
                        for (final t in [
                          HardwareTier.rich,
                          HardwareTier.amplitude,
                          HardwareTier.binary,
                        ])
                          ChoiceChip(
                            label: Text('Dev Preview: ${t.name.toUpperCase()}'),
                            selected: tierOverride == t,
                            onSelected: (_) =>
                                ref.read(developerTierOverrideProvider.notifier).state = t,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '3. Compiled Waveform (${pattern.totalMs} ms · T=${pattern.baseUnitMsUsed} ms · ${tier.name.toUpperCase()})',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    HapticWaveformView(
                      pattern: pattern,
                      isUrgent: _urgency == Urgency.high,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final g in glyphs)
                          Chip(
                            label: Text(
                                '${HapticVocabulary.of(g).label} (${HapticVocabulary.of(g).rhythmCode})'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () async {
                              final res = await ref.read(hapticBridgeProvider).playPattern(pattern);
                              if (mounted) {
                                setState(() {
                                  _lastPlaybackInfo = res.played
                                      ? 'Played via ${res.mode}'
                                      : 'Failed: ${res.reason}';
                                });
                              }
                            },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Play'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: () => ref.read(hapticBridgeProvider).cancel(),
                          icon: const Icon(Icons.stop_rounded),
                          label: const Text('Stop'),
                        ),
                      ],
                    ),
                    if (_lastPlaybackInfo != null) ...[
                      const SizedBox(height: 8),
                      Text(_lastPlaybackInfo!,
                          style: textTheme.bodyMedium?.copyWith(color: scheme.primary)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          roundTripOk ? Icons.verified_rounded : Icons.error_outline_rounded,
                          color: roundTripOk ? scheme.primary : scheme.error,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '4. Compiled-Pattern Decoded Output (Level B)',
                            style: textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      compiledDecoded.summary,
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Decoded strictly from raw timing segments without symbolic metadata.',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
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
                        Text('5. HapticLang v1 JSON', style: textTheme.titleMedium),
                        TextButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: msg.toPrettyJson()));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('JSON copied to clipboard.')),
                              );
                            }
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Copy'),
                        ),
                      ],
                    ),
                    SelectableText(
                      msg.toPrettyJson(),
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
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
