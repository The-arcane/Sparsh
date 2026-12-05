import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../hapticlang/spec.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/tactile_orb_3d.dart';

/// Warm 60-second Guided Setup on first launch:
///  1. Choose Simple (Touch Ringtones) vs Pro Code (feel both live!)
///  2. Optional name for greeting
///  3. Pick VIP people (zero-permission Contact Picker)
///  4. Let Sparsh feel your alerts (Notification Access + Battery setting)
///  5. Comfort strength slider & enter Sparsh
class GuidedSetupScreen extends ConsumerStatefulWidget {
  const GuidedSetupScreen({super.key});

  @override
  ConsumerState<GuidedSetupScreen> createState() => _GuidedSetupScreenState();
}

class _GuidedSetupScreenState extends ConsumerState<GuidedSetupScreen> {
  int _step = 0;
  String _feelMode = 'simple';
  final _nameCtrl = TextEditingController();
  double _strength = 1.0;
  int _orbPulse = 0;
  bool _listenerEnabled = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(sparshSettingsProvider);
    _feelMode = s.feelMode;
    _nameCtrl.text = s.userName;
    _strength = s.strengthScale;
    _checkListener();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkListener() async {
    final ok = await ref.read(relayBridgeProvider).isListenerEnabled();
    if (mounted) setState(() => _listenerEnabled = ok);
  }

  Future<void> _feelSimplePreview() async {
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: IconicTouchId.envelopeWave,
          tier: ref.read(effectiveTierProvider),
          strengthScale: _strength,
        );
    setState(() => _orbPulse++);
    await playWithRipple(ref, pat, color: const Color(0xFFFFB020));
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
    final s = ref.read(sparshSettingsProvider);
    await ref.read(sparshSettingsProvider.notifier).update(
          s.copyWith(
            userName: _nameCtrl.text.trim(),
            feelMode: _feelMode,
            strengthScale: _strength,
            alertsEnabled: true,
          ),
        );
    await ref.read(onboardingCompleteProvider.notifier).complete();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sparshSettingsProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              children: [
                // Progress dots
                Row(
                  children: [
                    for (var i = 0; i < 5; i++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          height: 5,
                          decoration: BoxDecoration(
                            color: i <= _step
                                ? scheme.primary
                                : scheme.outline.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    child: _buildStepBody(settings, textTheme, scheme),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (_step > 0)
                      OutlinedButton(
                        onPressed: () => setState(() => _step--),
                        child: const Text('Back'),
                      )
                    else
                      TextButton(
                        onPressed: _finish,
                        child: const Text('Skip'),
                      ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: () {
                        if (_step < 4) {
                          setState(() => _step++);
                          if (_step == 3) _checkListener();
                        } else {
                          _finish();
                        }
                      },
                      icon: Icon(
                        _step < 4 ? Icons.arrow_forward_rounded : Icons.check_rounded,
                      ),
                      label: Text(_step < 4 ? 'Continue' : 'Start Using Sparsh'),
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
            Text('How should alerts feel?', style: textTheme.headlineSmall, textAlign: TextAlign.center),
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
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            const Text('✨', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 10),
            Text('How strong should it feel?', style: textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'Slide until the vibration feels comfortable in your hand or pocket.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            GlassCard(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Softer', style: textTheme.bodyMedium),
                      Text(
                        _strength < 0.85
                            ? 'Gentle'
                            : (_strength > 1.1 ? 'Strong' : 'Balanced'),
                        style: textTheme.titleMedium?.copyWith(color: scheme.primary),
                      ),
                      Text('Stronger', style: textTheme.bodyMedium),
                    ],
                  ),
                  Slider(
                    value: _strength,
                    min: 0.6,
                    max: 1.25,
                    divisions: 6,
                    onChanged: (v) => setState(() => _strength = v),
                    onChangeEnd: (_) => _feelSimplePreview(),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _feelSimplePreview,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Feel Sample Touch'),
                  ),
                ],
              ),
            ),
          ],
        );
    }
  }
}
