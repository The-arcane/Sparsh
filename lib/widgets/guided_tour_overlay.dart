import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../core/tour_anchors.dart';
import '../hapticlang/iconic_touches.dart';

class _MagicStep {
  const _MagicStep({
    required this.tabIndex,
    required this.anchor,
    required this.fallbackFractions,
    required this.badge,
    required this.emoji,
    required this.title,
    required this.body,
    required this.tip,
    required this.accent,
    this.sampleTouch,
    this.sampleLabel,
    this.isNavTransition = false,
  });

  final int tabIndex;
  final GlobalKey anchor;
  final Rect fallbackFractions;
  final String badge;
  final String emoji;
  final String title;
  final String body;
  final String tip;
  final Color accent;
  final IconicTouchId? sampleTouch;
  final String? sampleLabel;
  final bool isNavTransition;
}

final List<_MagicStep> _kMagicSteps = [
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.pulseDial,
    fallbackFractions: const Rect.fromLTRB(0.18, 0.16, 0.82, 0.43),
    badge: 'PULSE · ON-DEVICE AI',
    emoji: '✨',
    title: 'Sparsh AI: Sentence → Touch',
    body:
        'Type or tap ANY English or Hinglish sentence ("Bhai gate pe aa", "Turn left 50m", "₹2,450 UPI") — Sparsh AI extracts intent, emotion & urgency and synthesizes a live vibration!',
    tip: 'Tap "Share Touch" to send that AI-crafted touch invisibly over WhatsApp.',
    accent: const Color(0xFFFF5A1F),
    sampleTouch: IconicTouchId.chaChing,
    sampleLabel: 'Feel AI Touch',
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.pulseFilter,
    fallbackFractions: const Rect.fromLTRB(0.05, 0.45, 0.95, 0.54),
    badge: 'PULSE · ONE-TAP FILTER',
    emoji: '🎯',
    title: 'All Alerts vs VIP Only',
    body:
        'Toggle between All alerts and VIP Only — instantly filters the live timeline below AND silences non-VIP apps during lectures, meetings, or sleep.',
    tip: 'One tap switches the native filter instantly — zero internet needed.',
    accent: const Color(0xFF00D68F),
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.modeRider,
    fallbackFractions: const Rect.fromLTRB(0.04, 0.58, 0.34, 0.70),
    badge: 'DAILY MODE 1 · RIDER MAPS',
    emoji: '🏍️',
    title: 'Rider Maps (Turns by Touch)',
    body:
        'Start Google Maps navigation and keep your phone in your pocket — Sparsh translates Left, Right, U-Turn, and Arrived into distinct pocket vibrations.',
    tip: 'Never take your eyes off the road to check a map again.',
    accent: const Color(0xFF00D68F),
    sampleTouch: IconicTouchId.arrow,
    sampleLabel: 'Feel Turn Cue',
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.modeFocus,
    fallbackFractions: const Rect.fromLTRB(0.32, 0.58, 0.62, 0.70),
    badge: 'DAILY MODE 2 · FOCUS SHIELD',
    emoji: '⏱️',
    title: 'Focus Shield (Face-Down Study)',
    body:
        'Put your phone face-down for 15–60 min. Sparsh silences noisy apps, lets VIPs break through, and gives a gentle 5-minute pace tap so you never check the clock.',
    tip: 'Restores your previous quiet setting automatically when finished.',
    accent: const Color(0xFF8B5CF6),
    sampleTouch: IconicTouchId.envelopeWave,
    sampleLabel: 'Feel Pace Tap',
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.modeAlarm,
    fallbackFractions: const Rect.fromLTRB(0.60, 0.58, 0.90, 0.70),
    badge: 'DAILY MODE 3 · SILENT ALARM',
    emoji: '⏰',
    title: 'Silent Tactile Wake-Up Alarm',
    body:
        'Wakes ONLY you via a 3-stage Sunrise Vibration Ramp (Gentle Wave → Heartbeat → Firm Wake) with zero sound — never wakes hostel roommates or family!',
    tip: 'Built especially for hostels, shared rooms, and Deaf/Hard-of-Hearing users.',
    accent: const Color(0xFFFF5A1F),
    sampleTouch: IconicTouchId.heartbeat,
    sampleLabel: 'Feel Sunrise Heartbeat',
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.modeBreathe,
    fallbackFractions: const Rect.fromLTRB(0.35, 0.58, 0.68, 0.70),
    badge: 'DAILY MODE 4 · BREATHE 3D',
    emoji: '🧘',
    title: 'Breathe by Touch (4-Phase Calm)',
    body:
        'Close your eyes and hold your phone: feel a rising swell on Inhale, stillness on Hold, falling tide on Exhale, and a clean 2s Rest before the next breath.',
    tip: 'Zero screen needed once started — great for exam stress or falling asleep.',
    accent: const Color(0xFF00C2FF),
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.modeSafeWalk,
    fallbackFractions: const Rect.fromLTRB(0.60, 0.58, 0.94, 0.70),
    badge: 'DAILY MODES 5 & 6 · SAFE WALK + POCKET',
    emoji: '🆘',
    title: 'Safe Walk & Blind Pocket Mode',
    body:
        'Safe Walk gives discreet heartbeat check-ins & 1-tap GPS SOS. Swipe one more right for Pocket Mode — full AMOLED black gestures to reply without looking.',
    tip: 'Double-tap = "OK 👍", Swipe right = "On my way 🚶", Long-press = "Busy".',
    accent: const Color(0xFFFF2E54),
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.pulseTimeline,
    fallbackFractions: const Rect.fromLTRB(0.05, 0.66, 0.95, 0.80),
    badge: 'PULSE · LIVE TIMELINE & REPLIES',
    emoji: '💬',
    title: 'Live Alert Timeline & Smart Replies',
    body:
        'Every incoming notification appears here with 1-tap Feel replay, 👍/👎 buttons to train Sparsh\'s on-device AI, and 1-tap WhatsApp/SMS replies.',
    tip: 'Notice we scrolled right down to it — your message text stays in RAM only!',
    accent: const Color(0xFFFF5A1F),
    sampleTouch: IconicTouchId.envelopeWave,
    sampleLabel: 'Feel Message Wave',
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.pulseTellBar,
    fallbackFractions: const Rect.fromLTRB(0.05, 0.74, 0.95, 0.88),
    badge: 'PULSE · OFFLINE RULE ENGINE',
    emoji: '🧠',
    title: 'Tell Sparsh Anything (Offline AI)',
    body:
        'Type natural rules like "Ignore Swiggy offers", "Add Mom to VIP", or "Quiet from 11pm to 7am" — Sparsh parses and applies them 100% offline!',
    tip: 'Try tapping any quick suggestion chip right below this input bar.',
    accent: const Color(0xFF8B5CF6),
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.navStudio,
    fallbackFractions: const Rect.fromLTRB(0.26, 0.90, 0.50, 0.98),
    badge: 'NEXT TAB · 3D STUDIO',
    emoji: '👉',
    title: 'Let\'s Jump into 3D Studio!',
    body:
        'Next we\'ll open the 3D Studio tab down here — where you give every app its own distinct Touch Ringtone so WhatsApp, PhonePe & Swiggy never feel the same.',
    tip: 'Tap Next to glide smoothly into 3D Studio.',
    accent: const Color(0xFF2DD4BF),
    isNavTransition: true,
  ),
  _MagicStep(
    tabIndex: 1,
    anchor: TourAnchors.studioPhone,
    fallbackFractions: const Rect.fromLTRB(0.14, 0.14, 0.86, 0.48),
    badge: '3D STUDIO · SPATIAL STAGE & RINGTONES',
    emoji: '📱',
    title: '3D Phone Stage + 28 App Ringtones',
    body:
        'Drag this 3D phone to rotate it live and tap to feel vibrations. Swipe up the drawer below to pick from 11 distinct Touch Ringtones or play "Guess the App"!',
    tip: 'Every waveform is sculpted for your exact motor so no two apps feel alike.',
    accent: const Color(0xFF2DD4BF),
    sampleTouch: IconicTouchId.bubblePop,
    sampleLabel: 'Feel Bubble Pop',
  ),
  _MagicStep(
    tabIndex: 1,
    anchor: TourAnchors.navCanvas,
    fallbackFractions: const Rect.fromLTRB(0.50, 0.90, 0.74, 0.98),
    badge: 'NEXT TAB · TOUCH CANVAS',
    emoji: '👉',
    title: 'Next: Invisible Feelings Canvas!',
    body:
        'Let\'s head over to Canvas — where you draw custom heartbeats & warm hugs with your finger and send them invisibly inside normal WhatsApp/SMS text.',
    tip: 'Tap Next to open Canvas.',
    accent: const Color(0xFFFF4D6D),
    isNavTransition: true,
  ),
  _MagicStep(
    tabIndex: 2,
    anchor: TourAnchors.canvasPad,
    fallbackFractions: const Rect.fromLTRB(0.05, 0.13, 0.95, 0.58),
    badge: 'CANVAS · EXPRESSIVE TOUCH',
    emoji: '✨',
    title: 'Draw & Share Invisible Feelings',
    body:
        'Tap or trace ripples on this dark plasma pad, pick presets like Warm Hug below, and share on WhatsApp — the touch travels invisibly inside normal text (zero ugly codes!).',
    tip: 'Use "Test Decode" at the bottom to watch Sparsh extract a hidden touch live.',
    accent: const Color(0xFFFF4D6D),
    sampleTouch: IconicTouchId.hug,
    sampleLabel: 'Feel Warm Hug',
  ),
  _MagicStep(
    tabIndex: 2,
    anchor: TourAnchors.navRadar,
    fallbackFractions: const Rect.fromLTRB(0.74, 0.90, 0.96, 0.98),
    badge: 'NEXT TAB · ACOUSTIC RADAR',
    emoji: '👉',
    title: 'Next: Sound Sense & Find My Way!',
    body:
        'Now let\'s visit Radar — Sparsh\'s offline accessibility shield for Fire Alarms, Doorbells, Door Knocks, Baby Cry, plus eyes-free Saved Places navigation.',
    tip: 'Tap Next to open Radar.',
    accent: const Color(0xFF38BDF8),
    isNavTransition: true,
  ),
  _MagicStep(
    tabIndex: 3,
    anchor: TourAnchors.radarCore,
    fallbackFractions: const Rect.fromLTRB(0.10, 0.19, 0.90, 0.60),
    badge: 'RADAR · SOUND SENSE & WAYFINDING',
    emoji: '📡',
    title: 'Offline Sound Radar & Find My Way',
    body:
        'Tap the center to listen locally in RAM (zero audio ever saved!) or tap any of the 4 compass icons to feel Fire Alarm, Doorbell, Knock & Baby Cry. Switch top toggle for Find My Way.',
    tip: 'Built for Deaf & Hard-of-Hearing users and noisy headphones.',
    accent: const Color(0xFF38BDF8),
    sampleTouch: IconicTouchId.sos,
    sampleLabel: 'Feel Emergency Pulse',
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.youAvatar,
    fallbackFractions: const Rect.fromLTRB(0.82, 0.04, 0.98, 0.11),
    badge: 'YOU · PROFILE, PRIVACY & QUICK TILES',
    emoji: '👤',
    title: 'Your Profile, Settings & Quick Tiles',
    body:
        'Tap this top-right You icon anytime to add VIP People (Warm Hug), adjust Soft/Medium/Strong strength, toggle Dark/Light mode, view Privacy Proof, or replay this walkthrough!',
    tip: 'Pull down Android Quick Settings for 4 bonus tiles: Feel Time, Battery, Quiet & Pocket.',
    accent: const Color(0xFFF59E0B),
  ),
];

