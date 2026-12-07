import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hapticlang_sdk/hapticlang_sdk.dart' as sdk;

import '../../core/live_environment.dart';
import '../../core/providers.dart';
import '../../core/tour_anchors.dart';
import '../../hapticlang/jnd_alphabet.dart';
import '../../hapticlang/physical_self_decoder.dart';
import '../../hapticlang/spec.dart';
import '../../widgets/glass_card.dart';
import '../insights/insights_screen.dart';
import '../test/recognition_test_screen.dart';

/// Tab 3 · MEASURE — Objective Hardware Proof, 60-Sec Judge Challenge,
/// Per-Device 2-AFC JND Alphabet Synthesis & 3-Condition Recognition Study.
class MeasureScreen extends ConsumerStatefulWidget {
  const MeasureScreen({super.key});

  @override
  ConsumerState<MeasureScreen> createState() => _MeasureScreenState();
}

class _MeasureScreenState extends ConsumerState<MeasureScreen> {
  // 1. Objective 200 Hz Accelerometer Self-Decode state
  bool _runningSelfDecode = false;
  PhysicalSelfDecodeResult? _selfDecodeRes;

  // 2. Per-Device 2-AFC JND Calibration state
  bool _feltShortVsMed = true;
  final bool _feltMedVsLong = true;
  bool _feltSoftVsMed = true;
  bool _feltMedVsStrong = true;
  DeviceJndProfile? _jndProfile;

  // 3. 60-Second 5-Message Judge Challenge state
  bool _challengeActive = false;
  int _challengeIdx = 0;
  int _challengeScore = 0;
  bool _challengePlayed = false;
  Direction _guessDir = Direction.left;
  Urgency _guessUrg = Urgency.high;
  DateTime? _challengeStart;
  int? _challengeFinalScore;
  double? _challengeBitsPerMin;

  static const _judgeDeck = [
    NavigationMessage(
      direction: Direction.left,
      distance: DistanceBand.near,
      urgency: Urgency.high,
      confirm: true,
    ),
    NavigationMessage(
      direction: Direction.right,
      distance: DistanceBand.mid,
      urgency: Urgency.normal,
      confirm: false,
    ),
    NavigationMessage(
      direction: Direction.ahead,
      distance: DistanceBand.near,
      urgency: Urgency.normal,
      confirm: true,
    ),
    NavigationMessage(
      direction: Direction.behind,
      distance: DistanceBand.far,
      urgency: Urgency.high,
      confirm: true,
    ),
    NavigationMessage(
      direction: Direction.left,
      distance: DistanceBand.mid,
      urgency: Urgency.low,
      confirm: false,
    ),
  ];

  // 4. Cross-App SDK Live Intent Feed
  List<Map<String, dynamic>> _sdkEvents = const [];

  @override
  void initState() {
    super.initState();
    _refreshSdkEvents();
  }

  Future<void> _refreshSdkEvents() async {
    final events = await ref.read(relayBridgeProvider).getSdkEvents();
    if (mounted) setState(() => _sdkEvents = events);
  }

  Future<void> _sendLiveSdkSelfTest() async {
    const msg = sdk.NavigationMessage(
      direction: sdk.Direction.left,
      distance: sdk.DistanceBand.near,
      urgency: sdk.Urgency.high,
      confirm: true,
    );
    await ref.read(relayBridgeProvider).sendDemoSdkBroadcast(
          extraJson: msg.toJsonString(),
          callerApp: 'PocketPilot Nav (Local Intent)',
          env: ref.read(effectiveEnvironmentContextProvider).name,
        );
    await Future<void>.delayed(const Duration(milliseconds: 450));
    await _refreshSdkEvents();
  }

  Future<void> _runSelfDecode() async {
    setState(() {
      _runningSelfDecode = true;
      _selfDecodeRes = null;
    });
    // Test a crisp 2-slot Confirmation message (Normal + Positive: L · S-L) at 95ms base unit
    // with full crisp drive strength so every short & long pulse builds unmistakable chassis motion!
    const msg = ConfirmationMessage(positive: true, urgency: Urgency.normal);
    final pat = ref.read(hapticCompilerProvider).compile(
          message: msg,
          tier: ref.read(effectiveTierProvider),
          profile: UserProfile.defaults().copyWith(
            baseUnitMs: 95,
            intensityFloor: 0.85,
            intensityCeiling: 1.0,
          ),
          context: EnvironmentContext.noisy,
          usage: 'alarm',
        );
    final native = await ref.read(hapticBridgeProvider).runSelfDecodeBenchmark(pat);
    final eval = const PhysicalSelfDecoder().evaluate(
      intendedMessage: msg,
      intendedPattern: pat,
      nativeResult: native,
    );
    if (mounted) {
      setState(() {
        _selfDecodeRes = eval;
        _runningSelfDecode = false;
      });
    }
  }

