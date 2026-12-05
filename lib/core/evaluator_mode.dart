import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/life/breathe_screen.dart';
import '../features/life/focus_shield_screen.dart';
import '../features/life/rider_mode_screen.dart';
import '../features/life/safe_walk_screen.dart';
import '../features/life/silent_alarm_screen.dart';
import '../features/pocket/pocket_mode_screen.dart';
import '../features/story/story_mode_screen.dart';
import '../hapticlang/iconic_touches.dart';
import 'providers.dart';

/// Identifiers for every feature that exposes an Evaluator `i` guide badge
/// when Hackathon Evaluator Mode is switched ON in Settings.
enum EvaluatorTopic {
  pulseShield,
  powerModes,
  liveTimeline,
  touchStudio,
  feelingCanvas,
  soundRadar,
  riderMaps,
  focusShield,
  silentAlarm,
  breathe3d,
  safeWalk,
  pocketMode,
}

/// Tracks which features a judge has inspected/tested during evaluation.
final testedEvaluatorTopicsProvider =
    StateNotifierProvider<TestedEvaluatorTopicsNotifier, Set<EvaluatorTopic>>(
  (ref) => TestedEvaluatorTopicsNotifier(),
);

class TestedEvaluatorTopicsNotifier extends StateNotifier<Set<EvaluatorTopic>> {
  TestedEvaluatorTopicsNotifier() : super(const {}) {
    _load();
  }

  static const _prefKey = 'sparsh_eval_tested_topics';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_prefKey) ?? const [];
    final parsed = <EvaluatorTopic>{};
    for (final name in saved) {
      for (final t in EvaluatorTopic.values) {
        if (t.name == name) parsed.add(t);
      }
    }
    state = parsed;
  }

  Future<void> markTested(EvaluatorTopic topic) async {
    if (state.contains(topic)) return;
    final next = {...state, topic};
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefKey, next.map((e) => e.name).toList());
  }

  Future<void> resetAll() async {
    state = const {};
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey);
  }
}

class EvaluatorGuideItem {
  const EvaluatorGuideItem({
    required this.topic,
    required this.title,
    required this.category,
    required this.rubricTag,
    required this.whatItDoes,
    required this.howToTest,
    required this.underTheHood,
    this.sampleTouch,
    this.tabIndex,
  });

  final EvaluatorTopic topic;
  final String title;
  final String category;
  final String rubricTag;
  final String whatItDoes;
  final List<String> howToTest;
  final String underTheHood;
  final IconicTouchId? sampleTouch;
  final int? tabIndex;
}

