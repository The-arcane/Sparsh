import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/app_catalog.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../widgets/glass_card.dart';
import '../learn/learn_screen.dart';

class TouchesScreen extends ConsumerStatefulWidget {
  const TouchesScreen({super.key});

  @override
  ConsumerState<TouchesScreen> createState() => _TouchesScreenState();
}

class _TouchesScreenState extends ConsumerState<TouchesScreen> {
  final _pageCtrl = PageController(viewportFraction: 0.86);
  int _activePage = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _feelTouch(IconicTouchSpec spec, {bool important = false}) async {
    final settings = ref.read(sparshSettingsProvider);
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: spec.id,
          importance: important ? AlertImportance.important : AlertImportance.normal,
          tier: ref.read(effectiveTierProvider),
          strengthScale: settings.strengthScale,
        );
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

  void _openGuessGame() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _GuessTheAppGameScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sparshSettingsProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final touches = kSelectableIconicTouches;

    // Combine built-in popular Indian apps with any custom apps in rules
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 108),
      children: [
        Text('Touches', style: textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Ringtones for your skin — every app feels unmistakably different.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 14),

        // Feel Style Toggle (Simple vs Pro Code)
        GlassCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Your Feel Style', style: textTheme.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'simple',
                    icon: Icon(Icons.music_note_rounded),
                    label: Text('Simple'),
                  ),
                  ButtonSegment(
                    value: 'pro',
                    icon: Icon(Icons.grid_view_rounded),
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
              const SizedBox(height: 8),
              Text(
                settings.isSimpleMode
                    ? 'Simple gives every app one iconic touch you learn in a minute.'
                    : 'Pro Code plays structured 3-part touch phrases (urgency + type + sender).',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Swipeable Touch Ringtone Gallery with Generative Glowing Art
        SizedBox(
          height: 235,
          child: PageView.builder(
            controller: _pageCtrl,
            itemCount: touches.length,
            onPageChanged: (i) => setState(() => _activePage = i),
            itemBuilder: (ctx, i) {
              final spec = touches[i];
              final color = Color(spec.accentHex);
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GlassCard(
                  accentColor: color,
                  onTap: () => _feelTouch(spec),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(spec.emoji, style: const TextStyle(fontSize: 28)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(spec.name, style: textTheme.titleLarge),
                                Text(spec.feelLine, style: textTheme.bodyMedium),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      SizedBox(
                        height: 54,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _TouchArtPainter(spec: spec, color: color),
                        ),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              spec.usedByHint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(color: color),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonalIcon(
                            onPressed: () => _feelTouch(spec),
                            icon: const Icon(Icons.play_arrow_rounded, size: 18),
                            label: const Text('Feel'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < touches.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _activePage ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _activePage
                      ? scheme.primary
                      : scheme.outline.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Play & Learn by Feeling
        GlassCard(
          accentColor: scheme.primary,
          onTap: _openGuessGame,
          child: Row(
            children: [
              const Text('🎮', style: TextStyle(fontSize: 30)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Play: Guess the App', style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      'Feel a buzz, tap the right app — build a streak in 60 seconds.',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: scheme.primary),
            ],
          ),
        ),

        if (!settings.isSimpleMode) ...[
          const SizedBox(height: 12),
          GlassCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('Pro Code Lessons')),
                  body: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final mod in kLessonModules)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassCard(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => LessonDetailScreen(module: mod),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(mod.title, style: textTheme.titleMedium),
                                const SizedBox(height: 4),
                                Text(mod.metaphor,
                                    style: textTheme.bodyMedium
                                        ?.copyWith(color: scheme.primary)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            child: Row(
              children: [
                const Text('📘', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pro Code Lessons', style: textTheme.titleMedium),
                      Text(
                        'Learn all 5 structured touch building blocks.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),

        // Your Apps — Per-App Touch Mapping
        Text('Your Apps', style: textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Tap any app to change its touch or silence its promos.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        for (final app in featuredApps)
          Builder(builder: (context) {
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
                    ? 'Always Important'
                    : (rule.level == 'normal' ? 'Normal' : 'Smart Auto'));
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                accentColor: app.color,
                onTap: () => _pickTouchForApp(app, rule),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: app.color.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(app.emoji, style: const TextStyle(fontSize: 20)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(app.name, style: textTheme.titleMedium),
                          Text(
                            '${spec.emoji} ${spec.name} · $levelLabel',
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Feel ${app.name}',
                      onPressed: () => _feelTouch(
                        spec,
                        important: rule.level == 'important',
                      ),
                      icon: Icon(Icons.play_circle_outline_rounded, color: app.color),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _TouchArtPainter extends CustomPainter {
  const _TouchArtPainter({required this.spec, required this.color});
  final IconicTouchSpec spec;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final maxEnd = spec.pulses.isEmpty
        ? 500
        : spec.pulses.map((p) => p.$1 + p.$2).reduce(math.max);
    final midY = size.height / 2;

    // Subtle baseline
    canvas.drawLine(
      Offset(0, midY),
      Offset(size.width, midY),
      Paint()
        ..color = color.withValues(alpha: 0.22)
        ..strokeWidth = 1.5,
    );

    for (final (start, dur, amp) in spec.pulses) {
      final left = (start / maxEnd) * size.width;
      final width = math.max(10.0, (dur / maxEnd) * size.width);
      final h = (amp / 255.0) * (size.height * 0.85);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, midY - h / 2, width, h),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color, color.withValues(alpha: 0.55)],
          ).createShader(rect.outerRect),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TouchArtPainter old) => old.spec.id != spec.id;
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
  String? _feedback;
  String? _coachTip;
  final Map<String, int> _mixups = {};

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
    await playWithRipple(ref, pat, color: _target.color);
  }

  void _pick(AppProfile choice) {
    _rounds++;
    if (choice.packageName == _target.packageName) {
      _streak++;
      _score++;
      _feedback = 'Spot on! That was ${_target.name} (${iconicTouchById(_target.defaultTouch).name}).';
    } else {
      _streak = 0;
      final pairKey = '${_target.name} & ${choice.name}';
      _mixups[pairKey] = (_mixups[pairKey] ?? 0) + 1;
      _feedback = 'Close! That was ${_target.name} (${iconicTouchById(_target.defaultTouch).name}).';
      if ((_mixups[pairKey] ?? 0) >= 2) {
        _coachTip = 'Smart Coach: You mixed up $pairKey — feel them side-by-side in Touches!';
      }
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

    return Scaffold(
      appBar: AppBar(title: const Text('Guess the App')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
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
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      '🔥 Streak $_streak',
                      style: textTheme.labelLarge?.copyWith(color: scheme.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              GlassCard(
                onTap: _playTarget,
                child: Column(
                  children: [
                    Icon(Icons.vibration_rounded, size: 46, color: scheme.primary),
                    const SizedBox(height: 10),
                    Text('Which app just buzzed?', style: textTheme.titleLarge),
                    const SizedBox(height: 6),
                    FilledButton.tonalIcon(
                      onPressed: _playTarget,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Feel again'),
                    ),
                  ],
                ),
              ),
              if (_feedback != null) ...[
                const SizedBox(height: 14),
                Text(_feedback!, style: textTheme.titleMedium, textAlign: TextAlign.center),
              ],
              if (_coachTip != null) ...[
                const SizedBox(height: 8),
                Text(
                  _coachTip!,
                  style: textTheme.bodyMedium?.copyWith(color: scheme.primary),
                  textAlign: TextAlign.center,
                ),
              ],
              const Spacer(),
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  for (final c in _choices)
                    GlassCard(
                      accentColor: c.color,
                      onTap: _feedback == null ? () => _pick(c) : null,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(c.emoji, style: const TextStyle(fontSize: 28)),
                          const SizedBox(height: 6),
                          Text(c.name, style: textTheme.titleMedium),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
