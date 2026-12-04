import 'dart:convert';

import 'package:flutter/services.dart';

import '../hapticlang/compiler.dart';
import '../hapticlang/spec.dart';
import '../hapticlang/urgency_classifier.dart';

class NativeRelayEvent {
  const NativeRelayEvent({
    required this.timestampIso,
    required this.sourceLabel,
    required this.eventType,
    required this.senderTier,
    required this.urgency,
  });

  factory NativeRelayEvent.fromJson(Map<String, dynamic> j) => NativeRelayEvent(
        timestampIso: (j['timestampIso'] as String?) ?? '',
        sourceLabel: (j['sourceLabel'] as String?) ?? 'App',
        eventType: NotifyEventType.values.firstWhere(
          (e) => e.name == j['eventType'],
          orElse: () => NotifyEventType.alert,
        ),
        senderTier: SenderTier.values.firstWhere(
          (e) => e.name == j['senderTier'],
          orElse: () => SenderTier.other,
        ),
        urgency: Urgency.values.firstWhere(
          (e) => e.name == j['urgency'],
          orElse: () => Urgency.normal,
        ),
      );

  final String timestampIso;
  final String sourceLabel;
  final NotifyEventType eventType;
  final SenderTier senderTier;
  final Urgency urgency;

  NotificationMessage toMessage() => NotificationMessage(
        eventType: eventType,
        senderTier: senderTier,
        urgency: urgency,
      );
}

class RelayBridge {
  static const MethodChannel _channel = MethodChannel('com.sparsh.app/relay');

  Future<bool> isListenerEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('isListenerEnabled') == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isListenerConnected() async {
    try {
      return await _channel.invokeMethod<bool>('isListenerConnected') == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> openListenerSettings() async {
    try {
      await _channel.invokeMethod('openListenerSettings');
    } catch (_) {}
  }

  Future<void> openBatterySettings() async {
    try {
      await _channel.invokeMethod('openBatterySettings');
    } catch (_) {}
  }

  Future<String?> pickContact() async {
    try {
      return await _channel.invokeMethod<String>('pickContact');
    } catch (_) {
      return null;
    }
  }

  /// Precompiles all 36 NotificationMessage patterns + offline Naive Bayes weights into JSON
  /// and syncs to Kotlin so background Relay runs with zero Dart-isolate dependency.
  Future<void> syncRelayTable({
    required HapticCompiler compiler,
    required HardwareTier tier,
    required UserProfile profile,
    required EnvironmentContext context,
    required bool enabled,
    required List<String> favourites,
    bool allowCalls = true,
    bool allowMessages = true,
    bool allowCalendar = true,
    bool allowAlerts = false,
    bool aiUrgencyEnabled = true,
    bool muteLowPromo = true,
    OfflineUrgencyClassifier? classifier,
    int cooldownMs = 4000,
  }) async {
    final table = <String, dynamic>{};
    for (final ev in NotifyEventType.values) {
      for (final s in SenderTier.values) {
        for (final u in Urgency.values) {
          final msg = NotificationMessage(eventType: ev, senderTier: s, urgency: u);
          final pattern = compiler.compile(
            message: msg,
            tier: tier,
            profile: profile,
            context: context,
            usage: 'notification',
          );
          table['${ev.name}_${s.name}_${u.name}'] = pattern.toNativeMap();
        }
      }
    }

    final config = {
      'enabled': enabled,
      'favourites': favourites,
      'allowCalls': allowCalls,
      'allowMessages': allowMessages,
      'allowCalendar': allowCalendar,
      'allowAlerts': allowAlerts,
      'aiUrgencyEnabled': aiUrgencyEnabled,
      'muteLowPromo': muteLowPromo,
      'cooldownMs': cooldownMs,
    };

    final modelJson = jsonEncode((classifier ?? OfflineUrgencyClassifier()).exportWeightsJson());

    try {
      await _channel.invokeMethod('syncRelayData', {
        'patternsJson': jsonEncode(table),
        'configJson': jsonEncode(config),
        'modelJson': modelJson,
      });
    } catch (_) {}
  }

  Future<List<NativeRelayEvent>> getNativeEvents() async {
    try {
      final raw = await _channel.invokeMethod<List<Object?>>('getNativeEvents');
      if (raw == null) return const [];
      return raw
          .whereType<String>()
          .map((line) => NativeRelayEvent.fromJson(
              (jsonDecode(line) as Map).cast<String, dynamic>()))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> clearNativeEvents() async {
    try {
      await _channel.invokeMethod('clearNativeEvents');
    } catch (_) {}
  }

  Future<void> triggerTestNotification({String title = 'Sparsh Demo'}) async {
    try {
      await _channel.invokeMethod('triggerTestNotification', {'title': title});
    } catch (_) {}
  }
}
