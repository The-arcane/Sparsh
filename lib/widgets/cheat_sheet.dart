import 'package:flutter/material.dart';

/// Quick-reference Sparsh Touch Guide built around intuitive real-world metaphors
/// (zero Morse-code feel) so anyone understands Sparsh in 60 seconds.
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
          initialChildSize: 0.68,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (_, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Text('Sparsh Touch Guide', style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'No Morse code to memorize — every feel mirrors a real-world gesture.',
                style: textTheme.bodyMedium?.copyWith(color: scheme.primary),
              ),
              const SizedBox(height: 14),
              const _CheatGroup('1. How Urgent Is It?', [
                ('Low Priority', '1 whisper tap'),
                ('Normal', '1 calm pulse'),
                ('Urgent!', '3 fast knocks'),
              ]),
              const _CheatGroup('2. Which Way To Go?', [
                ('Straight Ahead', '1 firm forward'),
                ('Turn Left', 'Tap → Sweep'),
                ('Turn Right', 'Sweep → Tap'),
                ('Behind You', '2 heavy pulses'),
              ]),
              const _CheatGroup('3. How Far Away? (Sonar)', [
                ('Very Close (<20m)', '1 sonar tap'),
                ('Medium (20–100m)', '2 sonar taps'),
                ('Far (>100m)', '3 sonar taps'),
                ('You Arrived!', 'Arrival rise'),
              ]),
              const _CheatGroup('4. Calls, Chats & VIPs', [
                ('WhatsApp / SMS', 'Chat double-tap'),
                ('Incoming Call', 'Double ring'),
                ('Calendar / Alarm', 'Chime rise'),
                ('VIP Contact', 'VIP heartbeat'),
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
              for (final (label, cue) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: Text(label, style: textTheme.bodyMedium)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          cue,
                          style: textTheme.labelLarge?.copyWith(color: scheme.primary, fontSize: 12.5),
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
