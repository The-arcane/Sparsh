# Sparsh · HapticLang — Testing & Device Verification Report (`v2.3.3+11`)

## 1. Automated Verification (`flutter test`, `dart test` & `dart analyze`)
- `dart analyze` / `flutter analyze`: **0 issues found**.
- **Total Automated Tests Passing: `65 / 65`** (`63` app tests + `2` standalone `packages/hapticlang_sdk` tests):
  - `packages/hapticlang_sdk/test/` (**2 tests**): Standalone zero-UI SDK golden conformance vectors across `rich`, `amplitude`, and `binary` tiers + prior-art exporters (`.ahap`, ISO/IEC 23090-31, `Haptic.js`).
  - `test/motor_roundtrip_fuzz_test.dart`: **500-case simulated LRA/ERM motor-physics fuzzer** modeling spin-up lag (`18 ms`), coast-down ring (`20 ms`), jitter (`±14 ms`), and 1-bit binary amplitude clipping — **≥98% round-trip semantic recovery** across all tiers including `BINARY`.
  - `test/ablation_benchmark_test.dart`: Engine capacity ablation (**72 unique 4-slot navigation states, 6.17-bit capacity, 0 collisions**), zero-LLM size & latency (`<1 ms`) comparison, and per-device 2-AFC JND alphabet synthesis.
  - `test/hapticlang_engine_test.dart`: JSON v1.0 schema, Level A symbolic codec, Level B compiled-pattern decoding across **1,368 combinations**, duration cap `<= 3000 ms`, zero collisions, Binary `>= 60 ms` floor, staircase convergence, confusion-aware adaptation, Wilson 95% CI, and Shannon Information Transfer (bits).
  - `test/sparsh_v2_engine_test.dart`: HapticLang v1.1 Iconic Dialect (Touch Ringtones across Normal & Important, Binary `>= 60 ms` floor), 28-app default signatures, zero-width Secret Touch Canvas round-trip, Offline Smart Reply, and Hinglish/English Autopilot parser.
  - `test/database_test.dart`: SQLite persistence with participant isolation, event timeline, saved places, lesson progress, and 1-tap `deleteAllData()`.
  - `test/beacon_and_relay_test.dart`: 4-sector relative direction mapping, distance bands, `> 30 m` GPS accuracy arrival suppression, and metadata-only Relay event parsing.
  - `test/urgency_classifier_test.dart`: Offline Multinomial Naive Bayes evaluation on unseen Indian notifications, on-device online learning (`teachExample`), and Kotlin JSON weight export.
  - `test/intent_parser_test.dart`: Offline English & Hinglish natural-sentence → HapticLang semantic intent parsing.
  - `test/widget_smoke_test.dart`: Consumer screens across Dark & Light Mode, **Automated No-Jargon audit**, 19-Step Spotlight Walkthrough coverage, reduced-motion auto-skip, and **200% accessibility text scale** with zero overflows.

## 2. Privacy Permission Audit (`aapt2 dump permissions`)
Executed directly on the signed release ARM64 APK (`releases/sparsh-latest.apk`, `19.3 MB`):
- `android.permission.VIBRATE`
- `android.permission.WAKE_LOCK` (brief partial wake lock for reliable screen-off Rider Maps & SDK Intent buzz)
- `android.permission.POST_NOTIFICATIONS`
- `android.permission.ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` (optional, on-demand for Find My Way / Safe Walk SOS)
- `android.permission.RECORD_AUDIO` + `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_MICROPHONE` (optional, strictly volatile RAM-only 16 kHz dB / Sound Radar; zero audio ever saved)
- `com.sparsh.sparsh.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`
- **Confirmed ABSENT (ZERO):** `android.permission.INTERNET`, `android.permission.READ_CONTACTS`, and `android.permission.DUMP`.

## 3. Physical Device & Build Verification

### Device 1: OnePlus 10R (`CPH2423`)
- **OS:** Android 15 (API 35)
- **Hardware Probe (`dumpsys vibrator_manager`):**
  - Vibrator: Yes · Amplitude control: Yes · Composition API: Yes (all 8 primitives: `CLICK`, `THUD`, `SPIN`, `QUICK_RISE`, `SLOW_RISE`, `QUICK_FALL`, `TICK`, `LOW_TICK`)
  - Resonant frequency: `150.0 Hz` (`140–160 Hz`, 1 Hz resolution) → Detected tier: **RICH**
- **Live Hardware Verification (`v2.3.3+11`):**
  - Sculpted LRA envelopes, screen-off WakeLock playback, continuous 16 kHz RAM-only Quiet/Noisy dB detection, 200 Hz 2nd-order Laplacian high-pass accelerometer self-decode (`Measure → Check My Vibration Motor`), and standalone cross-app Intent demo (`PocketPilot Nav`, zero vibration code).
  - Visual Light & Dark audit captured live in `docs/screenshots/v5_01_feel.png` – `v5_08_canvas.png`.

### Device 2: OnePlus 12R (`CPH2585`)
- **OS:** Android 16 (API 36)
- **Hardware Probe:** Amplitude control supported, **0 Composition HAL primitives (`[]`)**, `NaN` resonant frequency → Detected tier: **AMPLITUDE** (screenshots preserved in `docs/screenshots/08_oneplus12r_amplitude_tier.png` & `09_oneplus12r_hardware_capabilities.png`).
- **Key Cross-Device Finding:** Even on a newer Android 16 OS, OEM HAL primitive exposure varies dramatically — proving that runtime capability probing and 3-tier compilation are essential in real deployments.

### iOS Experimental Core Haptics Build (`iOS 14.0+`)
- Native Swift `CHHapticEngine` + `CoreMotion` + `CoreLocation` compiled automatically via GitHub Actions `macos-latest` cloud runner into `app.ipa` (`8.35 MB`, experimental — installable on Windows via Sideloadly; see `docs/IOS_INSTALL_GUIDE.md`).
