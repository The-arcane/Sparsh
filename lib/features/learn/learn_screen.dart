import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/spec.dart';
import '../../hapticlang/vocabulary.dart';
import '../../widgets/waveform_view.dart';
import '../ai/smart_ai_screen.dart';
import '../calibration/calibration_screen.dart';
import '../status/tactile_status_sheet.dart';
import '../tapback/tapback_screen.dart';

class LessonModule {
  const LessonModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.items,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<LessonItem> items;
}

class LessonItem {
  const LessonItem({
    required this.title,
    required this.meaning,
    this.glyph,
    this.message,
  });

  final String title;
  final String meaning;
  final GlyphToken? glyph;
  final SemanticMessage? message;
}

const List<LessonModule> kLessonModules = [
  LessonModule(
    id: 'urgency',
    title: '1. How Urgent Is It?',
    subtitle: 'Every buzz starts by telling you if it can wait or needs attention now.',
    items: [
      LessonItem(title: 'Low Urgency', meaning: 'Gentle single short tap (S)', glyph: GlyphToken.urgLow),
      LessonItem(title: 'Normal Urgency', meaning: 'Steady single long pulse (L)', glyph: GlyphToken.urgNormal),
      LessonItem(title: 'High Urgency', meaning: 'Three rapid sharp bursts (S-S-S)', glyph: GlyphToken.urgHigh),
    ],
  ),
  LessonModule(
    id: 'nav_dir',
    title: '2. Which Way To Go?',
    subtitle: 'Four easy-to-tell-apart rhythms for walking directions.',
    items: [
      LessonItem(title: 'Ahead', meaning: 'One firm long pulse (L)', glyph: GlyphToken.dirAhead),
      LessonItem(title: 'Left', meaning: 'Short tap then long sweep (S-L)', glyph: GlyphToken.dirLeft),
      LessonItem(title: 'Right', meaning: 'Long sweep then short tap (L-S)', glyph: GlyphToken.dirRight),
      LessonItem(title: 'Behind', meaning: 'Two heavy long pulses (L-L)', glyph: GlyphToken.dirBehind),
    ],
  ),
  LessonModule(
    id: 'nav_dist',
    title: '3. How Far Away?',
    subtitle: 'Count the quick taps to know how close your destination is.',
    items: [
      LessonItem(title: 'Near (<20m)', meaning: '1 short pulse (S)', glyph: GlyphToken.distNear),
      LessonItem(title: 'Medium (20–100m)', meaning: '2 short pulses (S-S)', glyph: GlyphToken.distMid),
      LessonItem(title: 'Far (>100m)', meaning: '3 short pulses (S-S-S)', glyph: GlyphToken.distFar),
      LessonItem(title: 'Arrived / Confirmed', meaning: 'Rising short-long cue (S-L)', glyph: GlyphToken.navConfirmYes),
    ],
  ),
  LessonModule(
    id: 'notify',
    title: '4. Calls, Messages & Alerts',
    subtitle: 'Know what arrived and who sent it — without taking out your phone.',
    items: [
      LessonItem(title: 'Message', meaning: 'Two crisp taps (S-S)', glyph: GlyphToken.evMessage),
      LessonItem(title: 'Call', meaning: 'Two strong rings (L-L)', glyph: GlyphToken.evCall),
      LessonItem(title: 'Calendar / Reminder', meaning: 'Short-Long chime feel (S-L)', glyph: GlyphToken.evCalendar),
      LessonItem(title: 'System / Alert', meaning: 'Long-Short warning (L-S)', glyph: GlyphToken.evAlert),
      LessonItem(title: 'Favourite Sender', meaning: 'Prominent Long-Short (L-S)', glyph: GlyphToken.senderFav),
      LessonItem(title: 'Known Contact', meaning: 'Single Long pulse (L)', glyph: GlyphToken.senderKnown),
      LessonItem(title: 'Other', meaning: 'Light Short tap (S)', glyph: GlyphToken.senderOther),
    ],
  ),
  LessonModule(
    id: 'composite',
    title: '5. Putting It All Together',
    subtitle: 'Real full messages combining urgency, meaning, and who/where.',
    items: [
      LessonItem(
        title: 'Right · Near · Normal',
        meaning: 'L (Normal) · L-S (Right) · S (Near) · S',
        message: NavigationMessage(
          direction: Direction.right,
          distance: DistanceBand.near,
          urgency: Urgency.normal,
        ),
      ),
      LessonItem(
        title: 'Left · Mid · High · Arrived',
        meaning: 'S-S-S (High) · S-L (Left) · S-S (Mid) · S-L (Confirm)',
        message: NavigationMessage(
          direction: Direction.left,
          distance: DistanceBand.mid,
          urgency: Urgency.high,
          confirm: true,
        ),
      ),
      LessonItem(
        title: 'Favourite Message · Normal',
        meaning: 'L (Normal) · S-S (Message) · L-S (Favourite)',
        message: NotificationMessage(
          eventType: NotifyEventType.message,
          senderTier: SenderTier.favourite,
          urgency: Urgency.normal,
        ),
      ),
      LessonItem(
        title: 'Urgent Call · Favourite',
        meaning: 'S-S-S (High) · L-L (Call) · L-S (Favourite)',
        message: NotificationMessage(
          eventType: NotifyEventType.call,
          senderTier: SenderTier.favourite,
          urgency: Urgency.high,
        ),
      ),
    ],
  ),
];

