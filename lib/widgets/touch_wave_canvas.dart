import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 60/120fps liquid kinetic harmonic wave canvas that visibly reacts to
/// vibration intensity (Whisper Soft vs Balanced vs Pocket Strong) and pulse triggers.
class TouchWaveCanvas extends StatefulWidget {
  const TouchWaveCanvas({
    super.key,
    required this.color,
    this.intensity = 0.7, // 0.25 (whisper) .. 1.0 (pocket strong)
    this.pulseTrigger = 0,
    this.height = 96,
  });

  final Color color;
  final double intensity;
  final int pulseTrigger;
  final double height;

  @override
  State<TouchWaveCanvas> createState() => _TouchWaveCanvasState();
}

class _TouchWaveCanvasState extends State<TouchWaveCanvas>
    with TickerProviderStateMixin {
  late final AnimationController _flowCtrl;
  late final AnimationController _burstCtrl;

  @override
  void initState() {
    super.initState();
    _flowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
    _burstCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
  }

  @override
  void didUpdateWidget(covariant TouchWaveCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulseTrigger != oldWidget.pulseTrigger && widget.pulseTrigger > 0) {
      _burstCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _flowCtrl.dispose();
    _burstCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([_flowCtrl, _burstCtrl]),
          builder: (_, _) => CustomPaint(
            painter: _TouchWavePainter(
              phase: disableAnim ? 0.2 : _flowCtrl.value * math.pi * 2,
              burst: disableAnim ? 0.0 : math.sin(_burstCtrl.value * math.pi),
              intensity: widget.intensity.clamp(0.18, 1.25),
              color: widget.color,
            ),
          ),
        ),
      ),
    );
  }
}

class _TouchWavePainter extends CustomPainter {
  const _TouchWavePainter({
    required this.phase,
    required this.burst,
    required this.intensity,
    required this.color,
  });

  final double phase;
  final double burst;
  final double intensity;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final ampBase = size.height * 0.34 * intensity * (1.0 + burst * 0.72);

    // 3 layered translucent harmonic ribbons
    for (var layer = 0; layer < 3; layer++) {
      final path = Path();
      final freq = 2.0 + layer * 0.9;
      final layerAmp = ampBase * (1.0 - layer * 0.26);
      final speed = phase * (layer.isEven ? 1.0 : -1.3) + layer * 1.1;

      for (var x = 0.0; x <= size.width; x += 3) {
        final norm = x / size.width;
        // Hanning window so edges taper smoothly to zero
        final env = math.sin(norm * math.pi);
        final y = midY + math.sin(norm * math.pi * 2 * freq + speed) * layerAmp * env;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }

      // Soft glow behind primary wave
      if (layer == 0) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 9 + burst * 6
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10)
            ..color = color.withValues(alpha: (0.28 + burst * 0.25).clamp(0.0, 0.7)),
        );
      }

      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (3.2 - layer * 0.8).clamp(1.2, 3.5)
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: (0.92 - layer * 0.28).clamp(0.2, 1.0)),
      );
    }

    // Floating luminous energy dots when intensity is strong or pulsing
    if (intensity > 0.45 || burst > 0.1) {
      final count = (5 + intensity * 6).round();
      for (var i = 0; i < count; i++) {
        final t = (i / count + phase / (math.pi * 2)) % 1.0;
        final x = t * size.width;
        final env = math.sin(t * math.pi);
        final y = midY + math.sin(t * math.pi * 6 + phase * 1.5) * ampBase * 0.75 * env;
        final r = (2.0 + burst * 2.5) * env * intensity;
        if (r > 0.6) {
          canvas.drawCircle(
            Offset(x, y),
            r,
            Paint()..color = color.withValues(alpha: (0.75 * env).clamp(0.0, 0.9)),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TouchWavePainter old) =>
      old.phase != phase ||
      old.burst != burst ||
      old.intensity != intensity ||
      old.color != color;
}
