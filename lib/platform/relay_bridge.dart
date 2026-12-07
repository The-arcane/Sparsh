import 'dart:convert';

import 'package:flutter/services.dart';

import '../hapticlang/app_catalog.dart';
import '../hapticlang/compiler.dart';
import '../hapticlang/iconic_touches.dart';
import '../hapticlang/smart_reply.dart';
import '../hapticlang/spec.dart';
import '../hapticlang/urgency_classifier.dart';

class NativeRelayEvent {
  const NativeRelayEvent({
    required this.timestampIso,
    required this.sourceLabel,
    required this.eventType,
    required this.senderTier,
    required this.urgency,
    this.alertId = '',
    this.pkg = '',
    this.touch = IconicTouchId.whisper,
    this.reason = 'Everyday update',
    this.replyCategory = SmartReplyCategory.general,
    this.canReply = false,
    this.silenced = false,
    this.isFeeling = false,
  });

  factory NativeRelayEvent.fromJson(Map<String, dynamic> j) {
    final evRaw = (j['eventType'] as String?) ?? 'alert';
    return NativeRelayEvent(
      alertId: (j['alertId'] as String?) ?? '',
      timestampIso: (j['timestampIso'] as String?) ?? '',
      pkg: (j['pkg'] as String?) ?? '',
      sourceLabel: (j['sourceLabel'] as String?) ?? 'App',
      eventType: NotifyEventType.values.firstWhere(
        (e) => e.name == evRaw,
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
      touch: iconicTouchFromName(j['touch'] as String?),
      reason: (j['reason'] as String?) ?? 'Everyday update',
      replyCategory: const SmartReplyEngine().fromName(j['replyCategory'] as String?),
      canReply: (j['canReply'] as bool?) ?? false,
      silenced: (j['silenced'] as bool?) ?? false,
      isFeeling: evRaw == 'feeling',
    );
  }

  final String alertId;
  final String timestampIso;
  final String pkg;
  final String sourceLabel;
  final NotifyEventType eventType;
  final SenderTier senderTier;
  final Urgency urgency;
  final IconicTouchId touch;
  final String reason;
  final SmartReplyCategory replyCategory;
  final bool canReply;
  final bool silenced;
  final bool isFeeling;

  NotificationMessage toMessage() => NotificationMessage(
        eventType: eventType,
        senderTier: senderTier,
        urgency: urgency,
      );
}

class LiveReplyContext {
  const LiveReplyContext({
    required this.sender,
    required this.groupName,
    required this.messagePreview,
  });

  factory LiveReplyContext.fromMap(Map<dynamic, dynamic> m) => LiveReplyContext(
        sender: (m['sender'] as String?) ?? '',
        groupName: (m['groupName'] as String?) ?? '',
        messagePreview: (m['messagePreview'] as String?) ?? '',
      );

  final String sender;
  final String groupName;
  final String messagePreview;

  bool get isGroup => groupName.trim().isNotEmpty;
}

class SoundSenseEvent {
  const SoundSenseEvent({
    required this.type,
    this.rms = 0,
    this.soundId,
    this.label,
    this.touch,
    this.timestampMs,
  });

  factory SoundSenseEvent.fromMap(Map<dynamic, dynamic> m) => SoundSenseEvent(
        type: (m['type'] as String?) ?? 'level',
        rms: ((m['rms'] as num?) ?? 0).toDouble(),
        soundId: m['soundId'] as String?,
        label: m['label'] as String?,
        touch: m['touch'] != null ? iconicTouchFromName(m['touch'] as String?) : null,
        timestampMs: (m['timestampMs'] as num?)?.toInt(),
      );

  final String type; // level | detected
  final double rms;
  final String? soundId;
  final String? label;
  final IconicTouchId? touch;
  final int? timestampMs;
}

class RelayBridge {
  static const MethodChannel _channel = MethodChannel('com.sparsh.app/relay');
  static const EventChannel _soundChannel = EventChannel('com.sparsh.app/sound_sense');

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

  Future<String?> pickGgufModel() async {
    try {
      return await _channel.invokeMethod<String>('pickGgufModel');
    } catch (_) {
      return null;
    }
  }