class LearnScreen extends ConsumerWidget {
  const LearnScreen({
    super.key,
    required this.onOpenPractice,
    required this.onOpenAssessment,
    required this.onOpenLab,
  });

  final VoidCallback onOpenPractice;
  final VoidCallback onOpenAssessment;
  final VoidCallback onOpenLab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completedAsync = ref.watch(completedLessonsProvider);
    final completed = completedAsync.valueOrNull ?? const <String>{};
    final profile = ref.watch(userProfileProvider);
    final participantId = ref.watch(activeParticipantIdProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text('Profile: $participantId', style: textTheme.titleMedium),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        profile.isCalibrated
                            ? 'Speed: ${profile.baseUnitMs} ms'
                            : 'Standard Speed (70 ms)',
                        style: textTheme.labelLarge?.copyWith(color: scheme.primary, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onOpenAssessment,
                    icon: const Icon(Icons.quiz_rounded),
                    label: const Text('Start Recognition Test'),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenPractice,
                        icon: const Icon(Icons.fitness_center_rounded, size: 18),
                        label: const Text('Practice'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const CalibrationScreen()),
                          );
                        },
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        label: const Text('Calibrate'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SmartAiScreen()),
                        ),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: const Text('Smart AI'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const TapBackDecoderScreen()),
                        ),
                        icon: const Icon(Icons.touch_app_rounded, size: 18),
                        label: const Text('Tap-Back'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenLab,
                        icon: const Icon(Icons.science_outlined, size: 18),
                        label: const Text('Sparsh Lab'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const TactileStatusScreen()),
                        ),
                        icon: const Icon(Icons.schedule_rounded, size: 18),
                        label: const Text('Time & Battery'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Touch Lessons (${completed.length}/${kLessonModules.length} complete)',
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        for (final module in kLessonModules)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                title: Text(module.title, style: textTheme.titleMedium),
                subtitle: Text(module.subtitle, style: textTheme.bodyMedium),
                trailing: completed.contains(module.id)
                    ? Icon(Icons.check_circle_rounded, color: scheme.primary, semanticLabel: 'Completed')
                    : const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => LessonDetailScreen(module: module)),
                  );
                  ref.invalidate(completedLessonsProvider);
                },
              ),
            ),
          ),
      ],
    );
  }
}

class LessonDetailScreen extends ConsumerStatefulWidget {
  const LessonDetailScreen({super.key, required this.module});
  final LessonModule module;

  @override
  ConsumerState<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends ConsumerState<LessonDetailScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _playhead;
  int? _playingIndex;

  @override
  void initState() {
    super.initState();
    _playhead = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _playhead.dispose();
    super.dispose();
  }

  HapticPattern _compileItem(LessonItem item) {
    final compiler = ref.read(hapticCompilerProvider);
    final tier = ref.read(effectiveTierProvider);
    final profile = ref.read(userProfileProvider);
    final ctx = ref.read(environmentContextProvider);
    if (item.message != null) {
      return compiler.compile(
        message: item.message!,
        tier: tier,
        profile: profile,
        context: ctx,
      );
    }
    return compiler.compileGlyphs(
      glyphs: [item.glyph!],
      tier: tier,
      profile: profile,
      context: ctx,
    );
  }

  Future<void> _playItem(int index, LessonItem item) async {
    final pattern = _compileItem(item);
    setState(() => _playingIndex = index);
    _playhead.duration = Duration(milliseconds: pattern.totalMs.clamp(200, 4000));
    _playhead.forward(from: 0);
    await ref.read(hapticBridgeProvider).playPattern(pattern);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(widget.module.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(widget.module.subtitle, style: textTheme.bodyLarge),
            const SizedBox(height: 16),
            for (var i = 0; i < widget.module.items.length; i++)
              Builder(builder: (context) {
                final item = widget.module.items[i];
                final pattern = _compileItem(item);
                final rhythm = item.glyph != null ? HapticVocabulary.of(item.glyph!).rhythmCode : null;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(item.title, style: textTheme.titleMedium),
                              ),
                              if (rhythm != null)
                                Chip(label: Text(rhythm)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(item.meaning, style: textTheme.bodyMedium),
                          const SizedBox(height: 12),
                          AnimatedBuilder(
                            animation: _playhead,
                            builder: (_, _) => HapticWaveformView(
                              pattern: pattern,
                              progress: _playingIndex == i && _playhead.isAnimating
                                  ? _playhead.value
                                  : null,
                              height: 60,
                              isUrgent: item.glyph == GlyphToken.urgHigh ||
                                  item.message?.urgency == Urgency.high,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _playItem(i, item),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: Text('Feel Pattern (${pattern.totalMs} ms)'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () async {
                await ref.read(databaseProvider).markLessonCompleted(widget.module.id);
                if (context.mounted) Navigator.of(context).pop();
              },
              icon: const Icon(Icons.check_rounded),
              label: const Text('Mark Lesson Complete'),
            ),
          ],
        ),
      ),
    );
  }
}
