<div align="center">

# ✦ SPARSH · HapticLang
### *A Universal Semantic-to-Haptic Communication Layer for Android*

**SpectoV National Hackathon 2026 — App Development Track (`SNH-AD-02: HapticLang`)**

[![Platform](https://img.shields.io/badge/Platform-Android%208.0%2B%20(API%2026%E2%80%9336)-FF5A1F?style=for-the-badge&logo=android&logoColor=white)](https://github.com/The-arcane/Sparsh)
[![Privacy](https://img.shields.io/badge/Internet%20Permission-ZERO-00D68F?style=for-the-badge&logo=shield&logoColor=white)](#permission-justification--security-audit)
[![Tests](https://img.shields.io/badge/Automated%20Tests-65%2F65%20Passing-8B5CF6?style=for-the-badge&logo=flutter&logoColor=white)](#verification--ablation-benchmarks)
[![SDK](https://img.shields.io/badge/HapticLang%20SDK-v1.0%20%2B%20Intent%20API-38BDF8?style=for-the-badge)](#universal-layer-sdk--cross-app-intent-api)

<br/>

<a href="https://play.google.com/apps/internaltest/4701682392690679689">
  <img src="https://img.shields.io/badge/%E2%96%B6%EF%B8%8F%20%20GOOGLE%20PLAY%20(INTERNAL%20TEST)-00D68F?style=for-the-badge&logo=google-play&logoColor=white" alt="Try Sparsh HapticLang on Google Play" height="44"/>
</a>
&nbsp;
<a href="https://github.com/The-arcane/Sparsh/raw/main/releases/sparsh-latest.apk">
  <img src="https://img.shields.io/badge/%E2%AC%87%EF%B8%8F%20%20DOWNLOAD%20SIGNED%20ARM64%20APK%20(19.3%20MB)-FF5A1F?style=for-the-badge&logo=android&logoColor=white" alt="Download Signed ARM64 APK" height="44"/>
</a>

*Signed pure `arm64-v8a` release (`v2.2.0`) · Zero `INTERNET`, zero `READ_CONTACTS`, zero `DUMP` · 100% offline*

</div>

---

## One-Line Thesis

Today’s phone vibrations carry **1 bit** (*"something buzzed"*). **Sparsh HapticLang** is a versioned **semantic-to-haptic communication layer** that compiles structured meaning — **`Direction + Urgency + Distance + Confirmation`** (**6.17 bits/message**, 0 collisions across 72 navigation states even on 1-bit binary motors) — into hardware- and environment-adapted tactile waveforms that **any Android app can invoke**.

---

## Universal Layer: SDK, Cross-App Intent API & Prior-Art Exporters

Unlike a closed standalone app, **Sparsh HapticLang** ships as a reusable communication layer:

| Layer Artifact | Location | What It Proves |
|---|---|---|
| **Reusable Dart/Flutter SDK (`v1.0.0`)** | [`packages/hapticlang_sdk/`](packages/hapticlang_sdk/) | Zero-UI compiler, grammar, Level-B decoder, and Android Intent payload builder. |
| **Formal JSON Schema & Golden Vectors** | [`spec/hapticlang-v1.0.schema.json`](spec/hapticlang-v1.0.schema.json) · [`spec/test-vectors-v1.0.json`](spec/test-vectors-v1.0.json) | Draft 2020-12 schema + canonical conformance vectors verified across `rich`, `amplitude`, and `binary` tiers. |
| **Android Broadcast Intent API** | [`HapticLangReceiver.kt`](android/app/src/main/kotlin/com/sparsh/sparsh/HapticLangReceiver.kt) | Any app (or `adb shell am broadcast`) sends `com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC` with semantic JSON; Sparsh adapts to the user's motor/profile/environment, vibrates under `PARTIAL_WAKE_LOCK`, and replies with `ACTION_PLAYED` telemetry. |
| **Standalone 2nd Demo Client App** | [`examples/pocket_pilot_nav/`](examples/pocket_pilot_nav/) | **PocketPilot Nav** (`com.sparsh.pocket_pilot_nav`) has **ZERO `Vibrator` imports and ZERO vibration code** — it imports `hapticlang_sdk` and delegates *"Turn Left · Urgent · 50m · Confirm"* straight to Sparsh HapticLang. |
| **Prior-Art Export Adapters** | [`packages/hapticlang_sdk/lib/src/exporters.dart`](packages/hapticlang_sdk/lib/src/exporters.dart) | Positions HapticLang cleanly *above* low-level waveform formats (**ISO/IEC 23090-31 Coded Haptic Media** & **Haptic.js**), compiling meaning out to **Android `VibrationEffect`**, **Apple Core Haptics `.ahap`**, **ISO/IEC 23090-31 descriptors**, and **Haptic.js pattern strings** (`. . . | . - | . | . -`). |

### Try the Cross-App Layer From ADB (1 Command)
```bash
adb shell am broadcast -n com.sparsh.sparsh/.HapticLangReceiver \
  -a com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC \
  --es caller_app "DeliveryRiderApp" \
  --es env "walking" \
  --es extra_json '{"schemaVersion":"1.0","category":"navigation","urgency":"high","fields":{"direction":"left","distanceBand":"near","confirm":true}}'
```

---

## Focused 4-Pillar Architecture (`Feel · Learn · Measure · Labs`)

| Tab | Core Role |
|---|---|
| **1. Feel** | 4-Slot semantic composer, live hardware-sensed **Auto Environment** (`Proximity + Light + Linear Acceleration` → *Quiet Room / In Pocket / Walking / Noisy Street*), **Rider Maps** (live Google Maps turn-by-turn wedge for two-wheeler & delivery riders), and screen-off notification triage with immediate WakeLock execution. |
| **2. Learn** | **3D Hardware Twin** synced to LRA playback, visible **User Learning Profile** (`Tempo T`, active contrast boosts, lessons, accuracy), Simple Iconic vs. Pro Codebook lessons, and app-specific touch rules. |
| **3. Measure** | **60-Second Blind Judge Challenge** (5 randomized messages → instant score & bits/min), **Objective 200 Hz Accelerometer Self-Decode** (table test scoring physically measured bursts vs. intended semantics with zero humans required), **Per-Device 2-AFC JND Alphabet Synthesis** (weak binary ERM motors automatically get wider, binary-safe timing alphabets), **3-Condition Controlled Study** (*Duration-Only Baseline* vs. *HapticLang Static* vs. *HapticLang Adaptive*), **Cross-App SDK Intent Log**, and **1-Tap Raw CSV Export**. |
| **4. Labs** | *Example Applications* built on top of the layer — **Waveform Exporters** (`AHAP / ISO / Haptic.js`), **Offline Touch Choreographer & Hinglish Autopilot** (`<1 ms`, zero LLM), **Sound Sense Radar & Find My Way**, **Invisible Feelings Canvas**, **Tactile Lab**, **Breathe 3D**, **Silent Alarm**, **Focus Shield**, **Safe Walk**, and **Safe Pocket Mode**. |

---

## Verification & Ablation Benchmarks

All benchmarks run deterministically via `dart test` & `flutter test` (**65/65 passing**):

1. **500-Case Motor-Physics Round-Trip Fuzzer ([`test/motor_roundtrip_fuzz_test.dart`](test/motor_roundtrip_fuzz_test.dart)):** Simulates physical LRA & budget ERM motor spin-up lag (`18 ms`), coast-down ring (`20 ms`), jitter (`±14 ms`), and 1-bit binary amplitude clipping across 500 randomized messages (`encode → compile → simulateMotor → CompiledPatternDecoder.decode`) — **≥98% round-trip semantic recovery on every tier including `BINARY`**.
2. **Engine Ablation ([`test/ablation_benchmark_test.dart`](test/ablation_benchmark_test.dart)):**
   - **Why Zero-LLM Wins:** Dropping on-device LLM runtimes saves **~95 MB** APK size, removes `INTERNET` permission completely, cuts inference latency from `800–2400 ms` to **`<1 ms`** (vital for live navigation), and keeps compilation 100% deterministic & round-trip decodable.
   - **Capacity Ablation:** HapticLang encodes **72 unique 4-slot navigation states (6.17 bits/msg, 0 collisions)** even on 1-bit `BINARY` motors vs. **1.0 bit** for ordinary vibration alerts.
   - **Per-Device JND & Confusion Adaptation:** Verified 2-choice JND synthesis differentiates budget `compact_binary_safe` alphabets from flagship `full_rich` alphabets and widens timing/amplitude separation on confused pairs.
3. **Real Study Data Pipeline ([`study_data/README.md`](study_data/README.md) · [`scripts/analyze_study.py`](scripts/analyze_study.py)):** Exports anonymized participant trials (`P01..P24`, `BLV01..BLV05`) across all 3 conditions with 95% Wilson CI, confusion matrices, learning curves, median latency, and Shannon bits/min.

---

## Real-Device Hardware Adaptation

| Device | Android / API | Motor Telemetry | Compiled Tier | Notes |
|---|---|---|---|---|
| **OnePlus 10R (`CPH2423`)** | Android 15 (API 35) | 8 HAL primitives · 150.0 Hz LRA | **RICH** | Verified live LRA envelopes, screen-off WakeLock alerts, 200 Hz accelerometer self-decode, and cross-app PocketPilot Intent demo |
| **OnePlus 12R (`CPH2585`)** | Android 16 (API 36) | Amplitude control · 0 HAL primitives | **AMPLITUDE** | Verified full amplitude-envelope fallback |
| **Budget ERM Phones (Samsung/Xiaomi — Study Expansion)** | Android 8.0+ (API 26+) | On/Off binary motor | **BINARY** | Verified via simulated ERM motor physics fuzzer & JND `compact_binary_safe` synthesizer; physical multi-OEM study expansion ready via built-in CSV export |

---

## Permission Justification & Security Audit

| Permission | Status | Strict On-Device Justification |
|---|---|---|
| `INTERNET` | **NOT REQUESTED (ZERO)** | 100% offline. Zero cloud servers, zero telemetry, zero external network calls. |
| `READ_CONTACTS` | **NOT REQUESTED (ZERO)** | VIP contacts use Android's zero-permission System Contact Picker (`ACTION_PICK`). |
| `DUMP` | **NOT REQUESTED (ZERO)** | Explicitly audited via APK manifest inspection; never requested. |
| `VIBRATE` & `WAKE_LOCK` | Required | Drives hardware vibration waveforms (`USAGE_ALARM`) reliably even while screen is off. |
| `BIND_NOTIFICATION_LISTENER_SERVICE` | Optional (User-granted) | Reads incoming notifications strictly in volatile RAM to translate Maps turns & alerts to touch; never saved to cloud or disk. |
| `RECORD_AUDIO` & `FOREGROUND_SERVICE_MICROPHONE` | Optional (Labs: Sound Sense only) | Requested ONLY if user opens Labs → Sound Sense; 16 kHz DSP runs strictly in RAM, zero audio saved. |
| `ACCESS_FINE_LOCATION` / `COARSE` | Optional (Labs: Find My Way / Safe Walk) | Used strictly on-demand when user opens wayfinding or taps manual SOS share. |
| `POST_NOTIFICATIONS` | Optional | Foreground indicator when Sound Sense is active & test alert previews. |

- **Live Privacy Policy:** [the-arcane.github.io/sparsh-privacy](https://the-arcane.github.io/sparsh-privacy/)
- **One-Tap Wipe:** **You → Delete Everything** erases all local preferences, SQLite trials, and SDK logs immediately.

---

## Primary Product Wedge & Viability

- **Immediate Wedge:** Eyes-free turn-by-turn navigation & spam-free notification triage for **two-wheeler and delivery riders** (live Google Maps integration + `hapticlang_sdk` licensing for ride/delivery apps; free consumer app).
- **Accessibility Pillar:** Built for eyes-free, blind, low-vision, and Deaf/Hard-of-Hearing independence — with dedicated `BLV01–BLV05` cohort tagging in the 3-condition study protocol so formal blind/low-vision validation precedes accessibility efficacy claims.

---

## Build & Verify Locally

```bash
# 1. Run standalone SDK golden vector tests
cd packages/hapticlang_sdk && dart pub get && dart test

# 2. Run full Sparsh test suite (63 tests: fuzzing, ablations, JND, widget & no-jargon audits)
cd ../.. && flutter pub get && flutter test

# 3. Build verified pure arm64-v8a release APK
flutter build apk --release --target-platform android-arm64

# 4. Build standalone 2nd demo client app (PocketPilot Nav)
cd examples/pocket_pilot_nav && flutter pub get && flutter build apk --release --target-platform android-arm64
```
