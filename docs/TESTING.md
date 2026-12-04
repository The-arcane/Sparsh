# Sparsh — Testing & Device Verification Report

## 1. Automated Verification (`flutter test` & `flutter analyze`)
- `flutter analyze`: **0 issues found**.
- `flutter test`: **17/17 tests passed**:
  - `test/hapticlang_engine_test.dart` (12 tests):
    - JSON v1.0 schema round-trip across all 114 supported messages & invalid version rejection.
    - Level A symbolic encode/decode round-trip across all 114 messages.
    - Level B compiled-pattern decoding strictly from raw `(startMs, durationMs)` segments across all **114 messages × 3 tiers × 4 contexts = 1,368 combinations**.
    - Default duration cap `<= 3000 ms` and zero pairwise compiled signature collisions.
    - Binary tier `>= 60 ms` minimum pulse floor enforcement.
    - Adaptive 2-down-1-up staircase convergence (algorithm unit test on simulated observer, ≤16 trials).
    - Confusion-aware adaptation boosting only confused pairs (`>= 20%`, `>= 2` errors) while preserving compiled-pattern decodability.
    - Recognition metrics: 4×4 perfect matrix = `2.00 bits` IT, uniform 4×4 matrix = `0.00 bits` IT, 95% Wilson CI bounds.
  - `test/database_test.dart` (1 test): SQLite persistence with participant isolation (`P01` vs `P02`), event log, beacons, lesson progress, and `deleteAllData()`.
  - `test/beacon_and_relay_test.dart` (4 tests): 4-sector relative direction mapping, distance bands, mandatory `> 30 m` GPS accuracy arrival suppression, and metadata-only Relay event parsing.

## 2. Privacy Permission Audit (`aapt dump permissions`)
Executed directly on `build/app/outputs/flutter-apk/app-release.apk`:
- `android.permission.VIBRATE`
- `android.permission.POST_NOTIFICATIONS`
- `android.permission.ACCESS_FINE_LOCATION`
- `android.permission.ACCESS_COARSE_LOCATION`
- `com.sparsh.sparsh.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`
- **Confirmed ABSENT:** `android.permission.INTERNET`

## 3. Physical Device Verification (Recorded Separately)

### Device 1: OnePlus 10R (`CPH2423`, serial `5TX8X8EIBQXOTOAY`)
- **OS:** Android 15 (API 35)
- **Hardware Probe (`dumpsys vibrator_manager` + Sparsh Capability Screen):**
  - Vibrator: Yes · Amplitude control: Yes · Composition API: Yes
  - Supported primitives: All 8 (`CLICK`, `THUD`, `SPIN`, `QUICK_RISE`, `SLOW_RISE`, `QUICK_FALL`, `TICK`, `LOW_TICK`)
  - Resonant frequency: `150.0 Hz` (range `140–160 Hz`, 1 Hz resolution); Android 16 envelope API not present on API 35
  - Detected tier: **RICH**
- **Playback Verification:**
  - Foreground Rich composition & Amplitude waveform verified via `dumpsys vibrator_manager` (`status: finished`, `usage: NOTIFICATION`, scheduling latency 1–3 ms).
  - Screen-off `USAGE_NOTIFICATION` delayed test: **PASSED** (fired cleanly with screen locked).
- **Relay / Beacon / TalkBack:** Ready for full walkthrough & tomorrow's P01–P04 study.

### Device 2: OnePlus 12R (`CPH2585`, serial `31d7f745`)
- **OS:** Android 16 (API 36)
- **Hardware Probe (`dumpsys vibrator_manager` + Sparsh Capability Screen):**
  - Vibrator: Yes · Amplitude control: Yes · Composition API: OS supported, but **0 HAL primitives (`[]`)**
  - Resonant frequency: `NaN` (`mFrequenciesHz = null`) · Envelope effects: Not exposed by HAL
  - Detected tier: **AMPLITUDE**
- **Key Cross-Device Finding:** Even though OnePlus 12R runs a newer OS (Android 16 / API 36) than OnePlus 10R (Android 15 / API 35), its OEM HAL exposes fewer vibration primitives — proving that runtime capability probing and multi-tier compilation are essential in production, not theoretical.
- **Install:** `Performing Streamed Install` → `Success`; launched cleanly.
