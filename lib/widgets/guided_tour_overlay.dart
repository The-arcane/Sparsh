import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../core/tour_anchors.dart';
import '../hapticlang/iconic_touches.dart';

class _SampleButton {
  const _SampleButton(this.label, this.touch);
  final String label;
  final IconicTouchId touch;
}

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
    this.samples = const [],
    this.isNavTransition = false,
    this.interactiveHint,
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
  final List<_SampleButton> samples;
  final bool isNavTransition;
  final String? interactiveHint;
}

final List<_MagicStep> _kMagicSteps = [
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.pulseDial,
    fallbackFractions: const Rect.fromLTRB(0.05, 0.14, 0.95, 0.48),
    badge: 'FEEL · PICK YOUR HERO',
    emoji: '🌀',
    title: 'Choose Your Home Hero Style!',
    body:
        'Pick whichever home screen style you love best right now — 3D Tactile Core, Watch Shield Dial, Spam Shield, or inline AI Studio! Watch it transform live above.',
    tip: 'Tip: Remove thick phone covers for the sharpest vibrations. Switch hero styles anytime in You.',
    accent: const Color(0xFFFF5A1F),
    interactiveHint: 'Tap a style below to preview it live right now!',
    samples: const [],
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.pulseFilter,
    fallbackFractions: const Rect.fromLTRB(0.05, 0.48, 0.95, 0.56),
    badge: 'FEEL · AUTO ENVIRONMENT & VIP FILTER',
    emoji: '🎯',
    title: 'Auto Environment & All vs VIP Only',
    body:
        'Sparsh senses Quiet Room, In Pocket, Walking, or Noisy Street automatically to adjust vibration strength — and lets you flip between All alerts and VIP Only in one tap.',
    tip: 'Counts update live and silence non-VIP spam during meetings, rides, or sleep.',
    accent: const Color(0xFF00D68F),
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.modeTactileLab,
    fallbackFractions: const Rect.fromLTRB(0.04, 0.58, 0.30, 0.70),
    badge: 'DAILY MODE 1 · TACTILE LAB',
    emoji: '⚡',
    title: 'Tactile Lab (Zen Fidget & Beat Reflex)',
    body:
        'Your healthy daily haptic playground: spin the 24-click Mechanical Crown, pop Infinite Plasma Bubble-Wrap, or challenge friends in the Blind Beat Reflex combo game to grow your Daily Streak!',
    tip: 'Powered by native LRA pulses — crisp even when system haptics are muted.',
    accent: const Color(0xFF2DD4BF),
    samples: const [_SampleButton('Feel Bubble Pop', IconicTouchId.bubblePop)],
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.modeRider,
    fallbackFractions: const Rect.fromLTRB(0.04, 0.58, 0.30, 0.70),
    badge: 'DAILY MODE 2 · RIDER MAPS',
    emoji: '🏍️',
    title: 'Rider Maps (Turns by Touch)',
    body:
        'Start Google Maps navigation and keep your phone in your pocket — Sparsh turns Left, Right, U-Turn, and Arrived into unmistakable directional vibrations.',
    tip: 'Keep your eyes on the road, never on your phone.',
    accent: const Color(0xFF00D68F),
    samples: const [_SampleButton('Feel Turn Cue', IconicTouchId.arrow)],
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.modeFocus,
    fallbackFractions: const Rect.fromLTRB(0.30, 0.58, 0.56, 0.70),
    badge: 'DAILY MODE 3 · FOCUS SHIELD',
    emoji: '⏱️',
    title: 'Focus Shield (Face-Down Study)',
    body:
        'Put your phone face-down for 15–60 min. Sparsh silences noisy apps, lets VIPs through, and gives a gentle 5-min pace tap so you never check the clock.',
    tip: 'Restores your previous quiet setting automatically when done.',
    accent: const Color(0xFF8B5CF6),
    samples: const [_SampleButton('Feel Pace Tap', IconicTouchId.envelopeWave)],
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.modeAlarm,
    fallbackFractions: const Rect.fromLTRB(0.56, 0.58, 0.82, 0.70),
    badge: 'DAILY MODE 4 · SILENT ALARM',
    emoji: '⏰',
    title: 'Silent Tactile Wake-Up Alarm',
    body:
        'Wakes ONLY you with a 3-stage Sunrise Vibration Ramp (Gentle Wave → Heartbeat → Firm Wake) with zero sound — never wakes hostel roommates or family!',
    tip: 'Built for hostels, shared rooms, and Deaf/Hard-of-Hearing users.',
    accent: const Color(0xFFFF5A1F),
    samples: const [_SampleButton('Feel Sunrise', IconicTouchId.heartbeat)],
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.modeBreathe,
    fallbackFractions: const Rect.fromLTRB(0.35, 0.58, 0.62, 0.70),
    badge: 'DAILY MODE 5 · BREATHE 3D',
    emoji: '🧘',
    title: 'Breathe by Touch (4-Phase Calm)',
    body:
        'Close your eyes and hold your phone: rising swell on Inhale, stillness on Hold, falling tide on Exhale, and a clean 2s Rest before the next breath.',
    tip: 'Zero screen needed once started — great for stress or sleep.',
    accent: const Color(0xFF00C2FF),
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.modeSafeWalk,
    fallbackFractions: const Rect.fromLTRB(0.60, 0.58, 0.88, 0.70),
    badge: 'DAILY MODE 6 · SAFE WALK',
    emoji: '🆘',
    title: 'Safe Walk (Discreet Night Companion)',
    body:
        'Discreet tactile heartbeat check-ins while walking alone at night, plus 1-tap GPS location & invisible Urgent SOS handoff via Android Share Sheet — zero internet permission required.',
    tip: 'Tap "I\'m Safe" anytime to confirm your check-in by touch.',
    accent: const Color(0xFFFF2E54),
    samples: const [_SampleButton('Feel Heartbeat', IconicTouchId.heartbeat)],
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.modePocket,
    fallbackFractions: const Rect.fromLTRB(0.66, 0.58, 0.94, 0.70),
    badge: 'DAILY MODE 7 · SAFE POCKET MODE',
    emoji: '🕶️',
    title: 'Pocket Mode (Eyes-Free AMOLED Pad)',
    body:
        'Pure black AMOLED gesture pad for pockets & low-vision use: Single-Tap replays your last alert, Double-Tap feels the time, Swipe Right feels battery %, and Long-Press toggles Quiet Shield.',
    tip: '100% local & safe — Pocket Mode NEVER sends accidental replies!',
    accent: const Color(0xFFFF5A1F),
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.pulseTimeline,
    fallbackFractions: const Rect.fromLTRB(0.05, 0.66, 0.95, 0.80),
    badge: 'FEEL · TIMELINE & VERIFIED AI REPLY',
    emoji: '💬',
    title: 'Live Timeline & Verified 2-Step AI Reply',
    body:
        'Replay any alert, train Sparsh\'s urgency AI with 👍/👎, or tap AI Reply on human messages to see the exact Group, Sender & Message (RAM-only), offline English/Hinglish AI drafts, and a 2-step confirmation!',
    tip: 'Promotional, marketing & OTP company alerts are automatically blocked from showing Reply.',
    accent: const Color(0xFFFF5A1F),
    samples: const [_SampleButton('Feel Message Wave', IconicTouchId.envelopeWave)],
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.pulseTellBar,
    fallbackFractions: const Rect.fromLTRB(0.05, 0.74, 0.95, 0.88),
    badge: 'FEEL · OFFLINE RULE ENGINE',
    emoji: '🧠',
    title: 'Tell Sparsh Anything (Offline AI)',
    body:
        'Type natural rules in English or Hinglish like "Ignore Swiggy offers", "Add Mom to VIP", or "Quiet from 11pm to 7am" — Sparsh parses and applies them 100% offline!',
    tip: 'Try tapping any suggestion chip below the input bar.',
    accent: const Color(0xFF8B5CF6),
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.navStudio,
    fallbackFractions: const Rect.fromLTRB(0.26, 0.90, 0.50, 0.98),
    badge: 'NEXT TAB · LEARN (3D STUDIO)',
    emoji: '👉',
    title: 'Let\'s Open Learn (3D Studio)!',
    body:
        'Next we\'ll jump into Learn — where you spin a live 3D phone, assign 11 distinct Touch Ringtones to 28 apps, and practice Simple & Pro tactile rhythms.',
    tip: 'Tap Open Tab to glide into Learn.',
    accent: const Color(0xFF2DD4BF),
    isNavTransition: true,
  ),
  _MagicStep(
    tabIndex: 1,
    anchor: TourAnchors.studioPhone,
    fallbackFractions: const Rect.fromLTRB(0.14, 0.14, 0.86, 0.44),
    badge: 'LEARN · LIVE 3D PHONE',
    emoji: '📱',
    title: 'Drag & Feel the 3D Phone Live!',
    body:
        'Try dragging this 3D phone with your finger right now to rotate it, or tap it to feel sculpted vibration waves synced to glowing 3D ripples!',
    tip: 'You can interact directly with the glowing 3D phone while this guide is open.',
    accent: const Color(0xFF2DD4BF),
    interactiveHint: 'Try dragging or tapping the 3D phone above!',
  ),
  _MagicStep(
    tabIndex: 1,
    anchor: TourAnchors.studioPhone,
    fallbackFractions: const Rect.fromLTRB(0.04, 0.50, 0.96, 0.84),
    badge: 'LEARN · SIMPLE vs PRO CODE',
    emoji: '🎵',
    title: 'App Touch Ringtones + Pro Code',
    body:
        'Simple Mode gives WhatsApp, PhonePe & Swiggy distinct Touch Ringtones. Pro Code encodes Sender + Event + Urgency into a structured tactile language! Plus play "Guess the App" below.',
    tip: 'Tap any app below to feel how unmistakably different they are:',
    accent: const Color(0xFF8B5CF6),
    samples: const [
      _SampleButton('WhatsApp', IconicTouchId.bubblePop),
      _SampleButton('PhonePe', IconicTouchId.chaChing),
      _SampleButton('Swiggy', IconicTouchId.doorbell),
    ],
  ),
  _MagicStep(
    tabIndex: 1,
    anchor: TourAnchors.navCanvas,
    fallbackFractions: const Rect.fromLTRB(0.50, 0.90, 0.74, 0.98),
    badge: 'NEXT TAB · MEASURE (TEST & TUNE)',
    emoji: '👉',
    title: 'Next: Test & Tune Your Motor!',
    body:
        'Let\'s open Measure — take the 60-Second Touch Quiz without looking, run a real motion-sensor Vibration Motor Check, and tune pulse timing for your hand.',
    tip: 'Tap Open Tab to jump to Measure.',
    accent: const Color(0xFF00D68F),
    isNavTransition: true,
  ),
  _MagicStep(
    tabIndex: 2,
    anchor: TourAnchors.measureMotor,
    fallbackFractions: const Rect.fromLTRB(0.05, 0.24, 0.95, 0.62),
    badge: 'MEASURE · TOUCH QUIZ & MOTOR CHECK',
    emoji: '📐',
    title: 'Check Your Motor & Tune Feel',
    body:
        'Play the 5-turn Touch Quiz above, lay your phone flat (without a thick cover) to verify your vibration motor’s timing clarity, and save your personal Short/Long & Soft/Strong tuning below!',
    tip: 'Works 100% offline using your phone’s built-in motion sensor.',
    accent: const Color(0xFF00D68F),
    interactiveHint: 'Tap Check My Vibration Motor above anytime after the tour!',
    samples: const [_SampleButton('Feel Crisp Turn', IconicTouchId.arrow)],
  ),
  _MagicStep(
    tabIndex: 2,
    anchor: TourAnchors.navRadar,
    fallbackFractions: const Rect.fromLTRB(0.74, 0.90, 0.96, 0.98),
    badge: 'NEXT TAB · LABS (EXPLORE MODES)',
    emoji: '👉',
    title: 'Next: Labs (Sound Radar, Canvas & More)!',
    body:
        'Now let\'s visit Labs — home to Touch Studio & Hinglish Autopilot, offline Sound Radar & Find My Way, Secret Touch Canvas, Tactile Playground, Breathe 3D, and Silent Alarm.',
    tip: 'Tap Open Tab to explore Labs.',
    accent: const Color(0xFF38BDF8),
    isNavTransition: true,
  ),
  _MagicStep(
    tabIndex: 3,
    anchor: TourAnchors.labsHub,
    fallbackFractions: const Rect.fromLTRB(0.05, 0.18, 0.95, 0.56),
    badge: 'LABS · EVERYDAY EYES-FREE UTILITIES',
    emoji: '✨',
    title: 'Touch Studio, Sound Radar & Secret Canvas',
    body:
        'Launch Touch Studio for English/Hinglish shortcuts, Sound Radar for offline Fire Alarm / Doorbell / Baby Cry alerts, or Secret Touch Canvas to send invisible hugs inside WhatsApp texts!',
    tip: 'All audio and sensor checks run strictly in RAM — zero cloud, zero internet.',
    accent: const Color(0xFF38BDF8),
    samples: const [_SampleButton('Feel Warm Hug', IconicTouchId.hug)],
  ),
  _MagicStep(
    tabIndex: 0,
    anchor: TourAnchors.youAvatar,
    fallbackFractions: const Rect.fromLTRB(0.82, 0.04, 0.98, 0.11),
    badge: 'YOU · PROFILE, VIPS & SETTINGS',
    emoji: '👤',
    title: 'Your Profile, VIPs, Story & Settings',
    body:
        'Inside You (top-right): add VIP People (Warm Hug), tune Soft/Medium/Strong strength, set Quiet Hours, launch 60s Story Mode, toggle Expert Mode, or replay this walkthrough anytime!',
    tip: 'Tap "Open Profile" below to jump straight inside You, or "End" to start using Sparsh.',
    accent: const Color(0xFFF59E0B),
  ),
];