const Map<EvaluatorTopic, EvaluatorGuideItem> kEvaluatorGuides = {
  EvaluatorTopic.pulseShield: EvaluatorGuideItem(
    topic: EvaluatorTopic.pulseShield,
    title: 'Sparsh On-Device AI Translator',
    category: 'PULSE · CORE AI INNOVATION',
    rubricTag: 'On-Device NLP · HapticLang Composer',
    whatItDoes:
        'Turns any English or Hinglish sentence ("Turn left 50m", "Bhai gate pe aa", "₹2,450 PhonePe", "Fire alarm!") into structured intent, emotion, urgency %, and a live sculpted vibration — 100% offline!',
    howToTest: [
      'Tap any quick prompt chip or type your own English/Hinglish sentence and tap Feel.',
      'Inspect the AI-detected Intent, Emotion, Urgency % & live waveform animation.',
      'Toggle All vs VIP Only below to see real-time VIP timeline filtering.',
    ],
    underTheHood:
        'Combines Multinomial Naive Bayes urgency scoring, English/Hinglish semantic intent & emotion extraction, MapsNavParser, and dynamic HapticLang waveform synthesis — zero internet permission.',
    sampleTouch: IconicTouchId.chaChing,
    tabIndex: 0,
  ),
  EvaluatorTopic.powerModes: EvaluatorGuideItem(
    topic: EvaluatorTopic.powerModes,
    title: '6 Everyday Tactile Modes',
    category: 'PULSE · REAL-LIFE USE CASES',
    rubricTag: 'Daily Utility · Retention',
    whatItDoes:
        'Turns Sparsh into an all-day companion: Rider Maps for bikers, Focus Shield for students, Silent Alarm for hostels/deaf users, Breathe 3D for calm, Safe Walk for safety, and Pocket Mode for eyes-free replies.',
    howToTest: [
      'Swipe horizontally across the 6 mode tiles on Pulse.',
      'Tap any tile (e.g. Rider Maps, Silent Alarm, Breathe 3D) to test its live tactile experience.',
    ],
    underTheHood:
        'Each mode drives hardware-adapted LRA/ERM vibration envelopes via Android USAGE_ALARM so OxygenOS/OneUI never drops patterns.',
    tabIndex: 0,
  ),
  EvaluatorTopic.liveTimeline: EvaluatorGuideItem(
    topic: EvaluatorTopic.liveTimeline,
    title: 'Live Alert Timeline & Smart Replies',
    category: 'PULSE · EYES-FREE ACTION',
    rubricTag: 'On-Device Learning · RemoteInput',
    whatItDoes:
        'Shows recent notifications with 1-tap Feel replay, thumbs-up/down AI teaching (learns your personal urgency rules), and 1-tap WhatsApp/SMS replies without opening the app.',
    howToTest: [
      'Tap Feel on any alert row to replay its tactile signature.',
      'Tap 👍 or 👎 to re-train the on-device classifier live.',
      'Tap any Smart Reply chip on a messaging alert to reply via Android RemoteInput.',
    ],
    underTheHood:
        'Notification text stays strictly in volatile RAM for RemoteInput replies and is never stored to disk or sent over any network.',
    sampleTouch: IconicTouchId.envelopeWave,
    tabIndex: 0,
  ),
  EvaluatorTopic.touchStudio: EvaluatorGuideItem(
    topic: EvaluatorTopic.touchStudio,
    title: '3D Touch Studio & App Ringtones',
    category: '3D STUDIO · PERSONALIZATION',
    rubricTag: 'HapticLang v1.1 · Hardware Adaptation',
    whatItDoes:
        'Assigns 11 perceptually distinct Touch Ringtones across 28 popular Indian & global apps (WhatsApp, PhonePe, Swiggy, Gmail, Instagram…) so every app feels unmistakably different in your pocket.',
    howToTest: [
      'Drag the 3D phone model to rotate it in real time.',
      'Swipe up the studio drawer and tap different Touch Ringtones to feel the sculpted waveforms.',
      'Tap Guess the App to test blind tactile recognition.',
    ],
    underTheHood:
        'Uses HapticLang v1.1 Iconic Dialect with >0.18 pairwise perceptual distance and automatic 3-step micro-envelope sculpting to bypass OEM prebaked interceptors.',
    sampleTouch: IconicTouchId.bubblePop,
    tabIndex: 1,
  ),
  EvaluatorTopic.feelingCanvas: EvaluatorGuideItem(
    topic: EvaluatorTopic.feelingCanvas,
    title: 'Invisible Feelings Canvas',
    category: 'CANVAS · EXPRESSIVE TOUCH',
    rubricTag: 'Zero-Width Steganography · Expressive',
    whatItDoes:
        'Draw a custom heartbeat, hug, or nudge with your finger and share it over WhatsApp or SMS. The touch travels invisibly inside normal text — zero ugly codes visible!',
    howToTest: [
      'Tap or draw ripples on the dark plasma pad, or pick a preset like Warm Hug.',
      'Tap Feel to preview your drawn rhythm.',
      'Tap Test Decode to see how Sparsh extracts the hidden zero-width touch from plain text.',
    ],
    underTheHood:
        'Encodes timing & amplitude bytes into invisible Unicode zero-width characters (U+2060..U+200D) with a CRC checksum; incoming messages auto-play via NotificationListenerService.',
    sampleTouch: IconicTouchId.hug,
    tabIndex: 2,
  ),
  EvaluatorTopic.soundRadar: EvaluatorGuideItem(
    topic: EvaluatorTopic.soundRadar,
    title: 'Acoustic Sound Sense & Find My Way',
    category: 'RADAR · ACCESSIBILITY',
    rubricTag: 'Deaf & Hard-of-Hearing · DSP',
    whatItDoes:
        'Listens locally for critical home sounds (Fire Alarm, Doorbell, Door Knock, Baby Cry) for Deaf/Hard-of-Hearing users, and offers compass-by-touch navigation to Saved Places.',
    howToTest: [
      'Tap any of the 4 compass sound nodes on the Radar to preview its emergency vibration.',
      'Enable Sound Sense (optional mic permission) and clap/knock twice to see live detection.',
      'Switch to Find My Way to test directional haptic cues to saved places.',
    ],
    underTheHood:
        '16 kHz RAM-only Goertzel + impulse DSP running in a foreground microphone service — zero audio is ever recorded, saved, or uploaded.',
    sampleTouch: IconicTouchId.sos,
    tabIndex: 3,
  ),
  EvaluatorTopic.riderMaps: EvaluatorGuideItem(
    topic: EvaluatorTopic.riderMaps,
    title: 'Rider Maps (Google Maps → Pocket Touch)',
    category: 'LIFE MODE · COMMUTER SAFETY',
    rubricTag: 'Real-World Safety · Live Parser',
    whatItDoes:
        'Converts live Google Maps turn-by-turn notifications into unmistakable directional vibrations (Left, Right, U-Turn, Arrived) so bikers never need to look at their phone.',
    howToTest: [
      'Tap Left, Right, U-Turn, and Arrived test buttons to feel each directional rhythm.',
      'Turn ON Rider Mode — any real Google Maps navigation notification will automatically vibrate by direction.',
    ],
    underTheHood:
        'Kotlin MapsNavParser inspects com.google.android.apps.maps notification titles/subtext in real time and dispatches sculpted directional waveforms.',
    sampleTouch: IconicTouchId.arrow,
  ),
  EvaluatorTopic.focusShield: EvaluatorGuideItem(
    topic: EvaluatorTopic.focusShield,
    title: 'Focus Shield (Face-Down Study Mode)',
    category: 'LIFE MODE · PRODUCTIVITY',
    rubricTag: 'Digital Wellbeing · Eyes-Free',
    whatItDoes:
        'Silences all noisy notifications during deep study/work while allowing VIPs & emergencies through, giving a soft 5-minute pace tap so you never check the clock.',
    howToTest: [
      'Pick 15/25/45/60 min and tap Start Focus Shield.',
      'Tap Feel Pace to experience the subtle eyes-free time check.',
      'Tap End Shield to restore your previous quiet setting cleanly.',
    ],
    underTheHood:
        'Temporarily activates native Quiet Shield + Promo Mute in SharedPreferences and restores the exact prior state on completion or early stop.',
    sampleTouch: IconicTouchId.envelopeWave,
  ),
  EvaluatorTopic.silentAlarm: EvaluatorGuideItem(
    topic: EvaluatorTopic.silentAlarm,
    title: 'Silent Tactile Wake-Up Alarm',
    category: 'LIFE MODE · HOSTEL & DEAF ACCESSIBILITY',
    rubricTag: 'Inclusive Design · Sunrise Ramp',
    whatItDoes:
        'Wakes ONLY you with a 3-stage Sunrise Vibration Ramp (Gentle Wave → Warm Heartbeat → Firm Wake) with zero sound — never wakes roommates or partners.',
    howToTest: [
      'Tap Test Wake Ramp to feel Stage 1 escalate to Stage 2 and Stage 3 every 3 seconds.',
      'Tap I\'m Awake — Dismiss to stop the vibration immediately.',
    ],
    underTheHood:
        'Uses progressive amplitude envelopes with USAGE_ALARM so Do Not Disturb or silent mode never suppresses your wake-up.',
    sampleTouch: IconicTouchId.heartbeat,
  ),
  EvaluatorTopic.breathe3d: EvaluatorGuideItem(
    topic: EvaluatorTopic.breathe3d,
    title: 'Breathe by Touch (3D Plasma Torus)',
    category: 'LIFE MODE · WELLNESS',
    rubricTag: '4-Phase Tactile Biofeedback',
    whatItDoes:
        'Eyes-closed breathing guide with 4 unmistakably distinct tactile phases: rising swell (Inhale), stillness (Hold), falling tide (Exhale), and 2-second calm stillness (Rest).',
    howToTest: [
      'Choose Box Calm, Deep Sleep, or Quick Reset and tap Start Eyes-Closed Breathing.',
      'Close your eyes and hold the phone: feel the whisper lead-in + rising swell, Hold silence, falling Exhale, and clean 2s Rest before Cycle 2.',
    ],
    underTheHood:
        'Synchronizes a 3D projected plasma torus with 8-step contiguous LRA envelopes and explicit motor cancellation on Hold, Rest, and screen exit.',
  ),
  EvaluatorTopic.safeWalk: EvaluatorGuideItem(
    topic: EvaluatorTopic.safeWalk,
    title: 'Safe Walk (Discreet Safety Companion)',
    category: 'LIFE MODE · PERSONAL SAFETY',
    rubricTag: 'Zero-Internet SOS · Share Sheet',
    whatItDoes:
        'Gives discreet tactile heartbeat check-ins while walking alone at night, plus 1-tap GPS + invisible urgent touch sharing via Android Share Sheet.',
    howToTest: [
      'Tap Start Safe Walk to feel the calm heartbeat check-in.',
      'Tap I\'m Safe to log a check-in with confirmation pulse.',
      'Tap Send Location or Urgent SOS to preview the Android Share Sheet handoff.',
    ],
    underTheHood:
        'Uses on-device GPS only when tapped and hands off via Android Share Sheet — Sparsh itself never needs internet permission.',
    sampleTouch: IconicTouchId.heartbeat,
  ),
  EvaluatorTopic.pocketMode: EvaluatorGuideItem(
    topic: EvaluatorTopic.pocketMode,
    title: 'Pocket Mode (Safe Eyes-Free Pad)',
    category: 'LIFE MODE · HANDS-FREE CONTROL',
    rubricTag: 'Blind/Low-Vision Friendly · AMOLED',
    whatItDoes:
        'Full-screen AMOLED black gesture pad: tap to replay your latest alert, double-tap to feel the time, swipe right to feel battery %, or long-press to toggle Quiet Shield — zero accidental messages.',
    howToTest: [
      'Tap once to feel the latest alert rhythm.',
      'Try double-tap (Feel Time), swipe right (Feel Battery), and long-press (Toggle Quiet Shield).',
    ],
    underTheHood:
        'Maps pocket-safe multi-touch gestures strictly to local tactile feedback & quiet state — never dispatches outbound messages.',
    sampleTouch: IconicTouchId.arrow,
  ),
};

