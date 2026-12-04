import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers.dart';
import '../../hapticlang/spec.dart';
import '../../hapticlang/urgency_classifier.dart';
import '../../platform/relay_bridge.dart';

class RelayScreen extends ConsumerStatefulWidget {
  const RelayScreen({super.key});

  @override
  ConsumerState<RelayScreen> createState() => _RelayScreenState();
}

class _RelayScreenState extends ConsumerState<RelayScreen> with WidgetsBindingObserver {
  final _bridge = RelayBridge();
  OfflineUrgencyClassifier _classifier = OfflineUrgencyClassifier();
  final _favController = TextEditingController();
  final _aiTestController = TextEditingController(text: 'Call me ASAP stuck outside!');

  bool _listenerEnabled = false;
  bool _listenerConnected = false;
  bool _relayActive = false;
  bool _allowCalls = true;
  bool _allowMessages = true;
  bool _allowCalendar = true;
  bool _allowAlerts = false;
  bool _aiUrgencyEnabled = true;
  bool _muteLowPromo = true;

  List<String> _favourites = [];
  List<NativeRelayEvent> _events = [];
  UrgencyPrediction? _lastAiPred;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _favController.dispose();
    _aiTestController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatus();
    }
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    _relayActive = prefs.getBool('sparsh_relay_active') ?? false;
    _allowCalls = prefs.getBool('sparsh_relay_calls') ?? true;
    _allowMessages = prefs.getBool('sparsh_relay_msgs') ?? true;
    _allowCalendar = prefs.getBool('sparsh_relay_cal') ?? true;
    _allowAlerts = prefs.getBool('sparsh_relay_alerts') ?? false;
    _aiUrgencyEnabled = prefs.getBool('sparsh_relay_ai') ?? true;
    _muteLowPromo = prefs.getBool('sparsh_relay_mute_promo') ?? true;
    _favourites = prefs.getStringList('sparsh_relay_favs') ?? <String>[];
    final taughtRaw = prefs.getString('sparsh_ai_taught');
    if (taughtRaw != null) {
      try {
        final decoded = (jsonDecode(taughtRaw) as List)
            .map((e) => UserTaughtExample.fromJson((e as Map).cast<String, dynamic>()))
            .toList();
        _classifier = OfflineUrgencyClassifier(userExamples: decoded);
      } catch (_) {}
    }
    await _refreshStatus();
    await _syncToNative();
  }

  Future<void> _refreshStatus() async {
    final enabled = await _bridge.isListenerEnabled();
    final connected = await _bridge.isListenerConnected();
    final events = await _bridge.getNativeEvents();
    if (mounted) {
      setState(() {
        _listenerEnabled = enabled;
        _listenerConnected = connected;
        _events = events;
      });
    }
  }

  Future<void> _syncToNative() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sparsh_relay_active', _relayActive);
    await prefs.setBool('sparsh_relay_calls', _allowCalls);
    await prefs.setBool('sparsh_relay_msgs', _allowMessages);
    await prefs.setBool('sparsh_relay_cal', _allowCalendar);
    await prefs.setBool('sparsh_relay_alerts', _allowAlerts);
    await prefs.setBool('sparsh_relay_ai', _aiUrgencyEnabled);
    await prefs.setBool('sparsh_relay_mute_promo', _muteLowPromo);
    await prefs.setStringList('sparsh_relay_favs', _favourites);
    await _bridge.syncRelayTable(
      compiler: ref.read(hapticCompilerProvider),
      tier: ref.read(effectiveTierProvider),
      profile: ref.read(userProfileProvider),
      context: ref.read(environmentContextProvider),
      enabled: _relayActive,
      favourites: _favourites,
      allowCalls: _allowCalls,
      allowMessages: _allowMessages,
      allowCalendar: _allowCalendar,
      allowAlerts: _allowAlerts,
      aiUrgencyEnabled: _aiUrgencyEnabled,
      muteLowPromo: _muteLowPromo,
      classifier: _classifier,
    );
  }

  Future<void> _teachAi(Urgency label) async {
    final text = _aiTestController.text.trim();
    if (text.isEmpty) return;
    _classifier.teachExample(text, label);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'sparsh_ai_taught',
      jsonEncode(_classifier.userExamples.map((e) => e.toJson()).toList()),
    );
    await _syncToNative();
    await _testAiUrgency();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'AI learned "${text.length > 28 ? '${text.substring(0, 28)}…' : text}" as ${label.name.toUpperCase()} (synced offline).',
          ),
        ),
      );
    }
  }

  Future<void> _addFavouriteName(String raw) async {
    final name = raw.trim();
    if (name.isEmpty) return;
    if (!_favourites.contains(name)) {
      setState(() => _favourites = [..._favourites, name]);
      _favController.clear();
      await _syncToNative();
    }
  }

  Future<void> _pickContact() async {
    final picked = await _bridge.pickContact();
    if (picked != null && picked.trim().isNotEmpty) {
      await _addFavouriteName(picked);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added "$picked" as a Priority Contact.')),
        );
      }
    }
  }

  Future<void> _testAiUrgency() async {
    final text = _aiTestController.text.trim();
    if (text.isEmpty) return;
    final pred = _classifier.predict(text);
    setState(() => _lastAiPred = pred);
    final pattern = ref.read(hapticCompilerProvider).compile(
          message: NotificationMessage(
            eventType: NotifyEventType.message,
            senderTier: SenderTier.known,
            urgency: pred.urgency,
          ),
          tier: ref.read(effectiveTierProvider),
          profile: ref.read(userProfileProvider),
          context: ref.read(environmentContextProvider),
        );
    await ref.read(hapticBridgeProvider).playPattern(pattern);
  }

  Future<void> _replayEvent(NativeRelayEvent ev) async {
    final pattern = ref.read(hapticCompilerProvider).compile(
          message: ev.toMessage(),
          tier: ref.read(effectiveTierProvider),
          profile: ref.read(userProfileProvider),
          context: ref.read(environmentContextProvider),
        );
    await ref.read(hapticBridgeProvider).playPattern(pattern);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: _refreshStatus,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _listenerEnabled
                            ? Icons.check_circle_rounded
                            : Icons.warning_amber_rounded,
                        color: _listenerEnabled ? scheme.primary : scheme.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _listenerEnabled
                              ? (_listenerConnected
                                  ? 'Connected to Your Phone Notifications'
                                  : 'Access Granted (Connecting...)')
                              : 'Turn On Notification Access',
                          style: textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Works automatically with WhatsApp, SMS, Phone Calls, Telegram, Gmail & '
                    'Calendar — no login needed. Message text is checked in memory only and never saved.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _bridge.openListenerSettings,
                        icon: const Icon(Icons.settings_rounded),
                        label: Text(_listenerEnabled ? 'Manage Access' : 'Allow Access'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _bridge.openBatterySettings,
                        icon: const Icon(Icons.battery_saver_rounded),
                        label: const Text('Battery Guide'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: Text('Sparsh Touch Alerts', style: textTheme.titleMedium),
                  subtitle: const Text('Feel who messaged or called even with your screen off.'),
                  value: _relayActive,
                  onChanged: (v) async {
                    setState(() => _relayActive = v);
                    await _syncToNative();
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Phone Calls'),
                  value: _allowCalls,
                  onChanged: (v) async {
                    setState(() => _allowCalls = v);
                    await _syncToNative();
                  },
                ),
                SwitchListTile(
                  title: const Text('WhatsApp, SMS & Chat Apps'),
                  value: _allowMessages,
                  onChanged: (v) async {
                    setState(() => _allowMessages = v);
                    await _syncToNative();
                  },
                ),
                SwitchListTile(
                  title: const Text('Calendar, Reminders & Alarms'),
                  value: _allowCalendar,
                  onChanged: (v) async {
                    setState(() => _allowCalendar = v);
                    await _syncToNative();
                  },
                ),
                SwitchListTile(
                  title: const Text('Other General App Alerts'),
                  subtitle: const Text('Keep off to avoid buzzes from shopping or promo apps.'),
                  value: _allowAlerts,
                  onChanged: (v) async {
                    setState(() => _allowAlerts = v);
                    await _syncToNative();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Priority Contacts (VIP Feel)', style: textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Pick important people from your Contacts so their WhatsApp, SMS, or calls '
                    'always play your unmistakable VIP touch pattern.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _pickContact,
                      icon: const Icon(Icons.contacts_rounded),
                      label: const Text('Pick from Phone Contacts'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _favController,
                          decoration: const InputDecoration(
                            labelText: 'Or type a name',
                            hintText: 'e.g. Mom, Dad',
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: _addFavouriteName,
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => _addFavouriteName(_favController.text),
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  if (_favourites.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final f in _favourites)
                          InputChip(
                            label: Text(f),
                            onDeleted: () async {
                              setState(() => _favourites = _favourites.where((x) => x != f).toList());
                              await _syncToNative();
                            },
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Permission.notification.request();
                        await _syncToNative();
                        await _bridge.triggerTestNotification(
                          title: _favourites.isNotEmpty ? _favourites.first : 'Sparsh Demo',
                        );
                        await Future<void>.delayed(const Duration(milliseconds: 700));
                        await _refreshStatus();
                      },
                      icon: const Icon(Icons.notifications_active_rounded),
                      label: const Text('Send Test Notification'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Smart Offline AI Priority', style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'On-device Multinomial Naive Bayes model (${_classifier.baseDocCount} base + '
                    '${_classifier.userTaughtCount} user-taught examples, ${_classifier.vocabSize} words, '
                    '<1 ms, 0 internet). Spots urgent messages/OTPs and mutes promo spam.',
                    style: textTheme.bodyMedium,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Enable Offline AI Urgency'),
                    value: _aiUrgencyEnabled,
                    onChanged: (v) async {
                      setState(() => _aiUrgencyEnabled = v);
                      await _syncToNative();
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Auto-Mute Promotional Spam'),
                    value: _muteLowPromo,
                    onChanged: (v) async {
                      setState(() => _muteLowPromo = v);
                      await _syncToNative();
                    },
                  ),
                  const Divider(height: 20),
                  Text('Try Offline AI on Any Sample Message:', style: textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _aiTestController,
                          decoration: const InputDecoration(
                            hintText: 'Type sample message...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _testAiUrgency,
                        child: const Text('Feel'),
                      ),
                    ],
                  ),
                  if (_lastAiPred != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Predicted: ${_lastAiPred!.urgency.name.toUpperCase()} '
                      '(${(_lastAiPred!.confidence * 100).round()}% confidence · '
                      '${_lastAiPred!.latencyMicros} µs offline)',
                      style: textTheme.labelLarge?.copyWith(
                        color: _lastAiPred!.urgency == Urgency.high
                            ? scheme.error
                            : scheme.primary,
                      ),
                    ),
                    if (_lastAiPred!.matchedSignals.isNotEmpty)
                      Text(
                        'Signals: ${_lastAiPred!.matchedSignals.join(', ')}',
                        style: textTheme.bodyMedium,
                      ),
                  ],
                  const SizedBox(height: 10),
                  Text('Teach Your Offline AI (On-Device Learning):', style: textTheme.bodyMedium),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton(
                        onPressed: () => _teachAi(Urgency.high),
                        child: const Text('Teach: Urgent'),
                      ),
                      OutlinedButton(
                        onPressed: () => _teachAi(Urgency.normal),
                        child: const Text('Teach: Normal'),
                      ),
                      OutlinedButton(
                        onPressed: () => _teachAi(Urgency.low),
                        child: const Text('Teach: Spam'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('What Was That? (Recent Buzzes)', style: textTheme.titleLarge),
              if (_events.isNotEmpty)
                TextButton(
                  onPressed: () async {
                    await _bridge.clearNativeEvents();
                    await _refreshStatus();
                  },
                  child: const Text('Clear'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_events.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'No buzzes logged yet. Turn on Sparsh Touch Alerts and tap "Send Test Notification" '
                  'to see and replay recent alerts here.',
                  style: textTheme.bodyMedium,
                ),
              ),
            )
          else
            for (final ev in _events)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(ev.toMessage().summary, style: textTheme.titleMedium),
                    subtitle: Text('${ev.sourceLabel} · ${ev.timestampIso}'),
                    trailing: IconButton(
                      tooltip: 'Replay haptic pattern',
                      icon: Icon(Icons.replay_rounded, color: scheme.primary),
                      onPressed: () => _replayEvent(ev),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
