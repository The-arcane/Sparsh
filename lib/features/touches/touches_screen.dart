import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/evaluator_mode.dart';
import '../../core/providers.dart';
import '../../core/tour_anchors.dart';
import '../../hapticlang/app_catalog.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../widgets/interactive_3d_phone.dart';
import '../../widgets/tactile_orb_3d.dart';
import '../ai/sparsh_touch_ai_sheet.dart';
import '../calibration/calibration_screen.dart';
import '../learn/learn_screen.dart';
import '../test/recognition_test_screen.dart';

/// Tab 2 · 3D STUDIO — Full-Bleed 3D Hardware Stage (Top 48%) + Draggable Sheet (Bottom 52%).
/// Completely distinct layout from Tab 1: Apple/Spline-style spatial product studio.
class TouchesScreen extends ConsumerStatefulWidget {
  const TouchesScreen({super.key});

  @override
  ConsumerState<TouchesScreen> createState() => _TouchesScreenState();
}

class _TouchesScreenState extends ConsumerState<TouchesScreen> {
  int _selectedIdx = 0;
  int _wavePulse = 0;
  Color _phoneAccent = const Color(0xFF34D399);
  String _phoneEmoji = '📞';
  String _phoneLabel = 'Ring-Ring';

  Future<void> _feelTouch(IconicTouchSpec spec, {bool important = false, int? idx}) async {
    final settings = ref.read(sparshSettingsProvider);
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: spec.id,
          importance: important ? AlertImportance.important : AlertImportance.normal,
          tier: ref.read(effectiveTierProvider),
          strengthScale: settings.strengthScale,
        );
    setState(() {
      if (idx != null) _selectedIdx = idx;
      _wavePulse++;
      _phoneAccent = Color(spec.accentHex);
      _phoneEmoji = spec.emoji;
      _phoneLabel = spec.name;
    });
    await playWithRipple(
      ref,
      pat,
      color: Color(spec.accentHex),
      isImportant: important,
    );
  }

  Future<void> _pickTouchForApp(AppProfile app, AppTouchRule currentRule) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.68,
          maxChildSize: 0.9,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Row(
                children: [
                  Text(app.emoji, style: const TextStyle(fontSize: 26)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Customize ${app.name}',
                        style: Theme.of(ctx).textTheme.titleLarge),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text('Importance', style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in const [
                    ('auto', 'Smart Auto'),
                    ('important', 'Always Important'),
                    ('normal', 'Normal'),
                    ('mute', 'Silence'),
                  ])
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: currentRule.level == entry.$1,
                      onSelected: (_) async {
                        await ref
                            .read(sparshSettingsProvider.notifier)
                            .setAppRule(currentRule.copyWith(level: entry.$1));
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Choose its touch', style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final spec in kSelectableIconicTouches)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Text(spec.emoji, style: const TextStyle(fontSize: 24)),
                  title: Text(spec.name),
                  subtitle: Text(spec.feelLine),
                  trailing: currentRule.touch == spec.id
                      ? Icon(Icons.check_circle_rounded,
                          color: Theme.of(ctx).colorScheme.primary)
                      : IconButton(
                          tooltip: 'Feel ${spec.name}',
                          icon: const Icon(Icons.play_arrow_rounded),
                          onPressed: () => _feelTouch(spec),
                        ),
                  onTap: () async {
                    await _feelTouch(spec);
                    await ref
                        .read(sparshSettingsProvider.notifier)
                        .setAppRule(currentRule.copyWith(touch: spec.id));
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sparshSettingsProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final touches = kSelectableIconicTouches;
    final activeSpec = touches[_selectedIdx % touches.length];

    final featuredApps = [
      lookupApp('com.whatsapp'),
      lookupApp('com.google.android.gm'),
      lookupApp('com.instagram.android'),
      lookupApp('com.phonepe.app'),
      lookupApp('com.google.android.apps.nbu.paisa.user'),
      lookupApp('in.swiggy.android'),
      lookupApp('com.application.zomato'),
      lookupApp('in.amazon.mShop.android.shopping'),
      lookupApp('com.google.android.apps.maps'),
      lookupApp('com.Slack'),
      lookupApp('com.google.android.calendar'),
      lookupApp('com.google.android.dialer'),
    ];

    return Stack(
      children: [
        // Top 46%: Full-bleed Spatial 3D Phone Stage
        Positioned.fill(
          bottom: MediaQuery.of(context).size.height * 0.42,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Interactive3DPhone(
                key: TourAnchors.studioPhone,
                accentColor: _phoneAccent,
                badgeEmoji: _phoneEmoji,
                badgeLabel: _phoneLabel,
                pulseTrigger: _wavePulse,
                height: 214,
                onTap: () => _feelTouch(activeSpec),
              ),
              const SizedBox(height: 6),
              Text(
                activeSpec.feelLine,
                style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const Positioned(
          top: 10,
          right: 16,
          child: EvaluatorInfoButton(topic: EvaluatorTopic.touchStudio),
        ),

        // Bottom Draggable Architectural Drawer (swipe up to full-screen!)
        DraggableScrollableSheet(
          initialChildSize: 0.52,
          minChildSize: 0.48,
          maxChildSize: 0.94,
          builder: (ctx, scrollCtrl) => Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF111117) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(
                top: BorderSide(
                  color: isDark ? const Color(0xFF262633) : const Color(0xFFE0DDD4),
                ),
              ),
            ),
            child: ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: scheme.outline,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                // Feel Style Segmented Switch
                Row(
                  children: [
                    Expanded(child: Text('Your Feel Style', style: textTheme.titleMedium)),
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const _GuessTheAppGameScreen()),
                      ),
                      icon: const Icon(Icons.sports_esports_outlined, size: 18),
                      label: const Text('Play Game'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'simple',
                        icon: Icon(Icons.music_note_rounded, size: 17),
                        label: Text('Simple'),
                      ),
                      ButtonSegment(
                        value: 'pro',
                        icon: Icon(Icons.grid_view_rounded, size: 17),
                        label: Text('Pro Code'),
                      ),
                    ],
                    selected: {settings.feelMode},
                    onSelectionChanged: (sel) {
                      ref
                          .read(sparshSettingsProvider.notifier)
                          .update(settings.copyWith(feelMode: sel.first));
                    },
                  ),
                ),
                const SizedBox(height: 16),

                // Touch Ringtone Horizontal Strip (tap -> 3D Phone shakes & plays!)
                Text('Touch Ringtones', style: textTheme.titleMedium),
                const SizedBox(height: 8),
                SizedBox(
                  height: 52,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: touches.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final spec = touches[i];
                      final sel = i == _selectedIdx;
                      final col = Color(spec.accentHex);
                      return ChoiceChip(
                        avatar: Text(spec.emoji, style: const TextStyle(fontSize: 16)),
                        label: Text(spec.name),
                        selected: sel,
                        selectedColor: col.withValues(alpha: 0.22),
                        side: BorderSide(color: sel ? col : scheme.outline),
                        onSelected: (_) => _feelTouch(spec, idx: i),
                      );
                    },
                  ),
                ),

                if (!settings.isSimpleMode) ...[
                  const SizedBox(height: 14),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.menu_book_rounded, color: scheme.primary),
                    title: const Text('Pro Code Lessons'),
                    subtitle: const Text('Learn all 5 structured touch building blocks'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => Scaffold(
                          appBar: AppBar(title: const Text('Pro Code Lessons')),
                          body: ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              for (final mod in kLessonModules)
                                ListTile(
                                  title: Text(mod.title),
                                  subtitle: Text(mod.metaphor),
                                  trailing: const Icon(Icons.chevron_right_rounded),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => LessonDetailScreen(module: mod),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Visible User Learning Profile Card (Tempo, Contrast Boosts, Accuracy & AI Coach)
                Builder(builder: (context) {
                  final profile = ref.watch(userProfileProvider);
                  final lessonsCount =
                      ref.watch(completedLessonsProvider).valueOrNull?.length ?? 0;
                  final trials = ref.watch(allTrialsProvider).valueOrNull ?? const [];
                  final acc = trials.isEmpty
                      ? null
                      : ((trials.where((t) => t.isExactMatch).length * 100) / trials.length)
                          .round();
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text('🧠', style: TextStyle(fontSize: 20)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Your Learning Profile',
                                style: textTheme.titleMedium,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00D68F).withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                acc == null ? 'Ready' : '$acc% accuracy',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF00D68F),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _ProfileStatPill('Pace: ${profile.baseUnitMs} ms'),
                            _ProfileStatPill(
                              'Boosts: ${profile.contrastBoosts.length}',
                            ),
                            _ProfileStatPill('Lessons: $lessonsCount/5'),
                            _ProfileStatPill('Trials: ${trials.length}'),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const CalibrationScreen(),
                                ),
                              ),
                              icon: const Icon(Icons.tune_rounded, size: 16),
                              label: const Text('Tune Pace'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const RecognitionTestScreen(
                                    practiceMode: true,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.psychology_rounded, size: 16),
                              label: const Text('Blind Practice'),
                            ),
                            FilledButton.icon(
                              onPressed: () => showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                showDragHandle: true,
                                backgroundColor:
                                    isDark ? const Color(0xFF12121A) : Colors.white,
                                builder: (_) => const SparshTouchAiStudioSheet(
                                  events: [],
                                  initialMode: 2,
                                ),
                              ),
                              icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                              label: const Text('AI Coach'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16),

                // Clean Hairline Your Apps List
                Text('Your Apps', style: textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Tap any app to change its touch or silence its promos.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < featuredApps.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  Builder(builder: (context) {
                    final app = featuredApps[i];
                    final rule = settings.appRules[app.packageName] ??
                        AppTouchRule(
                          packageName: app.packageName,
                          appName: app.name,
                          touch: app.defaultTouch,
                          level: app.defaultLevel,
                        );
                    final spec = iconicTouchById(rule.touch);
                    final levelLabel = rule.level == 'mute'
                        ? 'Silenced'
                        : (rule.level == 'important'
                            ? 'Important'
                            : (rule.level == 'normal' ? 'Normal' : 'Auto'));
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 2),
                      leading: Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: app.color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(app.emoji, style: const TextStyle(fontSize: 18)),
                      ),
                      title: Text(app.name, style: textTheme.titleMedium),
                      subtitle: Text('${spec.name} · $levelLabel', style: textTheme.bodyMedium),
                      trailing: IconButton(
                        tooltip: 'Feel ${app.name}',
                        onPressed: () => _feelTouch(
                          spec,
                          important: rule.level == 'important',
                        ),
                        icon: Icon(Icons.play_arrow_rounded, color: app.color),
                      ),
                      onTap: () => _pickTouchForApp(app, rule),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GuessTheAppGameScreen extends ConsumerStatefulWidget {
  const _GuessTheAppGameScreen();

  @override
  ConsumerState<_GuessTheAppGameScreen> createState() => _GuessTheAppGameScreenState();
}

class _GuessTheAppGameScreenState extends ConsumerState<_GuessTheAppGameScreen> {
  final _rng = math.Random();
  static final _pool = [
    lookupApp('com.whatsapp'),
    lookupApp('com.google.android.gm'),
    lookupApp('com.instagram.android'),
    lookupApp('com.phonepe.app'),
    lookupApp('in.swiggy.android'),
    lookupApp('com.google.android.dialer'),
    lookupApp('com.google.android.calendar'),
    lookupApp('com.google.android.apps.maps'),
  ];

  late AppProfile _target;
  late List<AppProfile> _choices;
  int _streak = 0;
  int _score = 0;
  int _rounds = 0;
  int _orbPulse = 0;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _nextRound(autoPlay: true);
  }

  void _nextRound({bool autoPlay = false}) {
    final shuffled = List<AppProfile>.from(_pool)..shuffle(_rng);
    _target = shuffled.first;
    _choices = shuffled.take(4).toList()..shuffle(_rng);
    _feedback = null;
    if (mounted) setState(() {});
    if (autoPlay) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _playTarget());
    }
  }

  Future<void> _playTarget() async {
    final settings = ref.read(sparshSettingsProvider);
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: _target.defaultTouch,
          tier: ref.read(effectiveTierProvider),
          strengthScale: settings.strengthScale,
        );
    setState(() => _orbPulse++);
    await playWithRipple(ref, pat, color: _target.color);
  }

  void _pick(AppProfile choice) {
    _rounds++;
    if (choice.packageName == _target.packageName) {
      _streak++;
      _score++;
      _feedback = 'Spot on! ${_target.name} (${iconicTouchById(_target.defaultTouch).name})';
    } else {
      _streak = 0;
      _feedback = 'That was ${_target.name} (${iconicTouchById(_target.defaultTouch).name})';
    }
    setState(() {});
    Future<void>.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) _nextRound(autoPlay: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Guess the App')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Score: $_score/$_rounds', style: textTheme.titleMedium),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'Streak $_streak',
                      style: textTheme.labelLarge?.copyWith(color: scheme.primary),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              TactileOrb3D(
                size: 176,
                pulseTrigger: _orbPulse,
                onTap: _playTarget,
                semanticLabel: 'Tap orb to feel the mystery app buzz again',
              ),
              const SizedBox(height: 10),
              Text(
                _feedback ?? 'Tap the orb to feel again',
                style: textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.75,
                children: [
                  for (final c in _choices)
                    Material(
                      color: isDark ? const Color(0xFF111117) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: _feedback == null ? () => _pick(c) : null,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF262633)
                                  : const Color(0xFFE0DDD4),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(c.emoji, style: const TextStyle(fontSize: 22)),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  c.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStatPill extends StatelessWidget {
  const _ProfileStatPill(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outline.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}
