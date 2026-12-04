# Sparsh — System Architecture

## Layer Separation
- **Flutter / Dart (`lib/`):** UI (Tactile Minimalism light/dark themes), Riverpod state, HapticLang v1 spec/codec/compiler/compiled-decoder, psychophysical staircase & confusion adapter, Wilson CI & Information Transfer metrics, SQLite persistence (`sqflite`).
- **Native Android / Kotlin (`android/app/src/main/kotlin/com/sparsh/sparsh/`):**
  - `HapticEngine.kt`: Queries `Vibrator` APIs (API 26–36), selects Rich/Amplitude/Binary tier, renders `VibrationEffect.Composition` or waveforms with `VibrationAttributes.USAGE_NOTIFICATION` (API 33+) / `AudioAttributes.USAGE_NOTIFICATION` (API 26–32).
  - `RelayListenerService.kt`: `NotificationListenerService` that reads precompiled `relay_patterns.json` and `relay_config.json` directly from app-private `filesDir` — **zero dependency on a live Flutter UI or Dart isolate**. Persists metadata-only JSON lines (`relay_events.jsonl`, capped at 50 entries); never stores notification text.
  - `SensorBridge.kt`: `HeadingStreamHandler` (`TYPE_ROTATION_VECTOR`) and `ContextStreamHandler` (`TYPE_PROXIMITY`, `TYPE_LIGHT`, `TYPE_LINEAR_ACCELERATION`), active strictly while foreground UI subscribes.

## Platform Channels
- `com.sparsh.app/haptics` (`MethodChannel`): `getCapabilities`, `playPattern`, `cancel`, `scheduleDelayedTest`
- `com.sparsh.app/relay` (`MethodChannel`): `isListenerEnabled`, `isListenerConnected`, `openListenerSettings`, `openBatterySettings`, `syncRelayData`, `getNativeEvents`, `clearNativeEvents`, `triggerTestNotification`
- `com.sparsh.app/heading` (`EventChannel`): azimuth degrees + accuracy
- `com.sparsh.app/context` (`EventChannel`): foreground proximity, light lux, motion energy

## Privacy & Security Posture
- **No `INTERNET` permission** in `android/app/src/main/AndroidManifest.xml`.
- `android:allowBackup="false"`.
- Only `MainActivity` (launcher) and `RelayListenerService` (protected by `BIND_NOTIFICATION_LISTENER_SERVICE`) are exported.
