import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers.dart';
import '../../hapticlang/urgency_classifier.dart';
import '../../platform/relay_bridge.dart';
import '../ai/smart_ai_screen.dart';

class RelayScreen extends ConsumerStatefulWidget {
  const RelayScreen({super.key});

  @override
  ConsumerState<RelayScreen> createState() => _RelayScreenState();
}

class _RelayScreenState extends ConsumerState<RelayScreen> with WidgetsBindingObserver {
  final _bridge = RelayBridge();
  final _favController = TextEditingController();
  OfflineUrgencyClassifier _classifier = OfflineUrgencyClassifier();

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
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // 1. Connection & Master Toggle Card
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
                                  ? 'Connected to Your Notifications'
                                  : 'Access Granted (Connecting...)')
                              : 'Turn On Notification Access',
                          style: textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Automatically works with WhatsApp, SMS, Calls, Telegram, Gmail & Calendar. '
                    'Text is checked in RAM only and never saved.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Sparsh Touch Alerts', style: textTheme.titleMedium),
                    subtitle: const Text('Feel who messaged or called — even with screen off.'),
                    value: _relayActive,
                    onChanged: (v) async {
                      setState(() => _relayActive = v);
                      await _syncToNative();
                    },
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _bridge.openListenerSettings,
                        icon: const Icon(Icons.settings_rounded, size: 18),
                        label: Text(_listenerEnabled ? 'Manage Access' : 'Allow Access'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _bridge.openBatterySettings,
                        icon: const Icon(Icons.battery_saver_rounded, size: 18),
                        label: const Text('Battery Guide'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 2. Front-and-Center Passive Learning: "What Was That?"
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text('What Was That? (Recent Buzzes)', style: textTheme.titleLarge),
              ),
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
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Felt a buzz in your pocket? Every relayed alert appears here (metadata only, never message text) so you can tap Replay and learn effortlessly.',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Permission.notification.request();
                        await _syncToNative();
                        await _bridge.triggerTestNotification(
                          title: _favourites.isNotEmpty ? _favourites.first : 'Sparsh Demo',
                        );
                        await Future<void>.delayed(const Duration(milliseconds: 700));
                        await _refreshStatus();
                      },
                      icon: const Icon(Icons.notifications_active_rounded, size: 18),
                      label: const Text('Send Test Notification'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            for (final ev in _events.take(4))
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
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  await Permission.notification.request();
                  await _syncToNative();
                  await _bridge.triggerTestNotification(
                    title: _favourites.isNotEmpty ? _favourites.first : 'Sparsh Demo',
                  );
                  await Future<void>.delayed(const Duration(milliseconds: 700));
                  await _refreshStatus();
                },
                icon: const Icon(Icons.notifications_active_outlined, size: 18),
                label: const Text('Send Test Buzz'),
              ),
            ),
          ],
          const SizedBox(height: 12),

          // 3. Priority Contacts (Zero-Permission System Contact Picker)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Priority Contacts (VIP Heartbeat)', style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Pick important people so their calls or WhatsApp messages play your unmistakable VIP cue — even with the screen off.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _pickContact,
                      icon: const Icon(Icons.contacts_rounded, size: 19),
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
                            labelText: 'Or type name',
                            hintText: 'e.g. Mom',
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
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 4. Clean App Sync & Smart AI Filter Card
          Card(
            child: Column(
              children: [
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
                  subtitle: const Text('Keep off to silence shopping & promo apps.'),
                  value: _allowAlerts,
                  onChanged: (v) async {
                    setState(() => _allowAlerts = v);
                    await _syncToNative();
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Smart Offline AI Urgency'),
                  subtitle: const Text('Spots emergencies/OTPs & auto-mutes promo spam.'),
                  value: _aiUrgencyEnabled,
                  onChanged: (v) async {
                    setState(() => _aiUrgencyEnabled = v);
                    await _syncToNative();
                  },
                ),
                SwitchListTile(
                  title: const Text('Auto-Mute Promotional Spam'),
                  value: _muteLowPromo,
                  onChanged: (v) async {
                    setState(() => _muteLowPromo = v);
                    await _syncToNative();
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SmartAiScreen()),
                        );
                        await _loadState();
                      },
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: const Text('Test & Teach Offline AI'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
