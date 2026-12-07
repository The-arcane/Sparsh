import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/personalization.dart';
import '../../hapticlang/spec.dart';
import '../../metrics/metrics.dart';
import '../../widgets/waveform_view.dart';
import '../calibration/calibration_screen.dart';

class RecognitionTestScreen extends ConsumerStatefulWidget {
  const RecognitionTestScreen({super.key, this.practiceMode = false});

  final bool practiceMode;

  @override
  ConsumerState<RecognitionTestScreen> createState() => _RecognitionTestScreenState();
}

class _RecognitionTestScreenState extends ConsumerState<RecognitionTestScreen> {
  final _rng = Random();
  String _blockType = 'baseline';
  bool _started = false;
  bool _finished = false;

  late List<NavigationMessage> _deck;
  int _index = 0;
  String _sessionId = '';
  DateTime? _trialStart;
  bool _playedCurrent = false;

  Direction? _selDir;
  Urgency? _selUrg;
  DistanceBand? _selDist;

  // Practice-mode feedback
  bool _showingFeedback = false;
  final List<TrialRecord> _sessionTrials = [];
  bool _adaptationApplied = false;

  List<NavigationMessage> _buildBalancedDeck(int count) {
    final dirs = Direction.values;
    final urgs = Urgency.values;
    final dists = DistanceBand.values;
    final deck = <NavigationMessage>[];
    for (var i = 0; i < count; i++) {
      deck.add(NavigationMessage(
        direction: dirs[i % dirs.length],
        urgency: urgs[i % urgs.length],
        distance: dists[(i ~/ dirs.length) % dists.length],
        confirm: false,
      ));
    }
    deck.shuffle(_rng);
    return deck;
  }

  Future<void> _startSession() async {
    final count = widget.practiceMode ? 8 : 16;
    setState(() {
      _deck = _buildBalancedDeck(count);
      _index = 0;
      _sessionTrials.clear();
      _sessionId = 'sess_${DateTime.now().millisecondsSinceEpoch}';
      _started = true;
      _finished = false;
      _adaptationApplied = false;
      _selDir = null;
      _selUrg = null;
      _selDist = null;
      _playedCurrent = false;
      _showingFeedback = false;
    });
    await _playCurrentTrial();
  }

  Future<void> _playCurrentTrial() async {
    final msg = _deck[_index];
    final tier = ref.read(effectiveTierProvider);
    final ctx = ref.read(environmentContextProvider);
    final HapticPattern pattern;
    if (_blockType == 'duration_baseline' && !widget.practiceMode) {
      // Controlled Duration-Only Baseline (flat amplitude, simple duration encoding without slot grammar)
      final durMs = switch (msg.direction) {
        Direction.ahead => 140,
        Direction.left => 260,
        Direction.right => 380,
        Direction.behind => 500,
      };
      pattern = HapticPattern(
        tier: HardwareTier.binary,
        usage: 'alarm',
        baseUnitMsUsed: kDefaultBaseUnitMs,
        humanDescription: 'Duration-only baseline ($durMs ms)',
        segments: [
          HapticSegment(startMs: 0, durationMs: durMs, amplitude: 220),
        ],
      );
    } else {
      final profile = _blockType == 'baseline' && !widget.practiceMode
          ? UserProfile.defaults(participantId: ref.read(activeParticipantIdProvider))
          : ref.read(userProfileProvider);
      pattern = ref.read(hapticCompilerProvider).compile(
            message: msg,
            tier: tier,
            profile: profile,
            context: ctx,
          );
    }
    await ref.read(hapticBridgeProvider).playPattern(pattern);
    if (mounted) {
      setState(() {
        _playedCurrent = true;
        _trialStart ??= DateTime.now();
      });
    }
  }

