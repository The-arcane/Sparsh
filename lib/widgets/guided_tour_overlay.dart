import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../hapticlang/iconic_touches.dart';

class _SpotlightStep {
  const _SpotlightStep({
    required this.tabIndex,
    required this.badge,
    required this.emoji,
    required this.title,
    required this.body,
    required this.tip,
    required this.accent,
    required this.spotlightFractions, // Rect in normalized 0..1 screen coords
    required this.popupBelow, // true = card below spotlight (up arrow); false = card above (down arrow)
    this.sampleTouch,
    this.sampleLabel,
  });

  final int tabIndex;
  final String badge;
  final String emoji;
  final String title;
  final String body;
  final String tip;
  final Color accent;
  final Rect spotlightFractions;
  final bool popupBelow;
  final IconicTouchId? sampleTouch;
  final String? sampleLabel;
}

const List<_SpotlightStep> _kSpotlightSteps = [
  _SpotlightStep(
    tabIndex: 0,
    badge: 'PULSE · ATTENTION SHIELD',
    emoji: '🛡️',
    title: 'Your Live Attention Shield',
    body:
        'This watch dial shows how many spam promos Sparsh silently blocked today while letting VIPs, OTPs, and emergencies break through.',
    tip: 'Tap the center of the dial anytime to feel your live shield pulse.',
    accent: Color(0xFFFF5A1F),
    spotlightFractions: Rect.fromLTRB(0.16, 0.16, 0.84, 0.45),
    popupBelow: true,
    sampleTouch: IconicTouchId.chaChing,
    sampleLabel: 'Feel Shield Pulse',
  ),
  _SpotlightStep(
    tabIndex: 0,
    badge: 'PULSE · ONE-TAP FILTER',
    emoji: '🎯',
    title: 'Smart Filter vs VIP Only',
    body:
        'Switch between Smart Filter (blocks promo spam automatically) and VIP Only (silences everything except your favorite people & emergencies).',
    tip: 'Perfect for lectures, meetings, or deep sleep.',
    accent: Color(0xFF00D68F),
    spotlightFractions: Rect.fromLTRB(0.05, 0.44, 0.95, 0.56),
    popupBelow: false,
  ),
  _SpotlightStep(
    tabIndex: 0,
    badge: 'DAILY MODE 1 · RIDER MAPS',
    emoji: '🏍️',
    title: 'Rider Maps (Turns by Touch)',
    body:
        'Start Google Maps navigation and keep your phone safely in your pocket — Sparsh turns Left, Right, U-Turn, and Arrived into distinct vibrations.',
    tip: 'Swipe this horizontal Daily Modes dock to launch any of the 6 real-world modes.',
    accent: Color(0xFF00D68F),
    spotlightFractions: Rect.fromLTRB(0.04, 0.54, 0.96, 0.70),
    popupBelow: false,
    sampleTouch: IconicTouchId.arrow,
    sampleLabel: 'Feel Turn Cue',
  ),
  _SpotlightStep(
    tabIndex: 0,
    badge: 'DAILY MODES 2 & 3 · FOCUS + ALARM',
    emoji: '⏰',
    title: 'Focus Shield & Silent Alarm',
    body:
        'Focus Shield lets you study face-down with 5-min pace taps. Silent Alarm wakes ONLY you with a 3-stage sunrise vibration ramp — never wakes roommates!',
    tip: 'Both modes work with zero sound and zero screen checking.',
    accent: Color(0xFF8B5CF6),
    spotlightFractions: Rect.fromLTRB(0.04, 0.54, 0.96, 0.70),
    popupBelow: false,
    sampleTouch: IconicTouchId.heartbeat,
    sampleLabel: 'Feel Sunrise Heartbeat',
  ),
  _SpotlightStep(
    tabIndex: 0,
    badge: 'DAILY MODES 4, 5 & 6 · CALM & SAFETY',
    emoji: '🧘',
    title: 'Breathe 3D, Safe Walk & Pocket',
    body:
        'Breathe 3D guides eyes-closed breathing (Inhale · Hold · Exhale · Rest). Safe Walk sends 1-tap GPS SOS, and Pocket Mode lets you reply by blind gestures.',
    tip: 'Scroll right on the Daily Modes strip to reach Breathe 3D, Safe Walk & Pocket.',
    accent: Color(0xFF00C2FF),
    spotlightFractions: Rect.fromLTRB(0.04, 0.54, 0.96, 0.70),
    popupBelow: false,
  ),
  _SpotlightStep(
    tabIndex: 0,
    badge: 'PULSE · LIVE TIMELINE & AI',
    emoji: '💬',
    title: 'Live Timeline & Smart Replies',
    body:
        'Every incoming alert is logged here with a 1-tap Feel replay, 👍/👎 buttons to teach Sparsh\'s on-device AI, and 1-tap WhatsApp/SMS replies.',
    tip: 'Scroll down on Pulse to also use the offline "Tell Sparsh…" rule bar.',
    accent: Color(0xFFFF5A1F),
    spotlightFractions: Rect.fromLTRB(0.04, 0.68, 0.96, 0.88),
    popupBelow: false,
    sampleTouch: IconicTouchId.envelopeWave,
    sampleLabel: 'Feel Message Wave',
  ),
  _SpotlightStep(
    tabIndex: 1,
    badge: '3D STUDIO · SPATIAL STAGE',
    emoji: '📱',
    title: 'Interactive 3D Touch Stage',
    body:
        'Drag the 3D phone with your finger to rotate it in real time, and tap it to feel sculpted vibration waves synced to glowing 3D ripples.',
    tip: 'Every touch is tuned for your exact phone motor.',
    accent: Color(0xFF2DD4BF),
    spotlightFractions: Rect.fromLTRB(0.12, 0.12, 0.88, 0.49),
    popupBelow: true,
    sampleTouch: IconicTouchId.bubblePop,
    sampleLabel: 'Feel Bubble Pop',
  ),
  _SpotlightStep(
    tabIndex: 1,
    badge: '3D STUDIO · APP RINGTONES',
    emoji: '🎵',
    title: '28 Apps + Guess the App Game',
    body:
        'Swipe up this studio sheet to customize 11 distinct Touch Ringtones across WhatsApp, PhonePe, Swiggy, Gmail, Instagram, and play Guess the App.',
    tip: 'Now you instantly know if it\'s UPI payment, WhatsApp, or Swiggy without looking.',
    accent: Color(0xFF8B5CF6),
    spotlightFractions: Rect.fromLTRB(0.03, 0.50, 0.97, 0.89),
    popupBelow: false,
    sampleTouch: IconicTouchId.chaChing,
    sampleLabel: 'Feel UPI Cha-Ching',
  ),
  _SpotlightStep(
    tabIndex: 2,
    badge: 'CANVAS · TOUCH PAD',
    emoji: '✨',
    title: 'Draw Your Own Feeling',
    body:
        'Tap or trace ripples directly on this dark plasma canvas to compose a personal heartbeat, warm hug, or playful nudge with your finger.',
    tip: 'Hold longer for deeper vibrations, tap quickly for crisp sparks.',
    accent: Color(0xFFFF4D6D),
    spotlightFractions: Rect.fromLTRB(0.04, 0.12, 0.96, 0.55),
    popupBelow: true,
    sampleTouch: IconicTouchId.hug,
    sampleLabel: 'Feel Warm Hug',
  ),
  _SpotlightStep(
    tabIndex: 2,
    badge: 'CANVAS · INVISIBLE SHARE',
    emoji: '💌',
    title: 'Send Invisibly on WhatsApp/SMS',
    body:
        'Pick a preset or share your drawn rhythm — your touch travels invisibly inside normal text (zero ugly codes!). Friends with Sparsh feel it automatically.',
    tip: 'Tap "Test Decode" to watch Sparsh extract the hidden touch from plain text.',
    accent: Color(0xFFFF4D6D),
    spotlightFractions: Rect.fromLTRB(0.04, 0.58, 0.96, 0.89),
    popupBelow: false,
  ),
  _SpotlightStep(
    tabIndex: 3,
    badge: 'RADAR · SOUND & WAYFINDING',
    emoji: '📡',
    title: 'Sound Sense & Find My Way',
    body:
        'Sound Sense listens offline in RAM for Fire Alarm, Doorbell, Door Knock, and Baby Cry — zero audio saved. Switch top toggle to Find My Way for compass pulses.',
    tip: 'Tap any of the 4 compass sound icons on the radar to preview its alert touch.',
    accent: Color(0xFF38BDF8),
    spotlightFractions: Rect.fromLTRB(0.08, 0.14, 0.92, 0.56),
    popupBelow: true,
    sampleTouch: IconicTouchId.sos,
    sampleLabel: 'Feel Fire Alarm Pulse',
  ),
  _SpotlightStep(
    tabIndex: 0,
    badge: 'YOU · SETTINGS & QUICK TILES',
    emoji: '👤',
    title: 'Personalize, Replay & Quick Tiles',
    body:
        'Tap this top-right You icon anytime to add VIP People, tune Soft/Medium/Strong vibration, switch Dark/Light mode, or replay this 12-step walkthrough!',
    tip: 'Also check Android Quick Settings for Feel Time, Feel Battery, Quiet & Pocket tiles.',
    accent: Color(0xFFF59E0B),
    spotlightFractions: Rect.fromLTRB(0.81, 0.03, 0.98, 0.12),
    popupBelow: true,
  ),
];

