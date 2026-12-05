import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/interactive_3d_phone.dart';

/// 60-second interactive Story Mode for live judging & demo recordings.
/// Clearly labelled DEMO so it never pretends to be real study data.
class StoryModeScreen extends ConsumerStatefulWidget {
  const StoryModeScreen({super.key});

  @override
  ConsumerState<StoryModeScreen> createState() => _StoryModeScreenState();
}

class _StoryModeScreenState extends ConsumerState<StoryModeScreen> {
  int _step = 0;
  int _pulse = 0;

  static const _slides = [
    (
      '1 / 5',
      'Close your eyes.',
      'Today, every phone buzz feels identical — forcing you to pull out your screen for a 50% off coupon just as often as a call from Mom.',
      IconicTouchId.whisper,
      AlertImportance.normal,
      'Feel a flat buzz',
      Color(0xFF94A3B8),
    ),
    (
      '2 / 5',
      'Ringtones for your skin.',
      'Sparsh gives every app its own unmistakable touch: a gentle wave for Gmail, bouncy pops for WhatsApp, rising coins for UPI.',
      IconicTouchId.chaChing,
      AlertImportance.normal,
      'Feel Cha-Ching (UPI)',
      Color(0xFF8B5CF6),
    ),
    (
      '3 / 5',
      'On-device AI guards your focus.',
      'Promos are silenced automatically. When Mom writes "call me urgent", Sparsh knocks three times and sends a warm Hug — even with the screen off.',
      IconicTouchId.hug,
      AlertImportance.important,
      'Feel VIP Urgent Hug',
      Color(0xFFFF4D6D),
    ),
    (
      '4 / 5',
      'Reply & share feelings eyes-free.',
      'Swipe in Pocket Mode to send "On my way" through WhatsApp without looking — or tap a heartbeat and share it so a friend feels it in their pocket.',
      IconicTouchId.heartbeat,
      AlertImportance.normal,
      'Feel Shared Heartbeat',
      Color(0xFFE1306C),
    ),
    (
      '5 / 5',
      'Feel the world around you.',
      'Sound Sense turns doorbells and fire alarms into instant touches for deaf users — 100% on-device, zero internet permission.',
      IconicTouchId.doorbell,
      AlertImportance.normal,
      'Feel Doorbell Touch',
      Color(0xFFFB923C),
    ),
  ];

  Future<void> _playCurrent() async {
    final (_, _, _, touch, imp, _, color) = _slides[_step];
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: touch,
          importance: imp,
          tier: ref.read(effectiveTierProvider),
          strengthScale: ref.read(sparshSettingsProvider).strengthScale,
        );
    setState(() => _pulse++);
    await playWithRipple(
      ref,
      pat,
      color: color,
      isImportant: imp == AlertImportance.important,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _playCurrent());
  }

  @override
  Widget build(BuildContext context) {
    final (badge, title, body, _, imp, btnText, color) = _slides[_step];
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: AuroraBackground(
        accentColor: color,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: color.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        'DEMO · $badge',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: color,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close Story Mode',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Interactive3DPhone(
                            accentColor: color,
                            badgeEmoji: _step == 0
                                ? '📱'
                                : (_step == 1
                                    ? '💰'
                                    : (_step == 2 ? '🤗' : (_step == 3 ? '❤️' : '🔔'))),
                            badgeLabel: 'Sparsh 3D',
                            isUrgent: imp == AlertImportance.important,
                            pulseTrigger: _pulse,
                            height: 196,
                            onTap: _playCurrent,
                          ),
                          const SizedBox(height: 14),
                          GlassCard(
                            accentColor: color,
                            child: Column(
                              children: [
                                Text(title,
                                    style: textTheme.headlineSmall, textAlign: TextAlign.center),
                                const SizedBox(height: 10),
                                Text(body, style: textTheme.bodyLarge, textAlign: TextAlign.center),
                                const SizedBox(height: 14),
                                OutlinedButton.icon(
                                  onPressed: _playCurrent,
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: Text(btnText),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    if (_step > 0)
                      OutlinedButton(
                        onPressed: () {
                          setState(() => _step--);
                          _playCurrent();
                        },
                        child: const Text('Back'),
                      ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: () {
                        if (_step < _slides.length - 1) {
                          setState(() => _step++);
                          _playCurrent();
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                      icon: Icon(
                        _step < _slides.length - 1
                            ? Icons.arrow_forward_rounded
                            : Icons.check_rounded,
                      ),
                      label: Text(_step < _slides.length - 1 ? 'Next' : 'Done'),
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
}
