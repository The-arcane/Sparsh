import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/evaluator_mode.dart';
import '../../core/providers.dart';
import '../../hapticlang/app_catalog.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../hapticlang/spec.dart';
import '../../platform/relay_bridge.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/touch_wave_canvas.dart';

/// Safe Eyes-Free Pocket Mode:
///  - Built for blind users, commuters, or anyone who wants to feel alerts, time,
///    battery, or toggle VIP-Only Quiet Shield without looking at the screen.
///  - NEVER sends outbound messages (zero risk of accidental replies in your pocket!).
///  - Includes a 1-tap "Blackout" toggle for pure AMOLED 0-pixel pocket mode.
class PocketModeScreen extends ConsumerStatefulWidget {
  const PocketModeScreen({super.key, this.events = const []});

  final List<NativeRelayEvent> events;

  @override
  ConsumerState<PocketModeScreen> createState() => _PocketModeScreenState();
}

class _PocketModeScreenState extends ConsumerState<PocketModeScreen> {
  late List<NativeRelayEvent> _events;
  int _index = 0;
  int _wavePulse = 0;
  bool _blackout = false;
  String _statusLine = 'Tap anywhere to feel your latest alert';
  Color _accent = const Color(0xFFFFB020);
  Offset? _panStart;

  @override
  void initState() {
    super.initState();
    _events = widget.events;
    if (_events.isEmpty) _loadEvents();
  }

  Future<void> _loadEvents() async {
    final loaded = await ref.read(relayBridgeProvider).getNativeEvents();
    if (mounted) setState(() => _events = loaded);
  }

  NativeRelayEvent? get _current =>
      _events.isEmpty ? null : _events[_index % _events.length];