Widget? _screenForTopic(EvaluatorTopic topic) {
  switch (topic) {
    case EvaluatorTopic.riderMaps:
      return const RiderModeScreen();
    case EvaluatorTopic.focusShield:
      return const FocusShieldScreen();
    case EvaluatorTopic.silentAlarm:
      return const SilentAlarmScreen();
    case EvaluatorTopic.breathe3d:
      return const BreatheScreen();
    case EvaluatorTopic.safeWalk:
      return const SafeWalkScreen();
    case EvaluatorTopic.pocketMode:
      return const PocketModeScreen();
    default:
      return null;
  }
}

/// Compact glowing `i` info button (turns emerald `✓` once tested by the judge!).
/// Renders ONLY when Evaluator Mode is ON — zero visual footprint in normal mode.
class EvaluatorInfoButton extends ConsumerWidget {
  const EvaluatorInfoButton({
    super.key,
    required this.topic,
    this.compact = false,
  });

  final EvaluatorTopic topic;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(sparshSettingsProvider.select((s) => s.isEvaluatorActive));
    if (!active) return const SizedBox.shrink();

    final item = kEvaluatorGuides[topic];
    if (item == null) return const SizedBox.shrink();

    final tested = ref.watch(testedEvaluatorTopicsProvider.select((s) => s.contains(topic)));
    final badgeColor = tested ? const Color(0xFF00D68F) : const Color(0xFFF59E0B);

