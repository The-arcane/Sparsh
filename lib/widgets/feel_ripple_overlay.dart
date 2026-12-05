import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';

/// "See What You Feel" — full-screen soft glowing ripple synced to every vibration.
/// Helps deaf/low-vision users see the strength of every touch and makes live demos unforgettable.
class FeelRippleOverlay extends ConsumerStatefulWidget {
  const FeelRippleOverlay({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<FeelRippleOverlay> createState() => _FeelRippleOverlayState();
}

class _FeelRippleOverlayState extends ConsumerState<FeelRippleOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  int _lastSignalId = -1;
  Color _color = const Color(0xFFFFB020);
  bool _isImportant = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final signal = ref.watch(feelRippleProvider);
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (signal != null && signal.id != _lastSignalId && !disableAnim) {
      _lastSignalId = signal.id;
      _color = signal.color;
      _isImportant = signal.isImportant;
      _ctrl.duration = Duration(milliseconds: signal.durationMs.clamp(500, 1800));
      _ctrl.forward(from: 0);
    }

    return Stack(
      children: [
        widget.child,
        if (!disableAnim)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, _) {
                  if (!_ctrl.isAnimating) return const SizedBox.shrink();
                  return CustomPaint(
                    painter: _ScreenRipplePainter(
                      progress: _ctrl.value,
                      color: _color,
                      isImportant: _isImportant,
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _ScreenRipplePainter extends CustomPainter {
  const _ScreenRipplePainter({
    required this.progress,
    required this.color,
    required this.isImportant,
  });

  final double progress;
  final Color color;
  final bool isImportant;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.36);
    final maxR = size.longestSide * 0.72;
    final rings = isImportant ? 3 : 2;

    for (var i = 0; i < rings; i++) {
      final p = ((progress - i * 0.16) / 0.84).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      final eased = Curves.easeOutCubic.transform(p);
      final r = 40 + eased * maxR;
      final alpha = (1.0 - p) * (isImportant ? 0.42 : 0.28);

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (isImportant ? 4.5 : 3.0) * (1.0 - p * 0.5)
        ..color = color.withValues(alpha: alpha);
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScreenRipplePainter old) =>
      old.progress != progress || old.color != color || old.isImportant != isImportant;
}