  Future<void> _feelCurrent() async {
    final ev = _current;
    if (ev == null) {
      final pat = ref.read(iconicCompilerProvider).compile(
            touch: IconicTouchId.whisper,
            tier: ref.read(effectiveTierProvider),
            strengthScale: ref.read(sparshSettingsProvider).strengthScale,
          );
      setState(() {
        _wavePulse++;
        _accent = const Color(0xFF94A3B8);
        _statusLine = 'All quiet — when a WhatsApp or SMS arrives, tap here to feel it';
      });
      await playWithRipple(ref, pat, color: _accent);
      return;
    }
    final app = lookupApp(ev.pkg, fallbackLabel: ev.sourceLabel);
    final imp = ev.urgency == Urgency.high ? AlertImportance.important : AlertImportance.normal;
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: ev.touch,
          importance: imp,
          tier: ref.read(effectiveTierProvider),
          strengthScale: ref.read(sparshSettingsProvider).strengthScale,
        );
    setState(() {
      _wavePulse++;
      _accent = app.color;
      _statusLine = '${app.emoji} ${ev.sourceLabel} · ${iconicTouchById(ev.touch).name}';
    });
    await playWithRipple(ref, pat, color: app.color, isImportant: imp == AlertImportance.important);
  }

  Future<void> _toggleQuietShield() async {
    final settings = ref.read(sparshSettingsProvider);
    final nextQuiet = !settings.quietEnabled;
    await ref
        .read(sparshSettingsProvider.notifier)
        .update(settings.copyWith(quietEnabled: nextQuiet));
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: nextQuiet ? IconicTouchId.envelopeWave : IconicTouchId.bubblePop,
          tier: ref.read(effectiveTierProvider),
          strengthScale: settings.strengthScale,
        );
    setState(() {
      _wavePulse++;
      _accent = nextQuiet ? const Color(0xFF00D68F) : const Color(0xFFFF5A1F);
      _statusLine = nextQuiet
          ? 'VIP-Only Quiet Shield ON · noisy apps muted'
          : 'All Touches active · normal alerts restored';
    });
    await playWithRipple(ref, pat, color: _accent);
  }

  Future<void> _feelTime() async {
    final now = DateTime.now();
    var h = now.hour % 12;
    if (h == 0) h = 12;
    final segs = <HapticSegment>[];
    var cursor = 0;
    for (var i = 0; i < h ~/ 5; i++) {
      segs.add(HapticSegment(startMs: cursor, durationMs: 210, amplitude: 235));
      cursor += 320;
    }
    for (var i = 0; i < h % 5; i++) {
      segs.add(HapticSegment(startMs: cursor, durationMs: 70, amplitude: 200));
      cursor += 170;
    }
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'notification',
      segments: segs,
      baseUnitMsUsed: 70,
      humanDescription: 'Time',
    );
    setState(() {
      _wavePulse++;
      _accent = const Color(0xFF38BDF8);
      _statusLine = 'Time felt: ${now.hour}:${now.minute.toString().padLeft(2, '0')}';
    });
    await playWithRipple(ref, pat, color: _accent);
  }

  Future<void> _feelBattery() async {
    final pct = (await ref.read(hapticBridgeProvider).getBatteryPercent()) ?? 80;
    final bars = ((pct + 19) ~/ 20).clamp(1, 5);
    final segs = <HapticSegment>[
      for (var i = 0; i < bars; i++)
        HapticSegment(startMs: i * 210, durationMs: 90, amplitude: 220),
    ];
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'notification',
      segments: segs,
      baseUnitMsUsed: 70,
      humanDescription: 'Battery',
    );
    setState(() {
      _wavePulse++;
      _accent = const Color(0xFF34D399);
      _statusLine = 'Battery felt: $pct% ($bars pulses)';
    });
    await playWithRipple(ref, pat, color: _accent);
  }

  void _nextAlert() {
    if (_events.isEmpty) return;
    setState(() => _index = (_index + 1) % _events.length);
    _feelCurrent();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sparshSettingsProvider);
    final textTheme = Theme.of(context).textTheme;

    final gestureBody = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _feelCurrent,
      onDoubleTap: _feelTime,
      onLongPress: _toggleQuietShield,
      onPanStart: (d) => _panStart = d.localPosition,
      onPanEnd: (d) {
        final start = _panStart;
        _panStart = null;
        if (start == null) return;
        final v = d.velocity.pixelsPerSecond;
        if (v.dx > 320) {
          _feelBattery();
        } else if (v.dx < -320) {
          _nextAlert();
        }
      },
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              Row(
                children: [
                  const Text(
                    'POCKET MODE',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.8,
                      color: Colors.white54,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const EvaluatorInfoButton(topic: EvaluatorTopic.pocketMode, compact: true),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => setState(() => _blackout = !_blackout),
                    icon: Icon(
                      _blackout ? Icons.lightbulb_outline_rounded : Icons.dark_mode_rounded,
                      size: 18,
                      color: Colors.white70,
                    ),
                    label: Text(
                      _blackout ? 'Show Guide' : 'Blackout',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Exit Pocket Mode',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  ),
                ],
              ),

              if (!_blackout) ...[
                const SizedBox(height: 8),
                // Safe Eyes-Free Status Banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D68F).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF00D68F).withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Text(
                    '🛡️ 100% Safe Pocket Pad — feel alerts, time, battery & Quiet Shield without ever sending accidental messages.',
                    style: TextStyle(color: Colors.white, fontSize: 12.5, height: 1.35),
                  ),
                ),
                const Spacer(),
                TouchWaveCanvas(
                  color: _accent,
                  intensity: 0.85,
                  pulseTrigger: _wavePulse,
                  height: 92,
                ),
                const SizedBox(height: 16),
                Text(
                  _statusLine,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 22),
                // Clean 2x2 Safe Tactile Gesture Cards (zero outbound messaging!)
                Row(
                  children: [
                    Expanded(
                      child: _GestureTile(
                        icon: Icons.schedule_rounded,
                        gesture: 'Double-Tap',
                        result: 'Feel Time',
                        onTap: _feelTime,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _GestureTile(
                        icon: Icons.battery_charging_full_rounded,
                        gesture: 'Swipe Right',
                        result: 'Feel Battery',
                        onTap: _feelBattery,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _GestureTile(
                        icon: Icons.skip_next_rounded,
                        gesture: 'Swipe Left',
                        result: 'Next Alert',
                        onTap: _nextAlert,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _GestureTile(
                        icon: Icons.shield_outlined,
                        gesture: 'Long-Press',
                        result: settings.quietEnabled ? 'Quiet: ON' : 'Toggle Quiet',
                        onTap: _toggleQuietShield,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _feelTime,
                        icon: const Icon(Icons.schedule_rounded, size: 18),
                        label: const Text('Feel Time'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _feelBattery,
                        icon: const Icon(Icons.battery_charging_full_rounded, size: 18),
                        label: const Text('Feel Battery'),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                const Spacer(),
                const Icon(Icons.visibility_off_rounded, size: 42, color: Colors.white12),
                const SizedBox(height: 12),
                Text(
                  _statusLine,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white24, fontSize: 14),
                ),
                const Spacer(),
              ],
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: _blackout
          ? gestureBody
          : AuroraBackground(accentColor: _accent, child: gestureBody),
    );
  }
}

class _GestureTile extends StatelessWidget {
  const _GestureTile({
    required this.icon,
    required this.gesture,
    required this.result,
    required this.onTap,
  });

  final IconData icon;
  final String gesture;
  final String result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      radius: 18,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: const Color(0xFFFFB020)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  gesture,
                  style: const TextStyle(
                    color: Color(0xFFFFB020),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            result,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
