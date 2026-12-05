import 'package:flutter/material.dart';

/// GPU-cached static architectural ambient backdrop (Obsidian Pulse in Dark, Swiss Paper in Light).
/// Zero nonstop 60fps full-screen repaints — eliminates SurfaceFlinger BLASTBufferQueue pressure
/// and saves battery while keeping focused 3D/wave instruments silky smooth at 120fps!
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({
    super.key,
    required this.child,
    this.accentColor,
  });

  final Widget child;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseBg = isDark ? const Color(0xFF060609) : const Color(0xFFF5F4F0);
    final accent = accentColor ?? const Color(0xFFFF5A1F);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: baseBg,
        gradient: RadialGradient(
          center: const Alignment(0.0, -0.85),
          radius: 1.15,
          colors: [
            accent.withValues(alpha: isDark ? 0.14 : 0.06),
            baseBg,
          ],
        ),
      ),
      child: child,
    );
  }
}
