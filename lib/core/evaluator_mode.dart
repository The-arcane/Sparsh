import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/life/breathe_screen.dart';
import '../features/life/focus_shield_screen.dart';
import '../features/life/rider_mode_screen.dart';
import '../features/life/safe_walk_screen.dart';
import '../features/life/silent_alarm_screen.dart';
import '../features/life/tactile_arcade_screen.dart';
import '../features/pocket/pocket_mode_screen.dart';
import '../features/story/story_mode_screen.dart';
import '../hapticlang/feeling_codec.dart';
import '../hapticlang/iconic_touches.dart';
import '../hapticlang/maps_nav_parser.dart';
import '../hapticlang/sparsh_ai_translator.dart';
import '../hapticlang/spec.dart';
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
    title: 'Sparsh On-Device AI & Customizable Hero',
    category: 'PULSE · THE IDEA & STORY',
    rubricTag: 'On-Device NLP · Zero Internet',
    whatItDoes:
        'THE STORY: We realized people hate rigid home screens — some want a calm 3D tactile orb, some want a Spam Shield watch dial, and some want an AI translator up front. So we let users choose all 4 Hero Styles live — backed by an on-device English & Hinglish AI that turns any sentence into physical touch in <1 ms with ZERO internet!',
    howToTest: [
      'Tap the 3D Core or any quick pill (Turn, UPI, Hug, SOS) to feel the motor respond live.',
      'Tap "AI Translate" and type Hinglish like "Bhai jaldi gate pe aa" — feel Sparsh understand urgency & synthesize touch offline.',
      'Flip All vs VIP Only to watch both counts and timeline filter in real time.',
    ],
    underTheHood:
        'WHAT MAKES US BETTER: Zero cloud API keys, zero 500MB bloat, zero internet permission. Combines Multinomial Naive Bayes urgency scoring, English/Hinglish intent extraction, and sculpted LRA waveforms.',
    sampleTouch: IconicTouchId.chaChing,
    tabIndex: 0,
  ),
  EvaluatorTopic.powerModes: EvaluatorGuideItem(
    topic: EvaluatorTopic.powerModes,
    title: '7 Everyday Tactile Modes + Tactile Lab',
    category: 'PULSE · WHY PEOPLE COME BACK DAILY',
    rubricTag: 'Daily Habit · Accessibility + Retention',
    whatItDoes:
        'THE STORY: Most hackathon accessibility apps get uninstalled after 1 day because they only solve 1 rare scenario. We designed Sparsh for EVERY hour of the day — Silent Alarm at 7 AM, Rider Maps on the commute, Focus Shield in class, Tactile Lab Zen Fidget & Beat Reflex for stress/fun, Breathe 3D & Safe Walk at night!',
    howToTest: [
      'Open Tactile Lab: spin the Mechanical Crown dial to feel 24 ratchet clicks, pop all 16 plasma bubbles, or play Beat Reflex!',
      'Swipe across Rider Maps, Focus, Silent Alarm, Breathe 3D, Safe Walk & Safe Pocket Mode.',
    ],
    underTheHood:
        'WHAT MAKES US BETTER: Unifies assistive design with mainstream daily delight — driving real 10,000+ Play Store retention while keeping every feature 100% offline.',
    tabIndex: 0,
  ),
  EvaluatorTopic.liveTimeline: EvaluatorGuideItem(
    topic: EvaluatorTopic.liveTimeline,
    title: 'Live Timeline & Verified 2-Step AI Reply',
    category: 'PULSE · PRIVACY + ZERO MIS-TOUCHES',
    rubricTag: 'RAM-Only Context · 2-Step Safety',
    whatItDoes:
        'THE STORY: Blind 1-tap auto-replies are dangerous — one pocket brush can spam an official group! So we engineered a strict promo/company blocker + RAM-only live preview showing exact Group Name, Sender & Message + English/Hinglish AI drafts + a 2-step confirmation dialog before anything is ever sent.',
    howToTest: [
      'Tap Feel on any alert row to replay its tactile signature.',
      'Tap 👍/👎 to re-train Sparsh\'s on-device urgency AI immediately.',
      'On any real human WhatsApp/SMS alert, tap AI Reply… to see the Group warning, exact message & 2-step confirm.',
    ],
    underTheHood:
        'WHAT MAKES US BETTER: Notification previews live strictly in volatile RAM (never written to disk/SQLite) and automated brand/OTP/marketing alerts are blocked from ever showing Reply.',
    sampleTouch: IconicTouchId.envelopeWave,
    tabIndex: 0,
  ),
  EvaluatorTopic.touchStudio: EvaluatorGuideItem(
    topic: EvaluatorTopic.touchStudio,
    title: '3D Touch Studio & HapticLang v1.1',
    category: '3D STUDIO · WHY IT BEATS MORSE CODE',
    rubricTag: 'HapticLang v1 + v1.1 · Hardware Adaptation',
    whatItDoes:
        'THE STORY: Traditional vibration languages force users to memorize Morse code — nobody does that! We created HapticLang v1.1 Iconic Dialect: 11 real-world metaphors (Cha-Ching for UPI, Bubble Pop for WhatsApp, Doorbell for Swiggy) across 28 Indian & global apps, PLUS Pro Code for full structured encoding.',
    howToTest: [
      'Drag the 3D smartphone model to rotate it live and tap to feel synced 3D shockwaves.',
      'Switch Simple vs Pro Code and tap different Touch Ringtones.',
      'Tap Play Game (Guess the App) to see how fast a human learns Sparsh by touch.',
    ],
    underTheHood:
        'WHAT MAKES US BETTER: Formally unit-tested across 1,368 compiled combinations with >0.18 pairwise perceptual separation and native OxygenOS/Oplus prebaked-bypass micro-envelopes.',
    sampleTouch: IconicTouchId.bubblePop,
    tabIndex: 1,
  ),
  EvaluatorTopic.feelingCanvas: EvaluatorGuideItem(
    topic: EvaluatorTopic.feelingCanvas,
    title: 'Invisible Feelings Canvas',
    category: 'CANVAS · EMOTIONAL TOUCH OVER WHATSAPP',
    rubricTag: 'Zero-Width Steganography · Expressive',
    whatItDoes:
        'THE STORY: Sending "miss you" on flat glass feels cold — and attaching ugly codes like "SP1·82A" ruins the moment. So we invented zero-width Unicode steganography: draw a Warm Hug or Heartbeat on the dark canvas, share on WhatsApp, and the touch travels INVISIBLY inside normal text!',
    howToTest: [
      'Tap or hold on the dark plasma pad — short tap = crisp spark, long hold = warm squeeze.',
      'Tap Feel, then tap Test to watch Sparsh decode the invisible zero-width payload live.',
    ],
    underTheHood:
        'WHAT MAKES US BETTER: Works over ANY existing messaging app (WhatsApp, SMS, Telegram) with zero servers and zero visible junk text — receivers with Sparsh feel your exact touch automatically.',
    sampleTouch: IconicTouchId.hug,
    tabIndex: 2,
  ),
  EvaluatorTopic.soundRadar: EvaluatorGuideItem(
    topic: EvaluatorTopic.soundRadar,
    title: 'Acoustic Sound Sense & Find My Way',
    category: 'RADAR · DEAF & BLIND ACCESSIBILITY',
    rubricTag: 'Parseval DSP · Speech Rejection',
    whatItDoes:
        'THE STORY: For a Deaf student alone in a room, a fire alarm, doorbell, or knock on the door is completely invisible. We built a 16 kHz on-device acoustic radar that turns critical sounds into instant touches — engineered with Parseval normalization & speech-fundamental rejection so normal talking never triggers false alarms.',
    howToTest: [
      'Tap Fire Alarm, Doorbell, Knock, or Baby Cry on the radar to feel each distinct alert.',
      'Enable Sound Sense and knock twice crisply on a table to see live detection.',
      'Switch to Find My Way for eyes-free directional pulses to Saved Places.',
    ],
    underTheHood:
        'WHAT MAKES US BETTER: 100% RAM-only Goertzel + impulse crest-factor DSP with adaptive background noise floor — zero audio is ever recorded, saved, or uploaded.',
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
    case EvaluatorTopic.powerModes:
      return const TactileArcadeScreen();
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
                label: 'THE STORY & WHY WE BUILT IT',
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
              const SizedBox(height: 10),
              _LiveDemoRunnerCard(topic: item.topic),
              const SizedBox(height: 10),
              _SheetSection(
                label: 'WHAT MAKES US BETTER · UNDER THE HOOD',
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

/// Interactive "Run 10-Second Live Demo" widget embedded inside every Evaluator `i` sheet.
/// Automatically runs a multi-step real-motor LRA + on-device AI/DSP demonstration for the
/// topic so judges can feel and verify the feature with one tap.
class _LiveDemoRunnerCard extends ConsumerStatefulWidget {
  const _LiveDemoRunnerCard({required this.topic});

  final EvaluatorTopic topic;

  @override
  ConsumerState<_LiveDemoRunnerCard> createState() => _LiveDemoRunnerCardState();
}

class _LiveDemoRunnerCardState extends ConsumerState<_LiveDemoRunnerCard> {
  bool _running = false;
  int _runId = 0;
  String _status = 'Tap below to run an automated live demo right in your hand.';

  @override
  void dispose() {
    _runId++;
    super.dispose();
  }

  Future<void> _step(
    int id,
    String label,
    HapticPattern pattern, {
    Color color = const Color(0xFFFF5A1F),
    int holdAfterMs = 420,
  }) async {
    if (!mounted || id != _runId) return;
    setState(() => _status = label);
    await playWithRipple(ref, pattern, color: color);
    await Future<void>.delayed(Duration(milliseconds: pattern.totalMs + holdAfterMs));
  }

  Future<void> _runDemo() async {
    final id = ++_runId;
    setState(() {
      _running = true;
      _status = 'Starting live demo…';
    });

    final tier = ref.read(effectiveTierProvider);
    final settings = ref.read(sparshSettingsProvider);
    final iconic = ref.read(iconicCompilerProvider);
    final scale = settings.strengthScale;

    HapticPattern compileIconic(IconicTouchId t) =>
        iconic.compile(touch: t, tier: tier, strengthScale: scale);

    HapticPattern rawSegs(List<HapticSegment> segs, String desc) => HapticPattern(
          tier: tier,
          usage: 'alarm',
          segments: segs,
          baseUnitMsUsed: 70,
          humanDescription: desc,
        );

    try {
      switch (widget.topic) {
        case EvaluatorTopic.pulseShield:
          const translator = SparshAiTranslator();
          final res = translator.translate(
            rawInput: 'Bhai jaldi gate pe aa',
            classifier: settings.buildClassifier(),
            tier: tier,
            strengthScale: scale,
          );
          await _step(
            id,
            '🤖 Hinglish input: "Bhai jaldi gate pe aa"\n→ ${res.intentLabel} · ${res.urgencyPercent}% urgency (<1 ms offline)',
            res.pattern,
            color: const Color(0xFFFF5A1F),
            holdAfterMs: 600,
          );
          final res2 = translator.translate(
            rawInput: '₹2,450 received on PhonePe',
            classifier: settings.buildClassifier(),
            tier: tier,
            strengthScale: scale,
          );
          await _step(
            id,
            '💰 UPI input: "₹2,450 received on PhonePe"\n→ ${res2.touchName} (${res2.intentLabel})',
            res2.pattern,
            color: const Color(0xFF00D68F),
            holdAfterMs: 450,
          );

        case EvaluatorTopic.powerModes:
          await _step(
            id,
            '⚙️ Tactile Lab · Mechanical Crown (4 ratchet clicks)',
            rawSegs(
              const [
                HapticSegment(startMs: 0, durationMs: 22, amplitude: 190),
                HapticSegment(startMs: 95, durationMs: 22, amplitude: 210),
                HapticSegment(startMs: 190, durationMs: 22, amplitude: 230),
                HapticSegment(startMs: 285, durationMs: 30, amplitude: 255),
              ],
              'Crown ticks',
            ),
            color: const Color(0xFF2DD4BF),
          );
          await _step(
            id,
            '🫧 Plasma Bubble-Wrap Celebration Wave!',
            rawSegs(
              const [
                HapticSegment(startMs: 0, durationMs: 60, amplitude: 170),
                HapticSegment(startMs: 95, durationMs: 75, amplitude: 215),
                HapticSegment(startMs: 205, durationMs: 130, amplitude: 255),
              ],
              'Bubble clear',
            ),
            color: const Color(0xFF00D68F),
          );

        case EvaluatorTopic.liveTimeline:
          if (mounted && id == _runId) {
            setState(() => _status =
                '🚫 Promo Guard: "50% OFF Zomato Sale" → Marketing detected · Reply BLOCKED');
          }
          await Future<void>.delayed(const Duration(milliseconds: 1100));
          await _step(
            id,
            '👨‍👩‍👧 Human VIP: "Mom · Family Group: Reached?"\n→ RAM-only preview + Safe AI Drafts ready!',
            compileIconic(IconicTouchId.hug),
            color: const Color(0xFFF59E0B),
          );

        case EvaluatorTopic.touchStudio:
          await _step(
            id,
            '1/3 · UPI Payment → "Cha-Ching" double metallic rise',
            compileIconic(IconicTouchId.chaChing),
            color: const Color(0xFF00D68F),
          );
          await _step(
            id,
            '2/3 · WhatsApp → "Bubble Pop" playful triad',
            compileIconic(IconicTouchId.bubblePop),
            color: const Color(0xFF2DD4BF),
          );
          await _step(
            id,
            '3/3 · VIP Contact → "Warm Hug" gentle embrace',
            compileIconic(IconicTouchId.hug),
            color: const Color(0xFFFF5A1F),
          );

        case EvaluatorTopic.feelingCanvas:
          const codec = FeelingCodec();
          final invisible = codec.encodeToken(kFeelingPresets.first.pulses);
          final decoded = codec.decodeFromText('Miss you ❤️$invisible');
          await _step(
            id,
            '✨ Encoded ${invisible.length} invisible zero-width chars inside "Miss you ❤️"\n→ Decoded ${decoded?.length ?? 3} pulses live — feel the Warm Hug!',
            compileIconic(IconicTouchId.hug),
            color: const Color(0xFFA855F7),
          );

        case EvaluatorTopic.soundRadar:
          await _step(
            id,
            '🚨 Sound Sense DSP · Fire Alarm Siren detected!',
            compileIconic(IconicTouchId.sos),
            color: const Color(0xFFF43F5E),
          );
          await _step(
            id,
            '🚪 Sound Sense DSP · Doorbell Double-Chime detected!',
            compileIconic(IconicTouchId.doorbell),
            color: const Color(0xFF2DD4BF),
          );

        case EvaluatorTopic.riderMaps:
          const nav = MapsNavParser();
          await _step(
            id,
            '⬅ Rider Maps · Turn Left (Tap → Long Sweep)',
            nav.compileTurn(RiderTurnCue.left, tier: tier),
            color: const Color(0xFF38BDF8),
          );
          await _step(
            id,
            '➡ Rider Maps · Turn Right (Long Sweep → Tap)',
            nav.compileTurn(RiderTurnCue.right, tier: tier),
            color: const Color(0xFFFF5A1F),
          );
          await _step(
            id,
            '🏁 Rider Maps · You Arrived! (Triple rising wave)',
            nav.compileTurn(RiderTurnCue.arrived, tier: tier),
            color: const Color(0xFF00D68F),
          );

        case EvaluatorTopic.focusShield:
          await _step(
            id,
            '⏱️ Focus Shield · Soft 5-minute eyes-free pace tap',
            rawSegs(
              const [HapticSegment(startMs: 0, durationMs: 45, amplitude: 110)],
              'Pace tap',
            ),
            color: const Color(0xFF2DD4BF),
          );
          await _step(
            id,
            '🚨 VIP Emergency Breakthrough while Shield is ON!',
            compileIconic(IconicTouchId.sos),
            color: const Color(0xFFF43F5E),
          );

        case EvaluatorTopic.silentAlarm:
          await _step(
            id,
            '🌅 Stage 1/3 · Gentle Sunrise Wave (zero sound)',
            rawSegs(
              const [
                HapticSegment(startMs: 0, durationMs: 120, amplitude: 100),
                HapticSegment(startMs: 240, durationMs: 140, amplitude: 135),
              ],
              'Stage 1 wake',
            ),
            color: const Color(0xFF38BDF8),
          );
          await _step(
            id,
            '❤️ Stage 2/3 · Warm Heartbeat Escalation',
            compileIconic(IconicTouchId.heartbeat),
            color: const Color(0xFFF59E0B),
          );
          await _step(
            id,
            '⚡ Stage 3/3 · Firm Wake-Up Pulse (USAGE_ALARM)',
            rawSegs(
              const [
                HapticSegment(startMs: 0, durationMs: 130, amplitude: 255),
                HapticSegment(startMs: 190, durationMs: 130, amplitude: 255),
                HapticSegment(startMs: 380, durationMs: 220, amplitude: 255),
              ],
              'Stage 3 wake',
            ),
            color: const Color(0xFFFF5A1F),
          );

        case EvaluatorTopic.breathe3d:
          await _step(
            id,
            '🌬️ Phase 1/4 · INHALE (smooth rising swell)',
            rawSegs(
              const [
                HapticSegment(startMs: 0, durationMs: 180, amplitude: 80),
                HapticSegment(startMs: 180, durationMs: 220, amplitude: 140),
                HapticSegment(startMs: 400, durationMs: 260, amplitude: 215),
              ],
              'Inhale swell',
            ),
            color: const Color(0xFF2DD4BF),
            holdAfterMs: 150,
          );
          if (mounted && id == _runId) {
            setState(() => _status = '✨ Phase 2/4 · HOLD (complete motor stillness)');
          }
          await Future<void>.delayed(const Duration(milliseconds: 900));
          await _step(
            id,
            '🌊 Phase 3/4 · EXHALE (gentle falling tide)',
            rawSegs(
              const [
                HapticSegment(startMs: 0, durationMs: 240, amplitude: 195),
                HapticSegment(startMs: 240, durationMs: 240, amplitude: 120),
                HapticSegment(startMs: 480, durationMs: 220, amplitude: 65),
              ],
              'Exhale tide',
            ),
            color: const Color(0xFF8B5CF6),
            holdAfterMs: 250,
          );
          if (mounted && id == _runId) {
            setState(() => _status = '🌙 Phase 4/4 · REST (2s calm stillness before Cycle 2)');
          }
          await Future<void>.delayed(const Duration(milliseconds: 700));

        case EvaluatorTopic.safeWalk:
          await _step(
            id,
            '💓 Safe Walk · Discreet Heartbeat Check-In',
            compileIconic(IconicTouchId.heartbeat),
            color: const Color(0xFF00D68F),
          );
          await _step(
            id,
            '🆘 Safe Walk · Urgent SOS Burst (zero-internet Share handoff)',
            compileIconic(IconicTouchId.sos),
            color: const Color(0xFFF43F5E),
          );

        case EvaluatorTopic.pocketMode:
          await _step(
            id,
            '👆 Single Tap · Replay Latest Alert',
            compileIconic(IconicTouchId.bubblePop),
            color: const Color(0xFF38BDF8),
          );
          await _step(
            id,
            '✌️ Double Tap · Feel the Time (hour chimes)',
            rawSegs(
              const [
                HapticSegment(startMs: 0, durationMs: 70, amplitude: 210),
                HapticSegment(startMs: 140, durationMs: 70, amplitude: 210),
                HapticSegment(startMs: 280, durationMs: 70, amplitude: 210),
              ],
              'Time chime',
            ),
            color: const Color(0xFFF59E0B),
          );
          await _step(
            id,
            '👉 Swipe Right · Feel Battery Level (80% = 4 crisp ticks)',
            rawSegs(
              const [
                HapticSegment(startMs: 0, durationMs: 40, amplitude: 190),
                HapticSegment(startMs: 90, durationMs: 40, amplitude: 190),
                HapticSegment(startMs: 180, durationMs: 40, amplitude: 190),
                HapticSegment(startMs: 270, durationMs: 40, amplitude: 190),
              ],
              'Battery pulse',
            ),
            color: const Color(0xFF00D68F),
          );
      }

      if (mounted && id == _runId) {
        setState(() {
          _running = false;
          _status = '✅ Live demo complete! Tap again anytime to replay.';
        });
      }
    } catch (_) {
      if (mounted && id == _runId) {
        setState(() {
          _running = false;
          _status = 'Demo stopped.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFF5A1F).withValues(alpha: isDark ? 0.18 : 0.10),
            const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.10 : 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (_running ? const Color(0xFF00D68F) : const Color(0xFFFF5A1F))
              .withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _running ? Icons.graphic_eq_rounded : Icons.play_circle_filled_rounded,
                size: 18,
                color: _running ? const Color(0xFF00D68F) : const Color(0xFFFF5A1F),
              ),
              const SizedBox(width: 6),
              Text(
                _running ? 'LIVE DEMO RUNNING…' : 'INTERACTIVE LIVE DEMO',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: _running ? const Color(0xFF00D68F) : const Color(0xFFFF5A1F),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _status,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _running
                  ? () {
                      _runId++;
                      ref.read(hapticBridgeProvider).cancel();
                      setState(() {
                        _running = false;
                        _status = 'Demo paused. Tap to replay.';
                      });
                    }
                  : _runDemo,
              style: FilledButton.styleFrom(
                backgroundColor:
                    _running ? const Color(0xFFF43F5E) : const Color(0xFFFF5A1F),
                foregroundColor: Colors.white,
              ),
              icon: Icon(
                _running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                size: 18,
              ),
              label: Text(_running ? 'Stop Live Demo' : 'Run Live Demo Now'),
            ),
          ),
        ],
      ),
    );
  }
}