  Future<void> _submitTrial() async {
    if (_selDir == null || _selUrg == null || _selDist == null) return;
    final actual = _deck[_index];
    final rtMs = _trialStart == null
        ? 0
        : DateTime.now().difference(_trialStart!).inMilliseconds.clamp(0, 60000);
    final caps = ref.read(capabilitiesProvider).valueOrNull;
    final tier = ref.read(effectiveTierProvider);
    final participantId = ref.read(activeParticipantIdProvider);

    final record = TrialRecord(
      sessionId: _sessionId,
      participantId: participantId,
      blockType: widget.practiceMode ? 'practice' : _blockType,
      deviceModel: caps != null ? '${caps.manufacturer} ${caps.model}' : 'Unknown',
      hardwareTier: tier.name,
      trialIndex: _index,
      category: 'navigation',
      actualDirection: actual.direction.name,
      perceivedDirection: _selDir!.name,
      actualUrgency: actual.urgency.name,
      perceivedUrgency: _selUrg!.name,
      actualDistance: actual.distance.name,
      perceivedDistance: _selDist!.name,
      responseTimeMs: rtMs,
      timestampIso: DateTime.now().toIso8601String(),
    );

    _sessionTrials.add(record);
    await ref.read(databaseProvider).insertTrial(record);
    ref.invalidate(allTrialsProvider);

    if (widget.practiceMode && !_showingFeedback) {
      setState(() => _showingFeedback = true);
      return;
    }

    await _advanceOrFinish();
  }

  Future<void> _advanceOrFinish() async {
    if (_index + 1 >= _deck.length) {
      setState(() {
        _finished = true;
        _showingFeedback = false;
      });
      return;
    }
    setState(() {
      _index++;
      _selDir = null;
      _selUrg = null;
      _selDist = null;
      _trialStart = null;
      _playedCurrent = false;
      _showingFeedback = false;
    });
    await _playCurrentTrial();
  }

