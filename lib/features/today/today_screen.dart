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
import '../../widgets/glass_card.dart';
import '../../widgets/interactive_3d_phone.dart';
import '../life/breathe_screen.dart';
import '../life/focus_shield_screen.dart';
import '../life/safe_walk_screen.dart';
import '../pocket/pocket_mode_screen.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> with WidgetsBindingObserver {
  final _tellCtrl = TextEditingController();
  List<NativeRelayEvent> _events = const [];
  bool _listenerEnabled = false;
  int _orbPulse = 0;
  int _orbDemoIdx = 0;
  String? _tellFeedback;
  Color _phoneAccent = const Color(0xFFFFB020);
  String _phoneEmoji = '✨';
  String _phoneLabel = 'Tap or Drag 3D';
  bool _phoneUrgent = false;

  static const _orbCycle = [
    (IconicTouchId.hug, AlertImportance.important, '🤗', 'VIP Hug', Color(0xFFFFB020)),
    (IconicTouchId.bubblePop, AlertImportance.normal, '💬', 'WhatsApp', Color(0xFF25D366)),
    (IconicTouchId.envelopeWave, AlertImportance.normal, '✉️', 'Gmail Wave', Color(0xFFEA4335)),
    (IconicTouchId.chaChing, AlertImportance.important, '💰', 'UPI Coins', Color(0xFF8B5CF6)),
    (IconicTouchId.doorbell, AlertImportance.normal, '🔔', 'Doorbell', Color(0xFFFC8019)),
  ];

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
    final emoji = h < 12 ? '☀️' : (h < 17 ? '🌤️' : '🌙');
    final who = name.trim().isEmpty ? '' : ', ${name.trim()}';
    return '$part$who $emoji';
  }

  Future<void> _feelOrb() async {
    final settings = ref.read(sparshSettingsProvider);
    final (touch, imp, emoji, label, color) = _orbCycle[_orbDemoIdx];
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: touch,
          importance: imp,
          tier: ref.read(effectiveTierProvider),
          strengthScale: settings.strengthScale,
        );
    setState(() {
      _orbPulse++;
      _orbDemoIdx = (_orbDemoIdx + 1) % _orbCycle.length;
      _phoneAccent = color;
      _phoneEmoji = emoji;
      _phoneLabel = label;
      _phoneUrgent = imp == AlertImportance.important;
    });
    await playWithRipple(
      ref,
      pat,
      color: color,
      isImportant: imp == AlertImportance.important,
    );
  }

  Future<void> _feelTime() async {
    final now = DateTime.now();
    var h = now.hour % 12;
    if (h == 0) h = 12;
    final fives = h ~/ 5;
    final ones = h % 5;
    final segs = <HapticSegment>[];
    var cursor = 0;
    for (var i = 0; i < fives; i++) {
      segs.add(HapticSegment(startMs: cursor, durationMs: 210, amplitude: 235));
      cursor += 320;
    }
    for (var i = 0; i < ones; i++) {
      segs.add(HapticSegment(startMs: cursor, durationMs: 70, amplitude: 200));
      cursor += 170;
    }
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'notification',
      segments: segs,
      baseUnitMsUsed: 70,
      humanDescription: 'Time',
    );
    setState(() => _orbPulse++);
    await playWithRipple(ref, pat, color: const Color(0xFF38BDF8));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Felt the time: ${now.hour}:${now.minute.toString().padLeft(2, '0')}')),
      );
    }
  }

  Future<void> _feelBattery() async {
    final pct = (await ref.read(hapticBridgeProvider).getBatteryPercent()) ?? 80;
    final bars = ((pct + 19) ~/ 20).clamp(1, 5);
    final segs = <HapticSegment>[];
    for (var i = 0; i < bars; i++) {
      segs.add(HapticSegment(startMs: i * 210, durationMs: 90, amplitude: 220));
    }
    final pat = HapticPattern(
      tier: ref.read(effectiveTierProvider),
      usage: 'notification',
      segments: segs,
      baseUnitMsUsed: 70,
      humanDescription: 'Battery',
    );
    setState(() => _orbPulse++);
    await playWithRipple(ref, pat, color: const Color(0xFF34D399));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Battery is at $pct% ($bars gentle pulses)')),
      );
    }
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
    setState(() => _orbPulse++);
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
          await playWithRipple(ref, pat, color: const Color(0xFFF59E0B), isImportant: true);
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

    if (mounted) {
      setState(() => _tellFeedback = res.replyMessage);
    }
  }

  Future<void> _sendDemoAlert(String appName, String pkg, String title, String body) async {
    await ref.read(relayBridgeProvider).triggerTestNotification(
          title: title,
          body: body,
          testPkg: pkg,
        );
    // Also play the iconic touch immediately so the user feels it even if notification listener is off
    final app = lookupApp(pkg, fallbackLabel: appName);
    final isUrg = body.toLowerCase().contains('otp') || body.toLowerCase().contains('urgent');
    final pat = ref.read(iconicCompilerProvider).compile(
          touch: app.defaultTouch,
          importance: isUrg ? AlertImportance.important : AlertImportance.normal,
          tier: ref.read(effectiveTierProvider),
          strengthScale: ref.read(sparshSettingsProvider).strengthScale,
        );
    setState(() {
      _orbPulse++;
      _phoneAccent = app.color;
      _phoneEmoji = app.emoji;
      _phoneLabel = app.name;
      _phoneUrgent = isUrg;
    });
    await playWithRipple(ref, pat, color: app.color, isImportant: isUrg);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    await _refresh();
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
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Learned: ${ev.sourceLabel} is Important')),
                        );
                      }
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
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Learned: ${ev.sourceLabel} is Normal')),
                        );
                      }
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
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Learned: Silence ${ev.sourceLabel}')),
                        );
                      }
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
    await playWithRipple(ref, pat, color: const Color(0xFF34D399));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Sent "$text" via ${ev.sourceLabel}!'
                : 'Reply action expired — open ${ev.sourceLabel} to reply.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sparshSettingsProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    final importantCount =
        _events.where((e) => e.urgency == Urgency.high && !e.silenced).length;
    final normalCount =
        _events.where((e) => e.urgency == Urgency.normal && !e.silenced).length;
    final silencedCount = _events.where((e) => e.silenced).length;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 108),
        children: [
          // 1. Warm Editorial Greeting + Live Sensing Status
          Text(_greeting(settings.userName), style: textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(
            _listenerEnabled
                ? (settings.quietEnabled
                    ? 'Focus / Quiet Shield active · VIP emergencies only'
                    : 'Your phone’s sixth sense is active')
                : 'Drag or tap the 3D phone to feel Sparsh',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 10),

          // 2. Hero Interactive 3D Smartphone Hardware Twin (Drag in 3D + Synced Shockwaves!)
          Interactive3DPhone(
            accentColor: _phoneAccent,
            badgeEmoji: _phoneEmoji,
            badgeLabel: _phoneLabel,
            pulseTrigger: _orbPulse,
            isUrgent: _phoneUrgent,
            height: 232,
            onTap: _feelOrb,
            onLongPress: _feelTime,
            onDoubleTap: _feelBattery,
          ),
          const SizedBox(height: 4),
          Text(
            'Drag to rotate in 3D · Tap to feel · Hold for Time',
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              _StatPill(label: '$importantCount Important', color: scheme.error),
              _StatPill(label: '$normalCount Normal', color: scheme.primary),
              _StatPill(label: '$silencedCount Silenced 🔕', color: scheme.secondary),
            ],
          ),
          const SizedBox(height: 16),

          // 2a. Daily Superpowers — 2x2 Spatial Bento Grid (10,000-User Everyday Utility!)
          Row(
            children: [
              Expanded(
                child: _BentoPowerCard(
                  emoji: '🎯',
                  title: 'Focus Shield',
                  subtitle: 'Block spam, stay in flow',
                  color: const Color(0xFF8B5CF6),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FocusShieldScreen()),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BentoPowerCard(
                  emoji: '🧘',
                  title: 'Breathe 3D',
                  subtitle: 'Eyes-closed calm waves',
                  color: const Color(0xFF2DD4BF),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BreatheScreen()),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _BentoPowerCard(
                  emoji: '🛡️',
                  title: 'Safe Walk',
                  subtitle: 'Silent SOS & GPS check',
                  color: const Color(0xFFFF4D6D),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SafeWalkScreen()),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BentoPowerCard(
                  emoji: '🕶️',
                  title: 'Pocket Pad',
                  subtitle: 'Reply without looking',
                  color: const Color(0xFFFFB020),
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => PocketModeScreen(events: _events)),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 2b. Jewel-Like 4-App Live Touch Soundboard (Instant tactile contrast!)
          Row(
            children: [
              Expanded(
                child: _SoundboardTile(
                  emoji: '💬',
                  app: 'WhatsApp',
                  touch: 'Pop',
                  color: const Color(0xFF25D366),
                  onTap: () => _sendDemoAlert(
                    'WhatsApp',
                    'com.whatsapp',
                    'Friend',
                    'Hey, free for chai?',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SoundboardTile(
                  emoji: '✉️',
                  app: 'Gmail',
                  touch: 'Wave',
                  color: const Color(0xFFEA4335),
                  onTap: () => _sendDemoAlert(
                    'Gmail',
                    'com.google.android.gm',
                    'Professor',
                    'Notes attached',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SoundboardTile(
                  emoji: '💰',
                  app: 'UPI',
                  touch: 'Coins',
                  color: const Color(0xFF8B5CF6),
                  onTap: () => _sendDemoAlert(
                    'PhonePe',
                    'com.phonepe.app',
                    'PhonePe',
                    'OTP 482910 for UPI',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SoundboardTile(
                  emoji: '🍔',
                  app: 'Swiggy',
                  touch: 'Bell',
                  color: const Color(0xFFFC8019),
                  onTap: () => _sendDemoAlert(
                    'Swiggy',
                    'in.swiggy.android',
                    'Swiggy',
                    'Order at gate',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 3. "Tell Sparsh anything…" Offline AI Command Bar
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
                          fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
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
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      _tellFeedback!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: textTheme.bodyLarge?.color,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 4. Alert Feed OR Interactive Multi-App Starter Card
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text('Your Alerts Today', style: textTheme.titleLarge)),
              if (!_listenerEnabled)
                TextButton(
                  onPressed: () => ref.read(relayBridgeProvider).openListenerSettings(),
                  child: const Text('Turn On Alerts'),
                ),
            ],
          ),
          const SizedBox(height: 10),

          if (_events.isEmpty)
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Feel how every app gets its own touch', style: textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Tap any app below to feel its signature touch right now — Gmail, WhatsApp, PhonePe, and Swiggy never feel the same again.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _DemoAppChip(
                        emoji: '💬',
                        label: 'WhatsApp',
                        color: const Color(0xFF25D366),
                        onTap: () => _sendDemoAlert(
                          'WhatsApp',
                          'com.whatsapp',
                          'Friend',
                          'Hey, are you free for chai?',
                        ),
                      ),
                      _DemoAppChip(
                        emoji: '✉️',
                        label: 'Gmail',
                        color: const Color(0xFFEA4335),
                        onTap: () => _sendDemoAlert(
                          'Gmail',
                          'com.google.android.gm',
                          'Professor',
                          'Project notes attached for tomorrow',
                        ),
                      ),
                      _DemoAppChip(
                        emoji: '💰',
                        label: 'PhonePe',
                        color: const Color(0xFF7C3AED),
                        onTap: () => _sendDemoAlert(
                          'PhonePe',
                          'com.phonepe.app',
                          'PhonePe UPI',
                          'OTP 482910 for UPI payment',
                        ),
                      ),
                      _DemoAppChip(
                        emoji: '🍔',
                        label: 'Swiggy',
                        color: const Color(0xFFFC8019),
                        onTap: () => _sendDemoAlert(
                          'Swiggy',
                          'in.swiggy.android',
                          'Swiggy',
                          'Your order has arrived at the gate',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            for (final ev in _events.take(15))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AlertFeedCard(
                  event: ev,
                  onFeel: () => _feelEvent(ev),
                  onThumbsUp: () {
                    HapticFeedback.lightImpact();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Great — Sparsh will keep doing that!')),
                    );
                  },
                  onThumbsDown: () => _showTeachSheet(ev),
                  onReply: (replyText) => _sendQuickReply(ev, replyText),
                ),
              ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class _DemoAppChip extends StatelessWidget {
  const _DemoAppChip({
    required this.emoji,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
          ],
        ),
      ),
    );
  }
}

class _BentoPowerCard extends StatelessWidget {
  const _BentoPowerCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GlassCard(
      accentColor: color,
      radius: 22,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 20)),
              ),
              Icon(Icons.arrow_outward_rounded, size: 17, color: color),
            ],
          ),
          const SizedBox(height: 10),
          Text(title, style: textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(subtitle, style: textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _SoundboardTile extends StatelessWidget {
  const _SoundboardTile({
    required this.emoji,
    required this.app,
    required this.touch,
    required this.color,
    required this.onTap,
  });

  final String emoji;
  final String app;
  final String touch;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accentColor: color,
      radius: 20,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 4),
          Text(
            app,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
          Text(
            touch,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

class _AlertFeedCard extends StatelessWidget {
  const _AlertFeedCard({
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
        ? 'Silenced 🔕'
        : (event.isFeeling ? 'Shared Feeling 💛' : (isImp ? 'Important' : 'Normal'));
    final badgeColor = event.silenced
        ? scheme.secondary
        : (isImp ? scheme.error : app.color);
    final replies = const SmartReplyEngine().suggestionsFor(event.replyCategory);

    return GlassCard(
      accentColor: app.color,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: app.color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(app.emoji, style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.sourceLabel, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      '${touchSpec.emoji} ${touchSpec.name} · ${event.reason}',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: badgeColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onFeel,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Feel again'),
              ),
              IconButton.outlined(
                tooltip: 'Right call',
                onPressed: onThumbsUp,
                icon: const Icon(Icons.thumb_up_alt_outlined, size: 18),
              ),
              IconButton.outlined(
                tooltip: 'Change importance',
                onPressed: onThumbsDown,
                icon: const Icon(Icons.thumb_down_alt_outlined, size: 18),
              ),
            ],
          ),
          if (event.canReply) ...[
            const SizedBox(height: 10),
            Text('Quick reply without opening app:', style: textTheme.bodyMedium),
            const SizedBox(height: 6),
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
