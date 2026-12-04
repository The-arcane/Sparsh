import 'package:flutter/material.dart';

import '../hapticlang/spec.dart';

/// Signature Tactile Minimalism waveform component.
/// Displays compiled pulse segments (width = duration, height = amplitude) with
/// an optional live playhead synced to real playback time and a TalkBack description.
class HapticWaveformView extends StatelessWidget {
  const HapticWaveformView({
    super.key,
    required this.pattern,
    this.progress, // 0.0..1.0 when playing, null when idle
    this.height = 76,
    this.isUrgent = false,
  });

  final HapticPattern pattern;
  final double? progress;
  final double height;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final activeColor = isUrgent ? scheme.error : scheme.primary;

    return Semantics(
      label: 'Haptic waveform, ${pattern.totalMs} milliseconds: ${pattern.humanDescription}',
      child: Container(
        height: height,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.outline),
        ),
        child: CustomPaint(
          painter: _WaveformPainter(
            pattern: pattern,
            progress: reducedMotion ? null : progress,
            activeColor: activeColor,
            inactiveColor: scheme.onSurface.withValues(alpha: 0.25),
            baselineColor: scheme.outline,
          ),
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  const _WaveformPainter({
    required this.pattern,
    required this.progress,
    required this.activeColor,
    required this.inactiveColor,
    required this.baselineColor,
  });

  final HapticPattern pattern;
  final double? progress;
  final Color activeColor;
  final Color inactiveColor;
  final Color baselineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final baselinePaint = Paint()
      ..color = baselineColor
      ..strokeWidth = 1;
    final baselineY = size.height - 4;
    canvas.drawLine(Offset(0, baselineY), Offset(size.width, baselineY), baselinePaint);

    final totalMs = pattern.totalMs;
    if (totalMs <= 0 || pattern.segments.isEmpty) return;

    final playheadMs = progress != null ? progress!.clamp(0.0, 1.0) * totalMs : null;

    for (final seg in pattern.segments) {
      final left = (seg.startMs / totalMs) * size.width;
      final width = ((seg.durationMs / totalMs) * size.width).clamp(4.0, size.width);
      final ampNorm = (seg.amplitude / 255.0).clamp(0.2, 1.0);
      final barHeight = (size.height - 10) * ampNorm;
      final top = baselineY - barHeight;

      final isActive = playheadMs == null || seg.startMs <= playheadMs;
      final paint = Paint()
        ..color = isActive ? activeColor : inactiveColor
        ..style = PaintingStyle.fill;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, width, barHeight),
        const Radius.circular(4),
      );
      canvas.drawRRect(rect, paint);
    }

    if (playheadMs != null) {
      final x = (playheadMs / totalMs) * size.width;
      final playheadPaint = Paint()
        ..color = activeColor
        ..strokeWidth = 2;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), playheadPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) =>
      oldDelegate.pattern != pattern ||
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor;
}