/// 17-Step Interactive 3D Magic Spotlight Walkthrough:
/// - Hit-test passthrough INSIDE the spotlight so users can actually draw on Canvas,
///   rotate the 3D phone, tap Radar sounds, or test AI prompts live during the tour!
/// - Always-pinned Back / End / Next bar so controls are NEVER cut off on any screen.
/// - Auto-scrolls vertically & horizontally and locks tightly to each widget's exact pixels.
class GuidedTourOverlay extends ConsumerStatefulWidget {
  const GuidedTourOverlay({
    super.key,
    required this.onSelectTab,
    required this.onComplete,
    this.onOpenProfile,
  });

  final ValueChanged<int> onSelectTab;
  final VoidCallback onComplete;
  final VoidCallback? onOpenProfile;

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
    HapticFeedback.selectionClick();
    final clamped = next.clamp(0, _kMagicSteps.length - 1);
    final prevTab = _kMagicSteps[_stepIndex].tabIndex;
    final nextTab = _kMagicSteps[clamped].tabIndex;
    setState(() => _stepIndex = clamped);
    _activateStep(clamped, tabChanged: prevTab != nextTab);
  }

  Future<void> _activateStep(int idx, {required bool tabChanged}) async {
    final step = _kMagicSteps[idx];
    widget.onSelectTab(step.tabIndex);

    if (tabChanged) {
      await Future<void>.delayed(const Duration(milliseconds: 260));
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    if (!mounted || _stepIndex != idx) return;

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
    // Tight 3px padding so neighboring icons are NEVER overlapped!
    return (offset & renderObj.size).inflate(3);
  }

  Future<void> _feelSample(IconicTouchId touch) async {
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
    // Cap spotlight height to 46% of screen so the tooltip card ALWAYS has ample room!
    final maxSpotBottom = math.min(rawTarget.bottom, rawTarget.top + size.height * 0.46);
    final targetRect = Rect.fromLTRB(
      rawTarget.left.clamp(6.0, size.width - 40.0),
      rawTarget.top.clamp(safeTop + 2.0, size.height - 40.0),
      rawTarget.right.clamp(46.0, size.width - 6.0),
      maxSpotBottom.clamp(safeTop + 42.0, size.height - 4.0),
    );

    final popupBelow = targetRect.center.dy < size.height * 0.48;
    final topBarAtBottom = targetRect.top < safeTop + 66;
    final arrowAlignX = ((targetRect.center.dx / size.width) * 2 - 1).clamp(-0.84, 0.84);

    // Reserve guaranteed space for the card so Back/End/Next are NEVER cut off!
    final cardTop = popupBelow
        ? (targetRect.bottom + 6).clamp(safeTop + 52.0, size.height * 0.54)
        : safeTop + (topBarAtBottom ? 10.0 : 52.0);
    final cardBottom = popupBelow
        ? safeBottom + (topBarAtBottom ? 54.0 : 12.0)
        : (size.height - targetRect.top + 6).clamp(safeBottom + 12.0, size.height * 0.54);

    return Positioned.fill(
      child: TweenAnimationBuilder<Rect?>(
        tween: RectTween(end: targetRect),
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
        builder: (ctx, animatedRect, _) {
          final spot = animatedRect ?? targetRect;

          return Stack(
            children: [
              // 1. Visual-only Cutout Spotlight (IgnorePointer lets taps PASS THROUGH to live Canvas/Radar/3D Phone!)
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: true,
                  child: AnimatedBuilder(
                    animation: _magicCtrl,
                    builder: (_, _) => CustomPaint(
                      painter: _MagicSpotlightPainter(
                        spotlight: spot,
                        accent: _step.accent,
                        phase: _magicCtrl.value,
                        scrimOpacity: isDark ? 0.72 : 0.58,
                      ),
                    ),
                  ),
                ),
              ),

              // 2. Floating Step Pill + Skip / End Controls
              Positioned(
                top: topBarAtBottom ? null : safeTop + 8,
                bottom: topBarAtBottom ? safeBottom + 8 : null,
                left: 16,
                right: 16,
                child: Material(
                  color: Colors.transparent,
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF101018).withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: _step.accent.withValues(alpha: 0.85)),
                            ),
                            child: Text(
                              'WALKTHROUGH · ${_stepIndex + 1} / ${_kMagicSteps.length}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.9,
                                color: _step.accent,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: const Color(0xFF101018).withValues(alpha: 0.88),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
                        visualDensity: VisualDensity.compact,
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
              ),

              // 3. Dynamically Positioned 3D Tooltip Card with PINNED Back / End / Next Footer
              AnimatedPositioned(
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
                left: 14,
                right: 14,
                top: cardTop,
                bottom: cardBottom,
                child: Material(
                  color: Colors.transparent,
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
                              final bob = math.sin(_magicCtrl.value * math.pi * 2) * 3.0;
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
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 320),
                          transitionBuilder: (child, anim) => AnimatedBuilder(
                            animation: anim,
                            builder: (_, c) {
                              final t = Curves.easeOutBack.transform(anim.value.clamp(0.0, 1.0));
                              final tilt = (1.0 - t) * (popupBelow ? -0.18 : 0.18);
                              return Opacity(
                                opacity: anim.value.clamp(0.0, 1.0),
                                child: Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()
                                    ..setEntry(3, 2, 0.0014)
                                    ..rotateX(tilt)
                                    ..scaleByDouble(
                                      0.94 + 0.06 * t,
                                      0.94 + 0.06 * t,
                                      1.0,
                                      1.0,
                                    ),
                                  child: c,
                                ),
                              );
                            },
                            child: child,
                          ),
                          child: Container(
                            key: ValueKey(_stepIndex),
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF13131C) : Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: _step.accent.withValues(alpha: 0.72),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _step.accent.withValues(alpha: 0.28),
                                  blurRadius: 28,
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
                                const SizedBox(height: 9),
                                // Scrollable content section
                                Flexible(
                                  child: SingleChildScrollView(
                                    physics: const BouncingScrollPhysics(),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 36,
                                              height: 36,
                                              decoration: BoxDecoration(
                                                color: _step.accent.withValues(alpha: 0.16),
                                                borderRadius: BorderRadius.circular(11),
                                              ),
                                              child: Center(
                                                child: Text(
                                                  _step.emoji,
                                                  style: const TextStyle(fontSize: 18),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    _step.badge,
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w800,
                                                      letterSpacing: 1.1,
                                                      color: _step.accent,
                                                    ),
                                                  ),
                                                  Text(
                                                    _step.title,
                                                    style: textTheme.titleMedium,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 7),
                                        Text(_step.body, style: textTheme.bodyMedium),
                                        if (_step.interactiveHint != null) ...[
                                          const SizedBox(height: 6),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF00D68F)
                                                  .withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              '👆 ${_step.interactiveHint}',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF00D68F),
                                              ),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 6),
                                        Text(
                                          '✨ ${_step.tip}',
                                          style: textTheme.bodySmall?.copyWith(
                                            color: isDark ? Colors.white70 : Colors.black87,
                                          ),
                                        ),
                                        if (_stepIndex == 0) ...[
                                          const SizedBox(height: 8),
                                          Builder(
                                            builder: (_) {
                                              final currentHero = ref.watch(
                                                sparshSettingsProvider.select((s) => s.heroStyle),
                                              );
                                              const heroMeta = [
                                                (
                                                  'core',
                                                  '🌀 3D Core',
                                                  'Interactive 3D tactile orb that ripples to every pulse — plus 1-tap Turn, UPI, Hug & AI Translate pills.'
                                                ),
                                                (
                                                  'shield',
                                                  '🛡️ Touch Dial',
                                                  'Watch-style live dial showing Urgent, Normal & Quiet alerts at a glance — tap center anytime to test.'
                                                ),
                                                (
                                                  'spam',
                                                  '🚫 Spam Shield',
                                                  'Live promo-blocker dial showing how many marketing & spam alerts Sparsh auto-silenced today.'
                                                ),
                                                (
                                                  'ai',
                                                  '✨ AI Studio',
                                                  'Inline English & Hinglish AI Translator right on home — type any sentence and feel it offline in <1 ms.'
                                                ),
                                              ];
                                              final activeMeta = heroMeta.firstWhere(
                                                (e) => e.$1 == currentHero,
                                                orElse: () => heroMeta.first,
                                              );
                                              return Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Wrap(
                                                    spacing: 6,
                                                    runSpacing: 6,
                                                    children: [
                                                      for (final opt in heroMeta)
                                                        ChoiceChip(
                                                          visualDensity: VisualDensity.compact,
                                                          label: Text(opt.$2),
                                                          selected: currentHero == opt.$1,
                                                          onSelected: (_) async {
                                                            final s = ref.read(sparshSettingsProvider);
                                                            await ref
                                                                .read(sparshSettingsProvider.notifier)
                                                                .update(s.copyWith(heroStyle: opt.$1));
                                                          },
                                                        ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Container(
                                                    width: double.infinity,
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 8,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: _step.accent.withValues(alpha: 0.11),
                                                      borderRadius: BorderRadius.circular(12),
                                                      border: Border.all(
                                                        color: _step.accent.withValues(alpha: 0.35),
                                                      ),
                                                    ),
                                                    child: Text(
                                                      '${activeMeta.$2}: ${activeMeta.$3}',
                                                      style: textTheme.bodySmall?.copyWith(
                                                        fontWeight: FontWeight.w600,
                                                        height: 1.32,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),
                                        ],
                                        if (_isLast && kEnableEvaluatorModeOption) ...[
                                          const SizedBox(height: 10),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(11),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF59E0B)
                                                  .withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(14),
                                              border: Border.all(
                                                color: const Color(0xFFF59E0B)
                                                    .withValues(alpha: 0.6),
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  '🧪 Are you an Evaluator / Judge?',
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: Color(0xFFF59E0B),
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  'Turn on Evaluator Mode to unlock glowing "i" story badges on every feature — explaining the idea, story, why it\'s better & a 10-second live test.',
                                                  style: textTheme.bodySmall,
                                                ),
                                                const SizedBox(height: 8),
                                                SizedBox(
                                                  width: double.infinity,
                                                  child: FilledButton.icon(
                                                    style: FilledButton.styleFrom(
                                                      visualDensity: VisualDensity.compact,
                                                      backgroundColor: const Color(0xFFF59E0B),
                                                      foregroundColor: Colors.black,
                                                    ),
                                                    onPressed: () {
                                                      final s = ref.read(sparshSettingsProvider);
                                                      unawaited(
                                                        ref
                                                            .read(sparshSettingsProvider.notifier)
                                                            .update(s.copyWith(evaluatorMode: true))
                                                            .catchError((_) {}),
                                                      );
                                                      widget.onComplete();
                                                    },
                                                    icon: const Icon(Icons.science_rounded,
                                                        size: 16),
                                                    label: const Text('Turn On Evaluator Mode'),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                        if (_step.samples.isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            children: [
                                              for (final s in _step.samples)
                                                OutlinedButton.icon(
                                                  style: OutlinedButton.styleFrom(
                                                    visualDensity: VisualDensity.compact,
                                                    foregroundColor: _step.accent,
                                                    side: BorderSide(
                                                      color:
                                                          _step.accent.withValues(alpha: 0.6),
                                                    ),
                                                  ),
                                                  onPressed: () => _feelSample(s.touch),
                                                  icon: const Icon(
                                                    Icons.vibration_rounded,
                                                    size: 15,
                                                  ),
                                                  label: Text(s.label),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                const Divider(height: 14),
                                // ALWAYS-VISIBLE PINNED FOOTER (NEVER clipped on any screen!)
                                Row(
                                  children: [
                                    if (_stepIndex > 0)
                                      TextButton.icon(
                                        style: TextButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(horizontal: 8),
                                          minimumSize: Size.zero,
                                        ),
                                        onPressed: () => _goTo(_stepIndex - 1),
                                        icon: const Icon(Icons.arrow_back_rounded, size: 15),
                                        label: const Text('Back'),
                                      )
                                    else
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(horizontal: 8),
                                          minimumSize: Size.zero,
                                        ),
                                        onPressed: widget.onComplete,
                                        child: const Text('End Tour'),
                                      ),
                                    const Spacer(),
                                    if (!_isLast) ...[
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(horizontal: 8),
                                          minimumSize: Size.zero,
                                        ),
                                        onPressed: widget.onComplete,
                                        child: const Text('End'),
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            visualDensity: VisualDensity.compact,
                                            padding: const EdgeInsets.symmetric(horizontal: 12),
                                            backgroundColor: _step.accent,
                                            foregroundColor: Colors.white,
                                          ),
                                          onPressed: () => _goTo(_stepIndex + 1),
                                          icon: Icon(
                                            _step.isNavTransition
                                                ? Icons.open_in_new_rounded
                                                : Icons.arrow_forward_rounded,
                                            size: 15,
                                          ),
                                          label: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              _step.isNavTransition ? 'Open Tab' : 'Next',
                                              maxLines: 1,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ] else ...[
                                      if (widget.onOpenProfile != null) ...[
                                        OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            visualDensity: VisualDensity.compact,
                                            padding: const EdgeInsets.symmetric(horizontal: 10),
                                          ),
                                          onPressed: () {
                                            widget.onComplete();
                                            widget.onOpenProfile!();
                                          },
                                          child: const Text('Profile'),
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                      Flexible(
                                        child: FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            visualDensity: VisualDensity.compact,
                                            padding: const EdgeInsets.symmetric(horizontal: 12),
                                            backgroundColor: _step.accent,
                                            foregroundColor: Colors.white,
                                          ),
                                          onPressed: widget.onComplete,
                                          icon: const Icon(Icons.check_rounded, size: 16),
                                          label: const Text('Done'),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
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
                              final bob = math.sin(_magicCtrl.value * math.pi * 2) * 3.0;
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
              ),
            ],
          );
        },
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
      size: const Size(24, 12),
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
    final rrect = RRect.fromRectAndRadius(spotlight, const Radius.circular(18));
    final hole = Path()..addRRect(rrect);
    final overlay = Path.combine(PathOperation.difference, full, hole);

    canvas.drawPath(
      overlay,
      Paint()..color = Colors.black.withValues(alpha: scrimOpacity),
    );

    final glowRect = spotlight.inflate(2.5 + pulse * 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(glowRect, const Radius.circular(22)),
      Paint()
        ..color = accent.withValues(alpha: 0.24 + pulse * 0.26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = accent.withValues(alpha: 0.95)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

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
            3.0,
            Paint()
              ..color = Colors.white.withValues(alpha: sparkleAlpha)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
          );
          canvas.drawCircle(
            tangent.position,
            1.6,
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