  /// Precompiles BOTH:
  ///  - All 36 Pro Code (HapticLang v1) NotificationMessage patterns
  ///  - All 24 Simple Touch Ringtone patterns (12 iconic touches x {normal, important})
  /// plus per-app rules, quiet hours, and offline Naive Bayes weights into JSON.
  Future<void> syncRelayTable({
    required HapticCompiler compiler,
    required HardwareTier tier,
    required UserProfile profile,
    required EnvironmentContext context,
    required bool enabled,
    required List<String> favourites,
    String feelMode = 'simple', // simple | pro
    double strengthScale = 1.0,
    Map<String, AppTouchRule> appRules = const {},
    bool quietEnabled = false,
    int quietStartHour = 23,
    int quietEndHour = 7,
    bool riderModeEnabled = false,
    bool allowCalls = true,
    bool allowMessages = true,
    bool allowCalendar = true,
    bool allowAlerts = true,
    bool aiUrgencyEnabled = true,
    bool muteLowPromo = true,
    String envContext = 'auto',
    OfflineUrgencyClassifier? classifier,
    int cooldownMs = 3500,
  }) async {
    final table = <String, dynamic>{};

    // 1. Pro Code (HapticLang v1) 36 notification patterns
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

    // 2. Simple Touch Ringtones (HapticLang v1.1 Iconic Dialect)
    const iconicCompiler = IconicTouchCompiler();
    for (final touch in IconicTouchId.values) {
      for (final imp in const [AlertImportance.normal, AlertImportance.important]) {
        final pat = iconicCompiler.compile(
          touch: touch,
          importance: imp,
          tier: tier,
          strengthScale: strengthScale,
        );
        table['touch_${touch.name}_${imp.name}'] = pat.toNativeMap();
      }
    }

    final rulesJson = <String, dynamic>{};
    for (final entry in appRules.entries) {
      rulesJson[entry.key] = {
        'touch': entry.value.touch.name,
        'level': entry.value.level,
      };
    }

    final config = {
      'enabled': enabled,
      'feelMode': feelMode,
      'favourites': favourites,
      'appRules': rulesJson,
      'quietEnabled': quietEnabled,
      'quietStartHour': quietStartHour,
      'quietEndHour': quietEndHour,
      'riderModeEnabled': riderModeEnabled,
      'allowCalls': allowCalls,
      'allowMessages': allowMessages,
      'allowCalendar': allowCalendar,
      'allowAlerts': allowAlerts,
      'aiUrgencyEnabled': aiUrgencyEnabled,
      'muteLowPromo': muteLowPromo,
      'envContext': envContext,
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

  Future<void> triggerTestNotification({
    String title = 'Sparsh Demo',
    String body = 'Feel how Sparsh turns alerts into touch',
    String? testPkg,
  }) async {
    try {
      await _channel.invokeMethod('triggerTestNotification', {
        'title': title,
        'body': body,
        'testPkg': ?testPkg,
      });
    } catch (_) {}
  }

  Future<LiveReplyContext?> getReplyContext(String alertId) async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('getReplyContext', {'alertId': alertId});
      if (raw is Map) return LiveReplyContext.fromMap(raw);
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> replyToAlert({required String alertId, required String text}) async {
    try {
      return await _channel.invokeMethod<bool>('replyToAlert', {
            'alertId': alertId,
            'text': text,
          }) ==
          true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> shareFeeling(String text) async {
    try {
      return await _channel.invokeMethod<bool>('shareFeeling', {'text': text}) == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> startSoundSense() async {
    try {
      return await _channel.invokeMethod<bool>('startSoundSense') == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopSoundSense() async {
    try {
      await _channel.invokeMethod('stopSoundSense');
    } catch (_) {}
  }

  Future<bool> isSoundSenseRunning() async {
    try {
      return await _channel.invokeMethod<bool>('isSoundSenseRunning') == true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> consumeLaunchTarget() async {
    try {
      return await _channel.invokeMethod<String>('consumeLaunchTarget');
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getSdkEvents() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('getSdkEvents');
      if (raw == null) return const [];
      final out = <Map<String, dynamic>>[];
      for (final line in raw) {
        if (line is String && line.trim().isNotEmpty) {
          try {
            out.add((jsonDecode(line) as Map).cast<String, dynamic>());
          } catch (_) {}
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<bool> sendDemoSdkBroadcast({
    required String extraJson,
    String callerApp = 'PocketPilot Nav',
    String env = 'quiet',
  }) async {
    try {
      return await _channel.invokeMethod<bool>('sendDemoSdkBroadcast', {
            'extra_json': extraJson,
            'caller_app': callerApp,
            'env': env,
          }) ==
          true;
    } catch (_) {
      return false;
    }
  }

  Stream<SoundSenseEvent> soundSenseStream() {
    return _soundChannel
        .receiveBroadcastStream()
        .where((e) => e is Map)
        .map((e) => SoundSenseEvent.fromMap(e as Map));
  }
}
