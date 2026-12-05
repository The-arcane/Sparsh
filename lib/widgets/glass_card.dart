import 'package:flutter/material.dart';

/// Signature 24px translucent Aurora Glass card with subtle rim highlight & optional app-color tint.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.accentColor,
    this.radius = 24,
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
    final baseSurface = isDark
        ? const Color(0xFF12172B).withValues(alpha: 0.74)
        : Colors.white.withValues(alpha: 0.84);
    final rim = accentColor != null
        ? accentColor!.withValues(alpha: isDark ? 0.42 : 0.34)
        : (isDark
            ? Colors.white.withValues(alpha: 0.10)
            : const Color(0xFFD6C7B2).withValues(alpha: 0.65));

    final box = Container(
      decoration: BoxDecoration(
        color: baseSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: rim, width: accentColor != null ? 1.3 : 1.0),
        gradient: accentColor != null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accentColor!.withValues(alpha: isDark ? 0.14 : 0.08),
                  baseSurface,
                ],
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: (accentColor ?? Colors.black).withValues(alpha: isDark ? 0.22 : 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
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
