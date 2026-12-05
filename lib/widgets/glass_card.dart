import 'package:flutter/material.dart';

/// Machined architectural surface card (Obsidian Pulse / Swiss Paper).
/// Crisp hairline borders, subtle directional sheen, zero muddy pastel haze.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.accentColor,
    this.radius = 22,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseSurface = isDark ? const Color(0xFF111117) : Colors.white;
    final borderColor = accentColor != null
        ? accentColor!.withValues(alpha: isDark ? 0.50 : 0.35)
        : (isDark ? const Color(0xFF262633) : const Color(0xFFE0DDD4));

    final box = Container(
      decoration: BoxDecoration(
        color: baseSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: accentColor != null ? 1.2 : 1.0),
        gradient: accentColor != null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accentColor!.withValues(alpha: isDark ? 0.12 : 0.06),
                  baseSurface,
                ],
              )
            : null,
        boxShadow: isDark
            ? [
                if (accentColor != null)
                  BoxShadow(
                    color: accentColor!.withValues(alpha: 0.12),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Padding(padding: padding, child: child),
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: box,
      ),
    );
  }
}
