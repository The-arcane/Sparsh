import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hapticlang_sdk/hapticlang_sdk.dart';

void main() => runApp(const PocketPilotApp());

/// PocketPilot Nav — A standalone 2nd Android app with ZERO vibration code of its own.
/// It imports `hapticlang_sdk` and sends structured semantic JSON over Android Intents
/// to the Sparsh HapticLang communication layer (`com.sparsh.sparsh`).
class PocketPilotApp extends StatelessWidget {
  const PocketPilotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PocketPilot Nav (HapticLang Client)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00D68F),
          brightness: Brightness.dark,
        ),
      ),
      home: const _PilotHome(),
    );
  }
}

class _PilotHome extends StatefulWidget {
  const _PilotHome();

  @override
  State<_PilotHome> createState() => _PilotHomeState();
}

class _PilotHomeState extends State<_PilotHome> {
  static const _channel = MethodChannel('com.sparsh.pocketpilot/sdk');
  static const _telemetry = EventChannel('com.sparsh.pocketpilot/telemetry');

  EnvironmentContext _env = EnvironmentContext.walking;
  String _lastJson = '';
  String _lastHapticJs = '';
  String _telemetryLine = 'Waiting for Sparsh HapticLang reply…';

  @override
  void initState() {
    super.initState();
    _telemetry.receiveBroadcastStream().listen((ev) {
      if (ev is Map && mounted) {
        setState(() {
          _telemetryLine =
              '✓ Sparsh played on ${(ev['tier'] ?? '').toString().toUpperCase()} tier · '
              '${ev['totalMs']} ms · ${ev['summary']}';
        });
      }
    }, onError: (_) {});
  }

  Future<void> _send(SemanticMessage msg) async {
    const compiler = HapticLangCompiler();
    const exporters = HapticLangExporters();
    final preview = compiler.compile(message: msg, tier: HardwareTier.rich, context: _env);
    final payload = msg.toAndroidIntentPayload(callerApp: 'PocketPilot Nav', envOverride: _env);

    setState(() {
      _lastJson = msg.toJsonString(pretty: true);
      _lastHapticJs = exporters.toHapticJsPattern(preview);
      _telemetryLine = 'Sent ACTION_PLAY_SEMANTIC → Sparsh HapticLang…';
    });

    await _channel.invokeMethod('sendHapticLang', payload);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PocketPilot Nav · SDK Demo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'ZERO Vibration Code Inside This App',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'PocketPilot Nav imports hapticlang_sdk and broadcasts semantic JSON '
                    '(Direction + Urgency + Distance + Confirmation) to the Sparsh HapticLang '
                    'layer via com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final e in EnvironmentContext.values)
                ChoiceChip(
                  label: Text(e.name.toUpperCase()),
                  selected: _env == e,
                  onSelected: (_) => setState(() => _env = e),
                ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => _send(
              const NavigationMessage(
                direction: Direction.left,
                distance: DistanceBand.near,
                urgency: Urgency.high,
                confirm: true,
              ),
            ),
            icon: const Icon(Icons.turn_left_rounded),
            label: const Text('Turn Left · Urgent · 50m · Confirm'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: () => _send(
              const NavigationMessage(
                direction: Direction.right,
                distance: DistanceBand.mid,
                urgency: Urgency.normal,
                confirm: false,
              ),
            ),
            icon: const Icon(Icons.turn_right_rounded),
            label: const Text('Turn Right · Normal · 150m'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: () => _send(
              const NavigationMessage(
                direction: Direction.behind,
                distance: DistanceBand.near,
                urgency: Urgency.high,
                confirm: true,
              ),
            ),
            icon: const Icon(Icons.u_turn_left_rounded),
            label: const Text('U-Turn · Urgent · 30m · Confirm'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _send(
              const ConfirmationMessage(positive: true, urgency: Urgency.normal),
            ),
            icon: const Icon(Icons.flag_rounded),
            label: const Text('Arrived · Positive Confirmation'),
          ),
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFF0E2920),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _telemetryLine,
                style: const TextStyle(
                  color: Color(0xFF00D68F),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (_lastJson.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Haptic.js Notation: $_lastHapticJs',
                style: const TextStyle(fontFamily: 'monospace')),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(_lastJson, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
            ),
          ],
        ],
      ),
    );
  }
}
