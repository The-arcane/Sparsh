import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/app_catalog.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../hapticlang/smart_reply.dart';
import '../../hapticlang/spec.dart';
import '../../platform/relay_bridge.dart';

/// Full-screen AMOLED-black eyes-free gesture pad.
/// Feel alerts, check time/battery, and send real replies via WhatsApp/Messages
/// without ever looking at the screen.
class PocketModeScreen extends ConsumerStatefulWidget {
  const PocketModeScreen({super.key, this.events = const []});

  final List<NativeRelayEvent> events;

  @override
  ConsumerState<PocketModeScreen> createState() => _PocketModeScreenState();
}

class _PocketModeScreenState extends ConsumerState<PocketModeScreen> {
  late List<NativeRelayEvent> _events;
  int _index = 0;
  String _statusLine = 'Tap anywhere to feel your latest alert';
  Offset? _panStart;

  @override
  void initState() {
    super.initState();
    _events = widget.events;
    if (_events.isEmpty) {
      _loadEvents();
    }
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
          );
      await playWithRipple(ref, pat, color: Colors.white54);
      setState(() => _statusLine = 'All quiet — no recent alerts yet');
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
    await playWithRipple(ref, pat, color: app.color, isImportant: imp == AlertImportance.important);
    setState(() {
      _statusLine = '${ev.sourceLabel} · ${iconicTouchById(ev.touch).name}';
    });
  }

  Future<void> _sendReply(String text) async {
    final ev = _current;
    final sentPat = ref.read(iconicCompilerProvider).compileSentConfirmation(
          tier: ref.read(effectiveTierProvider),
        );
    if (ev != null && ev.canReply) {
      final ok = await ref.read(relayBridgeProvider).replyToAlert(
            alertId: ev.alertId,
            text: text,
          );
      await playWithRipple(ref, sentPat, color: const Color(0xFF34D399));
      setState(() {
        _statusLine = ok
            ? 'Sent "$text" via ${ev.sourceLabel} ✓'
            : 'Reply preview: "$text" (no active chat reply open)';
      });
    } else {
      await playWithRipple(ref, sentPat, color: const Color(0xFF34D399));
      setState(() => _statusLine = 'Gesture ready: "$text" ✓');
    }
  }

  void _nextAlert() {
    if (_events.isEmpty) return;
    setState(() => _index = (_index + 1) % _events.length);
    _feelCurrent();
  }

  @override
  Widget build(BuildContext context) {
    final ev = _current;
    final smartReply = ev != null
        ? const SmartReplyEngine().primaryReplyFor(ev.replyCategory)
        : 'On my way 🚶';

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _feelCurrent,
          onDoubleTap: () => _sendReply('OK 👍'),
          onLongPress: () => _sendReply('Busy, will call you later'),
          onPanStart: (d) => _panStart = d.localPosition,
          onPanEnd: (d) {
            final start = _panStart;
            _panStart = null;
            if (start == null) return;
            final v = d.velocity.pixelsPerSecond;
            if (v.dx > 350) {
              _sendReply('On my way 🚶');
            } else if (v.dx < -350) {
              _nextAlert();
            } else if (v.dy < -350) {
              _sendReply(smartReply);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'POCKET MODE',
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                      label: const Text('Exit', style: TextStyle(color: Colors.white70)),
                    ),
                  ],
                ),
                const Spacer(),
                const Icon(Icons.touch_app_rounded, size: 64, color: Colors.white24),
                const SizedBox(height: 18),
                Text(
                  _statusLine,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 28),
                const _GestureHint('Tap', 'Feel latest alert'),
                const _GestureHint('Double-tap', 'Reply "OK 👍"'),
                const _GestureHint('Swipe right', 'Reply "On my way 🚶"'),
                _GestureHint('Swipe up', 'Smart Reply "$smartReply"'),
                const _GestureHint('Long-press', 'Reply "Busy, will call later"'),
                const _GestureHint('Swipe left', 'Next alert'),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GestureHint extends StatelessWidget {
  const _GestureHint(this.gesture, this.action);
  final String gesture;
  final String action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$gesture → ',
            style: const TextStyle(color: Color(0xFFFFB020), fontWeight: FontWeight.w700),
          ),
          Flexible(
            child: Text(
              action,
              style: const TextStyle(color: Colors.white60),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
