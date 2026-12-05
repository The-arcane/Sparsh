import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class GlassNavItem {
  const GlassNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.anchorKey,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final GlobalKey? anchorKey;
}

/// Crisp docked architectural navigation bar — ZERO content bleed-through,
/// precision hairline top border, solid Signal Orange active pill.
class GlassPillNav extends StatelessWidget {
  const GlassPillNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<GlassNavItem> items;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0C0C11) : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF22222E) : const Color(0xFFE0DDD4),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == selectedIndex,
                    button: true,
                    label: '${items[i].label}, tab ${i + 1} of ${items.length}',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onSelected(i);
                      },
                      child: AnimatedContainer(
                        key: items[i].anchorKey,
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          color: i == selectedIndex
                              ? scheme.primary.withValues(alpha: isDark ? 0.18 : 0.12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              i == selectedIndex ? items[i].activeIcon : items[i].icon,
                              size: 22,
                              color: i == selectedIndex
                                  ? scheme.primary
                                  : Theme.of(context).textTheme.bodyMedium?.color,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              items[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight:
                                    i == selectedIndex ? FontWeight.w800 : FontWeight.w600,
                                color: i == selectedIndex
                                    ? scheme.primary
                                    : Theme.of(context).textTheme.bodyMedium?.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
