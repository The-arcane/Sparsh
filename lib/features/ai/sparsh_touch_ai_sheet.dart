import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/sparsh_neural_core.dart';
import '../../hapticlang/spec.dart';
import '../../platform/relay_bridge.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/touch_wave_canvas.dart';

/// Dedicated Offline AI Core manager for Sparsh:
/// - Built-in Instant Reflex Engine (<1 ms, always ready)
/// - Single optional downloadable Sparsh Neural Core (~258 MB, 100% Airplane-Mode after download)
/// - Bring Your Own Local Model File (Android File Picker, zero storage permission)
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
            // Active Core Header Card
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
                              ? 'Running 100% offline on your phone · Verified Guard active'
                              : 'Zero-latency instant reflex active · 100% offline',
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

            // 1. Built-in Instant Reflex Engine
            GlassCard(
              accentColor: !core.isNeuralLoaded ? const Color(0xFF8B5CF6) : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('⚡', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('Instant Reflex Engine', style: textTheme.titleMedium),
                      ),
                      _CorePill(
                        label: !core.isNeuralLoaded ? 'ACTIVE' : 'BUILT-IN',
                        color: !core.isNeuralLoaded ? const Color(0xFF00D68F) : scheme.outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Always ready in under 1 millisecond with zero download. Handles sentence-to-touch, Hinglish rules, environmental scaling, and instant alert digests.',
                    style: textTheme.bodyMedium,
                  ),
                  if (core.isNeuralLoaded) ...[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: core.isLoading ? null : () => core.switchToInstantReflex(),
                      child: const Text('Switch to Instant Reflex'),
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
                        child: Text(
                          kSparshNeuralCoreSpec.displayName,
                          style: textTheme.titleMedium,
                        ),
                      ),
                      _CorePill(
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
                        TextButton(
                          onPressed: core.cancelDownload,
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  ] else if (!core.isCuratedDownloaded) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: core.isLoading ? null : () => core.downloadCuratedCore(),
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: Text(
                          'Download Offline (${kSparshNeuralCoreSpec.sizeLabel})',
                        ),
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

            // 3. Bring Your Own Local Model File (Android File Picker)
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
                      Expanded(
                        child: Text('Import Local Model File', style: textTheme.titleMedium),
                      ),
                      _CorePill(
                        label: core.activeCoreId == kImportedCoreId ? 'ACTIVE' : 'BYO FILE',
                        color: core.activeCoreId == kImportedCoreId
                            ? const Color(0xFF00D68F)
                            : const Color(0xFFF59E0B),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Already have an offline AI model file on your phone? Pick it directly via Android’s system file picker — zero extra storage permissions required.',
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

            // Airplane Mode & Verified Guard Trust Banner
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
                      'Verified Guard · Offline: Your notifications, touches, and replies never leave this phone. Internet is only used if you tap Download once to fetch open-source model weights.',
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

/// Interactive 3-Mode Tactile AI Studio Sheet:
/// 1) Feel Any Sentence (with live 4-slot tactile sequence timeline)
/// 2) Tactile Coach (live User Learning Profile analyzer + 1-tap contrast boost)
/// 3) Pocket Brief (verified eyes-free alert digest grounded in local events)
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
  late int _mode = widget.initialMode; // 0 = Feel, 1 = Coach, 2 = Pocket Brief
  final _inputCtrl = TextEditingController();
  TactileDirectorResult? _directorRes;
  TactileCoachAdvice? _coachAdvice;
  PocketBriefResult? _briefResult;
  bool _busy = false;
  int _wavePulse = 0;
  int _activeSlotIdx = -1;

  static const _quickSentences = [
    'Turn sharp left in 30m urgent!',
    'Bhai gate pe aa, 2 min mein',
    'Mom called 3 times, pick up!',
    '₹2,450 received on PhonePe',
    'Fire alarm! Leave building now',
  ];

  @override
  void initState() {
    super.initState();
    if (_mode == 1) _loadCoach();
    if (_mode == 2) _loadBrief();
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<void> _runDirector([String? preset]) async {
    final text = (preset ?? _inputCtrl.text).trim();
    if (text.isEmpty) return;
    if (preset != null) _inputCtrl.text = preset;
    FocusScope.of(context).unfocus();

    setState(() {
      _busy = true;
      _activeSlotIdx = 0;
    });

    final settings = ref.read(sparshSettingsProvider);
    final res = await ref.read(sparshNeuralCoreProvider).composeSentenceToTouch(
          rawInput: text,
          settings: settings,
          tier: ref.read(effectiveTierProvider),
          profile: ref.read(userProfileProvider),
          envContext: ref.read(environmentContextProvider),
          compiler: ref.read(hapticCompilerProvider),
        );

    if (!mounted) return;
    setState(() {
      _directorRes = res;
      _busy = false;
      _wavePulse++;
    });

    // Play the compiled tactile pattern while animating the 4-slot sequence!
    final slotDurationMs = (res.pattern.totalMs / res.slots.length).clamp(160, 520).round();
    Future<void>(() async {
      for (var i = 0; i < res.slots.length; i++) {
        if (!mounted) return;
        setState(() => _activeSlotIdx = i);
        await Future<void>.delayed(Duration(milliseconds: slotDurationMs));
      }
      if (mounted) setState(() => _activeSlotIdx = -1);
    });

    await playWithRipple(
      ref,
      res.pattern,
      color: Color(res.accentHex),
      isImportant: res.isUrgent,
    );
  }

  Future<void> _loadCoach() async {
    setState(() => _busy = true);
    final profile = ref.read(userProfileProvider);
    final trials = await ref.read(allTrialsProvider.future);
    final lessons = await ref.read(completedLessonsProvider.future);
    final advice = await ref.read(sparshNeuralCoreProvider).generateTactileCoachAdvice(
          profile: profile,
          trials: trials,
          completedLessons: lessons.length,
        );
    if (mounted) {
      setState(() {
        _coachAdvice = advice;
        _busy = false;
      });
    }
  }

  Future<void> _applyCoachBoostAndCompare() async {
    final advice = _coachAdvice;
    if (advice == null) return;
    final profile = ref.read(userProfileProvider);
    final boosts = Map<String, ContrastBoost>.from(profile.contrastBoosts);
    boosts[advice.focusTokenA.name] = const ContrastBoost(
      amplitudeDelta: 22,
      intraGapFactor: 1.18,
      longDurationFactor: 1.12,
    );
    boosts[advice.focusTokenB.name] = const ContrastBoost(
      amplitudeDelta: -14,
      intraGapFactor: 1.22,
      longDurationFactor: 1.18,
    );

    final updated = profile.copyWith(
      baseUnitMs: advice.recommendedTempoMs,
      contrastBoosts: boosts,
    );
    await ref.read(userProfileProvider.notifier).update(updated);
    await ref.read(sparshSettingsProvider.notifier).syncToNative();

    // Play A then B back-to-back so the user immediately feels the contrast boost!
    final compiler = ref.read(hapticCompilerProvider);
    final tier = ref.read(effectiveTierProvider);
    final env = ref.read(environmentContextProvider);
    final patA = compiler.compileGlyphs(
      glyphs: [advice.focusTokenA],
      tier: tier,
      profile: updated,
      context: env,
    );
    final patB = compiler.compileGlyphs(
      glyphs: [advice.focusTokenB],
      tier: tier,
      profile: updated,
      context: env,
    );
    setState(() => _wavePulse++);
    await playWithRipple(ref, patA, color: const Color(0xFF00D68F));
    await Future<void>.delayed(Duration(milliseconds: patA.totalMs + 280));
    if (!mounted) return;
    setState(() => _wavePulse++);
    await playWithRipple(ref, patB, color: const Color(0xFF8B5CF6));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Learning profile updated · boosted ${advice.pairLabel} & played A → B!',
          ),
        ),
      );
    }
  }

  Future<void> _loadBrief() async {
    setState(() => _busy = true);
    final res = await ref.read(sparshNeuralCoreProvider).generatePocketBrief(
          events: widget.events,
          settings: ref.read(sparshSettingsProvider),
          tier: ref.read(effectiveTierProvider),
        );
    if (!mounted) return;
    setState(() {
      _briefResult = res;
      _busy = false;
      _wavePulse++;
    });
    await playWithRipple(
      ref,
      res.summaryPattern,
      color: res.urgentCount > 0 ? const Color(0xFFFF2E54) : const Color(0xFF00D68F),
      isImportant: res.urgentCount > 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final core = ref.watch(sparshNeuralCoreProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final accent = _directorRes != null
        ? Color(_directorRes!.accentHex)
        : (core.isNeuralLoaded ? const Color(0xFF00D68F) : const Color(0xFF8B5CF6));

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top bar: Sparsh Touch AI + Switch Core pill
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 19, color: accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Sparsh Touch AI', style: textTheme.titleLarge),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SparshNeuralCoreHubScreen(),
                    ),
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

            // 3 Tactile AI Mode Selector
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Feel Text')),
                  ButtonSegment(value: 1, label: Text('Coach')),
                  ButtonSegment(value: 2, label: Text('Brief')),
                ],
                selected: {_mode},
                onSelectionChanged: (sel) {
                  final next = sel.first;
                  setState(() => _mode = next);
                  if (next == 1 && _coachAdvice == null) _loadCoach();
                  if (next == 2 && _briefResult == null) _loadBrief();
                },
              ),
            ),
            const SizedBox(height: 14),

            if (_mode == 0) ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _runDirector(),
                      decoration: InputDecoration(
                        hintText: 'English or Hinglish → live 4-slot touch',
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
                    onPressed: _busy ? null : () => _runDirector(),
                    child: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Feel'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in _quickSentences)
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(s, style: const TextStyle(fontSize: 11.5)),
                      onPressed: () => _runDirector(s),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TouchWaveCanvas(
                color: accent,
                intensity: _directorRes == null
                    ? 0.35
                    : (_directorRes!.isUrgent ? 0.95 : 0.65),
                pulseTrigger: _wavePulse,
                height: 52,
              ),
              if (_directorRes != null) ...[
                const SizedBox(height: 10),
                // Live 4-Slot Standardized Tactile Timeline Strip
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < _directorRes!.slots.length; i++)
                      Builder(builder: (_) {
                        final s = _directorRes!.slots[i];
                        final lit = _activeSlotIdx == i;
                        final col = Color(s.colorHex);
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: col.withValues(alpha: lit ? 0.32 : 0.13),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: col.withValues(alpha: lit ? 1.0 : 0.45),
                              width: lit ? 1.8 : 1.0,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${s.slotIndex}. ${s.label.toUpperCase()}',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: col,
                                ),
                              ),
                              Text(
                                s.value,
                                style: textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
                const SizedBox(height: 10),
                Text(_directorRes!.explanation, style: textTheme.bodyMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _CorePill(
                      label: '🛡️ ${_directorRes!.engineBadge}',
                      color: const Color(0xFF00D68F),
                    ),
                    _CorePill(
                      label: '🌍 ${_directorRes!.environmentLabel}',
                      color: const Color(0xFF38BDF8),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _runDirector(_directorRes!.inputText),
                        icon: const Icon(Icons.vibration_rounded, size: 16),
                        label: const Text('Feel Again'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => ref
                            .read(relayBridgeProvider)
                            .shareFeeling(_directorRes!.invisibleShareText),
                        icon: const Icon(Icons.share_rounded, size: 16),
                        label: const Text('Share Touch'),
                      ),
                    ),
                  ],
                ),
              ],
            ] else if (_mode == 1) ...[
              if (_busy)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_coachAdvice != null) ...[
                Text(_coachAdvice!.headline, style: textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(_coachAdvice!.explanation, style: textTheme.bodyMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _CorePill(
                      label: '🛡️ ${_coachAdvice!.engineBadge}',
                      color: const Color(0xFF00D68F),
                    ),
                    _CorePill(
                      label: '🎯 Focus: ${_coachAdvice!.pairLabel}',
                      color: const Color(0xFF8B5CF6),
                    ),
                    _CorePill(
                      label: '⏱️ Pace: ${_coachAdvice!.recommendedTempoMs} ms',
                      color: const Color(0xFFF59E0B),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _applyCoachBoostAndCompare,
                    icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                    label: Text('Boost ${_coachAdvice!.pairLabel} & Feel A → B'),
                  ),
                ),
              ],
            ] else ...[
              if (_busy)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_briefResult != null) ...[
                Row(
                  children: [
                    _BriefStat('Urgent', '${_briefResult!.urgentCount}', const Color(0xFFFF2E54)),
                    const SizedBox(width: 8),
                    _BriefStat('Normal', '${_briefResult!.normalCount}', const Color(0xFF38BDF8)),
                    const SizedBox(width: 8),
                    _BriefStat('Silenced', '${_briefResult!.silencedCount}', const Color(0xFF00D68F)),
                  ],
                ),
                const SizedBox(height: 12),
                Text(_briefResult!.summary, style: textTheme.bodyMedium),
                if (_briefResult!.verifiedHighlights.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final h in _briefResult!.verifiedHighlights)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline_rounded,
                              size: 14, color: scheme.primary),
                          const SizedBox(width: 6),
                          Expanded(child: Text(h, style: textTheme.bodySmall)),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 10),
                _CorePill(
                  label: '🛡️ ${_briefResult!.engineBadge}',
                  color: const Color(0xFF00D68F),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _loadBrief,
                    icon: const Icon(Icons.vibration_rounded, size: 18),
                    label: const Text('Feel Summary Pulse'),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _CorePill extends StatelessWidget {
  const _CorePill({required this.label, required this.color});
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
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _BriefStat extends StatelessWidget {
  const _BriefStat(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
