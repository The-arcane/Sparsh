import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/evaluator_mode.dart';
import '../../core/providers.dart';
import '../../core/tour_anchors.dart';
import '../../hapticlang/feeling_codec.dart';

class _TapRipple {
  const _TapRipple({required this.pos, required this.createdAt, required this.strong});
  final Offset pos;
  final DateTime createdAt;
  final bool strong;
}

/// Tab 3 · CANVAS — Full-Screen Interactive Finger-Tracking Plasma Touch Pad.
/// Every finger press spawns luminous rings right under your fingertip + live vibration,
/// then shares a 100% clean WhatsApp message with zero ugly codes!
class FeelingsScreen extends ConsumerStatefulWidget {
  const FeelingsScreen({super.key});

  @override
  ConsumerState<FeelingsScreen> createState() => _FeelingsScreenState();
}

class _FeelingsScreenState extends ConsumerState<FeelingsScreen>
    with SingleTickerProviderStateMixin {
  final _codec = const FeelingCodec();
  final _labelCtrl = TextEditingController(text: 'Thinking of you');
  final List<FeelingPulse> _recorded = [];
  final List<_TapRipple> _ripples = [];
  late final AnimationController _ticker;

  DateTime? _downAt;
  DateTime? _lastUpAt;
  bool _pressing = false;

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  void _onPadDown(TapDownDetails details) {
    HapticFeedback.mediumImpact();
    final now = DateTime.now();
    setState(() {
      _pressing = true;
      _downAt = now;
      _ripples.add(_TapRipple(pos: details.localPosition, createdAt: now, strong: false));
      _ripples.removeWhere((r) => now.difference(r.createdAt).inMilliseconds > 1100);
    });
  }

  void _onPadUp() {
    if (!_pressing || _downAt == null) return;
    final now = DateTime.now();
    final dur = now.difference(_downAt!).inMilliseconds.clamp(50, 360);
    final gap = _lastUpAt == null
        ? 0
        : _downAt!.difference(_lastUpAt!).inMilliseconds.clamp(35, 385);
    final strength = dur > 210 ? 3 : (dur > 110 ? 2 : 1);

    setState(() {
      _pressing = false;
      _lastUpAt = now;
      if (_recorded.length < 8) {
        _recorded.add(
          FeelingPulse(gapBeforeMs: gap, durationMs: dur, strength: strength),
        );
      }
    });
  }

  Future<void> _playPulses(List<FeelingPulse> pulses, String title, Color color) async {
    final pat = _codec.toPattern(
      pulses,
      tier: ref.read(effectiveTierProvider),
      label: title,
    );
    await playWithRipple(ref, pat, color: color, isImportant: true);
  }

  Future<void> _sharePulses(List<FeelingPulse> pulses, String title) async {
    final userName = ref.read(sparshSettingsProvider).userName;
    final shareText = _codec.buildShareText(
      senderName: userName.isEmpty ? 'Your friend' : userName,
      label: title,
      pulses: pulses,
    );
    await ref.read(relayBridgeProvider).shareFeeling(shareText);
  }

  Future<void> _testInvisibleDecode(List<FeelingPulse> pulses, String title) async {
    final userName = ref.read(sparshSettingsProvider).userName;
    final msg = _codec.buildShareText(
      senderName: userName.isEmpty ? 'Your friend' : userName,
      label: title,
      pulses: pulses,
    );
    final decoded = _codec.decodeFromText(msg);
    if (decoded != null) {
      await _playPulses(decoded, title, const Color(0xFFFF5A1F));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Decoded ${decoded.length} invisible pulses from clean WhatsApp text!'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sparshSettingsProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final who = settings.userName.trim().isEmpty ? 'Your friend' : settings.userName.trim();
    final activePulses = _recorded.isEmpty ? kFeelingPresets.first.pulses : _recorded;
    final activeTitle = _recorded.isEmpty
        ? kFeelingPresets.first.title
        : (_labelCtrl.text.trim().isEmpty ? 'a Feeling' : _labelCtrl.text.trim());

    return Column(
      children: [
        // Top 58%: Full-Bleed Dark Finger-Tracking Plasma Touch Pad
        Expanded(
          flex: 6,
          child: GestureDetector(
            onTapDown: _onPadDown,
            onTapUp: (_) => _onPadUp(),
            onTapCancel: _onPadUp,
            child: Container(
              key: TourAnchors.canvasPad,
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(14, 4, 14, 10),
              decoration: BoxDecoration(
                color: const Color(0xFF0A0A10),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: _pressing
                      ? scheme.primary
                      : (isDark ? const Color(0xFF262633) : const Color(0xFF2B2B36)),
                  width: _pressing ? 2 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(27),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _ticker,
                        builder: (_, _) => CustomPaint(
                          painter: _PlasmaPadPainter(
                            ripples: _ripples,
                            color: scheme.primary,
                            pressing: _pressing,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Text(
                                    'TOUCH CANVAS',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.8,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  EvaluatorInfoButton(
                                    topic: EvaluatorTopic.feelingCanvas,
                                    compact: true,
                                  ),
                                ],
                              ),
                              if (_recorded.isNotEmpty)
                                TextButton(
                                  onPressed: () => setState(() {
                                    _recorded.clear();
                                    _lastUpAt = null;
                                  }),
                                  child: const Text('Clear'),
                                ),
                            ],
                          ),
                          const Spacer(),
                          Icon(
                            Icons.touch_app_rounded,
                            size: 46,
                            color: _pressing ? scheme.primary : Colors.white30,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _recorded.isEmpty
                                ? 'Send a Feeling'
                                : '${_recorded.length} pulse${_recorded.length == 1 ? '' : 's'} recorded',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Tap or hold anywhere — short = soft · hold = warm squeeze',
                            style: TextStyle(color: Colors.white54, fontSize: 12.5),
                            textAlign: TextAlign.center,
                          ),
                          const Spacer(),
                          // Recorded pulse bar strip
                          if (_recorded.isNotEmpty)
                            Wrap(
                              spacing: 6,
                              children: [
                                for (final p in _recorded)
                                  Container(
                                    width: p.durationMs > 180 ? 30 : 14,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: scheme.primary,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Bottom 42%: Sleek Preset & Clean WhatsApp Share Dock
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF111117) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(
              top: BorderSide(
                color: isDark ? const Color(0xFF262633) : const Color(0xFFE0DDD4),
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: kFeelingPresets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final pr = kFeelingPresets[i];
                    return ActionChip(
                      avatar: Text(pr.emoji, style: const TextStyle(fontSize: 15)),
                      label: Text(pr.title),
                      onPressed: () {
                        setState(() {
                          _recorded
                            ..clear()
                            ..addAll(pr.pulses);
                          _labelCtrl.text = pr.title;
                        });
                        _playPulses(pr.pulses, pr.title, scheme.primary);
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '💛 $who sent you "$activeTitle" on Sparsh',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                'Clean WhatsApp text · touch hidden invisibly inside',
                style: textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF00D68F),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _playPulses(activePulses, activeTitle, scheme.primary),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Feel'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => _testInvisibleDecode(activePulses, activeTitle),
                    child: const Text('Test'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () => _sharePulses(activePulses, activeTitle),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text('Share'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlasmaPadPainter extends CustomPainter {
  const _PlasmaPadPainter({
    required this.ripples,
    required this.color,
    required this.pressing,
  });

  final List<_TapRipple> ripples;
  final Color color;
  final bool pressing;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle precision dot matrix grid
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.06);
    for (var x = 22.0; x < size.width; x += 32) {
      for (var y = 22.0; y < size.height; y += 32) {
        canvas.drawCircle(Offset(x, y), 1.1, dotPaint);
      }
    }

    final now = DateTime.now();
    for (final r in ripples) {
      final elapsed = now.difference(r.createdAt).inMilliseconds / 950.0;
      if (elapsed < 0 || elapsed > 1) continue;
      final eased = Curves.easeOutCubic.transform(elapsed);
      final radius = 16 + eased * 150;
      final alpha = (1.0 - elapsed) * 0.75;
      canvas.drawCircle(
        r.pos,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0 * (1.0 - elapsed * 0.6)
          ..color = color.withValues(alpha: alpha),
      );
      canvas.drawCircle(
        r.pos,
        radius * 0.45,
        Paint()
          ..color = color.withValues(alpha: alpha * 0.22),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PlasmaPadPainter old) => true;
}
