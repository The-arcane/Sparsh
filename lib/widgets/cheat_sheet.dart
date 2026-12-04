import 'package:flutter/material.dart';

/// Quick-reference HapticLang v1 cheat sheet modal so users & judges
/// can glance at every touch rhythm in 1 tap from anywhere in Sparsh.
void showHapticCheatSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final textTheme = Theme.of(ctx).textTheme;
      final scheme = Theme.of(ctx).colorScheme;
      return SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (_, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Text('Sparsh Touch Guide', style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'S = Short crisp tap (~60 ms)  ·  L = Long steady buzz (~224 ms)',
                style: textTheme.bodyMedium?.copyWith(color: scheme.primary),
              ),
              const SizedBox(height: 14),
              const _CheatGroup('1. How Urgent Is It?', [
                ('Low Priority', 'S'),
                ('Normal', 'L'),
                ('Urgent!', 'S – S – S'),
              ]),
              const _CheatGroup('2. Which Way To Go?', [
                ('Straight Ahead', 'L'),
                ('Turn Left', 'S – L'),
                ('Turn Right', 'L – S'),
                ('Behind You', 'L – L'),
              ]),
              const _CheatGroup('3. How Far Away?', [
                ('Very Close (<20m)', 'S'),
                ('Medium (20–100m)', 'S – S'),
                ('Far (>100m)', 'S – S – S'),
                ('You Arrived!', 'S – L'),
              ]),
              const _CheatGroup('4. Calls, Messages & Alerts', [
                ('Message (WhatsApp/SMS)', 'S – S'),
                ('Incoming Call', 'L – L'),
                ('Calendar / Reminder', 'S – L'),
                ('General Alert', 'L – S'),
                ('VIP Priority Contact', 'L – S'),
              ]),
            ],
          ),
        ),
      );
    },
  );
}

class _CheatGroup extends StatelessWidget {
  const _CheatGroup(this.title, this.rows);
  final String title;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final (label, code) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(label, style: textTheme.bodyMedium),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          code,
                          style: textTheme.labelLarge?.copyWith(color: scheme.primary),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