/// 12-Step Animated Spotlight Walkthrough with real cutout hole, glowing morphing
/// highlight box, bouncing directional arrow, dynamic top/bottom pop-up placement,
/// live tab switching, and Skip / Back / Next / End controls.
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
  late final AnimationController _pulseCtrl;

  _SpotlightStep get _step => _kSpotlightSteps[_stepIndex];
  bool get _isLast => _stepIndex == _kSpotlightSteps.length - 1;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onSelectTab(_step.tabIndex);
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _goTo(int next) {
    final clamped = next.clamp(0, _kSpotlightSteps.length - 1);
    setState(() => _stepIndex = clamped);
    widget.onSelectTab(_kSpotlightSteps[clamped].tabIndex);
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
    final progress = (_stepIndex + 1) / _kSpotlightSteps.length;

    final targetRect = Rect.fromLTRB(
      _step.spotlightFractions.left * size.width,
      _step.spotlightFractions.top * size.height,
      _step.spotlightFractions.right * size.width,
      _step.spotlightFractions.bottom * size.height,
    );

    final arrowAlignX = ((targetRect.center.dx / size.width) * 2 - 1).clamp(-0.82, 0.82);

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: TweenAnimationBuilder<Rect?>(
          tween: RectTween(end: targetRect),
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutCubic,
          builder: (ctx, animatedRect, _) {
            final spot = animatedRect ?? targetRect;

            return Stack(
              children: [
                // 1. Real Cutout Spotlight Backdrop + Pulsing Neon Box
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _pulseCtrl,
                    builder: (_, _) => CustomPaint(
                      painter: _SpotlightCutoutPainter(
                        spotlight: spot,
                        accent: _step.accent,
                        pulse: _pulseCtrl.value,
                        scrimOpacity: isDark ? 0.74 : 0.62,
                      ),
                    ),
                  ),
                ),

                // 2. Top-left Step Pill & Top-right Skip / End bar (shifts to bottom if spotlight is at top-right!)
                Positioned(
                  top: _stepIndex == _kSpotlightSteps.length - 1 ? null : safeTop + 8,
                  bottom: _stepIndex == _kSpotlightSteps.length - 1 ? safeBottom + 10 : null,
                  left: 16,
                  right: 16,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF12121A).withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: _step.accent.withValues(alpha: 0.75)),
                        ),
                        child: Text(
                          'WALKTHROUGH · ${_stepIndex + 1} / ${_kSpotlightSteps.length}',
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
                          backgroundColor: const Color(0xFF12121A).withValues(alpha: 0.85),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                            side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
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
                          backgroundColor: const Color(0xFF12121A).withValues(alpha: 0.85),
                        ),
                        onPressed: widget.onComplete,
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ],
                  ),
                ),

                // 3. Dynamically Positioned Pop-Up Card + Animated Bobbing Arrow
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 340),
                  curve: Curves.easeOutCubic,
                  left: 14,
                  right: 14,
                  top: _step.popupBelow
                      ? (spot.bottom + 8).clamp(safeTop + 56, size.height * 0.56)
                      : safeTop + 54,
                  bottom: _step.popupBelow
                      ? safeBottom + (_stepIndex == _kSpotlightSteps.length - 1 ? 58 : 14)
                      : (size.height - spot.top + 8).clamp(safeBottom + 14, size.height * 0.54),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment:
                        _step.popupBelow ? MainAxisAlignment.start : MainAxisAlignment.end,
                    children: [
                      if (_step.popupBelow)
                        Align(
                          alignment: Alignment(arrowAlignX, 0),
                          child: AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (_, _) => Transform.translate(
                              offset: Offset(0, -4 * _pulseCtrl.value),
                              child: _PointerArrow(
                                pointUp: true,
                                color: _step.accent,
                              ),
                            ),
                          ),
                        ),
                      Flexible(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: ScaleTransition(
                                scale: Tween(begin: 0.96, end: 1.0).animate(anim),
                                child: child,
                              ),
                            ),
                            child: Container(
                              key: ValueKey(_stepIndex),
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF13131C) : Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: _step.accent.withValues(alpha: 0.65),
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
                                  const SizedBox(height: 11),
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
                                  const SizedBox(height: 9),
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
                                      '💡 ${_step.tip}',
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
                                          icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                                          label: const Text('Next'),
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
                      if (!_step.popupBelow)
                        Align(
                          alignment: Alignment(arrowAlignX, 0),
                          child: AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (_, _) => Transform.translate(
                              offset: Offset(0, 4 * _pulseCtrl.value),
                              child: _PointerArrow(
                                pointUp: false,
                                color: _step.accent,
                              ),
                            ),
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

class _PointerArrow extends StatelessWidget {
  const _PointerArrow({required this.pointUp, required this.color});

  final bool pointUp;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(26, 14),
      painter: _ArrowPainter(pointUp: pointUp, color: color),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({required this.pointUp, required this.color});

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
  bool shouldRepaint(covariant _ArrowPainter old) =>
      old.pointUp != pointUp || old.color != color;
}

class _SpotlightCutoutPainter extends CustomPainter {
  const _SpotlightCutoutPainter({
    required this.spotlight,
    required this.accent,
    required this.pulse,
    required this.scrimOpacity,
  });

  final Rect spotlight;
  final Color accent;
  final double pulse;
  final double scrimOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addRRect(RRect.fromRectAndRadius(spotlight, const Radius.circular(22)));
    final overlay = Path.combine(PathOperation.difference, full, hole);

    // Dim everything EXCEPT the spotlight cutout!
    canvas.drawPath(
      overlay,
      Paint()..color = Colors.black.withValues(alpha: scrimOpacity),
    );

    // Soft outer pulsing glow ring
    final glowRect = spotlight.inflate(3 + pulse * 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(glowRect, const Radius.circular(25)),
      Paint()
        ..color = accent.withValues(alpha: 0.25 + pulse * 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Crisp luminous highlight box border
    canvas.drawRRect(
      RRect.fromRectAndRadius(spotlight, const Radius.circular(22)),
      Paint()
        ..color = accent.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    // Corner focus ticks for high-craft hardware-instrument look
    final cornerLen = math.min(18.0, spotlight.shortestSide * 0.22);
    final tickPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    // Top-left & bottom-right subtle accent ticks
    canvas.drawLine(
      Offset(spotlight.left + 12, spotlight.top),
      Offset(spotlight.left + 12 + cornerLen, spotlight.top),
      tickPaint,
    );
    canvas.drawLine(
      Offset(spotlight.right - 12 - cornerLen, spotlight.bottom),
      Offset(spotlight.right - 12, spotlight.bottom),
      tickPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightCutoutPainter old) =>
      old.spotlight != spotlight ||
      old.accent != accent ||
      old.pulse != pulse ||
      old.scrimOpacity != scrimOpacity;
}
