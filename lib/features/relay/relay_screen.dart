import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers.dart';
import '../../platform/relay_bridge.dart';

class RelayScreen extends ConsumerStatefulWidget {
  const RelayScreen({super.key});

  @override
  ConsumerState<RelayScreen> createState() => _RelayScreenState();
}

class _RelayScreenState extends ConsumerState<RelayScreen> with WidgetsBindingObserver {
  final _bridge = RelayBridge();
  final _favController = TextEditingController();

  bool _listenerEnabled = false;
  bool _listenerConnected = false;
  bool _relayActive = false;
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
    _favourites = prefs.getStringList('sparsh_relay_favs') ?? <String>[];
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
    await prefs.setStringList('sparsh_relay_favs', _favourites);
    await _bridge.syncRelayTable(
      compiler: ref.read(hapticCompilerProvider),
      tier: ref.read(effectiveTierProvider),
      profile: ref.read(userProfileProvider),
      context: ref.read(environmentContextProvider),
      enabled: _relayActive,
      favourites: _favourites,
    );
  }

  Future<void> _addFavourite() async {
    final name = _favController.text.trim();
    if (name.isEmpty) return;
    if (!_favourites.contains(name)) {
      setState(() => _favourites = [..._favourites, name]);
      _favController.clear();
      await _syncToNative();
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
                                  ? 'Notification Access Active & Connected'
                                  : 'Access Granted (Waiting for System Bind)')
                              : 'Notification Access Required',
                          style: textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sparsh reads notification category and sender label in memory only to '
                    'play HapticLang patterns. Message text is never stored.',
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
                        label: Text(_listenerEnabled ? 'Manage Access' : 'Grant Notification Access'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _bridge.openBatterySettings,
                        icon: const Icon(Icons.battery_saver_rounded),
                        label: const Text('OxygenOS / Battery'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              title: Text('Enable Sparsh Relay', style: textTheme.titleMedium),
              subtitle: const Text(
                'Translates incoming calls, messages, reminders & alerts into HapticLang cues.',
              ),
              value: _relayActive,
              onChanged: (v) async {
                setState(() => _relayActive = v);
                await _syncToNative();
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Favourite Senders (High-Priority Cue)', style: textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'If a notification title contains one of these names, Sparsh plays the Favourite Sender signature. '
                    'Note: sender matching depends on the messaging app exposing the sender name in its notification title.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _favController,
                          decoration: const InputDecoration(
                            labelText: 'Sender name',
                            hintText: 'e.g. Mom, Demo',
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: (_) => _addFavourite(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(onPressed: _addFavourite, child: const Text('Add')),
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
                      label: const Text('Send Test Relay Notification'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('What Was That? (Haptic History)', style: textTheme.titleLarge),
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
                  'No relayed notifications yet. Enable Relay and send a test notification '
                  '(or message this phone from a second device) to see metadata-only history here.',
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
