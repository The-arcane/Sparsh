import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/spec.dart';
import '../../widgets/spring_press.dart';
import '../../widgets/tactile_orb_3d.dart';
import '../../widgets/waveform_view.dart';
import '../ai/smart_ai_screen.dart';
import '../calibration/calibration_screen.dart';
import '../status/tactile_status_sheet.dart';
import '../studio/studio_screen.dart';

class LessonModule {
  const LessonModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.metaphor,
    required this.items,
  });

  final String id;
  final String title;
  final String subtitle;
  final String metaphor;
  final List<LessonItem> items;
}

class LessonItem {
  const LessonItem({
    required this.title,
    required this.meaning,
    required this.feelCue,
    this.glyph,
    this.message,
  });

  final String title;
  final String meaning;
  final String feelCue;
  final GlyphToken? glyph;
  final SemanticMessage? message;
}

const List<LessonModule> kLessonModules = [
  LessonModule(
    id: 'urgency',
    title: '1. How Urgent Is It?',
    subtitle: 'Tell an emergency from a casual ping instantly.',
    metaphor: '3 fast knocks = Urgent · 1 calm pulse = Normal',
    items: [
      LessonItem(
        title: 'Low Priority',
        meaning: 'One gentle whisper tap — can wait.',
        feelCue: 'Whisper tap',
        glyph: GlyphToken.urgLow,
      ),
      LessonItem(
        title: 'Normal',
        meaning: 'One calm, steady pulse.',
        feelCue: 'Calm pulse',
        glyph: GlyphToken.urgNormal,
      ),
      LessonItem(
        title: 'Urgent!',
        meaning: 'Three fast knocks on a door — look now.',
        feelCue: '3 fast knocks',
        glyph: GlyphToken.urgHigh,
      ),
    ],
  ),
  LessonModule(
    id: 'nav_dir',
    title: '2. Which Way To Go?',
    subtitle: 'Four unmistakable directional feels for eyes-free homing.',
    metaphor: 'Lean left, lean right, firm forward, or heavy turn-back',
    items: [
      LessonItem(
        title: 'Straight Ahead',
        meaning: 'One firm forward pulse.',
        feelCue: 'Steady forward',
        glyph: GlyphToken.dirAhead,
      ),
      LessonItem(
        title: 'Turn Left',
        meaning: 'Quick tap leading into a long sweep.',
        feelCue: 'Tap → Sweep',
        glyph: GlyphToken.dirLeft,
      ),
      LessonItem(
        title: 'Turn Right',
        meaning: 'Long sweep ending in a crisp tap.',
        feelCue: 'Sweep → Tap',
        glyph: GlyphToken.dirRight,
      ),
      LessonItem(
        title: 'Behind You',
        meaning: 'Two heavy pulses — turn around.',
        feelCue: 'Double heavy',
        glyph: GlyphToken.dirBehind,
      ),
    ],
  ),
  LessonModule(
    id: 'nav_dist',
    title: '3. How Far Away?',
    subtitle: 'Like sonar taps: count them to sense distance.',
    metaphor: '1 sonar tap = Close · 2 = Medium · 3 = Far',
    items: [
      LessonItem(
        title: 'Very Close (<20m)',
        meaning: '1 crisp sonar tap — almost there.',
        feelCue: '1 sonar tap',
        glyph: GlyphToken.distNear,
      ),
      LessonItem(
        title: 'Medium (20–100m)',
        meaning: '2 sonar taps — short walk ahead.',
        feelCue: '2 sonar taps',
        glyph: GlyphToken.distMid,
      ),
      LessonItem(
        title: 'Far (>100m)',
        meaning: '3 sonar taps — keep heading this way.',
        feelCue: '3 sonar taps',
        glyph: GlyphToken.distFar,
      ),
      LessonItem(
        title: 'You Arrived!',
        meaning: 'Rising tap-to-sweep celebration cue.',
        feelCue: 'Arrival rise',
        glyph: GlyphToken.navConfirmYes,
      ),
    ],
  ),
  LessonModule(
    id: 'notify',
    title: '4. Calls, Messages & VIPs',
    subtitle: 'Know who reached out without pulling your phone from your pocket.',
    metaphor: 'Double tap = Chat · Double ring = Call · Heartbeat = VIP',
    items: [
      LessonItem(
        title: 'Message (WhatsApp / SMS)',
        meaning: 'Two quick, friendly chat taps.',
        feelCue: 'Chat double-tap',
        glyph: GlyphToken.evMessage,
      ),
      LessonItem(
        title: 'Incoming Call',
        meaning: 'Two strong, steady phone rings.',
        feelCue: 'Double ring',
        glyph: GlyphToken.evCall,
      ),
      LessonItem(
        title: 'Calendar / Reminder',
        meaning: 'Gentle tap-to-chime reminder feel.',
        feelCue: 'Chime rise',
        glyph: GlyphToken.evCalendar,
      ),
      LessonItem(
        title: 'General Alert',
        meaning: 'Firm sweep-to-tap attention feel.',
        feelCue: 'Alert cue',
        glyph: GlyphToken.evAlert,
      ),
      LessonItem(
        title: 'VIP Priority Contact',
        meaning: 'Prominent heartbeat-style signature for Mom, Dad, or VIPs.',
        feelCue: 'VIP heartbeat',
        glyph: GlyphToken.senderFav,
      ),
    ],
  ),
  LessonModule(
    id: 'composite',
    title: '5. Putting It All Together',
    subtitle: 'Full real-world touch phrases you will feel every day.',
    metaphor: 'Urgency + What/Where + Who/Distance',
    items: [
      LessonItem(
        title: 'VIP WhatsApp Message',
        meaning: 'Calm pulse · Chat double-tap · VIP heartbeat',
        feelCue: 'VIP Chat',
        message: NotificationMessage(
          eventType: NotifyEventType.message,
          senderTier: SenderTier.favourite,
          urgency: Urgency.normal,
        ),
      ),
      LessonItem(
        title: 'Urgent VIP Call',
        meaning: '3 fast knocks · Double ring · VIP heartbeat',
        feelCue: 'Urgent Call',
        message: NotificationMessage(
          eventType: NotifyEventType.call,
          senderTier: SenderTier.favourite,
          urgency: Urgency.high,
        ),
      ),
      LessonItem(
        title: 'Turn Right · Very Close',
        meaning: 'Calm pulse · Turn Right · 1 sonar tap',
        feelCue: 'Nav Cue',
        message: NavigationMessage(
          direction: Direction.right,
          distance: DistanceBand.near,
          urgency: Urgency.normal,
        ),
      ),
      LessonItem(
        title: 'Arrived at Destination',
        meaning: '3 fast knocks · Turn Left · Arrival rise',
        feelCue: 'Arrived!',
        message: NavigationMessage(
          direction: Direction.left,
          distance: DistanceBand.near,
          urgency: Urgency.high,
          confirm: true,
        ),
      ),
    ],
  ),
];

