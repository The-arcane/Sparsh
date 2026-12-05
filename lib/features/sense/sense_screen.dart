import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/providers.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../platform/relay_bridge.dart';
import '../../widgets/glass_card.dart';
import '../beacon/beacon_screen.dart';

/// Tab 4: Sense — your phone's senses for the world around you:
///  1. Sound Sense (on-device sound-to-touch for deaf & hard-of-hearing users)
///  2. Find My Way (eyes-free directional homing to saved places)
class SenseScreen extends ConsumerStatefulWidget {
  const SenseScreen({super.key});

  @override
  ConsumerState<SenseScreen> createState() => _SenseScreenState();
}

class _SenseScreenState extends ConsumerState<SenseScreen> {
  int _section = 0; // 0 = Sound Sense, 1 = Find My Way
  bool _listening = false;
  double _rms = 0.0;
  final List<SoundSenseEvent> _detections = [];
  StreamSubscription<SoundSenseEvent>? _sub;

  @override
  void initState() {
    super.initState();
    _initSoundState();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _initSoundState() async {
    final running = await ref.read(relayBridgeProvider).isSoundSenseRunning();
    if (mounted) setState(() => _listening = running);
    if (running) _attachSoundStream();
  }

  void _attachSoundStream() {
    _sub?.cancel();
    try {
      _sub = ref.read(relayBridgeProvider).soundSenseStream().listen(
        (ev) {
          if (!mounted) return;
          if (ev.type == 'level') {
            setState(() => _rms = ev.rms);
          } else if (ev.type == 'detected') {
            setState(() {
              _detections.insert(0, ev);
              if (_detections.length > 10) _detections.removeLast();
            });
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  Future<void> _toggleSoundSense() async {
    final bridge = ref.read(relayBridgeProvider);
    if (_listening) {
      await _sub?.cancel();
      _sub = null;
      await bridge.stopSoundSense();
      if (mounted) setState(() => _listening = false);
      return;
    }

    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone access is needed only while Sound Sense is turned on.'),
          ),
        );
      }
      return;
    }

    final started = await bridge.startSoundSense();
    if (started) _attachSoundStream();
    if (mounted) {
      setState(() => _listening = started);
      if (started) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sound Sense is listening on-device — nothing is recorded or sent.'),
          ),
        );
      }
    }
  }

  Future<void> _previewSoundTouch(IconicTouchId id, bool important) async {
    final spec = iconicTouchById(id);
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: id,
          importance: important ? AlertImportance.important : AlertImportance.normal,
          tier: ref.read(effectiveTierProvider),
          strengthScale: ref.read(sparshSettingsProvider).strengthScale,
        );
    await playWithRipple(ref, pat, color: Color(spec.accentHex), isImportant: important);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sense', style: textTheme.headlineMedium),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(
                      value: 0,
                      icon: Icon(Icons.hearing_rounded),
                      label: Text('Sound Sense'),
                    ),
                    ButtonSegment(
                      value: 1,
                      icon: Icon(Icons.explore_rounded),
                      label: Text('Find My Way'),
                    ),
                  ],
                  selected: {_section},
                  onSelectionChanged: (s) => setState(() => _section = s.first),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _section == 0
              ? _buildSoundSenseBody(textTheme, scheme)
              : const BeaconScreen(),
        ),
      ],
    );
  }

  Widget _buildSoundSenseBody(TextTheme textTheme, ColorScheme scheme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
      children: [
        GlassCard(
          accentColor: _listening ? scheme.tertiary : null,
          child: Column(
            children: [
              GestureDetector(
                onTap: _toggleSoundSense,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 112 + (_listening ? _rms * 42 : 0),
                  height: 112 + (_listening ? _rms * 42 : 0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (_listening ? scheme.tertiary : scheme.primary)
                        .withValues(alpha: _listening ? 0.25 : 0.16),
                    border: Border.all(
                      color: _listening ? scheme.tertiary : scheme.primary,
                      width: 2.2,
                    ),
                  ),
                  child: Icon(
                    _listening ? Icons.graphic_eq_rounded : Icons.hearing_rounded,
                    size: 46,
                    color: _listening ? scheme.tertiary : scheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _listening ? 'Listening for real-world sounds' : 'Feel the sounds you can’t hear',
                style: textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Runs 100% on your phone. Audio is never saved or sent anywhere.',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _toggleSoundSense,
                icon: Icon(_listening ? Icons.stop_rounded : Icons.play_arrow_rounded),
                label: Text(_listening ? 'Stop Listening' : 'Turn On Sound Sense'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Text('What Sparsh Feels For You', style: textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('Tap any sound below to feel its touch.', style: textTheme.bodyMedium),
        const SizedBox(height: 10),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
          children: [
            _SoundCard(
              emoji: '🚨',
              title: 'Smoke / Fire Alarm',
              touchName: 'Urgent SOS',
              color: const Color(0xFFF43F5E),
              onTap: () => _previewSoundTouch(IconicTouchId.sos, true),
            ),
            _SoundCard(
              emoji: '🔔',
              title: 'Doorbell',
              touchName: 'Ding-Dong',
              color: const Color(0xFFFB923C),
              onTap: () => _previewSoundTouch(IconicTouchId.doorbell, false),
            ),
            _SoundCard(
              emoji: '🚪',
              title: 'Door Knock',
              touchName: 'Firm Knock',
              color: const Color(0xFF60A5FA),
              onTap: () => _previewSoundTouch(IconicTouchId.knock, false),
            ),
            _SoundCard(
              emoji: '👶',
              title: 'Baby Cry',
              touchName: 'Heartbeat',
              color: const Color(0xFFE1306C),
              onTap: () => _previewSoundTouch(IconicTouchId.heartbeat, true),
            ),
          ],
        ),

        if (_detections.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text('Recently Heard', style: textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final d in _detections)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    const Icon(Icons.notifications_active_rounded, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(d.label ?? 'Sound detected', style: textTheme.titleMedium),
                    ),
                    Text('Felt', style: textTheme.bodyMedium?.copyWith(color: scheme.primary)),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _SoundCard extends StatelessWidget {
  const _SoundCard({
    required this.emoji,
    required this.title,
    required this.touchName,
    required this.color,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String touchName;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GlassCard(
      accentColor: color,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 6),
          Text(title, style: textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(touchName, style: textTheme.bodyMedium?.copyWith(color: color)),
        ],
      ),
    );
  }
}
