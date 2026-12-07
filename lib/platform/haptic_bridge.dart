import 'package:flutter/services.dart';

import '../hapticlang/spec.dart';

class PlaybackResult {
  const PlaybackResult({
    required this.played,
    this.mode,
    this.reason,
    this.scheduledAtMs,
  });

  final bool played;
  final String? mode;
  final String? reason;
  final int? scheduledAtMs;
}

class HapticBridge {
  static const MethodChannel _channel = MethodChannel('com.sparsh.app/haptics');

  Future<DeviceCapabilities> getCapabilities() async {
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>('getCapabilities');
      if (raw == null) return DeviceCapabilities.fallbackUnknown();
      return DeviceCapabilities.fromMap(raw);
    } on PlatformException {
      return DeviceCapabilities.fallbackUnknown();
    } on MissingPluginException {
      return DeviceCapabilities.fallbackUnknown();
    }
  }

  Future<PlaybackResult> playPattern(HapticPattern pattern) async {
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'playPattern',
        pattern.toNativeMap(),
      );
      if (raw == null) {
        return const PlaybackResult(played: false, reason: 'null_response');
      }
      return PlaybackResult(
        played: raw['played'] == true,
        mode: raw['mode'] as String?,
        reason: raw['reason'] as String?,
        scheduledAtMs: (raw['scheduledAtMs'] as num?)?.toInt(),
      );
    } on PlatformException catch (e) {
      return PlaybackResult(played: false, reason: e.code);
    } on MissingPluginException {
      return const PlaybackResult(played: false, reason: 'missing_plugin');
    }
  }

  Future<void> cancel() async {
    try {
      await _channel.invokeMethod('cancel');
    } catch (_) {
      // Safe no-op on unsupported platforms/tests
    }
  }

  Future<bool> scheduleDelayedTest({
    required int delayMs,
    required HapticPattern pattern,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('scheduleDelayedTest', {
        'delayMs': delayMs,
        'pattern': pattern.toNativeMap(),
      });
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  Future<int?> getBatteryPercent() async {
    try {
      final pct = await _channel.invokeMethod<int>('getBatteryPercent');
      return (pct != null && pct >= 0) ? pct : null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> runHapticEchoCheck() async {
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>('runHapticEchoCheck');
      if (raw == null) return const {'supported': false, 'reason': 'null_response'};
      return raw.map((k, v) => MapEntry(k.toString(), v));
    } catch (e) {
      return {'supported': false, 'reason': e.toString()};
    }
  }

  Future<Map<String, dynamic>> runSelfDecodeBenchmark(HapticPattern pattern) async {
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'runSelfDecodeBenchmark',
        pattern.toNativeMap(),
      );
      if (raw == null) return const {'supported': false, 'reason': 'null_response'};
      return raw.map((k, v) => MapEntry(k.toString(), v));
    } catch (e) {
      return {'supported': false, 'reason': e.toString()};
    }
  }
}