class LearnScreen extends ConsumerStatefulWidget {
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
  ConsumerState<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends ConsumerState<LearnScreen> {
  int _orbDemoIndex = 0;
  int _orbPulseTrigger = 0;

  static const _orbDemos = <(String, String, SemanticMessage)>[
    (
      '3 fast knocks → Urgent!',
      'Tap orb to feel next real-world cue',
      NotificationMessage(
        eventType: NotifyEventType.call,
        senderTier: SenderTier.favourite,
        urgency: Urgency.high,
      ),
    ),
    (
      'Calm pulse + VIP heartbeat',
      'Priority WhatsApp message from Mom or a VIP',
      NotificationMessage(
        eventType: NotifyEventType.message,
        senderTier: SenderTier.favourite,
        urgency: Urgency.normal,
      ),
    ),
    (
      'Sweep → Tap · Turn Right',
      'Eyes-free directional cue, very close (<20m)',
      NavigationMessage(
        direction: Direction.right,
        distance: DistanceBand.near,
        urgency: Urgency.normal,
      ),
    ),
    (
      'Arrival Rise → Confirmed!',
      'Positive confirmation you can feel in your pocket',
      ConfirmationMessage(positive: true, urgency: Urgency.normal),
    ),
  ];

  Future<void> _onTapOrb() async {
    final (_, _, msg) = _orbDemos[_orbDemoIndex];
    final pattern = ref.read(hapticCompilerProvider).compile(
          message: msg,
          tier: ref.read(effectiveTierProvider),
          profile: ref.read(userProfileProvider),
          context: ref.read(environmentContextProvider),
        );
    setState(() {
      _orbPulseTrigger++;
      _orbDemoIndex = (_orbDemoIndex + 1) % _orbDemos.length;
    });
    await ref.read(hapticBridgeProvider).playPattern(pattern);
  }

  @override
  Widget build(BuildContext context) {
    final completed = ref.watch(completedLessonsProvider).valueOrNull ?? const <String>{};
    final profile = ref.watch(userProfileProvider);
    final participantId = ref.watch(activeParticipantIdProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    final activeIdx = (_orbPulseTrigger == 0)
        ? 0
        : (_orbDemoIndex - 1 + _orbDemos.length) % _orbDemos.length;
    final (demoTitle, demoSub, demoMsg) = _orbDemos[activeIdx];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // 1. Sleek Hero Card with Interactive 3D Tactile Orb
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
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
                            ? 'Personal Speed · ${profile.baseUnitMs} ms'
                            : 'Standard Speed · 70 ms',
                        style: textTheme.labelLarge?.copyWith(color: scheme.primary, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TactileOrb3D(
                  size: 168,
                  isUrgent: demoMsg.urgency == Urgency.high && _orbPulseTrigger > 0,
                  pulseTrigger: _orbPulseTrigger,
                  onTap: _onTapOrb,
                  semanticLabel: 'Tap to feel live HapticLang demo: $demoTitle',
                ),
                Text(
                  _orbPulseTrigger == 0 ? 'Tap the orb to feel Sparsh' : demoTitle,
                  style: textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  demoSub,
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: FilledButton.icon(
                        onPressed: widget.onOpenAssessment,
                        icon: const Icon(Icons.quiz_rounded, size: 19),
                        label: const Text('Start Test'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 5,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SmartAiScreen()),
                        ),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 19),
                        label: const Text('Smart AI'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 2. Clean 4-Tile Quick Strip (Uncluttered, Consumer-Grade)
        Row(
          children: [
            Expanded(
              child: _QuickTile(
                icon: Icons.fitness_center_rounded,
                label: 'Practice',
                onTap: widget.onOpenPractice,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickTile(
                icon: Icons.tune_rounded,
                label: 'Calibrate',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CalibrationScreen()),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickTile(
                icon: Icons.schedule_rounded,
                label: 'Status',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TactileStatusScreen()),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickTile(
                icon: Icons.science_outlined,
                label: 'Studio',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const StudioScreen()),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // 3. Progressive Touch Lessons with Real-World Metaphors
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text('Touch Lessons', style: textTheme.titleLarge),
            ),
            Text(
              '${completed.length}/${kLessonModules.length} done',
              style: textTheme.labelLarge?.copyWith(color: scheme.primary),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final module in kLessonModules)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SpringPress(
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => LessonDetailScreen(module: module)),
                );
                ref.invalidate(completedLessonsProvider);
              },
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(module.title, style: textTheme.titleMedium),
                            const SizedBox(height: 3),
                            Text(module.subtitle, style: textTheme.bodyMedium),
                            const SizedBox(height: 6),
                            Text(
                              module.metaphor,
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.primary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      completed.contains(module.id)
                          ? Icon(Icons.check_circle_rounded,
                              color: scheme.primary, semanticLabel: 'Completed')
                          : Icon(Icons.chevron_right_rounded, color: scheme.outline),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SpringPress(
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: scheme.primary, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelLarge?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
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
    final scheme = Theme.of(context).colorScheme;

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

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(item.title, style: textTheme.titleMedium),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: scheme.primary.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  item.feelCue,
                                  style: textTheme.labelLarge?.copyWith(
                                    color: scheme.primary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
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
                              label: Text('Feel It (${pattern.totalMs} ms)'),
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
