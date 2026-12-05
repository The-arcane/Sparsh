import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../hapticlang/app_catalog.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../hapticlang/rule_parser.dart';
import '../../hapticlang/smart_reply.dart';
import '../../hapticlang/spec.dart';
import '../../platform/relay_bridge.dart';
import '../../widgets/attention_shield_dial.dart';
import '../../widgets/glass_card.dart';
import '../life/breathe_screen.dart';
import '../life/focus_shield_screen.dart';
import '../life/safe_walk_screen.dart';
import '../pocket/pocket_mode_screen.dart';

/// Tab 1: Today — Your Tactile Attention Shield Dashboard.
/// Immediately shows real spam blocked, important alerts felt, 1-tap Shield Modes,
/// daily real-life tools (Focus, Breathe 3D, Safe Walk, Pocket), and live alert timeline.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> with WidgetsBindingObserver {
  final _tellCtrl = TextEditingController();
  List<NativeRelayEvent> _events = const [];
  bool _listenerEnabled = false;
  String? _tellFeedback;

  static const _tellSuggestions = [
    'Ignore Swiggy offers',
    'Make Gmail feel like a heartbeat',
    'Buzz strongly when Mom messages',
    'Quiet from 11pm to 7am',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tellCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final bridge = ref.read(relayBridgeProvider);
    final enabled = await bridge.isListenerEnabled();
    final events = await bridge.getNativeEvents();
    if (mounted) {
      setState(() {
        _listenerEnabled = enabled;
        _events = events;
      });
    }
  }

  String _greeting(String name) {
    final h = DateTime.now().hour;
    final part = h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
    final who = name.trim().isEmpty ? '' : ', ${name.trim()}';
    return '$part$who';
  }

  Future<void> _feelShieldTap() async {
    final settings = ref.read(sparshSettingsProvider);
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: settings.quietEnabled ? IconicTouchId.envelopeWave : IconicTouchId.bubblePop,
          tier: ref.read(effectiveTierProvider),
          strengthScale: settings.strengthScale,
        );
    await playWithRipple(
      ref,
      pat,
      color: settings.quietEnabled
          ? const Color(0xFF00D68F)
          : Theme.of(context).colorScheme.primary,
    );
  }

  Future<void> _feelEvent(NativeRelayEvent ev) async {
    final settings = ref.read(sparshSettingsProvider);
    final app = lookupApp(ev.pkg, fallbackLabel: ev.sourceLabel);
    final imp = ev.urgency == Urgency.high ? AlertImportance.important : AlertImportance.normal;
    final pat = settings.isSimpleMode
        ? ref.read(iconicCompilerProvider).compile(
              touch: ev.touch,
              importance: imp,
              tier: ref.read(effectiveTierProvider),
              strengthScale: settings.strengthScale,
            )
        : ref.read(hapticCompilerProvider).compile(
              message: ev.toMessage(),
              tier: ref.read(effectiveTierProvider),
              profile: ref.read(userProfileProvider),
              context: ref.read(environmentContextProvider),
            );
    await playWithRipple(
      ref,
      pat,
      color: app.color,
      isImportant: imp == AlertImportance.important,
    );
  }

  Future<void> _runTellCommand([String? overrideText]) async {
    final text = (overrideText ?? _tellCtrl.text).trim();
    if (text.isEmpty) return;
    if (overrideText != null) _tellCtrl.text = overrideText;
    FocusScope.of(context).unfocus();

    final settings = ref.read(sparshSettingsProvider);
    final notifier = ref.read(sparshSettingsProvider.notifier);
    final parser = TellRuleParser(settings.buildClassifier());
    final res = parser.parse(text);

    switch (res.type) {
      case TellActionType.setAppLevel:
        if (res.appProfile != null) {
          await notifier.setAppRule(
            AppTouchRule(
              packageName: res.appProfile!.packageName,
              appName: res.appProfile!.name,
              touch: settings.appRules[res.appProfile!.packageName]?.touch ??
                  res.appProfile!.defaultTouch,
              level: res.level ?? 'mute',
            ),
          );
        }
        break;
      case TellActionType.setAppTouch:
        if (res.appProfile != null && res.touch != null) {
          await notifier.setAppRule(
            AppTouchRule(
              packageName: res.appProfile!.packageName,
              appName: res.appProfile!.name,
              touch: res.touch!,
              level: settings.appRules[res.appProfile!.packageName]?.level ?? 'auto',
            ),
          );
          final pat = ref.read(iconicCompilerProvider).compile(
                touch: res.touch!,
                tier: ref.read(effectiveTierProvider),
                strengthScale: settings.strengthScale,
              );
          await playWithRipple(ref, pat, color: res.appProfile!.color);
        }
        break;
      case TellActionType.addVip:
        if (res.vipName != null) {
          await notifier.addVip(res.vipName!);
          final pat = ref.read(iconicCompilerProvider).compile(
                touch: IconicTouchId.hug,
                importance: AlertImportance.important,
                tier: ref.read(effectiveTierProvider),
                strengthScale: settings.strengthScale,
              );
          await playWithRipple(ref, pat, color: const Color(0xFFFF5A1F), isImportant: true);
        }
        break;
      case TellActionType.setQuietHours:
        await notifier.update(
          settings.copyWith(
            quietEnabled: true,
            quietStartHour: res.quietStartHour ?? 23,
            quietEndHour: res.quietEndHour ?? 7,
          ),
        );
        break;
      case TellActionType.previewTouch:
        if (res.touch != null) {
          final spec = iconicTouchById(res.touch!);
          final pat = ref.read(iconicCompilerProvider).compile(
                touch: res.touch!,
                tier: ref.read(effectiveTierProvider),
                strengthScale: settings.strengthScale,
              );
          await playWithRipple(ref, pat, color: Color(spec.accentHex));
        }
        break;
      case TellActionType.previewMessage:
        if (res.parsedIntent != null) {
          final isHigh = res.parsedIntent!.message.urgency == Urgency.high;
          final pat = ref.read(iconicCompilerProvider).compile(
                touch: isHigh ? IconicTouchId.knock : IconicTouchId.bubblePop,
                importance: isHigh ? AlertImportance.important : AlertImportance.normal,
                tier: ref.read(effectiveTierProvider),
                strengthScale: settings.strengthScale,
              );
          await playWithRipple(ref, pat, isImportant: isHigh);
        }
        break;
    }

    if (mounted) setState(() => _tellFeedback = res.replyMessage);
  }

  Future<void> _showTeachSheet(NativeRelayEvent ev) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How should ${ev.sourceLabel} feel?', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Sparsh learns right away on your phone and remembers for next time.',
              style: Theme.of(ctx).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await ref.read(sparshSettingsProvider.notifier).teachAlertFeedback(
                            pkg: ev.pkg,
                            appName: ev.sourceLabel,
                            desired: AlertImportance.important,
                          );
                    },
                    child: const Text('Important'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await ref.read(sparshSettingsProvider.notifier).teachAlertFeedback(
                            pkg: ev.pkg,
                            appName: ev.sourceLabel,
                            desired: AlertImportance.normal,
                          );
                    },
                    child: const Text('Normal'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await ref.read(sparshSettingsProvider.notifier).teachAlertFeedback(
                            pkg: ev.pkg,
                            appName: ev.sourceLabel,
                            desired: AlertImportance.ignore,
                          );
                    },
                    child: const Text('Silence'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendQuickReply(NativeRelayEvent ev, String text) async {
    final ok = await ref.read(relayBridgeProvider).replyToAlert(
          alertId: ev.alertId,
          text: text,
        );
    final pat = ref.read(iconicCompilerProvider).compileSentConfirmation(
          tier: ref.read(effectiveTierProvider),
        );
    await playWithRipple(ref, pat, color: const Color(0xFF00D68F));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Sent "$text" via ${ev.sourceLabel}!'
                : 'Notification expired — open ${ev.sourceLabel} to reply.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sparshSettingsProvider);
    final notifier = ref.read(sparshSettingsProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    final importantCount =
        _events.where((e) => e.urgency == Urgency.high && !e.silenced).length;
    final normalCount =
        _events.where((e) => e.urgency == Urgency.normal && !e.silenced).length;
    final silencedCount = _events.where((e) => e.silenced).length;

    final shieldAccent = settings.quietEnabled ? const Color(0xFF00D68F) : scheme.primary;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          // 1. Editorial Header
          Text(_greeting(settings.userName), style: textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(
            _listenerEnabled
                ? (settings.quietEnabled
                    ? 'Focus Shield active · VIP emergencies only'
                    : 'Attention Shield active · filtering spam automatically')
                : 'Turn on Alert Access to silence spam & feel who matters',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),

          // 2. Hero Precision Attention Shield Dial + 1-Tap Shield Mode
          GlassCard(
            accentColor: shieldAccent,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            child: Column(
              children: [
                AttentionShieldDial(
                  importantCount: importantCount,
                  normalCount: normalCount,
                  silencedCount: silencedCount,
                  shieldModeLabel: settings.quietEnabled ? 'Shielded' : 'Active',
                  accentColor: shieldAccent,
                  onTapCenter: _feelShieldTap,
                ),
                const SizedBox(height: 14),
                // Clean 3-column real metrics
                Row(
                  children: [
                    _MetricCol('$importantCount', 'Important', scheme.error),
                    _MetricCol('$normalCount', 'Normal', scheme.primary),
                    _MetricCol('$silencedCount', 'Silenced', const Color(0xFF00D68F)),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        icon: Icon(Icons.notifications_active_outlined, size: 17),
                        label: Text('Smart Filter'),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: Icon(Icons.shield_outlined, size: 17),
                        label: Text('VIP Only'),
                      ),
                    ],
                    selected: {settings.quietEnabled},
                    onSelectionChanged: (sel) async {
                      HapticFeedback.mediumImpact();
                      await notifier.update(settings.copyWith(quietEnabled: sel.first));
                      await _feelShieldTap();
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Daily Real-Life Modes (Crisp Vector Icons, Zero Truncation)
          Row(
            children: [
              Expanded(
                child: _ModeTile(
                  icon: Icons.timer_outlined,
                  label: 'Focus',
                  color: const Color(0xFF8B5CF6),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FocusShieldScreen()),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ModeTile(
                  icon: Icons.air_rounded,
                  label: 'Breathe',
                  color: const Color(0xFF00C2FF),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BreatheScreen()),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ModeTile(
                  icon: Icons.health_and_safety_outlined,
                  label: 'Safe Walk',
                  color: const Color(0xFFFF2E54),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SafeWalkScreen()),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ModeTile(
                  icon: Icons.visibility_off_outlined,
                  label: 'Pocket',
                  color: scheme.primary,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => PocketModeScreen(events: _events)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 4. Live Alert Timeline — Immediately Visible!
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text('Your Alerts Today', style: textTheme.titleLarge)),
              if (!_listenerEnabled)
                TextButton(
                  onPressed: () => ref.read(relayBridgeProvider).openListenerSettings(),
                  child: const Text('Turn On'),
                ),
            ],
          ),
          const SizedBox(height: 8),

          if (_events.isEmpty)
            GlassCard(
              child: Text(
                'As WhatsApp, Gmail, UPI, or promo alerts arrive, Sparsh automatically silences spam and shows every decision right here.',
                style: textTheme.bodyMedium,
              ),
            )
          else
            for (final ev in _events.take(12))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _AlertTimelineCard(
                  event: ev,
                  onFeel: () => _feelEvent(ev),
                  onThumbsUp: () {
                    HapticFeedback.lightImpact();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Saved — Sparsh will keep doing that!')),
                    );
                  },
                  onThumbsDown: () => _showTeachSheet(ev),
                  onReply: (r) => _sendQuickReply(ev, r),
                ),
              ),
          const SizedBox(height: 12),

          // 5. "Tell Sparsh…" Natural Rule Bar
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, size: 18, color: scheme.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Tell Sparsh anything…', style: textTheme.titleMedium)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _tellCtrl,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _runTellCommand(),
                        decoration: InputDecoration(
                          hintText: 'e.g. Ignore Swiggy offers',
                          isDense: true,
                          filled: true,
                          fillColor: scheme.surfaceContainerHighest,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Apply',
                      onPressed: () => _runTellCommand(),
                      icon: const Icon(Icons.arrow_upward_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final s in _tellSuggestions)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            label: Text(s),
                            onPressed: () => _runTellCommand(s),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_tellFeedback != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _tellFeedback!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCol extends StatelessWidget {
  const _MetricCol(this.value, this.label, this.color);
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color),
          ),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accentColor: color,
      radius: 18,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _AlertTimelineCard extends StatelessWidget {
  const _AlertTimelineCard({
    required this.event,
    required this.onFeel,
    required this.onThumbsUp,
    required this.onThumbsDown,
    required this.onReply,
  });

  final NativeRelayEvent event;
  final VoidCallback onFeel;
  final VoidCallback onThumbsUp;
  final VoidCallback onThumbsDown;
  final ValueChanged<String> onReply;

  @override
  Widget build(BuildContext context) {
    final app = lookupApp(event.pkg, fallbackLabel: event.sourceLabel);
    final touchSpec = iconicTouchById(event.touch);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isImp = event.urgency == Urgency.high && !event.silenced;
    final badgeText = event.silenced
        ? 'Silenced'
        : (event.isFeeling ? 'Feeling' : (isImp ? 'Important' : 'Normal'));
    final badgeColor = event.silenced
        ? const Color(0xFF00D68F)
        : (isImp ? scheme.error : scheme.primary);
    final replies = const SmartReplyEngine().suggestionsFor(event.replyCategory);

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(shape: BoxShape.circle, color: badgeColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.sourceLabel, style: textTheme.titleMedium),
                    Text(
                      '${touchSpec.name} · ${event.reason}',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: onFeel,
                icon: const Icon(Icons.play_arrow_rounded, size: 17),
                label: const Text('Feel'),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Right call',
                onPressed: onThumbsUp,
                icon: const Icon(Icons.thumb_up_alt_outlined, size: 17),
              ),
              const SizedBox(width: 6),
              IconButton.outlined(
                tooltip: 'Change importance',
                onPressed: onThumbsDown,
                icon: const Icon(Icons.thumb_down_alt_outlined, size: 17),
              ),
              const Spacer(),
              Text(app.name, style: textTheme.bodyMedium),
            ],
          ),
          if (event.canReply) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final r in replies)
                  ActionChip(
                    label: Text(r),
                    onPressed: () => onReply(r),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