  Future<void> _applyConfusionAdaptation(SessionMetrics metrics) async {
    final allConfusions = [
      ...metrics.directionMatrix.confusions,
      ...metrics.urgencyMatrix.confusions,
      ...metrics.distanceMatrix.confusions,
    ];
    final current = ref.read(userProfileProvider);
    final adapted = const ConfusionAdapter().applyFromConfusions(
      current: current,
      confusions: allConfusions,
    );
    await ref.read(userProfileProvider.notifier).update(adapted);
    if (mounted) {
      setState(() => _adaptationApplied = true);
      final added = adapted.changeLog.length - current.changeLog.length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            added > 0
                ? 'Sparsh re-tuned $added confused pair(s) while keeping mastered patterns intact.'
                : 'No pairs exceeded the ≥20% confusion threshold — profile unchanged.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final participantId = ref.watch(activeParticipantIdProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.practiceMode ? 'Practice Mode' : 'Recognition Assessment'),
      ),
      body: SafeArea(
        child: !_started
            ? _buildSetup(context, participantId, textTheme)
            : _finished
                ? _buildResults(context, participantId, textTheme, scheme)
                : _buildTrial(context, textTheme, scheme),
      ),
    );
  }

  Widget _buildSetup(BuildContext context, String participantId, TextTheme textTheme) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          widget.practiceMode
              ? 'Guided Practice (8 Trials)'
              : 'Blind Recognition Test (16 Balanced Trials)',
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          widget.practiceMode
              ? 'Immediate feedback after each trial so you can verify what you felt.'
              : 'No answers are revealed until the end. Each participant ID keeps an isolated calibration profile and trial log.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Participant ID (Anonymised)', style: textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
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
                if (!widget.practiceMode) ...[
                  const SizedBox(height: 16),
                  Text('Experimental Condition (3-Way Controlled Study)', style: textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('1. Duration-Only Baseline'),
                        selected: _blockType == 'duration_baseline',
                        onSelected: (_) => setState(() => _blockType = 'duration_baseline'),
                      ),
                      ChoiceChip(
                        label: const Text('2. HapticLang Static'),
                        selected: _blockType == 'baseline',
                        onSelected: (_) => setState(() => _blockType = 'baseline'),
                      ),
                      ChoiceChip(
                        label: const Text('3. HapticLang Adaptive'),
                        selected: _blockType == 'personalised',
                        onSelected: (_) => setState(() => _blockType = 'personalised'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _startSession,
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(widget.practiceMode ? 'Start Practice' : 'Begin Blind Assessment'),
        ),
      ],
    );
  }

  Widget _buildTrial(BuildContext context, TextTheme textTheme, ColorScheme scheme) {
    final actual = _deck[_index];
    final canSubmit = _playedCurrent && _selDir != null && _selUrg != null && _selDist != null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        LinearProgressIndicator(
          value: (_index + 1) / _deck.length,
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Trial ${_index + 1} / ${_deck.length}', style: textTheme.labelLarge),
            OutlinedButton.icon(
              onPressed: _playCurrentTrial,
              icon: const Icon(Icons.replay_rounded, size: 18),
              label: const Text('Replay'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('1. Urgency', style: textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final u in Urgency.values)
                      ChoiceChip(
                        label: Text(u.name.toUpperCase()),
                        selected: _selUrg == u,
                        onSelected: _showingFeedback ? null : (_) => setState(() => _selUrg = u),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('2. Direction', style: textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final d in Direction.values)
                      ChoiceChip(
                        label: Text(d.name.toUpperCase()),
                        selected: _selDir == d,
                        onSelected: _showingFeedback ? null : (_) => setState(() => _selDir = d),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('3. Distance Band', style: textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final dist in DistanceBand.values)
                      ChoiceChip(
                        label: Text(switch (dist) {
                          DistanceBand.near => 'NEAR (<20m)',
                          DistanceBand.mid => 'MID (20-100m)',
                          DistanceBand.far => 'FAR (>100m)',
                        }),
                        selected: _selDist == dist,
                        onSelected:
                            _showingFeedback ? null : (_) => setState(() => _selDist = dist),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_showingFeedback) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _sessionTrials.last.isExactMatch ? 'Correct!' : 'Actual Pattern:',
                    style: textTheme.titleMedium?.copyWith(
                      color: _sessionTrials.last.isExactMatch ? scheme.primary : scheme.error,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(actual.summary, style: textTheme.bodyLarge),
                  const SizedBox(height: 10),
                  HapticWaveformView(
                    pattern: ref.read(hapticCompilerProvider).compile(
                          message: actual,
                          tier: ref.read(effectiveTierProvider),
                          profile: ref.read(userProfileProvider),
                        ),
                    height: 56,
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _showingFeedback
              ? _advanceOrFinish
              : (canSubmit ? _submitTrial : null),
          child: Text(_showingFeedback
              ? (_index + 1 >= _deck.length ? 'View Summary' : 'Next Trial')
              : 'Submit Response'),
        ),
      ],
    );
  }

  Widget _buildResults(
      BuildContext context, String participantId, TextTheme textTheme, ColorScheme scheme) {
    final m = RecognitionMetrics.evaluateSession(_sessionTrials);
    String fmtCi(WilsonInterval ci) =>
        '${(ci.point * 100).toStringAsFixed(1)}% (95% CI ${(ci.lower * 100).toStringAsFixed(0)}–${(ci.upper * 100).toStringAsFixed(0)}%)';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Session Results · $participantId', style: textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Block: ${widget.practiceMode ? 'Practice' : _blockType} · N = ${m.totalTrials} trials',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MetricRow('Exact Match', '${m.exactCorrect}/${m.totalTrials} · ${fmtCi(m.exactAccuracyCi)}'),
                _MetricRow('Direction Accuracy', fmtCi(m.directionAccuracyCi)),
                _MetricRow('Urgency Accuracy', fmtCi(m.urgencyAccuracyCi)),
                _MetricRow('Distance Accuracy', fmtCi(m.distanceAccuracyCi)),
                _MetricRow('Mean Response Time', '${m.meanResponseTimeMs.round()} ms'),
                _MetricRow(
                  'Information Transfer',
                  '${m.totalInformationTransferBits.toStringAsFixed(2)} bits '
                      '(Dir ${m.directionMatrix.informationTransferBits.toStringAsFixed(2)}/2.00)',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (!widget.practiceMode) ...[
          FilledButton.icon(
            onPressed: _adaptationApplied ? null : () => _applyConfusionAdaptation(m),
            icon: const Icon(Icons.auto_fix_high_rounded),
            label: Text(_adaptationApplied
                ? 'Confusion-Aware Adaptation Applied'
                : 'Apply Confusion-Aware Personalisation'),
          ),
          const SizedBox(height: 10),
          if (_blockType == 'baseline')
            OutlinedButton.icon(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CalibrationScreen()),
                );
              },
              icon: const Icon(Icons.tune_rounded),
              label: const Text('Run Calibration Before Block B'),
            ),
        ],
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () async {
            final csv = RecognitionMetrics.exportCsv(_sessionTrials);
            await Clipboard.setData(ClipboardData(text: csv));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Session CSV copied to clipboard.')),
              );
            }
          },
          icon: const Icon(Icons.copy_rounded),
          label: const Text('Copy Session CSV'),
        ),
      ],
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
          Expanded(
            flex: 6,
            child: Text(value,
                textAlign: TextAlign.end, style: Theme.of(context).textTheme.labelLarge),
          ),
        ],
      ),
    );
  }
}
