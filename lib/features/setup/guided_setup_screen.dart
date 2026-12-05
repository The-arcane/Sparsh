import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../hapticlang/spec.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/tactile_orb_3d.dart';
import '../../widgets/touch_wave_canvas.dart';

/// Warm, tactile-instrument 60-second Guided Setup on first launch:
///  1. Choose Simple (Touch Ringtones) vs Pro Code (feel both live!)
///  2. Optional name for greeting
///  3. Pick VIP people (zero-permission Contact Picker)
///  4. Let Sparsh feel your alerts (Notification Access + Battery setting)
///  5. Dramatic 3-card Strength Picker (Whisper Soft / Balanced / Pocket Strong) with live TouchWaveCanvas
class GuidedSetupScreen extends ConsumerStatefulWidget {
  const GuidedSetupScreen({super.key});

  @override
  ConsumerState<GuidedSetupScreen> createState() => _GuidedSetupScreenState();
}

class _GuidedSetupScreenState extends ConsumerState<GuidedSetupScreen>
    with SingleTickerProviderStateMixin {
  static const _stepAccents = [
    Color(0xFFFF5A1F), // 0: Touch Dialect
    Color(0xFFA855F7), // 1: Name
    Color(0xFFF43F5E), // 2: VIP Inner Circle
    Color(0xFF38BDF8), // 3: Alert Access
    Color(0xFF00D68F), // 4: Tactile Calibration
  ];
  static const _stepChapters = [
    'CHAPTER 1 OF 5 · TOUCH DIALECT',
    'CHAPTER 2 OF 5 · YOUR IDENTITY',
    'CHAPTER 3 OF 5 · INNER CIRCLE',
    'CHAPTER 4 OF 5 · SENSORY BRIDGE',
    'CHAPTER 5 OF 5 · TACTILE CALIBRATION',
  ];

  late final AnimationController _ambientCtrl;
  int _step = 0;
  bool _goingForward = true;
  String _feelMode = 'simple';
  final _nameCtrl = TextEditingController();
  double _strength = 0.95; // 0.55 Whisper Soft | 0.95 Balanced | 1.25 Pocket Strong
  int _orbPulse = 0;
  int _wavePulse = 0;
  bool _listenerEnabled = false;

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
    final s = ref.read(sparshSettingsProvider);
    _feelMode = s.feelMode;
    _nameCtrl.text = s.userName;
    _strength = s.strengthScale;
    _checkListener();
  }

  @override
  void dispose() {
    _ambientCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  void _stepTick({bool celebrate = false}) {
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'alarm',
      segments: celebrate
          ? const [
              HapticSegment(startMs: 0, durationMs: 50, amplitude: 185),
              HapticSegment(startMs: 85, durationMs: 110, amplitude: 255),
            ]
          : const [
              HapticSegment(startMs: 0, durationMs: 22, amplitude: 190),
            ],
      baseUnitMsUsed: 65,
      humanDescription: celebrate ? 'Setup complete' : 'Setup step',
    );
    unawaited(ref.read(hapticBridgeProvider).playPattern(pat));
  }

  Future<void> _checkListener() async {
    final ok = await ref.read(relayBridgeProvider).isListenerEnabled();
    if (mounted) setState(() => _listenerEnabled = ok);
  }

  Future<void> _feelSimplePreview({double? strengthOverride, Color? color}) async {
    final s = strengthOverride ?? _strength;
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: IconicTouchId.chaChing,
          tier: ref.read(effectiveTierProvider),
          strengthScale: s,
        );
    setState(() {
      _orbPulse++;
      _wavePulse++;
    });
    await playWithRipple(
      ref,
      pat,
      color: color ?? const Color(0xFFFFB020),
      isImportant: s >= 1.1,
    );
  }

  Future<void> _feelProPreview() async {
    final pat = ref.read(hapticCompilerProvider).compile(
          message: const NotificationMessage(
            eventType: NotifyEventType.message,
            senderTier: SenderTier.favourite,
            urgency: Urgency.normal,
          ),
          tier: ref.read(effectiveTierProvider),
          profile: ref.read(userProfileProvider),
          context: ref.read(environmentContextProvider),
        );
    setState(() => _orbPulse++);
    await playWithRipple(ref, pat, color: const Color(0xFF8B5CF6));
  }

  Future<void> _finish() async {
    try {
      final s = ref.read(sparshSettingsProvider);
      await ref.read(sparshSettingsProvider.notifier).update(
            s.copyWith(
              userName: _nameCtrl.text.trim(),
              feelMode: _feelMode,
              strengthScale: _strength,
              alertsEnabled: true,
            ),
          );
    } catch (_) {
      // Never block entering Sparsh if native sync throws.
    }
    await ref.read(onboardingCompleteProvider.notifier).complete();
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('sparsh_tour_completed') != true) {
      ref.read(activeTourProvider.notifier).state = true;
    }
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sparshSettingsProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final stepAccent = _stepAccents[_step.clamp(0, _stepAccents.length - 1)];

    return Scaffold(
      body: AuroraBackground(
        accentColor: stepAccent,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Subtle cinematic drifting stardust particles synced to step accent
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _ambientCtrl,
                builder: (_, _) => CustomPaint(
                  painter: _SetupStardustPainter(
                    phase: _ambientCtrl.value,
                    accent: stepAccent,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  children: [
                    // Glowing cinematic progress rail
                    Row(
                      children: [
                        for (var i = 0; i < 5; i++)
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              height: i == _step ? 6 : 4.5,
                              decoration: BoxDecoration(
                                color: i <= _step
                                    ? stepAccent
                                    : scheme.outline.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: i == _step
                                    ? [
                                        BoxShadow(
                                          color: stepAccent.withValues(alpha: 0.65),
                                          blurRadius: 10,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        child: Container(
                          key: ValueKey(_step),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: stepAccent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: stepAccent.withValues(alpha: 0.42)),
                          ),
                          child: Text(
                            _stepChapters[_step.clamp(0, _stepChapters.length - 1)],
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.4,
                              color: stepAccent,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 380),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) {
                          final slide = Tween<Offset>(
                            begin: Offset(_goingForward ? 0.14 : -0.14, 0),
                            end: Offset.zero,
                          ).animate(anim);
                          return FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: slide,
                              child: AnimatedBuilder(
                                animation: anim,
                                builder: (_, c) {
                                  final tilt = (1.0 - anim.value) * (_goingForward ? -0.18 : 0.18);
                                  return Transform(
                                    alignment: Alignment.center,
                                    transform: Matrix4.identity()
                                      ..setEntry(3, 2, 0.0012)
                                      ..rotateY(tilt),
                                    child: c,
                                  );
                                },
                                child: child,
                              ),
                            ),
                          );
                        },
                        child: SingleChildScrollView(
                          key: ValueKey('setup_step_$_step'),
                          child: _buildStepBody(settings, textTheme, scheme),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (_step > 0)
                          OutlinedButton(
                            onPressed: () {
                              _stepTick();
                              setState(() {
                                _goingForward = false;
                                _step--;
                              });
                            },
                            child: const Text('Back'),
                          )
                        else
                          TextButton(
                            onPressed: () {
                              _stepTick(celebrate: true);
                              _finish();
                            },
                            child: const Text('Skip'),
                          ),
                        const Spacer(),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: stepAccent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                          ),
                          onPressed: () {
                            if (_step < 4) {
                              _stepTick();
                              setState(() {
                                _goingForward = true;
                                _step++;
                              });
                              if (_step == 3) _checkListener();
                            } else {
                              _stepTick(celebrate: true);
                              _finish();
                            }
                          },
                          icon: Icon(
                            _step < 4 ? Icons.arrow_forward_rounded : Icons.auto_awesome_rounded,
                          ),
                          label: Text(_step < 4 ? 'Continue' : 'Enter Sparsh'),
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
    );
  }

  Widget _buildStepBody(SparshSettings settings, TextTheme textTheme, ColorScheme scheme) {
    switch (_step) {
      case 0:
        return Column(
          children: [
            TactileOrb3D(
              size: 136,
              pulseTrigger: _orbPulse,
              onTap: _feelSimplePreview,
              semanticLabel: 'Tap to feel Sparsh',
            ),
            const SizedBox(height: 10),
            Text('How should alerts feel?',
                style: textTheme.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              'Tap either style to feel it right now. You can switch anytime.',
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            GlassCard(
              accentColor: _feelMode == 'simple' ? scheme.primary : null,
              onTap: () {
                setState(() => _feelMode = 'simple');
                _feelSimplePreview();
              },
              child: Row(
                children: [
                  const Text('🎵', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Simple · Touch Ringtones', style: textTheme.titleMedium),
                        Text(
                          'Every app gets its own iconic feel — wave for Gmail, pops for WhatsApp. Easiest for daily use.',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  if (_feelMode == 'simple')
                    Icon(Icons.check_circle_rounded, color: scheme.primary),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              accentColor: _feelMode == 'pro' ? scheme.secondary : null,
              onTap: () {
                setState(() => _feelMode = 'pro');
                _feelProPreview();
              },
              child: Row(
                children: [
                  const Text('🔣', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pro Code · Structured Touches', style: textTheme.titleMedium),
                        Text(
                          'Short & long touch phrases encoding exact urgency, event type, and sender.',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  if (_feelMode == 'pro')
                    Icon(Icons.check_circle_rounded, color: scheme.secondary),
                ],
              ),
            ),
          ],
        );

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            const Text('👋', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 12),
            Text('What should Sparsh call you?', style: textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'Used only for your greeting and when you share a Feeling with friends. Stays 100% on your phone.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Your first name (optional)',
                hintText: 'e.g. Raunak',
                filled: true,
                fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        );

      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            const Text('🤗', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 10),
            Text('Who matters most?', style: textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'People you pick here always get the warm Hug touch — even when your screen is off or Quiet Hours are on.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () async {
                    final name = await ref.read(relayBridgeProvider).pickContact();
                    if (name != null) {
                      await ref.read(sparshSettingsProvider.notifier).addVip(name);
                    }
                  },
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('Pick from Contacts'),
                ),
                for (final quick in const ['Mom', 'Dad'])
                  ActionChip(
                    label: Text('+ $quick'),
                    onPressed: () => ref.read(sparshSettingsProvider.notifier).addVip(quick),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (settings.favourites.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final vip in settings.favourites)
                    InputChip(
                      label: Text('🤗 $vip'),
                      onDeleted: () => ref.read(sparshSettingsProvider.notifier).removeVip(vip),
                    ),
                ],
              ),
          ],
        );

      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            const Text('🔔', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 10),
            Text('Let Sparsh feel your alerts', style: textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'Sparsh reads alerts strictly in memory — zero internet, zero messages saved. Turn on alert access so Gmail, WhatsApp & UPI each get their own touch.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            GlassCard(
              accentColor: _listenerEnabled ? const Color(0xFF34D399) : scheme.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _listenerEnabled ? 'Alert access is ON ✓' : 'Alert access is off',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () async {
                      await ref.read(relayBridgeProvider).openListenerSettings();
                      await Future<void>.delayed(const Duration(seconds: 1));
                      await _checkListener();
                    },
                    icon: const Icon(Icons.notifications_active_rounded),
                    label: const Text('Allow Sparsh Alerts'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => ref.read(relayBridgeProvider).openBatterySettings(),
                    child: const Text('Keep working with screen off (Battery setting)'),
                  ),
                ],
              ),
            ),
          ],
        );

      default:
        final waveColor = _strength <= 0.7
            ? const Color(0xFF2DD4BF)
            : (_strength >= 1.1 ? const Color(0xFFFF4D6D) : const Color(0xFFFFB020));
        final waveIntensity = _strength <= 0.7 ? 0.30 : (_strength >= 1.1 ? 1.15 : 0.72);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Feel the difference', style: textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Tap each card to feel how Whisper Soft, Balanced, and Pocket Strong compare in your hand.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            GlassCard(
              accentColor: waveColor,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
              child: TouchWaveCanvas(
                color: waveColor,
                intensity: waveIntensity,
                pulseTrigger: _wavePulse,
                height: 82,
              ),
            ),
            const SizedBox(height: 14),
            _StrengthOptionCard(
              emoji: '🪶',
              title: 'Whisper Soft',
              subtitle: 'Feather-light taps for quiet rooms & desks',
              color: const Color(0xFF2DD4BF),
              selected: _strength <= 0.7,
              onTap: () {
                setState(() => _strength = 0.55);
                _feelSimplePreview(strengthOverride: 0.55, color: const Color(0xFF2DD4BF));
              },
            ),
            const SizedBox(height: 10),
            _StrengthOptionCard(
              emoji: '✨',
              title: 'Balanced',
              subtitle: 'Crisp, unmistakable everyday feel',
              color: const Color(0xFFFFB020),
              selected: _strength > 0.7 && _strength < 1.1,
              onTap: () {
                setState(() => _strength = 0.95);
                _feelSimplePreview(strengthOverride: 0.95, color: const Color(0xFFFFB020));
              },
            ),
            const SizedBox(height: 10),
            _StrengthOptionCard(
              emoji: '⚡',
              title: 'Pocket Strong',
              subtitle: 'Deep, punchy pulses you feel through jeans',
              color: const Color(0xFFFF4D6D),
              selected: _strength >= 1.1,
              onTap: () {
                setState(() => _strength = 1.25);
                _feelSimplePreview(strengthOverride: 1.25, color: const Color(0xFFFF4D6D));
              },
            ),
          ],
        );
    }
  }
}

