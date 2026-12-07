import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/live_environment.dart';
import '../../core/providers.dart';
import '../../core/sparsh_neural_core.dart';
import '../../hapticlang/app_catalog.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../hapticlang/spec.dart';
import '../../hapticlang/tactile_choreographer.dart';
import '../../platform/relay_bridge.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_card.dart';

/// Clean Offline Touch AI Core screen:
/// - Instant Tactile Engine (<1 ms, always ready)
/// - ONE single optional downloadable Sparsh Neural Core (469 MB, 100% Airplane-Mode)
/// - Bring Your Own Local Model File (Android File Picker, zero storage permissions)
class SparshNeuralCoreHubScreen extends ConsumerWidget {
  const SparshNeuralCoreHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final core = ref.watch(sparshNeuralCoreProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Offline Touch AI')),
      body: AuroraBackground(
        accentColor: core.isNeuralLoaded ? const Color(0xFF00D68F) : const Color(0xFF8B5CF6),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            GlassCard(
              accentColor: core.isNeuralLoaded ? const Color(0xFF00D68F) : const Color(0xFF8B5CF6),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (core.isNeuralLoaded
                              ? const Color(0xFF00D68F)
                              : const Color(0xFF8B5CF6))
                          .withValues(alpha: 0.16),
                    ),
                    child: Icon(
                      core.isNeuralLoaded ? Icons.memory_rounded : Icons.bolt_rounded,
                      color: core.isNeuralLoaded
                          ? const Color(0xFF00D68F)
                          : const Color(0xFF8B5CF6),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Active Engine', style: textTheme.bodySmall),
                        Text(core.activeCoreTitle, style: textTheme.titleLarge),
                        const SizedBox(height: 2),
                        Text(
                          core.isNeuralLoaded
                              ? 'Running 100% offline on-device · Verified Guard active'
                              : 'Instant procedural waveform & autopilot engine · 100% offline',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (core.statusMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    if (core.isLoading || core.isDownloading) ...[
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: scheme.primary),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(child: Text(core.statusMessage!, style: textTheme.bodySmall)),
                  ],
                ),
              ),
            ],
            if (core.errorMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: scheme.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: scheme.error.withValues(alpha: 0.4)),
                ),
                child: Text(
                  core.errorMessage!,
                  style: textTheme.bodySmall?.copyWith(color: scheme.error),
                ),
              ),
            ],
            const SizedBox(height: 16),

            // 1. Instant Tactile Engine
            GlassCard(
              accentColor: !core.isNeuralLoaded ? const Color(0xFF8B5CF6) : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('⚡', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(child: Text('Instant Tactile Engine', style: textTheme.titleMedium)),
                      _AiBadgePill(
                        label: !core.isNeuralLoaded ? 'ACTIVE' : 'BUILT-IN',
                        color: !core.isNeuralLoaded ? const Color(0xFF00D68F) : scheme.outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Always ready in under 1 millisecond with zero download. Powers custom sensory choreography, Hinglish autopilot commands, blind-test profile tuning, and live buzz tracing.',
                    style: textTheme.bodyMedium,
                  ),
                  if (core.isNeuralLoaded) ...[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: core.isLoading ? null : () => core.switchToInstantEngine(),
                      child: const Text('Switch to Instant Engine'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 2. Single Curated On-Device Neural Core
            GlassCard(
              accentColor: core.activeCoreId == kSparshNeuralCoreSpec.id
                  ? const Color(0xFF00D68F)
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('🧠', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(kSparshNeuralCoreSpec.displayName, style: textTheme.titleMedium),
                      ),
                      _AiBadgePill(
                        label: core.activeCoreId == kSparshNeuralCoreSpec.id
                            ? 'ACTIVE'
                            : kSparshNeuralCoreSpec.sizeLabel,
                        color: core.activeCoreId == kSparshNeuralCoreSpec.id
                            ? const Color(0xFF00D68F)
                            : const Color(0xFF8B5CF6),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(kSparshNeuralCoreSpec.tagline, style: textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  if (core.isDownloading) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: core.downloadProgress > 0 ? core.downloadProgress : null,
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${(core.downloadProgress * 100).round()}% · ${core.downloadSpeedMbps.toStringAsFixed(1)} MB/s',
                          style: textTheme.bodySmall,
                        ),
                        TextButton(onPressed: core.cancelDownload, child: const Text('Cancel')),
                      ],
                    ),
                  ] else if (!core.isCuratedDownloaded) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: core.isLoading ? null : () => core.downloadCuratedCore(),
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: Text('Download Offline (${kSparshNeuralCoreSpec.sizeLabel})'),
                      ),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: (core.isLoading ||
                                    core.activeCoreId == kSparshNeuralCoreSpec.id)
                                ? null
                                : () => core.activateCuratedCore(),
                            icon: Icon(
                              core.activeCoreId == kSparshNeuralCoreSpec.id
                                  ? Icons.check_circle_rounded
                                  : Icons.play_arrow_rounded,
                              size: 18,
                            ),
                            label: Text(
                              core.activeCoreId == kSparshNeuralCoreSpec.id
                                  ? 'Running Offline'
                                  : 'Activate Offline',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.outlined(
                          tooltip: 'Delete downloaded model',
                          onPressed: core.isLoading ? null : () => core.deleteCuratedCore(),
                          icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 3. Bring Your Own Local Model File
            GlassCard(
              accentColor:
                  core.activeCoreId == kImportedCoreId ? const Color(0xFF00D68F) : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('📂', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(child: Text('Import Local Model File', style: textTheme.titleMedium)),
                      _AiBadgePill(
                        label: core.activeCoreId == kImportedCoreId ? 'ACTIVE' : 'BYO FILE',
                        color: core.activeCoreId == kImportedCoreId
                            ? const Color(0xFF00D68F)
                            : const Color(0xFFF59E0B),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Already have an offline language model file on your phone? Pick it directly via Android’s system file picker — zero extra storage permissions required.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: core.isLoading
                          ? null
                          : () => core.importLocalModelFile(ref.read(relayBridgeProvider)),
                      icon: const Icon(Icons.folder_open_rounded, size: 18),
                      label: Text(
                        core.isImportedAvailable
                            ? 'Pick Another Local File'
                            : 'Choose Local Model File',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF14141D) : const Color(0xFFF5F3EC),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: scheme.outline.withValues(alpha: 0.5)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.verified_user_rounded, color: Color(0xFF00D68F), size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Verified Guard · Offline: Your alerts, custom touches, and commands stay strictly on this phone. Internet is only used once if you tap Download.',
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive 4-Tab Sparsh Touch AI Studio:
/// 0 = Create (Prompt -> Brand-New Custom Physical Waveform + Live Beat Bars + Remix + Set for App)
/// 1 = Autopilot (English & Hinglish commands that ACTUALLY control Sparsh live + 1-tap Undo)
/// 2 = Challenge (30-Sec Blind Adaptive Challenge that tunes UserProfile + Feel Before vs After)
/// 3 = Buzz Info ("Why Did My Phone Buzz?" live trace + 1-tap Teach)
class SparshTouchAiStudioSheet extends ConsumerStatefulWidget {
  const SparshTouchAiStudioSheet({
    super.key,
    required this.events,
    this.initialMode = 0,
  });

  final List<NativeRelayEvent> events;
  final int initialMode;

  @override
  ConsumerState<SparshTouchAiStudioSheet> createState() =>
      _SparshTouchAiStudioSheetState();
}

class _SparshTouchAiStudioSheetState extends ConsumerState<SparshTouchAiStudioSheet> {
  late int _tab = widget.initialMode.clamp(0, 3);
  final _createCtrl = TextEditingController();
  final _autoCtrl = TextEditingController();

  // Tab 0: Create state
  ChoreographedTouch? _touch;
  bool _creating = false;
  int _activeBeatIdx = -1;

  // Tab 1: Autopilot state
  AutopilotExecutionResult? _autoResult;

  // Tab 2: 30-Sec Blind Adaptive Challenge state
  static const _challengeDeck = [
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
      confirm: true,
    ),
    NavigationMessage(
      direction: Direction.ahead,
      distance: DistanceBand.near,
      urgency: Urgency.high,
      confirm: false,
    ),
  ];
  int _roundIdx = 0;
  bool _roundPlayed = false;
  Direction _pickDir = Direction.left;
  Urgency _pickUrg = Urgency.high;
  final List<BlindChallengeRound> _rounds = [];
  ChallengeTuningResult? _tuningResult;

  // Tab 3: Buzz Info state
  BuzzExplanationResult? _buzzInfo;
  NativeRelayEvent? _selectedEvent;

  static const _autopilotPresets = [
    'Bike chala raha hu, Swiggy promo band kar aur Rider Mode on kar',
    'Mom ko VIP bana de aur WhatsApp heartbeat laga de',
    'Quiet hours ON kar, sirf VIP bajne de',
    'Noisy metro boost ON',
  ];

  @override
  void initState() {
    super.initState();
    if (_tab == 3 && widget.events.isNotEmpty) {
      _inspectBuzz(widget.events.first);
    }
  }

  @override
  void dispose() {
    _createCtrl.dispose();
    _autoCtrl.dispose();
    super.dispose();
  }

  Future<void> _playChoreographed(ChoreographedTouch t) async {
    final segs = t.pattern.segments;
    setState(() => _activeBeatIdx = 0);
    Future<void>(() async {
      for (var i = 0; i < segs.length; i++) {
        if (!mounted) return;
        setState(() => _activeBeatIdx = i);
        final nextDelay = (i + 1 < segs.length)
            ? (segs[i + 1].startMs - segs[i].startMs).clamp(60, 480)
            : segs[i].durationMs.clamp(80, 320);
        await Future<void>.delayed(Duration(milliseconds: nextDelay));
      }
      if (mounted) setState(() => _activeBeatIdx = -1);
    });
    await playWithRipple(
      ref,
      t.pattern,
      color: Color(t.accentHex),
      isImportant: t.isUrgent,
    );
  }

  Future<void> _runCreate([String? preset]) async {
    final text = (preset ?? _createCtrl.text).trim();
    if (text.isEmpty) return;
    if (preset != null) _createCtrl.text = preset;
    FocusScope.of(context).unfocus();
    setState(() => _creating = true);

    final settings = ref.read(sparshSettingsProvider);
    final res = await ref.read(sparshNeuralCoreProvider).choreographTouch(
          prompt: text,
          settings: settings,
          tier: ref.read(effectiveTierProvider),
          profile: ref.read(userProfileProvider),
          envContext: ref.read(effectiveEnvironmentContextProvider),
        );
    if (!mounted) return;
    setState(() {
      _touch = res;
      _creating = false;
    });
    await _playChoreographed(res);
  }

  Future<void> _remix(TactileRemixMode mode) async {
    final t = _touch;
    if (t == null) return;
    final remixed = ref.read(sparshNeuralCoreProvider).remixTouch(t, mode);
    setState(() => _touch = remixed);
    await _playChoreographed(remixed);
  }

  Future<void> _assignTouchToApp() async {
    final t = _touch;
    if (t == null) return;
    const apps = [
      ('com.whatsapp', 'WhatsApp', '💬'),
      ('com.google.android.gm', 'Gmail', '✉️'),
      ('com.phonepe.app', 'PhonePe', '💳'),
      ('com.instagram.android', 'Instagram', '📸'),
      ('in.swiggy.android', 'Swiggy', '🛵'),
    ];
    final chosen = await showDialog<(String, String, String)>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Assign "${t.title}" to which app?'),
        children: [
          for (final a in apps)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, a),
              child: Text('${a.$3}  ${a.$2}'),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    final settings = ref.read(sparshSettingsProvider);
    final existing = settings.appRules[chosen.$1] ??
        AppTouchRule(
          packageName: chosen.$1,
          appName: chosen.$2,
          touch: lookupApp(chosen.$1, fallbackLabel: chosen.$2).defaultTouch,
        );
    await ref.read(sparshSettingsProvider.notifier).setAppRule(
          existing.copyWith(
            touch: t.suggestedAppTouch,
            level: t.isUrgent ? 'important' : 'auto',
          ),
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Assigned ${t.emoji} ${t.title} to ${chosen.$2} & synced live!'),
        ),
      );
    }
  }

  Future<void> _runAutopilot([String? preset]) async {
    final cmd = (preset ?? _autoCtrl.text).trim();
    if (cmd.isEmpty) return;
    if (preset != null) _autoCtrl.text = preset;
    FocusScope.of(context).unfocus();

    final current = ref.read(sparshSettingsProvider);
    final res = await ref.read(sparshNeuralCoreProvider).executeAutopilotCommand(
          command: cmd,
          current: current,
          tier: ref.read(effectiveTierProvider),
        );
    if (res.didChange) {
      await ref.read(sparshSettingsProvider.notifier).update(res.updatedSettings);
      if (res.updatedSettings.envContext != 'auto') {
        ref.read(environmentContextProvider.notifier).state =
            res.updatedSettings.resolvedEnvironmentContext;
      }
    }
    if (!mounted) return;
    setState(() => _autoResult = res);
    await playWithRipple(
      ref,
      res.confirmationPattern,
      color: res.didChange ? const Color(0xFF00D68F) : const Color(0xFFF59E0B),
      isImportant: res.didChange,
    );
  }

  Future<void> _undoAutopilot() async {
    final res = _autoResult;
    if (res == null || !res.didChange) return;
    await ref.read(sparshSettingsProvider.notifier).update(res.previousSettings);
    if (mounted) {
      setState(() => _autoResult = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Autopilot changes undone ✓')),
      );
    }
  }

  Future<void> _playMysteryRound() async {
    final msg = _challengeDeck[_roundIdx];
    final pat = ref.read(hapticCompilerProvider).compile(
          message: msg,
          tier: ref.read(effectiveTierProvider),
          profile: ref.read(userProfileProvider),
          context: ref.read(effectiveEnvironmentContextProvider),
          usage: 'alarm',
        );
    setState(() => _roundPlayed = true);
    await playWithRipple(
      ref,
      pat,
      color: const Color(0xFF8B5CF6),
      isImportant: msg.urgency == Urgency.high,
    );
  }

  Future<void> _submitMysteryGuess() async {
    final msg = _challengeDeck[_roundIdx];
    _rounds.add(
      BlindChallengeRound(
        target: msg,
        guessedDirection: _pickDir,
        guessedUrgency: _pickUrg,
      ),
    );
    if (_roundIdx + 1 < _challengeDeck.length) {
      setState(() {
        _roundIdx++;
        _roundPlayed = false;
      });
      await _playMysteryRound();
      return;
    }

    // All 3 rounds complete -> AI evaluates & auto-tunes UserProfile!
    final result = await ref.read(sparshNeuralCoreProvider).evaluateChallengeAndTuneProfile(
          rounds: List.of(_rounds),
          previousProfile: ref.read(userProfileProvider),
          tier: ref.read(effectiveTierProvider),
          envContext: ref.read(effectiveEnvironmentContextProvider),
        );
    await ref.read(userProfileProvider.notifier).update(result.tunedProfile);
    await ref.read(sparshSettingsProvider.notifier).syncToNative();
    if (!mounted) return;
    setState(() => _tuningResult = result);
    await playWithRipple(ref, result.afterPattern, color: const Color(0xFF00D68F), isImportant: true);
  }

  void _resetChallenge() {
    setState(() {
      _rounds.clear();
      _roundIdx = 0;
      _roundPlayed = false;
      _tuningResult = null;
    });
  }

  Future<void> _inspectBuzz(NativeRelayEvent ev) async {
    final info = await ref.read(sparshNeuralCoreProvider).explainBuzz(
          event: ev,
          settings: ref.read(sparshSettingsProvider),
          tier: ref.read(effectiveTierProvider),
          envContext: ref.read(effectiveEnvironmentContextProvider),
        );
    if (!mounted) return;
    setState(() {
      _selectedEvent = ev;
      _buzzInfo = info;
    });
    await playWithRipple(
      ref,
      info.replayPattern,
      color: ev.urgency == Urgency.high ? const Color(0xFFFF2E54) : const Color(0xFF38BDF8),
      isImportant: ev.urgency == Urgency.high,
    );
  }

  @override
  Widget build(BuildContext context) {
    final core = ref.watch(sparshNeuralCoreProvider);
    final activeEnv = ref.watch(effectiveEnvironmentContextProvider);
    final envMeta = describeEnvironment(activeEnv);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final accent = _touch != null
        ? Color(_touch!.accentHex)
        : (core.isNeuralLoaded ? const Color(0xFF00D68F) : const Color(0xFF8B5CF6));

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        4,
        18,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header + Core Switcher
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 19, color: accent),
                const SizedBox(width: 6),
                Expanded(child: Text('Sparsh Touch AI', style: textTheme.titleLarge)),
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SparshNeuralCoreHubScreen()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: accent.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          core.activeCoreShortPill,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(Icons.chevron_right_rounded, size: 14, color: accent),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // 4 Interactive Tactile AI Tabs
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in const [
                    (0, '🎛️ Create'),
                    (1, '⚡ Autopilot'),
                    (2, '🎮 Challenge'),
                    (3, '🔍 Buzz Info'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(item.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                        selected: _tab == item.$1,
                        onSelected: (_) {
                          setState(() => _tab = item.$1);
                          if (item.$1 == 3 && _buzzInfo == null && widget.events.isNotEmpty) {
                            _inspectBuzz(widget.events.first);
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ─── TAB 0: AI TOUCH CHOREOGRAPHER ───
            if (_tab == 0) ...[
              Text(
                'Describe any sensation or message — AI sculpts a brand-new waveform for ${envMeta.emoji} ${envMeta.label}:',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _createCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _runCreate(),
                      decoration: InputDecoration(
                        hintText: 'e.g. "Rain then thunder" or "Bhai jaldi aa!"',
                        isDense: true,
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _creating ? null : () => _runCreate(),
                    child: _creating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Compose'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final p in TactileChoreographer.curatedPrompts)
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: Text('${p.emoji} ${p.label}', style: const TextStyle(fontSize: 11.5)),
                      onPressed: () => _runCreate(p.prompt),
                    ),
                ],
              ),
              if (_touch != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Color(_touch!.accentHex).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Color(_touch!.accentHex).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(_touch!.emoji, style: const TextStyle(fontSize: 22)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(_touch!.title, style: textTheme.titleMedium),
                          ),
                          _AiBadgePill(
                            label: '${_touch!.beatCount} beats · ${_touch!.pattern.totalMs} ms',
                            color: Color(_touch!.accentHex),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(_touch!.feelStory, style: textTheme.bodySmall),
                      const SizedBox(height: 12),
                      // Live Synced Beat Oscilloscope Bars!
                      SizedBox(
                        height: 54,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (var i = 0; i < _touch!.pattern.segments.length; i++)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 110),
                                    height: (14 +
                                            (_touch!.pattern.segments[i].amplitude / 255.0) * 38)
                                        .clamp(14.0, 52.0),
                                    decoration: BoxDecoration(
                                      color: Color(_touch!.accentHex).withValues(
                                        alpha: _activeBeatIdx == i ? 1.0 : 0.35,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // 1-Tap Live Remix Row
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final r in const [
                              (TactileRemixMode.harder, '🔥 Stronger'),
                              (TactileRemixMode.softer, '🪶 Softer'),
                              (TactileRemixMode.faster, '⚡ Faster'),
                              (TactileRemixMode.slower, '🌊 Slower'),
                              (TactileRemixMode.reverse, '🔁 Reverse'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(r.$2, style: const TextStyle(fontSize: 11)),
                                  onPressed: () => _remix(r.$1),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _playChoreographed(_touch!),
                              icon: const Icon(Icons.vibration_rounded, size: 16),
                              label: const Text('Feel'),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _assignTouchToApp,
                              icon: const Icon(Icons.apps_rounded, size: 16),
                              label: const Text('Set App'),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => ref
                                  .read(relayBridgeProvider)
                                  .shareFeeling(_touch!.invisibleShareText),
                              icon: const Icon(Icons.share_rounded, size: 16),
                              label: const Text('Share'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ]

            // ─── TAB 1: ENGLISH & HINGLISH AUTOPILOT ───
            else if (_tab == 1) ...[
              Text(
                'Command Sparsh in English or Hinglish — AI changes your real settings & syncs to background alerts:',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _autoCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _runAutopilot(),
                      decoration: InputDecoration(
                        hintText: 'e.g. "Bike mode ON aur Swiggy mute kar"',
                        isDense: true,
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => _runAutopilot(),
                    child: const Text('Run'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final cmd in _autopilotPresets)
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(cmd, style: const TextStyle(fontSize: 11.5)),
                      onPressed: () => _runAutopilot(cmd),
                    ),
                ],
              ),
              if (_autoResult != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: (_autoResult!.didChange
                            ? const Color(0xFF00D68F)
                            : const Color(0xFFF59E0B))
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: (_autoResult!.didChange
                              ? const Color(0xFF00D68F)
                              : const Color(0xFFF59E0B))
                          .withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _AiBadgePill(
                              label: '⚡ ${_autoResult!.engineBadge}',
                              color: const Color(0xFF00D68F),
                            ),
                          ),
                          if (_autoResult!.didChange)
                            TextButton(
                              onPressed: _undoAutopilot,
                              child: const Text('Undo'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (final step in _autoResult!.executedSteps)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              Icon(
                                _autoResult!.didChange
                                    ? Icons.check_circle_rounded
                                    : Icons.info_outline_rounded,
                                size: 16,
                                color: _autoResult!.didChange
                                    ? const Color(0xFF00D68F)
                                    : const Color(0xFFF59E0B),
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: Text(step, style: textTheme.bodyMedium)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ]

            // ─── TAB 2: 30-SEC AI BLIND ADAPTIVE CHALLENGE ───
            else if (_tab == 2) ...[
              if (_tuningResult == null) ...[
                Text(
                  'Round ${_roundIdx + 1} of ${_challengeDeck.length} · Close your eyes, feel the mystery 4-slot touch, and guess what it meant!',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _playMysteryRound,
                    icon: const Icon(Icons.vibration_rounded, size: 18),
                    label: Text(
                      _roundPlayed
                          ? 'Replay Mystery Touch (${_roundIdx + 1}/${_challengeDeck.length})'
                          : 'Play Mystery Touch (${_roundIdx + 1}/${_challengeDeck.length})',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text('1. Which direction did you feel?', style: textTheme.titleSmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final d in const [
                      (Direction.left, '⬅️ Left'),
                      (Direction.right, '➡️ Right'),
                      (Direction.ahead, '⬆️ Straight'),
                    ])
                      ChoiceChip(
                        label: Text(d.$2),
                        selected: _pickDir == d.$1,
                        onSelected: (_) => setState(() => _pickDir = d.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text('2. How urgent did it feel?', style: textTheme.titleSmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final u in const [
                      (Urgency.normal, 'Normal'),
                      (Urgency.high, 'Urgent!'),
                    ])
                      ChoiceChip(
                        label: Text(u.$2),
                        selected: _pickUrg == u.$1,
                        onSelected: (_) => setState(() => _pickUrg = u.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _roundPlayed ? _submitMysteryGuess : null,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      _roundIdx + 1 < _challengeDeck.length
                          ? 'Lock In & Next Round'
                          : 'Finish & Auto-Tune My Profile',
                    ),
                  ),
                ),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D68F).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF00D68F).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _AiBadgePill(
                        label: '🎯 ${_tuningResult!.engineBadge}',
                        color: const Color(0xFF00D68F),
                      ),
                      const SizedBox(height: 8),
                      Text(_tuningResult!.headline, style: textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(_tuningResult!.explanation, style: textTheme.bodyMedium),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => playWithRipple(
                                ref,
                                _tuningResult!.beforePattern,
                                color: const Color(0xFFF59E0B),
                              ),
                              icon: const Icon(Icons.history_rounded, size: 16),
                              label: const Text('Feel Before'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => playWithRipple(
                                ref,
                                _tuningResult!.afterPattern,
                                color: const Color(0xFF00D68F),
                                isImportant: true,
                              ),
                              icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                              label: const Text('Feel After'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Center(
                        child: TextButton(
                          onPressed: _resetChallenge,
                          child: const Text('Play Challenge Again'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ]

            // ─── TAB 3: "WHY DID MY PHONE BUZZ?" ───
            else ...[
              if (widget.events.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'No notifications logged yet. As soon as WhatsApp, Gmail, UPI, or Maps buzzes your phone, tap here to replay it, see why it buzzed, or teach Sparsh to mute/prioritize it.',
                    style: textTheme.bodyMedium,
                  ),
                )
              else ...[
                Text('Tap any recent alert to trace & replay its buzz:', style: textTheme.bodySmall),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final ev in widget.events.take(6))
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(ev.sourceLabel),
                            selected: _selectedEvent == ev,
                            onSelected: (_) => _inspectBuzz(ev),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_buzzInfo != null && _selectedEvent != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF38BDF8).withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_buzzInfo!.headline, style: textTheme.titleMedium),
                        const SizedBox(height: 6),
                        Text(_buzzInfo!.breakdown, style: textTheme.bodyMedium),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final f in _buzzInfo!.facts)
                              _AiBadgePill(label: f, color: const Color(0xFF38BDF8)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () async {
                                  await ref
                                      .read(sparshSettingsProvider.notifier)
                                      .teachAlertFeedback(
                                        pkg: _selectedEvent!.pkg,
                                        appName: _selectedEvent!.sourceLabel,
                                        desired: AlertImportance.ignore,
                                      );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Learned: Silence ${_selectedEvent!.sourceLabel} next time ✓',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: const Text('Silence App'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                onPressed: () async {
                                  await ref
                                      .read(sparshSettingsProvider.notifier)
                                      .teachAlertFeedback(
                                        pkg: _selectedEvent!.pkg,
                                        appName: _selectedEvent!.sourceLabel,
                                        desired: AlertImportance.important,
                                      );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Learned: Always prioritize ${_selectedEvent!.sourceLabel} ✓',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: const Text('Always Urgent'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _AiBadgePill extends StatelessWidget {
  const _AiBadgePill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: color),
      ),
    );
  }
}
