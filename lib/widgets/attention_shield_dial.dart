import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Precision Apple-Watch-Ultra / Whoop-style Attention Shield Dial showing
/// real-time breakdown of Important, Normal, and Silenced alerts on your phone.
class AttentionShieldDial extends StatelessWidget {
  const AttentionShieldDial({
    super.key,
    required this.importantCount,
    required this.normalCount,
    required this.silencedCount,
    required this.shieldModeLabel,
    required this.accentColor,
    required this.onTapCenter,
    this.showSpamFocus = false,
  });

  final int importantCount;
  final int normalCount;
  final int silencedCount;
  final String shieldModeLabel;
  final Color accentColor;
  final VoidCallback onTapCenter;
  final bool showSpamFocus;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final feltCount = importantCount + normalCount;
    final total = feltCount + silencedCount;
    final minsSaved = (silencedCount * 1.5).round();

    return GestureDetector(
      onTap: onTapCenter,
      child: SizedBox(
        width: 196,
        height: 196,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(196, 196),
              painter: _ShieldDialPainter(
                important: importantCount,
                normal: normalCount,
                silenced: silencedCount,
                isDark: isDark,
                accent: accentColor,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      shieldModeLabel.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.8,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      showSpamFocus
                          ? '$silencedCount'
                          : (total > 0 ? '$total' : '0'),
                      style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                        letterSpacing: -1.5,
                        color: isDark ? Colors.white : const Color(0xFF111114),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      showSpamFocus
                          ? 'Spam Blocked'
                          : (total > 0 ? 'Touches Felt' : 'Tap to Feel'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? const Color(0xFF9898A8) : const Color(0xFF5D5D69),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      showSpamFocus
                          ? (minsSaved > 0 ? '~$minsSaved min saved' : 'Auto-blocking promos')
                          : (silencedCount > 0 ? '$silencedCount quieted · tap pulse' : 'Eyes-free active'),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF00D68F),
                      ),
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
}

class _ShieldDialPainter extends CustomPainter {
  const _ShieldDialPainter({
    required this.important,
    required this.normal,
    required this.silenced,
    required this.isDark,
    required this.accent,
  });

  final int important;
  final int normal;
  final int silenced;
  final bool isDark;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 14;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle precision tick marks around outer bezel (watch-dial feel)
    const ticks = 48;
    final tickPaint = Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.14)
          : Colors.black.withValues(alpha: 0.12);
    for (var i = 0; i < ticks; i++) {
      final a = (i / ticks) * math.pi * 2 - math.pi / 2;
      final isMajor = i % 12 == 0;
      final r1 = radius + (isMajor ? 10 : 8);
      final r2 = radius + 13;
      canvas.drawLine(
        Offset(center.dx + math.cos(a) * r1, center.dy + math.sin(a) * r1),
        Offset(center.dx + math.cos(a) * r2, center.dy + math.sin(a) * r2),
        tickPaint,
      );
    }

    // Track ring
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = isDark ? const Color(0xFF1C1C26) : const Color(0xFFE7E4DC),
    );

    final total = important + normal + silenced;
    if (total == 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 1.45,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round
          ..color = accent,
      );
      return;
    }

    const gap = 0.10;
    var start = -math.pi / 2;

    void drawSegment(int count, Color color) {
      if (count <= 0) return;
      final sweep = math.max(0.12, (count / total) * (math.pi * 2) - gap);
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
      start += sweep + gap;
    }

    drawSegment(silenced, const Color(0xFF00D68F)); // Neon Mint: Silenced spam
    drawSegment(important, const Color(0xFFFF2E54)); // Signal Crimson: Important
    drawSegment(normal, const Color(0xFFFF5A1F)); // Signal Orange: Normal
  }

  @override
  bool shouldRepaint(covariant _ShieldDialPainter old) =>
      old.important != important ||
      old.normal != normal ||
      old.silenced != silenced ||
      old.isDark != isDark ||
      old.accent != accent;
}
