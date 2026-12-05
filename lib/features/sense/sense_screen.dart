import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/evaluator_mode.dart';
import '../../core/providers.dart';
import '../../core/tour_anchors.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../platform/relay_bridge.dart';
import '../beacon/beacon_screen.dart';

/// Tab 4 · RADAR — Full-Screen Concentric Acoustic Radar + Spatial Find My Way.
/// Completely distinct layout: circular radar stage with 4 directional sound nodes
/// surrounding the live listening core (zero stacked boxes!).
class SenseScreen extends ConsumerStatefulWidget {
  const SenseScreen({super.key});

  @override
  ConsumerState<SenseScreen> createState() => _SenseScreenState();
}

class _SenseScreenState extends ConsumerState<SenseScreen> {
  int _section = 0; // 0 = Sound Sense Radar, 1 = Find My Way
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
              if (_detections.length > 8) _detections.removeLast();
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
            content: Text('Microphone access is needed only while Sound Sense is on.'),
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
            content: Text('Sound Sense listening on-device — zero audio saved or uploaded.'),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(
                      value: 0,
                      icon: Icon(Icons.radar_rounded, size: 18),
                      label: Text('Sound Sense'),
                    ),
                    ButtonSegment(
                      value: 1,
                      icon: Icon(Icons.explore_outlined, size: 18),
                      label: Text('Find My Way'),
                    ),
                  ],
                  selected: {_section},
                  onSelectionChanged: (s) => setState(() => _section = s.first),
                ),
              ),
              const SizedBox(width: 8),
              const EvaluatorInfoButton(topic: EvaluatorTopic.soundRadar),
            ],
          ),
        ),
        Expanded(
          child: _section == 0
              ? _buildRadarStage(textTheme, scheme, isDark)
              : const BeaconScreen(),
        ),
      ],
    );
  }

  Widget _buildRadarStage(TextTheme textTheme, ColorScheme scheme, bool isDark) {
    final accent = _listening ? const Color(0xFF00D68F) : scheme.primary;
    return Column(
      children: [
        // Full-Screen Concentric Radar with 4 Sound Nodes Around Live Core
        Expanded(
          child: Center(
            child: SizedBox(
              key: TourAnchors.radarCore,
              width: 310,
              height: 310,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(310, 310),
                    painter: _RadarRingsPainter(
                      color: accent,
                      isDark: isDark,
                      rms: _listening ? _rms : 0,
                    ),
                  ),
                  // Center live listen core
                  GestureDetector(
                    onTap: _toggleSoundSense,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 108 + (_listening ? _rms * 28 : 0),
                      height: 108 + (_listening ? _rms * 28 : 0),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: _listening ? 0.24 : 0.14),
                        border: Border.all(color: accent, width: 2.2),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _listening ? Icons.graphic_eq_rounded : Icons.hearing_rounded,
                            size: 36,
                            color: accent,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _listening ? 'LISTENING' : 'TAP TO START',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // 4 Sound Nodes positioned on the radar perimeter
                  Positioned(
                    top: 6,
                    child: _RadarNode(
                      emoji: '🚨',
                      label: 'Fire Alarm',
                      color: const Color(0xFFFF2E54),
                      onTap: () => _previewSoundTouch(IconicTouchId.sos, true),
                    ),
                  ),
                  Positioned(
                    right: 4,
                    child: _RadarNode(
                      emoji: '🔔',
                      label: 'Doorbell',
                      color: const Color(0xFFFF5A1F),
                      onTap: () => _previewSoundTouch(IconicTouchId.doorbell, false),
                    ),
                  ),
                  Positioned(
                    bottom: 6,
                    child: _RadarNode(
                      emoji: '🚪',
                      label: 'Knock',
                      color: const Color(0xFF00C2FF),
                      onTap: () => _previewSoundTouch(IconicTouchId.knock, false),
                    ),
                  ),
                  Positioned(
                    left: 4,
                    child: _RadarNode(
                      emoji: '👶',
                      label: 'Baby Cry',
                      color: const Color(0xFFE1306C),
                      onTap: () => _previewSoundTouch(IconicTouchId.heartbeat, true),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Bottom minimal status & privacy bar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF111117) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(
                color: isDark ? const Color(0xFF262633) : const Color(0xFFE0DDD4),
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _detections.isNotEmpty
                    ? 'Last detected: ${_detections.first.label}'
                    : 'Tap any sound node on the radar to feel its touch',
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                '100% on-device · audio is never recorded or sent anywhere',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _toggleSoundSense,
                  icon: Icon(_listening ? Icons.stop_rounded : Icons.play_arrow_rounded),
                  label: Text(_listening ? 'Stop Sound Sense' : 'Turn On Sound Sense'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RadarNode extends StatelessWidget {
  const _RadarNode({
    required this.emoji,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? const Color(0xFF14141C) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.65), width: 1.2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RadarRingsPainter extends CustomPainter {
  const _RadarRingsPainter({
    required this.color,
    required this.isDark,
    required this.rms,
  });

  final Color color;
  final bool isDark;
  final double rms;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    for (var i = 1; i <= 3; i++) {
      final r = i * 48.0 + rms * 14.0;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = color.withValues(alpha: (isDark ? 0.26 : 0.22) * (1.2 - i * 0.25)),
      );
    }
    // Crosshair lines
    final linePaint = Paint()
      ..strokeWidth = 0.8
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.black.withValues(alpha: 0.08);
    canvas.drawLine(Offset(c.dx, 14), Offset(c.dx, size.height - 14), linePaint);
    canvas.drawLine(Offset(14, c.dy), Offset(size.width - 14, c.dy), linePaint);
  }

  @override
  bool shouldRepaint(covariant _RadarRingsPainter old) =>
      old.color != color || old.isDark != isDark || old.rms != rms;
}
