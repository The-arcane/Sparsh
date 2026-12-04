# Sparsh — Testing & Device Verification Report

## 1. Automated Verification (`flutter test` & `flutter analyze`)
- `flutter analyze`: **0 issues found**.
- `flutter test`: **29/29 tests passed**:
  - `test/hapticlang_engine_test.dart` (12 tests): JSON v1.0 schema, Level A symbolic codec (114 messages), Level B compiled-pattern decoding across **1,368 combinations**, duration cap `<= 3000 ms`, zero collisions, Binary `>= 60 ms` floor, staircase convergence, confusion-aware adaptation, Wilson 95% CI, and Shannon Information Transfer (bits).
  - `test/database_test.dart` (1 test): SQLite persistence with participant isolation (`P01` vs `P02`), event log, beacons, lesson progress, and `deleteAllData()`.
  - `test/beacon_and_relay_test.dart` (4 tests): 4-sector relative direction mapping, distance bands, mandatory `> 30 m` GPS accuracy arrival suppression, and metadata-only Relay event parsing.
  - `test/urgency_classifier_test.dart` (3 tests): Offline Multinomial Naive Bayes evaluation on 18 unseen held-out Indian notifications, live on-device online learning (`teachExample`), and Kotlin JSON weight export.
  - `test/intent_parser_test.dart` (5 tests): Offline natural-sentence → HapticLang semantic intent parsing (navigation, arrival, VIP call, promo spam, confirmation).
  - `test/widget_smoke_test.dart` (4 tests): Full screen rendering in **Dark Mode**, **Light Mode**, `CinematicIntroScreen` reduced-motion auto-skip (`disableAnimations: true`), and **200% accessibility text scale** in Light Mode with zero layout overflows.

## 2. Privacy Permission Audit (`aapt dump permissions`)
Executed directly on `build/app/outputs/flutter-apk/app-release.apk` (19.84 MB ARM64):
- `android.permission.VIBRATE`
- `android.permission.WAKE_LOCK` (brief 4s partial wake lock for reliable screen-off VIP Relay buzz)
- `android.permission.POST_NOTIFICATIONS`
- `android.permission.ACCESS_FINE_LOCATION`
- `android.permission.ACCESS_COARSE_LOCATION`
- `com.sparsh.sparsh.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`
- **Confirmed ABSENT:** `android.permission.INTERNET` and `android.permission.READ_CONTACTS`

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
- **Live Dark & Light Visual Audit (OnePlus 10R):** Captured and inspected flagship screens in both Dark Mode and Light Mode (`01_learn.png`, `10_smart_ai_dark.png`, `11_studio_dark.png`, `12_cheat_sheet_dark.png`, `13_learn_light.png`, `14_smart_ai_light.png`, `15_smart_ai_results_dark.png`); verified zero overflow, zero chip truncation, and clean neutral progress-bar tracks.
- **Relay / Beacon / TalkBack:** Ready for full walkthrough & P01–P04 study (zero fabricated study data).

### Device 2: OnePlus 12R (`CPH2585`, serial `31d7f745`)
- **OS:** Android 16 (API 36)
- **Hardware Probe (`dumpsys vibrator_manager` + Sparsh Capability Screen):**
  - Vibrator: Yes · Amplitude control: Yes · Composition API: OS supported, but **0 HAL primitives (`[]`)**
  - Resonant frequency: `NaN` (`mFrequenciesHz = null`) · Envelope effects: Not exposed by HAL
  - Detected tier: **AMPLITUDE**
- **Key Cross-Device Finding:** Even though OnePlus 12R runs a newer OS (Android 16 / API 36) than OnePlus 10R (Android 15 / API 35), its OEM HAL exposes fewer vibration primitives — proving that runtime capability probing and multi-tier compilation are essential in production, not theoretical.
- **Install:** `Performing Streamed Install` → `Success`; launched cleanly.