class _StrengthOptionCard extends StatelessWidget {
  const _StrengthOptionCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GlassCard(
      accentColor: selected ? color : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                Text(subtitle, style: textTheme.bodyMedium),
              ],
            ),
          ),
          Icon(
            selected ? Icons.check_circle_rounded : Icons.play_circle_outline_rounded,
            color: selected ? color : Theme.of(context).colorScheme.outline,
          ),
        ],
      ),
    );
  }
}

class _SetupStardustPainter extends CustomPainter {
  const _SetupStardustPainter({required this.phase, required this.accent});

  final double phase;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final t = phase * math.pi * 2;
    for (var i = 0; i < 18; i++) {
      final seed = i * 1.37;
      final x = ((math.sin(seed * 3.1 + t * 0.25) * 0.5 + 0.5) * size.width);
      final y = ((i / 18.0 + phase * (0.18 + (i % 3) * 0.08)) % 1.0) * size.height;
      final alpha = (0.12 + 0.26 * (math.sin(t + seed) * 0.5 + 0.5)).clamp(0.05, 0.4);
      final radius = (i % 4 == 0) ? 2.6 : 1.5;
      canvas.drawCircle(
        Offset(x, y),
        radius,
        Paint()..color = (i.isEven ? accent : Colors.white).withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SetupStardustPainter old) =>
      old.phase != phase || old.accent != accent;
}