    return Tooltip(
      message: 'Evaluator Guide: ${item.title}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => showEvaluatorGuideSheet(context, ref, item),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: compact ? 26 : 30,
            height: compact ? 26 : 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: badgeColor.withValues(alpha: 0.2),
              border: Border.all(
                color: badgeColor.withValues(alpha: 0.9),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: badgeColor.withValues(alpha: 0.35),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Center(
              child: tested
                  ? Icon(Icons.check_rounded, size: compact ? 14 : 16, color: badgeColor)
                  : Text(
                      'i',
                      style: TextStyle(
                        fontSize: compact ? 13 : 14.5,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        color: badgeColor,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the Evaluator Guide Sheet explaining what a feature does, how a judge
/// can test it in 10 seconds, and how it works under the hood.
Future<void> showEvaluatorGuideSheet(
  BuildContext context,
  WidgetRef ref,
  EvaluatorGuideItem item, {
  bool showOpenFeatureButton = false,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final textTheme = Theme.of(context).textTheme;
  ref.read(testedEvaluatorTopicsProvider.notifier).markTested(item.topic);
  final targetScreen = showOpenFeatureButton ? _screenForTopic(item.topic) : null;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: isDark ? const Color(0xFF12121A) : Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'EVALUATOR GUIDE · ${item.category}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: Color(0xFFF59E0B),
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(item.title, style: textTheme.titleLarge),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF00D68F).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '✓ Marked Tested · ${item.rubricTag}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF00D68F),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _SheetSection(
                label: 'WHAT IT SOLVES',
                body: item.whatItDoes,
              ),
              const SizedBox(height: 12),
              Text(
                '10-SECOND LIVE TEST',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: Theme.of(ctx).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 6),
              for (var i = 0; i < item.howToTest.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        margin: const EdgeInsets.only(top: 1, right: 8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Theme.of(ctx).colorScheme.primary.withValues(alpha: 0.16),
                        ),
                        child: Center(
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Theme.of(ctx).colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(item.howToTest[i], style: textTheme.bodyMedium),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              _SheetSection(
                label: 'UNDER THE HOOD',
                body: item.underTheHood,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (item.sampleTouch != null) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final pat = ref.read(iconicCompilerProvider).compile(
                                touch: item.sampleTouch!,
                                tier: ref.read(effectiveTierProvider),
                                strengthScale: ref.read(sparshSettingsProvider).strengthScale,
                              );
                          await playWithRipple(
                            ref,
                            pat,
                            color: const Color(0xFFF59E0B),
                          );
                        },
                        icon: const Icon(Icons.vibration_rounded, size: 18),
                        label: const Text('Feel Sample'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        if (targetScreen != null) {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => targetScreen),
                          );
                        }
                      },
                      icon: Icon(
                        targetScreen != null ? Icons.open_in_new_rounded : Icons.check_rounded,
                        size: 18,
                      ),
                      label: Text(targetScreen != null ? 'Open & Test Live' : 'Got It'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Judge Command Center opened when a judge taps the `EVAL X/12` pill in the top AppBar.
Future<void> showEvaluatorQuickMap(
  BuildContext context,
  WidgetRef ref, {
  required ValueChanged<int> onJumpToTab,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final textTheme = Theme.of(context).textTheme;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: isDark ? const Color(0xFF12121A) : Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => Consumer(
      builder: (ctx, sheetRef, _) {
        final tested = sheetRef.watch(testedEvaluatorTopicsProvider);
        final total = kEvaluatorGuides.length;
        final ratio = total == 0 ? 0.0 : tested.length / total;

        return DraggableScrollableSheet(
          initialChildSize: 0.82,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          expand: false,
          builder: (_, scrollCtrl) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('🧪', style: TextStyle(fontSize: 24)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Evaluator Command Center', style: textTheme.titleLarge),
                          Text(
                            '${tested.length} of $total features tested · 0 Internet · 0 Contacts',
                            style: textTheme.bodySmall?.copyWith(color: const Color(0xFF00D68F)),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final s = sheetRef.read(sparshSettingsProvider);
                        await sheetRef
                            .read(sparshSettingsProvider.notifier)
                            .update(s.copyWith(evaluatorMode: false));
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Turn Off'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6,
                    color: const Color(0xFF00D68F),
                    backgroundColor: const Color(0xFFF59E0B).withValues(alpha: 0.18),
                  ),
                ),
                const SizedBox(height: 12),
                // Quick-launch row for judges: 60s Story Mode + 12-Step Walkthrough
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const StoryModeScreen()),
                          );
                        },
                        icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
                        label: const Text('60s Story Demo'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          ref.read(activeTourProvider.notifier).state = true;
                        },
                        icon: const Icon(Icons.explore_outlined, size: 18),
                        label: const Text('12-Step Tour'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    children: [
                      for (final item in kEvaluatorGuides.values)
                        _EvaluatorMapTile(
                          item: item,
                          isTested: tested.contains(item.topic),
                          onTap: () {
                            Navigator.pop(ctx);
                            if (item.tabIndex != null) {
                              onJumpToTab(item.tabIndex!);
                              showEvaluatorGuideSheet(context, ref, item);
                            } else {
                              showEvaluatorGuideSheet(
                                context,
                                ref,
                                item,
                                showOpenFeatureButton: true,
                              );
                            }
                          },
                          onDirectOpen: _screenForTopic(item.topic) == null
                              ? null
                              : () {
                                  Navigator.pop(ctx);
                                  ref
                                      .read(testedEvaluatorTopicsProvider.notifier)
                                      .markTested(item.topic);
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => _screenForTopic(item.topic)!,
                                    ),
                                  );
                                },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _EvaluatorMapTile extends StatelessWidget {
  const _EvaluatorMapTile({
    required this.item,
    required this.isTested,
    required this.onTap,
    this.onDirectOpen,
  });

  final EvaluatorGuideItem item;
  final bool isTested;
  final VoidCallback onTap;
  final VoidCallback? onDirectOpen;

  @override
  Widget build(BuildContext context) {
    final color = isTested ? const Color(0xFF00D68F) : const Color(0xFFF59E0B);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 2),
      leading: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.16),
          border: Border.all(color: color, width: 1.4),
        ),
        child: Center(
          child: isTested
              ? Icon(Icons.check_rounded, size: 16, color: color)
              : Text(
                  'i',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    color: color,
                  ),
                ),
        ),
      ),
      title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(item.rubricTag, style: Theme.of(context).textTheme.bodySmall),
      trailing: onDirectOpen != null
          ? TextButton(
              onPressed: onDirectOpen,
              child: const Text('Open →'),
            )
          : const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

class _SheetSection extends StatelessWidget {
  const _SheetSection({required this.label, required this.body});

  final String label;
  final String body;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
          const SizedBox(height: 4),
          Text(body, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
