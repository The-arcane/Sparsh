import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/personalization.dart';
import '../../hapticlang/spec.dart';

class CalibrationScreen extends ConsumerStatefulWidget {
  const CalibrationScreen({super.key});

  @override
  ConsumerState<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends ConsumerState<CalibrationScreen> {
  final _rng = Random();
  late double _intensityFloor;
  late TempoStaircase _staircase;
  bool _inStaircase = false;
  bool _completed = false;
  late Direction _currentTarget; // left (S-L) vs right (L-S)
  bool _playedCurrent = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(userProfileProvider);
    _intensityFloor = profile.intensityFloor;
    _staircase = TempoStaircase(startUnitMs: 85, maxTrials: 16);
    _currentTarget = _rng.nextBool() ? Direction.left : Direction.right;
  }

  Future<void> _playFloorTest() async {
    final tier = ref.read(effectiveTierProvider);
    final profile = ref.read(userProfileProvider).copyWith(intensityFloor: _intensityFloor);
    final pattern = ref.read(hapticCompilerProvider).compile(
          message: const ConfirmationMessage(positive: true, urgency: Urgency.low),
          tier: tier,
          profile: profile,
          usage: 'notification',
        );
    await ref.read(hapticBridgeProvider).playPattern(pattern);
  }

  Future<void> _playStaircaseCue() async {
    final tier = ref.read(effectiveTierProvider);
    final tempProfile = ref.read(userProfileProvider).copyWith(
          baseUnitMs: _staircase.currentUnitMs,
          intensityFloor: _intensityFloor,
        );
    // Play a compact 2-pulse discrimination cue: Left (S-L) vs Right (L-S)
    final glyph = _currentTarget == Direction.left ? GlyphToken.dirLeft : GlyphToken.dirRight;
    final pattern = ref.read(hapticCompilerProvider).compileGlyphs(
          glyphs: [glyph],
          tier: tier,
          profile: tempProfile,
          usage: 'notification',
        );
    await ref.read(hapticBridgeProvider).playPattern(pattern);
    if (mounted) setState(() => _playedCurrent = true);
  }

  Future<void> _submitStaircaseChoice(Direction chosen) async {
    final correct = chosen == _currentTarget;
    _staircase.recordResponse(correct: correct);

    if (_staircase.isComplete) {
      final recommendedT = _staircase.recommendedBaseUnitMs;
      final current = ref.read(userProfileProvider);
      await ref.read(userProfileProvider.notifier).update(
            current.copyWith(
              baseUnitMs: recommendedT,
              intensityFloor: _intensityFloor,
              isCalibrated: true,
            ),
          );
      if (mounted) {
        setState(() {
          _completed = true;
          _inStaircase = false;
        });
      }
    } else {
      setState(() {
        _currentTarget = _rng.nextBool() ? Direction.left : Direction.right;
        _playedCurrent = false;
      });
      await _playStaircaseCue();
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final participantId = ref.watch(activeParticipantIdProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text('Calibration · $participantId')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_completed) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle_outline_rounded, size: 40, color: scheme.primary),
                      const SizedBox(height: 12),
                      Text('Personal Profile Saved', style: textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Text(
                        'Adaptive 2-down-1-up staircase converged in ${_staircase.trialCount} trials '
                        '(${_staircase.reversalCount} reversals).',
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      _StatLine('Recommended Base Tempo (T)', '${profile.baseUnitMs} ms'),
                      _StatLine('Comfortable Intensity Floor', '${(profile.intensityFloor * 100).round()}%'),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          child: const Text('Done'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else if (!_inStaircase) ...[
              Text('Step 1: Comfortable Intensity', style: textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Set the gentlest vibration intensity you can clearly feel in your hand. '
                'Urgent patterns will scale up from here.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Intensity Floor', style: textTheme.titleMedium),
                          Text('${(_intensityFloor * 100).round()}%', style: textTheme.labelLarge),
                        ],
                      ),
                      Slider(
                        value: _intensityFloor,
                        min: 0.15,
                        max: 0.75,
                        divisions: 12,
                        label: '${(_intensityFloor * 100).round()}%',
                        onChanged: (v) => setState(() => _intensityFloor = v),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _playFloorTest,
                          icon: const Icon(Icons.vibration_rounded),
                          label: const Text('Feel Gentle Pulse'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text('Step 2: Tempo Staircase (~60s)', style: textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Sparsh will play either Short-Long or Long-Short and speed up as you answer '
                'correctly to find your crispest readable tempo.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      _staircase = TempoStaircase(startUnitMs: 85, maxTrials: 16);
                      _inStaircase = true;
                      _playedCurrent = false;
                    });
                    _playStaircaseCue();
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start Adaptive Calibration'),
                ),
              ),
              const SizedBox(height: 16),
              if (profile.changeLog.isNotEmpty) ...[
                const Divider(height: 32),
                Text('Recent Confusion-Aware Adaptations', style: textTheme.titleMedium),
                const SizedBox(height: 8),
                for (final c in profile.changeLog.reversed.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(c.adjustment),
                        subtitle: Text(c.reason),
                      ),
                    ),
                  ),
              ],
            ] else ...[
              LinearProgressIndicator(
                value: _staircase.trialCount / _staircase.maxTrials,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Trial ${_staircase.trialCount + 1} / ${_staircase.maxTrials}',
                    style: textTheme.labelLarge,
                  ),
                  Text(
                    'Current tempo T = ${_staircase.currentUnitMs} ms',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text('Which rhythm did you feel?', style: textTheme.titleLarge),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _playStaircaseCue,
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('Replay Pattern'),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: _playedCurrent
                                  ? () => _submitStaircaseChoice(Direction.left)
                                  : null,
                              child: const Text('Short – Long'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: _playedCurrent
                                  ? () => _submitStaircaseChoice(Direction.right)
                                  : null,
                              child: const Text('Long – Short'),
                            ),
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

class _StatLine extends StatelessWidget {
  const _StatLine(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(value, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }
}
