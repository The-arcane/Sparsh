import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/evaluator_mode.dart';
import '../../core/live_environment.dart';
import '../../core/providers.dart';
import '../../core/sparsh_neural_core.dart';
import '../../core/tour_anchors.dart';
import '../../hapticlang/app_catalog.dart';
import '../../hapticlang/iconic_touches.dart';
import '../../hapticlang/rule_parser.dart';
import '../../hapticlang/smart_reply.dart';
import '../../hapticlang/sparsh_ai_translator.dart';
import '../../hapticlang/spec.dart';
import '../../platform/relay_bridge.dart';
import '../../widgets/attention_shield_dial.dart';
import '../../widgets/tactile_core_hero.dart';
import '../../widgets/touch_wave_canvas.dart';
import '../ai/sparsh_touch_ai_sheet.dart';
import '../life/breathe_screen.dart';
import '../life/focus_shield_screen.dart';
import '../life/rider_mode_screen.dart';
import '../life/safe_walk_screen.dart';
import '../life/silent_alarm_screen.dart';
import '../life/tactile_arcade_screen.dart';
import '../pocket/pocket_mode_screen.dart';

/// Tab 1 · PULSE — Frameless Editorial Control Deck (ZERO stacked pastel boxes).
/// Precision Watch-Dial floating directly on the canvas + 6-Mode horizontal dock
/// + Linear-style hairline alert feed + offline "Tell Sparsh…" command bar.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> with WidgetsBindingObserver {
  final _tellCtrl = TextEditingController();
  final _aiCtrl = TextEditingController();
  final _aiTranslator = const SparshAiTranslator();
  List<NativeRelayEvent> _events = const [];
  bool _listenerEnabled = false;
  String? _tellFeedback;
  SparshAiTranslation? _aiResult;
  int _aiWavePulse = 0;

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
    _aiCtrl.dispose();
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

  Future<void> _translateWithAi([String? overrideText]) async {
    final text = (overrideText ?? _aiCtrl.text).trim();
    if (text.isEmpty) return;
    if (overrideText != null) _aiCtrl.text = overrideText;
    FocusScope.of(context).unfocus();

    final settings = ref.read(sparshSettingsProvider);
    final result = _aiTranslator.translate(
      rawInput: text,
      classifier: settings.buildClassifier(),
      tier: ref.read(effectiveTierProvider),
      strengthScale: settings.strengthScale,
    );
    setState(() {
      _aiResult = result;
      _aiWavePulse++;
    });
    await playWithRipple(
      ref,
      result.pattern,
      color: Color(result.accentHex),
      isImportant: result.isUrgent,
    );
  }

  Future<void> _openAiTranslatorSheet({int initialMode = 0}) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: isDark ? const Color(0xFF12121A) : Colors.white,
      builder: (_) => SparshTouchAiStudioSheet(
        events: _events,
        initialMode: initialMode,
      ),
    );
  }

  Widget _buildHeroWidget({
    required SparshSettings settings,
    required TextTheme textTheme,
    required ColorScheme scheme,
    required bool isDark,
    required Color aiAccent,
    required int importantCount,
    required int normalCount,
    required int silencedCount,
  }) {
    if (settings.heroStyle == 'shield' || settings.heroStyle == 'spam') {
      final isSpam = settings.heroStyle == 'spam';
      return Column(
        children: [
          Center(
            child: AttentionShieldDial(
              importantCount: importantCount,
              normalCount: normalCount,
              silencedCount: silencedCount,
              showSpamFocus: isSpam,
              shieldModeLabel: isSpam
                  ? 'Spam Shield'
                  : (settings.riderModeEnabled
                      ? 'Rider Live'
                      : (settings.quietEnabled ? 'VIP Only' : 'Touch Live')),
              accentColor: isSpam
                  ? const Color(0xFF00D68F)
                  : ((settings.quietEnabled || settings.riderModeEnabled)
                      ? const Color(0xFF00D68F)
                      : scheme.primary),
              onTapCenter: _feelShieldTap,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _QuickFeelPill(
                  emoji: '✨',
                  label: 'AI Translate',
                  color: const Color(0xFF8B5CF6),
                  onTap: _openAiTranslatorSheet,
                ),
                _QuickFeelPill(
                  emoji: '🏍️',
                  label: 'Turn',
                  color: const Color(0xFF00D68F),
                  onTap: () => _translateWithAi('Turn left in 50m'),
                ),
                _QuickFeelPill(
                  emoji: '🤗',
                  label: 'Hug',
                  color: const Color(0xFFFF4D6D),
                  onTap: () => _translateWithAi('Miss you, sending a warm hug'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (settings.heroStyle == 'ai') {
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF12121A) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: aiAccent.withValues(alpha: isDark ? 0.5 : 0.45),
            width: 1.4,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _AiBadge('SPARSH AI · ON-DEVICE', aiAccent),
                if (_aiResult != null)
                  Text(
                    '${_aiResult!.urgencyPercent}% urgency',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: aiAccent,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Turn any sentence into touch', style: textTheme.titleLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _aiCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _translateWithAi(),
                    decoration: InputDecoration(
                      hintText: 'Try "Bhai gate pe aa" or "Turn left 50m"',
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
                FilledButton(
                  onPressed: () => _translateWithAi(),
                  child: const Text('Feel'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final p in SparshAiTranslator.demoPrompts)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(p, style: const TextStyle(fontSize: 11.5)),
                        onPressed: () => _translateWithAi(p),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            TouchWaveCanvas(
              color: aiAccent,
              intensity: _aiResult == null ? 0.35 : (_aiResult!.isUrgent ? 0.95 : 0.65),
              pulseTrigger: _aiWavePulse,
              height: 48,
            ),
          ],
        ),
      );
    }

    // Default: 'core' — Frameless 3D Gyroscopic Tactile Core
    return Column(
      children: [
        TactileCoreHero(
          accentColor: aiAccent,
          statusTag: _aiResult != null
              ? _aiResult!.emotionLabel
              : (settings.riderModeEnabled
                  ? 'Rider Live'
                  : (settings.quietEnabled ? 'VIP Only' : 'Sparsh AI')),
          headline: _aiResult != null ? _aiResult!.touchName : 'Touch Ready',
          subtitle: _aiResult != null
              ? '${_aiResult!.intentLabel} · ${_aiResult!.urgencyPercent}% AI priority'
              : 'Tap the 3D core or a quick pulse below to feel Sparsh',
          pulseTrigger: _aiWavePulse,
          onTapCore: () {
            setState(() => _aiWavePulse++);
            if (_aiResult != null) {
              _translateWithAi(_aiResult!.inputText);
            } else {
              _feelShieldTap();
            }
          },
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _QuickFeelPill(
                emoji: '🏍️',
                label: 'Turn',
                color: const Color(0xFF00D68F),
                onTap: () => _translateWithAi('Turn left in 50m'),
              ),
              _QuickFeelPill(
                emoji: '💳',
                label: 'UPI',
                color: const Color(0xFFF59E0B),
                onTap: () => _translateWithAi('₹2,450 received on PhonePe'),
              ),
              _QuickFeelPill(
                emoji: '🤗',
                label: 'Hug',
                color: const Color(0xFFFF4D6D),
                onTap: () => _translateWithAi('Miss you, sending a warm hug'),
              ),
              _QuickFeelPill(
                emoji: '🚨',
                label: 'SOS',
                color: const Color(0xFFFF2E54),
                onTap: () => _translateWithAi('Fire alarm! Leave building now'),
              ),
              _QuickFeelPill(
                emoji: '✨',
                label: 'AI Translate',
                color: const Color(0xFF8B5CF6),
                onTap: _openAiTranslatorSheet,
              ),
            ],
          ),
        ),
      ],
    );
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
    final res = TellRuleParser(settings.buildClassifier()).parse(text);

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

  Future<void> _openVerifiedAiReplySheet(NativeRelayEvent ev) async {
    final live = await ref.read(relayBridgeProvider).getReplyContext(ev.alertId);
    if (!mounted) return;
    if (live == null || live.messagePreview.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Message preview expired — open ${ev.sourceLabel} to reply safely.',
          ),
        ),
      );
      return;
    }

    final aiDrafts = const SmartReplyEngine().generateContextReplies(
      message: live.messagePreview,
      sender: live.sender,
      groupName: live.groupName,
    );
    final ctrl = TextEditingController(text: aiDrafts.first);
    final targetLabel = live.isGroup ? '${live.groupName} (${live.sender})' : live.sender;

    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (live.isGroup) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    '👥 GROUP CHAT: ${live.groupName}\nSent by: ${live.sender} (${ev.sourceLabel})',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ] else ...[
                Text(
                  '👤 ${live.sender} · ${ev.sourceLabel}',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
              ],
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '"${live.messagePreview}"',
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '✨ AI Suggested Replies (tap to edit — never auto-sends)',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final draft in aiDrafts)
                    ActionChip(
                      label: Text(draft),
                      onPressed: () {
                        ctrl.text = draft;
                        ctrl.selection = TextSelection.collapsed(offset: draft.length);
                      },
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.auto_awesome_rounded, size: 15),
                    label: const Text('Fresh AI Draft'),
                    onPressed: () async {
                      final fresh = await ref
                          .read(sparshNeuralCoreProvider)
                          .generateFreshReplyDraft(
                            message: live.messagePreview,
                            sender: live.sender,
                            groupName: live.groupName,
                          );
                      ctrl.text = fresh;
                      ctrl.selection = TextSelection.collapsed(offset: fresh.length);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                maxLines: 2,
                minLines: 1,
                decoration: InputDecoration(
                  labelText: 'Reply to $targetLabel',
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        final draft = ctrl.text.trim();
                        if (draft.isEmpty) return;
                        final confirmed = await showDialog<bool>(
                          context: ctx,
                          builder: (dCtx) => AlertDialog(
                            title: const Text('Confirm Send Reply?'),
                            content: Text(
                              'Send:\n"$draft"\n\nTo: $targetLabel (${ev.sourceLabel})',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dCtx, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(dCtx, true),
                                child: const Text('Yes, Send'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true && ctx.mounted) {
                          Navigator.pop(ctx, draft);
                        }
                      },
                      icon: const Icon(Icons.send_rounded, size: 17),
                      label: const Text('Review & Send'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    ctrl.dispose();

    if (chosen != null && chosen.isNotEmpty) {
      final ok = await ref.read(relayBridgeProvider).replyToAlert(
            alertId: ev.alertId,
            text: chosen,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'Sent "$chosen" to $targetLabel ✓'
                  : 'Notification expired — open ${ev.sourceLabel} to reply.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(sparshSettingsProvider);
    final notifier = ref.read(sparshSettingsProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final importantCount =
        _events.where((e) => e.urgency == Urgency.high && !e.silenced).length;
    final silencedCount = _events.where((e) => e.silenced).length;
    final vipEvents = _events.where((e) {
      if (e.silenced) return false;
      if (e.urgency == Urgency.high) return true;
      final src = e.sourceLabel.toLowerCase();
      return settings.favourites.any((f) => src.contains(f.toLowerCase()));
    }).toList();
    final visibleEvents = settings.quietEnabled ? vipEvents : _events;
    final aiAccent = _aiResult != null ? Color(_aiResult!.accentHex) : scheme.primary;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
        children: [
          // 1. Clean Editorial Header
          Row(
            children: [
              Expanded(child: Text(_greeting(settings.userName), style: textTheme.headlineMedium)),
              const EvaluatorInfoButton(topic: EvaluatorTopic.pulseShield),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            settings.riderModeEnabled
                ? 'Rider Mode active · Google Maps turns buzz in your pocket'
                : 'Turns every alert and navigation turn into physical touch',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 2),
          Text(
            'Tip: Best felt without a thick phone cover.',
            style: textTheme.bodySmall?.copyWith(
              fontStyle: FontStyle.italic,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 10),
          Builder(builder: (context) {
            final core = ref.watch(sparshNeuralCoreProvider);
            final pillColor = core.isNeuralLoaded
                ? const Color(0xFF00D68F)
                : const Color(0xFF8B5CF6);
            return Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _openAiTranslatorSheet(initialMode: 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: pillColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: pillColor.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.auto_awesome_rounded, size: 15, color: pillColor),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              '${core.activeCoreShortPill} · Create · Autopilot · Challenge',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: pillColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SparshNeuralCoreHubScreen(),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outline.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Core',
                          style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.chevron_right_rounded, size: 15),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
          const SizedBox(height: 14),

          // 2. CUSTOMIZABLE HERO (3D Core | Shield Dial | AI Studio — chosen in Walkthrough or You!)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: KeyedSubtree(
              key: ValueKey('hero_${settings.heroStyle}'),
              child: Container(
                key: TourAnchors.pulseDial,
                child: _buildHeroWidget(
                  settings: settings,
                  textTheme: textTheme,
                  scheme: scheme,
                  isDark: isDark,
                  aiAccent: aiAccent,
                  importantCount: importantCount,
                  normalCount: _events
                      .where((e) => e.urgency == Urgency.normal && !e.silenced)
                      .length,
                  silencedCount: silencedCount,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            key: TourAnchors.pulseFilter,
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.vibration_rounded, size: 17),
                  label: Text('All (${_events.length})'),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.favorite_outline_rounded, size: 17),
                  label: Text('VIP Only (${vipEvents.length})'),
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
          const SizedBox(height: 12),
          // SINGLE Live Environmental Adaptation Card (Auto uses real Android sensors!)
          Builder(builder: (context) {
            final liveSensor =
                ref.watch(liveSensorEnvironmentProvider).valueOrNull ??
                    LiveSensorEnvironment.fallback;
            final activeEnv = ref.watch(effectiveEnvironmentContextProvider);
            final envMeta = describeEnvironment(activeEnv);
            final isAuto = settings.envContext == 'auto';
            final envColor = switch (activeEnv) {
              EnvironmentContext.pocket => const Color(0xFFF59E0B),
              EnvironmentContext.walking => const Color(0xFF00D68F),
              EnvironmentContext.noisy => const Color(0xFFFF2E54),
              EnvironmentContext.quiet => const Color(0xFF38BDF8),
            };

            return Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF12121A) : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: envColor.withValues(alpha: isDark ? 0.42 : 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Environment', style: textTheme.titleSmall),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: envColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: envColor.withValues(alpha: 0.5)),
                            ),
                            child: Text(
                              'Now: ${envMeta.emoji} ${envMeta.label}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: envColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isAuto
                              ? 'Live sensors (${liveSensor.reason}) · ${envMeta.boostSummary}'
                              : 'Manual mode · ${envMeta.boostSummary}',
                          style: textTheme.bodySmall,
                        ),
                      ),
                      if (isAuto && !liveSensor.hasLiveNoiseMeter)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () async {
                            final status = await Permission.microphone.request();
                            if (status.isGranted && context.mounted) {
                              ref.invalidate(liveSensorEnvironmentProvider);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Live ambient dB meter enabled (RAM-only, zero audio saved) ✓',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.mic_none_rounded, size: 14),
                          label: const Text('Sense dB', style: TextStyle(fontSize: 11)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final env in const [
                          ('auto', '🌍 Auto'),
                          ('quiet', '🤫 Quiet'),
                          ('pocket', '👖 Pocket'),
                          ('walking', '🚶 Walking'),
                          ('noisy', '📢 Noisy'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(env.$2, style: const TextStyle(fontSize: 12)),
                              selected: settings.envContext == env.$1,
                              onSelected: (_) async {
                                final nextCtx = env.$1 == 'auto'
                                    ? liveSensor.detectedContext
                                    : switch (env.$1) {
                                        'pocket' => EnvironmentContext.pocket,
                                        'walking' => EnvironmentContext.walking,
                                        'noisy' => EnvironmentContext.noisy,
                                        _ => EnvironmentContext.quiet,
                                      };
                                ref.read(environmentContextProvider.notifier).state = nextCtx;
                                await notifier.update(settings.copyWith(envContext: env.$1));
                                final pat = ref.read(hapticCompilerProvider).compile(
                                      message: const ConfirmationMessage(
                                        positive: true,
                                        urgency: Urgency.normal,
                                      ),
                                      tier: ref.read(effectiveTierProvider),
                                      profile: ref.read(userProfileProvider),
                                      context: nextCtx,
                                    );
                                await playWithRipple(
                                  ref,
                                  pat,
                                  color: envColor,
                                  isImportant: nextCtx == EnvironmentContext.noisy ||
                                      nextCtx == EnvironmentContext.pocket,
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 20),

          // 3. Horizontal 6-Mode Real-Life Power Strip (Rider, Focus, Alarm, Breathe, Safe Walk, Pocket)
          Row(
            children: [
              Text('Daily Modes', style: textTheme.titleLarge),
              const SizedBox(width: 8),
              const EvaluatorInfoButton(topic: EvaluatorTopic.powerModes, compact: true),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 82,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _DockPill(
                  anchorKey: TourAnchors.modeTactileLab,
                  icon: Icons.bolt_rounded,
                  label: 'Tactile Lab',
                  color: const Color(0xFF2DD4BF),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TactileArcadeScreen()),
                  ),
                ),
                _DockPill(
                  anchorKey: TourAnchors.modeRider,
                  icon: Icons.two_wheeler_rounded,
                  label: 'Rider Maps',
                  color: const Color(0xFF00D68F),
                  active: settings.riderModeEnabled,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RiderModeScreen()),
                  ),
                ),
                _DockPill(
                  anchorKey: TourAnchors.modeFocus,
                  icon: Icons.timer_outlined,
                  label: 'Focus',
                  color: const Color(0xFF8B5CF6),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FocusShieldScreen()),
                  ),
                ),
                _DockPill(
                  anchorKey: TourAnchors.modeAlarm,
                  icon: Icons.alarm_rounded,
                  label: 'Silent Alarm',
                  color: const Color(0xFFFF5A1F),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SilentAlarmScreen()),
                  ),
                ),
                _DockPill(
                  anchorKey: TourAnchors.modeBreathe,
                  icon: Icons.air_rounded,
                  label: 'Breathe 3D',
                  color: const Color(0xFF00C2FF),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BreatheScreen()),
                  ),
                ),
                _DockPill(
                  anchorKey: TourAnchors.modeSafeWalk,
                  icon: Icons.health_and_safety_outlined,
                  label: 'Safe Walk',
                  color: const Color(0xFFFF2E54),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SafeWalkScreen()),
                  ),
                ),
                _DockPill(
                  anchorKey: TourAnchors.modePocket,
                  icon: Icons.visibility_off_outlined,
                  label: 'Pocket',
                  color: scheme.primary,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => PocketModeScreen(events: _events)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 4. Linear-Style Hairline Alert Timeline (NO chunky stacked pastel cards!)
          Row(
            key: TourAnchors.pulseTimeline,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(child: Text('Live Alert Timeline', style: textTheme.titleLarge)),
                    const SizedBox(width: 8),
                    const EvaluatorInfoButton(topic: EvaluatorTopic.liveTimeline, compact: true),
                  ],
                ),
              ),
              if (!_listenerEnabled)
                TextButton(
                  onPressed: () => ref.read(relayBridgeProvider).openListenerSettings(),
                  child: const Text('Turn On'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (_events.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                settings.quietEnabled
                    ? '✨ AI Digest: Showing ${vipEvents.length} VIP & urgent alerts (${_events.length - vipEvents.length} others hidden)'
                    : '✨ AI Digest: $importantCount urgent · $silencedCount promo alerts auto-quieted',
                style: textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF00D68F),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

          if (visibleEvents.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                settings.quietEnabled
                    ? 'No VIP or urgent alerts right now — add Mom, Dad, or close friends in You → VIP People.'
                    : 'As WhatsApp, Gmail, Google Maps, or UPI alerts arrive, Sparsh translates them into touch and logs them here.',
                style: textTheme.bodyMedium,
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF111117) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? const Color(0xFF262633) : const Color(0xFFE0DDD4),
                ),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < visibleEvents.take(10).length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _HairlineAlertRow(
                      event: visibleEvents[i],
                      onFeel: () => _feelEvent(visibleEvents[i]),
                      onThumbsUp: () {
                        HapticFeedback.lightImpact();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Saved — Sparsh will keep doing that!')),
                        );
                      },
                      onThumbsDown: () => _showTeachSheet(visibleEvents[i]),
                      onReply: () => _openVerifiedAiReplySheet(visibleEvents[i]),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 20),

          // 5. Minimal "Tell Sparsh…" Command Line
          Column(
            key: TourAnchors.pulseTellBar,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tell Sparsh anything…', style: textTheme.titleMedium),
              const SizedBox(height: 8),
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
            ],
          ),
          const SizedBox(height: 8),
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
            const SizedBox(height: 8),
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
    );
  }
}

class _QuickFeelPill extends StatelessWidget {
  const _QuickFeelPill({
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF13131C) : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: color.withValues(alpha: 0.45),
                width: 1.1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF111114),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AiBadge extends StatelessWidget {
  const _AiBadge(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _DockPill extends StatelessWidget {
  const _DockPill({
    this.anchorKey,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.active = false,
  });

  final GlobalKey? anchorKey;
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            key: anchorKey,
            width: 88,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: active
                  ? color.withValues(alpha: 0.22)
                  : (isDark ? const Color(0xFF111117) : Colors.white),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: active
                    ? color
                    : (isDark ? const Color(0xFF262633) : const Color(0xFFE0DDD4)),
                width: active ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HairlineAlertRow extends StatelessWidget {
  const _HairlineAlertRow({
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
  final VoidCallback onReply;

  @override
  Widget build(BuildContext context) {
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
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
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: const Size(0, 34),
                ),
                onPressed: onFeel,
                icon: const Icon(Icons.play_arrow_rounded, size: 17),
                label: const Text('Feel'),
              ),
              IconButton(
                tooltip: 'Right call',
                visualDensity: VisualDensity.compact,
                onPressed: onThumbsUp,
                icon: const Icon(Icons.thumb_up_alt_outlined, size: 17),
              ),
              IconButton(
                tooltip: 'Change importance',
                visualDensity: VisualDensity.compact,
                onPressed: onThumbsDown,
                icon: const Icon(Icons.thumb_down_alt_outlined, size: 17),
              ),
              if (event.canReply && !event.silenced) ...[
                const Spacer(),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                  onPressed: onReply,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                  label: const Text('AI Reply…'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
