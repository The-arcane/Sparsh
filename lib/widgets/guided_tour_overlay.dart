import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../hapticlang/iconic_touches.dart';

class _TourStep {
  const _TourStep({
    required this.tabIndex,
    required this.badge,
    required this.emoji,
    required this.title,
    required this.body,
    required this.tip,
    required this.accent,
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
  final IconicTouchId? sampleTouch;
  final String? sampleLabel;
}

const List<_TourStep> _kGuidedTourSteps = [
  _TourStep(
    tabIndex: 0,
    badge: 'PULSE · HOME',
    emoji: '🛡️',
    title: 'Your Attention Shield & Live Timeline',
    body:
        'Sparsh silently blocks promo spam while letting VIP people, OTPs, and urgent alerts reach you by distinct touch — so you never have to pull out your phone for junk.',
    tip: 'Tap 👍 or 👎 on any alert to teach Sparsh, or tap a Smart Reply chip to reply without opening the app.',
    accent: Color(0xFFFF5A1F),
    sampleTouch: IconicTouchId.envelopeWave,
    sampleLabel: 'Feel Message Wave',
  ),
  _TourStep(
    tabIndex: 0,
    badge: 'PULSE · 6 DAILY MODES',
    emoji: '⚡',
    title: '6 Everyday Tactile Superpowers',
    body:
        'Swipe the horizontal strip on Pulse for Rider Maps (feel Google Maps turns while riding), Focus Shield (face-down study), Silent Alarm (wake without waking roommates), Breathe 3D, Safe Walk, and Pocket Mode.',
    tip: 'All 6 modes work 100% offline with zero screen staring.',
    accent: Color(0xFF8B5CF6),
    sampleTouch: IconicTouchId.arrow,
    sampleLabel: 'Feel Turn Cue',
  ),
  _TourStep(
    tabIndex: 1,
    badge: '3D STUDIO · TOUCH RINGTONES',
    emoji: '📱',
    title: 'Give Every App Its Own Touch',
    body:
        'Drag the 3D phone to inspect vibrations in real time. Swipe up the studio sheet to assign 11 distinct Touch Ringtones across WhatsApp, PhonePe, Swiggy, Gmail, Instagram, and more.',
    tip: 'Try "Guess the App" inside 3D Studio to train your hand in 30 seconds!',
    accent: Color(0xFF2DD4BF),
    sampleTouch: IconicTouchId.chaChing,
    sampleLabel: 'Feel Payment Cha-Ching',
  ),
  _TourStep(
    tabIndex: 2,
    badge: 'CANVAS · EXPRESSIVE TOUCH',
    emoji: '✨',
    title: 'Draw & Send Invisible Feelings',
    body:
        'Tap or trace ripples on the dark Canvas to craft a Warm Hug, Heartbeat, or Nudge, then share it on WhatsApp or SMS. Your touch travels invisibly inside normal text — zero ugly codes!',
    tip: 'When a friend with Sparsh receives your message, their phone plays your exact touch.',
    accent: Color(0xFFFF4D6D),
    sampleTouch: IconicTouchId.hug,
    sampleLabel: 'Feel Warm Hug',
  ),
  _TourStep(
    tabIndex: 3,
    badge: 'RADAR · SOUND & WAYFINDING',
    emoji: '📡',
    title: 'Sound Sense & Find My Way',
    body:
        'Radar listens offline in phone memory for critical sounds — Fire Alarm, Doorbell, Door Knock, and Baby Cry — and vibrates immediately. Switch to Find My Way for eyes-free compass pulses to Saved Places.',
    tip: 'Zero audio is ever recorded, saved, or uploaded.',
    accent: Color(0xFF38BDF8),
    sampleTouch: IconicTouchId.sos,
    sampleLabel: 'Feel Alert Pulse',
  ),
  _TourStep(
    tabIndex: 0,
    badge: 'YOU · PERSONALIZE ANYTIME',
    emoji: '👤',
    title: 'Make Sparsh Truly Yours',
    body:
        'Tap the top-right You icon anytime to add VIP People (Warm Hug), adjust Soft / Medium / Strong touch strength, set Quiet Hours, switch Dark / Light mode, or replay this walkthrough.',
    tip: 'Bonus: Pull down Android Quick Settings to add Feel Time, Feel Battery, Sparsh Quiet, and Pocket Mode tiles!',
    accent: Color(0xFFF59E0B),
  ),
];

/// Interactive 6-step Guided Walkthrough overlay that live-switches tabs behind
/// a sleek floating card, with Skip, Back, Next, End, and Feel It controls.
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

class _GuidedTourOverlayState extends ConsumerState<GuidedTourOverlay> {
  int _stepIndex = 0;

  _TourStep get _step => _kGuidedTourSteps[_stepIndex];
  bool get _isLast => _stepIndex == _kGuidedTourSteps.length - 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onSelectTab(_step.tabIndex);
    });
  }

  void _goTo(int next) {
    final clamped = next.clamp(0, _kGuidedTourSteps.length - 1);
    setState(() => _stepIndex = clamped);
    widget.onSelectTab(_kGuidedTourSteps[clamped].tabIndex);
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
    final progress = (_stepIndex + 1) / _kGuidedTourSteps.length;

    return Positioned.fill(
      child: Material(
        color: Colors.black.withValues(alpha: isDark ? 0.68 : 0.52),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: Column(
              children: [
                // Top bar: Step counter + Skip & End quick controls
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: (isDark ? const Color(0xFF14141D) : Colors.white)
                            .withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _step.accent.withValues(alpha: 0.6)),
                      ),
                      child: Text(
                        'WALKTHROUGH · ${_stepIndex + 1} / ${_kGuidedTourSteps.length}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: _step.accent,
                        ),
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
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
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                      ),
                      onPressed: widget.onComplete,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
                const Spacer(),

                // Main Spotlight Guide Card
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Container(
                    key: ValueKey(_stepIndex),
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF13131C) : Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: _step.accent.withValues(alpha: 0.45),
                        width: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _step.accent.withValues(alpha: 0.22),
                          blurRadius: 32,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Smooth progress bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 4,
                            color: _step.accent,
                            backgroundColor: _step.accent.withValues(alpha: 0.16),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: _step.accent.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Center(
                                child: Text(_step.emoji, style: const TextStyle(fontSize: 22)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _step.badge,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.3,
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
                        const SizedBox(height: 12),
                        Text(_step.body, style: textTheme.bodyMedium),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _step.accent.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '💡 ${_step.tip}',
                            style: textTheme.bodySmall?.copyWith(
                              color: isDark ? Colors.white70 : Colors.black87,
                            ),
                          ),
                        ),
                        if (_step.sampleTouch != null) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _step.accent,
                                side: BorderSide(color: _step.accent.withValues(alpha: 0.55)),
                              ),
                              onPressed: _feelSample,
                              icon: const Icon(Icons.vibration_rounded, size: 18),
                              label: Text(_step.sampleLabel ?? 'Feel Sample Touch'),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            if (_stepIndex > 0)
                              TextButton.icon(
                                onPressed: () => _goTo(_stepIndex - 1),
                                icon: const Icon(Icons.arrow_back_rounded, size: 17),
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
                                icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                                label: const Text('Next'),
                              ),
                            ] else
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: _step.accent,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: widget.onComplete,
                                icon: const Icon(Icons.check_rounded, size: 18),
                                label: const Text('End & Start Using'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