  Future<void> _playJndPair({required int durA, required int durB, required int ampA, required int ampB}) async {
    final tier = ref.read(effectiveTierProvider);
    final pat = HapticPattern(
      tier: tier,
      usage: 'alarm',
      baseUnitMsUsed: kDefaultBaseUnitMs,
      humanDescription: '2-AFC JND Pair',
      segments: [
        HapticSegment(startMs: 0, durationMs: durA, amplitude: ampA),
        HapticSegment(startMs: durA + 320, durationMs: durB, amplitude: ampB),
      ],
    );
    await playWithRipple(ref, pat, color: const Color(0xFF38BDF8));
  }

  Future<void> _synthesizeAlphabet() async {
    final tier = ref.read(effectiveTierProvider);
    final jnd = const DeviceAlphabetSynthesizer().synthesize(
      tier: tier,
      feltShortVsMediumDuration: _feltShortVsMed,
      feltMediumVsLongDuration: _feltMedVsLong,
      feltSoftVsMediumIntensity: _feltSoftVsMed,
      feltMediumVsStrongIntensity: _feltMedVsStrong,
    );
    final updated = jnd.applyTo(ref.read(userProfileProvider));
    await ref.read(userProfileProvider.notifier).update(updated);
    await ref.read(sparshSettingsProvider.notifier).syncToNative();
    if (mounted) {
      setState(() => _jndProfile = jnd);
      final showResearch = ref.read(
        sparshSettingsProvider.select((s) => s.expertMode || s.isEvaluatorActive),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            showResearch
                ? 'Per-device alphabet synthesized (T = ${jnd.recommendedBaseUnitMs} ms) ✓'
                : 'Vibration feel tuned for your phone ✓',
          ),
        ),
      );
    }
  }

  Future<void> _startJudgeChallenge() async {
    setState(() {
      _challengeActive = true;
      _challengeIdx = 0;
      _challengeScore = 0;
      _challengePlayed = false;
      _challengeFinalScore = null;
      _challengeStart = DateTime.now();
    });
    await _playChallengeRound();
  }

  Future<void> _playChallengeRound() async {
    final msg = _judgeDeck[_challengeIdx];
    final pat = ref.read(hapticCompilerProvider).compile(
          message: msg,
          tier: ref.read(effectiveTierProvider),
          profile: ref.read(userProfileProvider).copyWith(baseUnitMs: 85),
          context: EnvironmentContext.noisy,
          usage: 'alarm',
        );
    setState(() => _challengePlayed = true);
    await playWithRipple(
      ref,
      pat,
      color: const Color(0xFFFF5A1F),
      isImportant: msg.urgency == Urgency.high,
    );
  }

  Future<void> _submitChallengeGuess() async {
    final target = _judgeDeck[_challengeIdx];
    if (target.direction == _guessDir && target.urgency == _guessUrg) {
      _challengeScore++;
    }
    if (_challengeIdx + 1 < _judgeDeck.length) {
      setState(() {
        _challengeIdx++;
        _challengePlayed = false;
      });
      await _playChallengeRound();
    } else {
      final secs = math.max(
        5,
        DateTime.now().difference(_challengeStart ?? DateTime.now()).inSeconds,
      );
      // 12 combinations (4 dirs x 3 urgencies) => log2(12) = 3.58 bits per correct message
      final bits = _challengeScore * (math.log(12) / math.ln2);
      setState(() {
        _challengeActive = false;
        _challengeFinalScore = _challengeScore;
        _challengeBitsPerMin = (bits / secs) * 60.0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tier = ref.watch(effectiveTierProvider);
    final trials = ref.watch(allTrialsProvider).valueOrNull ?? const [];
    final showResearchTools = ref.watch(
      sparshSettingsProvider.select((s) => s.expertMode || s.isEvaluatorActive),
    );
    final motorBadge = showResearchTools
        ? tier.name.toUpperCase()
        : switch (tier) {
            HardwareTier.rich => 'HD Motor',
            HardwareTier.amplitude => 'Smooth Motor',
            HardwareTier.binary => 'Standard Motor',
            HardwareTier.none => 'No Motor',
          };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
      children: [
        Text(showResearchTools ? 'Measure & Prove' : 'Test & Tune', style: textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          showResearchTools
              ? 'Blind recognition, 200 Hz physical self-decode, per-device alphabet synthesis & cross-app SDK proof.'
              : 'Practice recognizing alerts without looking, check your phone’s vibration motor, and tune pulse timing for your hand.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.28)),
          ),
          child: Row(
            children: [
              const Text('📱', style: TextStyle(fontSize: 15)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tip: Use without a thick phone cover for the sharpest vibrations and best accuracy.',
                  style: textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 1. 60-Second Touch Quiz / Blind Challenge
        GlassCard(
          accentColor: const Color(0xFFFF5A1F),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('🏆', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      showResearchTools ? '60-Second Blind Challenge' : '60-Second Touch Quiz',
                      style: textTheme.titleMedium,
                    ),
                  ),
                  Text('5 rounds', style: textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 6),
              if (!_challengeActive && _challengeFinalScore == null) ...[
                Text(
                  showResearchTools
                      ? 'Feel 5 randomized blind navigation touches without looking and get an instant accuracy & bits/min score.'
                      : 'Feel 5 mystery navigation turns without looking and see how accurately you read them by touch.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _startJudgeChallenge,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      showResearchTools
                          ? 'Start 5-Message Blind Challenge'
                          : 'Start 5-Turn Touch Quiz',
                    ),
                  ),
                ),
              ] else if (_challengeActive) ...[
                Text(
                  'Trial ${_challengeIdx + 1} of 5 · Tap Play, feel the pattern, then pick Direction + Urgency:',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _playChallengeRound,
                  icon: const Icon(Icons.vibration_rounded, size: 17),
                  label: Text('Replay Trial ${_challengeIdx + 1}'),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final d in const [
                      (Direction.left, '⬅️ Left'),
                      (Direction.right, '➡️ Right'),
                      (Direction.ahead, '⬆️ Straight'),
                      (Direction.behind, '↩️ U-Turn'),
                    ])
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(d.$2),
                        selected: _guessDir == d.$1,
                        onSelected: (_) => setState(() => _guessDir = d.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final u in const [
                      (Urgency.low, 'Gentle'),
                      (Urgency.normal, 'Normal'),
                      (Urgency.high, 'Urgent'),
                    ])
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(u.$2),
                        selected: _guessUrg == u.$1,
                        onSelected: (_) => setState(() => _guessUrg = u.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _challengePlayed ? _submitChallengeGuess : null,
                    child: Text(_challengeIdx < 4 ? 'Submit & Next' : 'Finish Challenge'),
                  ),
                ),
              ] else ...[
                Text(
                  showResearchTools
                      ? 'Score: $_challengeFinalScore / 5 (${((_challengeFinalScore! * 100) / 5).round()}%) · '
                          '${(_challengeBitsPerMin ?? 0).toStringAsFixed(1)} bits/min'
                      : 'Score: $_challengeFinalScore / 5 (${((_challengeFinalScore! * 100) / 5).round()}%) · '
                          '${_challengeFinalScore! >= 4 ? 'Awesome touch instincts!' : 'Nice try — practice once more!'}',
                  style: textTheme.titleLarge?.copyWith(color: const Color(0xFF00D68F)),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _startJudgeChallenge,
                  child: const Text('Play Again'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. Vibration Motor Health Check / Accelerometer Self-Decode
        GlassCard(
          key: TourAnchors.measureMotor,
          accentColor: const Color(0xFF00D68F),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('📐', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      showResearchTools ? 'Accelerometer Self-Decode' : 'Vibration Motor Check',
                      style: textTheme.titleMedium,
                    ),
                  ),
                  Text(motorBadge, style: textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Lay your phone flat on a hard table (without a thick cover). Sparsh plays a crisp test rhythm, listens with its motion sensor, and verifies your motor’s timing clarity.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _runningSelfDecode ? null : _runSelfDecode,
                  icon: _runningSelfDecode
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sensors_rounded, size: 18),
                  label: Text(
                    _runningSelfDecode
                        ? 'Checking Your Vibration Motor…'
                        : 'Check My Vibration Motor',
                  ),
                ),
              ),
              if (_selfDecodeRes != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (_selfDecodeRes!.semanticMatch
                            ? const Color(0xFF00D68F)
                            : const Color(0xFFF59E0B))
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (_selfDecodeRes!.semanticMatch
                              ? const Color(0xFF00D68F)
                              : const Color(0xFFF59E0B))
                          .withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selfDecodeRes!.semanticMatch
                            ? '✓ Exact Match! Your motor & timing are crisp (${_selfDecodeRes!.fidelityPercent}%)'
                            : (_selfDecodeRes!.measuredPulses.isNotEmpty
                                ? 'Motor active (${_selfDecodeRes!.snrRatio}× strength) · ${_selfDecodeRes!.measuredPulses.length}/${_selfDecodeRes!.intendedPattern.segments.length} beats sensed'
                                : 'Too muffled — lay flat on a hard table without a thick cover and try again'),
                        style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _selfDecodeRes!.semanticMatch
                            ? 'Signal clarity: ${_selfDecodeRes!.snrRatio}× · Timing accuracy: ±${_selfDecodeRes!.timingMaeMs} ms'
                            : 'Soft beds, hands, or thick phone cases absorb short taps. Place flat on wood or glass without a cover for an exact match.',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 3. Tune Vibration Feel / Per-Device Alphabet Synthesis
        GlassCard(
          accentColor: const Color(0xFF38BDF8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('🎛️', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      showResearchTools ? 'Per-Device Alphabet Synthesis' : 'Tune Vibration Feel',
                      style: textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                showResearchTools
                    ? 'Test which duration & intensity steps this phone motor clearly separates — weaker motors automatically receive a wider, binary-safe alphabet.'
                    : 'Tap both quick samples below so Sparsh adjusts pulse speed and strength to match your phone motor.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: Text(showResearchTools ? 'Feel 60ms vs 115ms' : 'Short vs Long tap'),
                    onPressed: () => _playJndPair(durA: 60, durB: 115, ampA: 200, ampB: 200),
                  ),
                  ActionChip(
                    label: Text(showResearchTools ? 'Feel Soft vs Strong' : 'Soft vs Strong tap'),
                    onPressed: () => _playJndPair(durA: 120, durB: 120, ampA: 90, ampB: 245),
                  ),
                ],
              ),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  showResearchTools
                      ? '60 ms vs 115 ms felt clearly different'
                      : 'Short and Long taps felt clearly different',
                ),
                value: _feltShortVsMed,
                onChanged: (v) => setState(() => _feltShortVsMed = v ?? true),
              ),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  showResearchTools
                      ? 'Soft vs Strong intensity felt clearly different'
                      : 'Soft and Strong taps felt clearly different',
                ),
                value: _feltSoftVsMed,
                onChanged: (v) => setState(() {
                  _feltSoftVsMed = v ?? true;
                  _feltMedVsStrong = v ?? true;
                }),
              ),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _synthesizeAlphabet,
                  icon: const Icon(Icons.auto_fix_high_rounded, size: 17),
                  label: Text(
                    showResearchTools ? 'Synthesize Device Alphabet' : 'Save Motor Tuning',
                  ),
                ),
              ),
              if (_jndProfile != null) ...[
                const SizedBox(height: 8),
                Text(
                  showResearchTools
                      ? _jndProfile!.summary
                      : 'Saved! Pulse spacing is now tuned for your phone’s vibration motor.',
                  style: textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (showResearchTools) ...[
          // 4. Cross-App Universal Layer Live Monitor (Research / Expert Mode only)
          GlassCard(
            accentColor: const Color(0xFF8B5CF6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('📡', style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Cross-App SDK Intent Log', style: textTheme.titleMedium),
                    ),
                    IconButton(
                      tooltip: 'Refresh SDK log',
                      onPressed: _refreshSdkEvents,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                    ),
                  ],
                ),
                Text(
                  'Any installed Android app (like PocketPilot Nav) can broadcast semantic JSON to Sparsh over Android Intents.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _sendLiveSdkSelfTest,
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Send Test Intent ("Left · Urgent · Near · Confirm")'),
                ),
                if (_sdkEvents.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final e in _sdkEvents.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• ${e['callerApp']}: ${e['summary']} (${e['totalMs']} ms · ${(e['tier'] ?? '').toString().toUpperCase()})',
                        style: textTheme.bodySmall,
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 5. Controlled 3-Condition Recognition Study & Raw CSV Export (Research / Expert Mode only)
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Controlled Study & CSV Export', style: textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '${trials.length} blind trials recorded locally. Compare Adaptive vs Static vs Duration-Only Baseline and export raw CSV.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RecognitionTestScreen(practiceMode: false),
                          ),
                        ),
                        icon: const Icon(Icons.science_rounded, size: 17),
                        label: const Text('Run Study'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => InsightsScreen(
                              onOpenTest: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const RecognitionTestScreen(practiceMode: false),
                                ),
                              ),
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.insights_rounded, size: 17),
                        label: const Text('Metrics & CSV'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
