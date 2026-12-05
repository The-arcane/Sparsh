import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

class EvaluatorGuideItem {
  const EvaluatorGuideItem({
    required this.topic,
    required this.title,
    required this.category,
    required this.whatItDoes,
    required this.howToTest,
    required this.underTheHood,
    this.sampleTouch,
    this.tabIndex,
  });

  final EvaluatorTopic topic;
  final String title;
  final String category;
  final String whatItDoes;
  final List<String> howToTest;
  final String underTheHood;
  final IconicTouchId? sampleTouch;
  final int? tabIndex;
}

const Map<EvaluatorTopic, EvaluatorGuideItem> kEvaluatorGuides = {
  EvaluatorTopic.pulseShield: EvaluatorGuideItem(
    topic: EvaluatorTopic.pulseShield,
    title: 'Attention Shield & Smart Filter',
    category: 'PULSE · DAILY VALUE',
    whatItDoes:
        'Protects your attention by silently blocking promotional/coupon spam while letting VIPs, OTPs, and emergencies break through with distinct tactile signatures.',
    howToTest: [
      'Toggle Smart Filter / VIP Only on the top dial.',
      'Send a test message or wait for any incoming notification — spam is muted & counted automatically.',
      'Type "mute instagram" or "add Mom to VIP" in the Tell Sparsh bar below.',
    ],
    underTheHood:
        'Runs a zero-isolate Kotlin NotificationListenerService with an on-device Multinomial Naive Bayes urgency classifier + per-app rules. Zero internet permission.',
    sampleTouch: IconicTouchId.chaChing,
    tabIndex: 0,
  ),
  EvaluatorTopic.powerModes: EvaluatorGuideItem(
    topic: EvaluatorTopic.powerModes,
    title: '6 Everyday Tactile Modes',
    category: 'PULSE · REAL-LIFE USE CASES',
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
    whatItDoes:
        'Assigns 11 perceptually distinct Touch Ringtones across 28 popular Indian & global apps (WhatsApp, PhonePe, Swiggy, Gmail, Instagram…) so every app feels unmistakably different in your pocket.',
    howToTest: [
      'Drag the 3D phone model to rotate it in real time.',
      'Swipe up the studio drawer and tap different Touch Ringtones to feel the sculpted waveforms.',
      'Tap Guess the App to test blind tactile recognition.',
    ],
    underTheHood:
        'Uses HapticLang v1.1 Iconic Dialect with >0.18 pairwise perceptual distance and automatic micro-envelope sculpting to bypass OEM prebaked interceptors.',
    sampleTouch: IconicTouchId.bubblePop,
    tabIndex: 1,
  ),
  EvaluatorTopic.feelingCanvas: EvaluatorGuideItem(
    topic: EvaluatorTopic.feelingCanvas,
    title: 'Invisible Feelings Canvas',
    category: 'CANVAS · EXPRESSIVE TOUCH',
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
    title: 'Pocket Mode (Eyes-Free Gestures)',
    category: 'LIFE MODE · HANDS-FREE CONTROL',
    whatItDoes:
        'Full-screen AMOLED black gesture pad: tap to replay your latest alert, double-tap to reply "OK", swipe right for "On my way", or long-press for "Busy".',
    howToTest: [
      'Tap once to feel the latest alert rhythm.',
      'Try double-tap, swipe right, swipe up, and long-press to feel each distinct confirmation pulse.',
    ],
    underTheHood:
        'Maps pocket-safe multi-touch gestures directly to Android RemoteInput replies with tactile confirmation.',
    sampleTouch: IconicTouchId.arrow,
  ),
};

/// Compact glowing `i` info button that renders ONLY when Evaluator Mode is ON.
/// Zero visual footprint in normal consumer mode or when `kEnableEvaluatorModeOption == false`.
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

    return Tooltip(
      message: 'Evaluator Guide: ${item.title}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => showEvaluatorGuideSheet(context, ref, item),
          child: Container(
            width: compact ? 26 : 30,
            height: compact ? 26 : 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
              border: Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.85),
                width: 1.4,
              ),
            ),
            child: Center(
              child: Text(
                'i',
                style: TextStyle(
                  fontSize: compact ? 13 : 14.5,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  color: const Color(0xFFF59E0B),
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
  EvaluatorGuideItem item,
) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final textTheme = Theme.of(context).textTheme;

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
                        letterSpacing: 1.1,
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
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Got It'),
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

/// Quick-jump map opened when a judge taps the `EVAL` pill in the top AppBar.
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
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.9,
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
                const Text('🧪', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Evaluator Feature Map', style: textTheme.titleLarge),
                      Text(
                        'Tap any feature to inspect & test · orange "i" badges appear across the app',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final s = ref.read(sparshSettingsProvider);
                    await ref
                        .read(sparshSettingsProvider.notifier)
                        .update(s.copyWith(evaluatorMode: false));
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Turn Off'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                children: [
                  for (final item in kEvaluatorGuides.values)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                          border: Border.all(color: const Color(0xFFF59E0B)),
                        ),
                        child: const Center(
                          child: Text(
                            'i',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                        ),
                      ),
                      title: Text(item.title),
                      subtitle: Text(item.category, style: textTheme.bodySmall),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        Navigator.pop(ctx);
                        if (item.tabIndex != null) {
                          onJumpToTab(item.tabIndex!);
                        }
                        showEvaluatorGuideSheet(context, ref, item);
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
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