/// 16-Step Pixel-Locked Auto-Scroll 3D Magic Spotlight Walkthrough.
/// Measures real widget bounds via [TourAnchors], smoothly scrolls vertical and
/// horizontal lists before highlighting, previews tab switches on the bottom nav,
/// and animates a 3D-tilted tooltip card with orbiting stardust around the cutout.
class GuidedTourOverlay extends ConsumerStatefulWidget {
  const GuidedTourOverlay({
    super.key,
    required this.onSelectTab,
    required this.onComplete,
  });

  final ValueChanged<int> onSelectTab;
  final VoidCallback onComplete;

  @override
  ConsumerState<GuidedTourOverlay> createState() => _GuidedTourOverlayState();
}

class _GuidedTourOverlayState extends ConsumerState<GuidedTourOverlay>
    with SingleTickerProviderStateMixin {
  int _stepIndex = 0;
  Rect? _measuredSpot;
  late final AnimationController _magicCtrl;

  _MagicStep get _step => _kMagicSteps[_stepIndex];
  bool get _isLast => _stepIndex == _kMagicSteps.length - 1;

  @override
  void initState() {
    super.initState();
    _magicCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _activateStep(0, tabChanged: true);
    });
  }

  @override
  void dispose() {
    _magicCtrl.dispose();
    super.dispose();
  }

  void _goTo(int next) {
    final clamped = next.clamp(0, _kMagicSteps.length - 1);
    final prevTab = _kMagicSteps[_stepIndex].tabIndex;
    final nextTab = _kMagicSteps[clamped].tabIndex;
    setState(() => _stepIndex = clamped);
    _activateStep(clamped, tabChanged: prevTab != nextTab);
  }

  Future<void> _activateStep(int idx, {required bool tabChanged}) async {
    final step = _kMagicSteps[idx];
    widget.onSelectTab(step.tabIndex);

    // Wait for AnimatedSwitcher cross-fade when switching tabs
    if (tabChanged) {
      await Future<void>.delayed(const Duration(milliseconds: 260));
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    if (!mounted || _stepIndex != idx) return;

    // Auto-scroll smoothly (vertical OR horizontal!) to bring exact widget into view
    final ctx = step.anchor.currentContext;
    if (ctx != null && ctx.mounted) {
      try {
        await Scrollable.ensureVisible(
          ctx,
          alignment: 0.42,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
        );
      } catch (_) {}
    }
    if (!mounted || _stepIndex != idx) return;

    // Measure exact live screen pixels of that widget
    final measured = _measureKey(step.anchor);
    if (mounted && _stepIndex == idx) {
      setState(() => _measuredSpot = measured);
    }
  }

  Rect? _measureKey(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return null;
    final renderObj = ctx.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize) return null;
    final offset = renderObj.localToGlobal(Offset.zero);
    if (!offset.dx.isFinite || !offset.dy.isFinite) return null;
    return (offset & renderObj.size).inflate(7);
  }

  Future<void> _feelSample() async {
    final touch = _step.sampleTouch;
    if (touch == null) return;
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: touch,
          tier: ref.read(effectiveTierProvider),
          strengthScale: ref.read(sparshSettingsProvider).strengthScale,
        );
    await playWithRipple(ref, pat, color: _step.accent);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final size = MediaQuery.of(context).size;
    final safeTop = MediaQuery.of(context).padding.top;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final progress = (_stepIndex + 1) / _kMagicSteps.length;

    final fallback = Rect.fromLTRB(
      _step.fallbackFractions.left * size.width,
      _step.fallbackFractions.top * size.height,
      _step.fallbackFractions.right * size.width,
      _step.fallbackFractions.bottom * size.height,
    );
    final rawTarget = _measuredSpot ?? fallback;
    final targetRect = Rect.fromLTRB(
      rawTarget.left.clamp(6.0, size.width - 40.0),
      rawTarget.top.clamp(safeTop + 2.0, size.height - 40.0),
      rawTarget.right.clamp(46.0, size.width - 6.0),
      rawTarget.bottom.clamp(safeTop + 42.0, size.height - 4.0),
    );

    final popupBelow = targetRect.center.dy < size.height * 0.46;
    final topBarAtBottom = targetRect.top < safeTop + 66;
    final arrowAlignX = ((targetRect.center.dx / size.width) * 2 - 1).clamp(-0.84, 0.84);

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: TweenAnimationBuilder<Rect?>(
          tween: RectTween(end: targetRect),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          builder: (ctx, animatedRect, _) {
            final spot = animatedRect ?? targetRect;

            return Stack(
              children: [
                // 1. Cutout Spotlight + 3D Orbital Magic Sparkle Ring
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _magicCtrl,
                    builder: (_, _) => CustomPaint(
                      painter: _MagicSpotlightPainter(
                        spotlight: spot,
                        accent: _step.accent,
                        phase: _magicCtrl.value,
                        scrimOpacity: isDark ? 0.76 : 0.64,
                      ),
                    ),
                  ),
                ),

                // 2. Floating Step Pill + Skip / End Controls (never collides with top-right spotlight!)
                Positioned(
                  top: topBarAtBottom ? null : safeTop + 8,
                  bottom: topBarAtBottom ? safeBottom + 10 : null,
                  left: 16,
                  right: 16,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF101018).withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: _step.accent.withValues(alpha: 0.8)),
                        ),
                        child: Text(
                          'WALKTHROUGH · ${_stepIndex + 1} / ${_kMagicSteps.length}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            color: _step.accent,
                          ),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: const Color(0xFF101018).withValues(alpha: 0.88),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                            side: BorderSide(color: Colors.white.withValues(alpha: 0.22)),
                          ),
                        ),
                        onPressed: widget.onComplete,
                        child: const Text('Skip'),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'End Walkthrough',
                        style: IconButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: const Color(0xFF101018).withValues(alpha: 0.88),
                        ),
                        onPressed: widget.onComplete,
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ],
                  ),
                ),

                // 3. Dynamically Positioned 3D-Animated Tooltip Card + Bouncing Pointer Arrow
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeOutCubic,
                  left: 14,
                  right: 14,
                  top: popupBelow
                      ? (spot.bottom + 8).clamp(safeTop + 56, size.height * 0.56)
                      : safeTop + (topBarAtBottom ? 12 : 54),
                  bottom: popupBelow
                      ? safeBottom + (topBarAtBottom ? 58 : 14)
                      : (size.height - spot.top + 8).clamp(safeBottom + 14, size.height * 0.56),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment:
                        popupBelow ? MainAxisAlignment.start : MainAxisAlignment.end,
                    children: [
                      if (popupBelow)
                        Align(
                          alignment: Alignment(arrowAlignX, 0),
                          child: AnimatedBuilder(
                            animation: _magicCtrl,
                            builder: (_, _) {
                              final bob = math.sin(_magicCtrl.value * math.pi * 2) * 3.5;
                              return Transform.translate(
                                offset: Offset(0, -bob.abs()),
                                child: _MagicPointerArrow(
                                  pointUp: true,
                                  color: _step.accent,
                                ),
                              );
                            },
                          ),
                        ),
                      Flexible(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (child, anim) {
                              return AnimatedBuilder(
                                animation: anim,
                                builder: (_, c) {
                                  final t = Curves.easeOutBack.transform(anim.value.clamp(0.0, 1.0));
                                  final tilt = (1.0 - t) * (popupBelow ? -0.22 : 0.22);
                                  return Opacity(
                                    opacity: anim.value.clamp(0.0, 1.0),
                                    child: Transform(
                                      alignment: Alignment.center,
                                      transform: Matrix4.identity()
                                        ..setEntry(3, 2, 0.0014)
                                        ..rotateX(tilt)
                                        ..scaleByDouble(
                                          0.93 + 0.07 * t,
                                          0.93 + 0.07 * t,
                                          1.0,
                                          1.0,
                                        ),
                                      child: c,
                                    ),
                                  );
                                },
                                child: child,
                              );
                            },
                            child: Container(
                              key: ValueKey(_stepIndex),
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF13131C) : Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: _step.accent.withValues(alpha: 0.7),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _step.accent.withValues(alpha: 0.30),
                                    blurRadius: 30,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: progress,
                                      minHeight: 3.5,
                                      color: _step.accent,
                                      backgroundColor: _step.accent.withValues(alpha: 0.16),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: _step.accent.withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Center(
                                          child: Text(
                                            _step.emoji,
                                            style: const TextStyle(fontSize: 20),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _step.badge,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 1.2,
                                                color: _step.accent,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(_step.title, style: textTheme.titleMedium),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(_step.body, style: textTheme.bodyMedium),
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _step.accent.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '✨ ${_step.tip}',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: isDark ? Colors.white70 : Colors.black87,
                                      ),
                                    ),
                                  ),
                                  if (_step.sampleTouch != null) ...[
                                    const SizedBox(height: 9),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          foregroundColor: _step.accent,
                                          side: BorderSide(
                                            color: _step.accent.withValues(alpha: 0.6),
                                          ),
                                        ),
                                        onPressed: _feelSample,
                                        icon: const Icon(Icons.vibration_rounded, size: 16),
                                        label: Text(_step.sampleLabel ?? 'Feel Sample Touch'),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      if (_stepIndex > 0)
                                        TextButton.icon(
                                          onPressed: () => _goTo(_stepIndex - 1),
                                          icon: const Icon(Icons.arrow_back_rounded, size: 16),
                                          label: const Text('Back'),
                                        )
                                      else
                                        TextButton(
                                          onPressed: widget.onComplete,
                                          child: const Text('End Tour'),
                                        ),
                                      const Spacer(),
                                      if (!_isLast) ...[
                                        TextButton(
                                          onPressed: widget.onComplete,
                                          child: const Text('End'),
                                        ),
                                        const SizedBox(width: 4),
                                        FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: _step.accent,
                                            foregroundColor: Colors.white,
                                          ),
                                          onPressed: () => _goTo(_stepIndex + 1),
                                          icon: Icon(
                                            _step.isNavTransition
                                                ? Icons.open_in_new_rounded
                                                : Icons.arrow_forward_rounded,
                                            size: 16,
                                          ),
                                          label: Text(_step.isNavTransition ? 'Open Tab' : 'Next'),
                                        ),
                                      ] else
                                        FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: _step.accent,
                                            foregroundColor: Colors.white,
                                          ),
                                          onPressed: widget.onComplete,
                                          icon: const Icon(Icons.check_rounded, size: 17),
                                          label: const Text('End & Start Using'),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (!popupBelow)
                        Align(
                          alignment: Alignment(arrowAlignX, 0),
                          child: AnimatedBuilder(
                            animation: _magicCtrl,
                            builder: (_, _) {
                              final bob = math.sin(_magicCtrl.value * math.pi * 2) * 3.5;
                              return Transform.translate(
                                offset: Offset(0, bob.abs()),
                                child: _MagicPointerArrow(
                                  pointUp: false,
                                  color: _step.accent,
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MagicPointerArrow extends StatelessWidget {
  const _MagicPointerArrow({required this.pointUp, required this.color});

  final bool pointUp;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(26, 14),
      painter: _MagicArrowPainter(pointUp: pointUp, color: color),
    );
  }
}

class _MagicArrowPainter extends CustomPainter {
  const _MagicArrowPainter({required this.pointUp, required this.color});

  final bool pointUp;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (pointUp) {
      path
        ..moveTo(size.width / 2, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
    } else {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height)
        ..close();
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _MagicArrowPainter old) =>
      old.pointUp != pointUp || old.color != color;
}

class _MagicSpotlightPainter extends CustomPainter {
  const _MagicSpotlightPainter({
    required this.spotlight,
    required this.accent,
    required this.phase,
    required this.scrimOpacity,
  });

  final Rect spotlight;
  final Color accent;
  final double phase;
  final double scrimOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final pulse = 0.5 + 0.5 * math.sin(phase * math.pi * 2);
    final full = Path()..addRect(Offset.zero & size);
    final rrect = RRect.fromRectAndRadius(spotlight, const Radius.circular(20));
    final hole = Path()..addRRect(rrect);
    final overlay = Path.combine(PathOperation.difference, full, hole);

    canvas.drawPath(
      overlay,
      Paint()..color = Colors.black.withValues(alpha: scrimOpacity),
    );

    // Outer breathing magic halo
    final glowRect = spotlight.inflate(3 + pulse * 5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(glowRect, const Radius.circular(24)),
      Paint()
        ..color = accent.withValues(alpha: 0.24 + pulse * 0.26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );

    // Crisp luminous border
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = accent.withValues(alpha: 0.95)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    // Orbiting 3D-style stardust magic particles tracing the spotlight perimeter!
    final metrics = hole.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final metric = metrics.first;
      final len = metric.length;
      for (var i = 0; i < 6; i++) {
        final dist = ((phase + i / 6.0) % 1.0) * len;
        final tangent = metric.getTangentForOffset(dist);
        if (tangent != null) {
          final sparkleAlpha = 0.45 + 0.55 * ((i % 2 == 0) ? pulse : (1 - pulse));
          canvas.drawCircle(
            tangent.position,
            3.2,
            Paint()
              ..color = Colors.white.withValues(alpha: sparkleAlpha)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
          );
          canvas.drawCircle(
            tangent.position,
            1.7,
            Paint()..color = accent.withValues(alpha: sparkleAlpha),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MagicSpotlightPainter old) =>
      old.spotlight != spotlight ||
      old.accent != accent ||
      old.phase != phase ||
      old.scrimOpacity != scrimOpacity;
}
