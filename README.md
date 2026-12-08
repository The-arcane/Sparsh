<div align="center">

<img src="docs/play_store/sparsh_icon_512.png" alt="Sparsh 3D Tactile Emblem" width="128" />

# S P A R S H · HapticLang

### *Feel what matters. Never look down.*

**A Universal Semantic-to-Haptic Communication Layer for Android & iOS · Built for SpectoV National Hackathon 2026 (`SNH'26 · SNH-AD-02: HapticLang`)**

[![Download Android APK](https://img.shields.io/badge/⬇_DOWNLOAD_ANDROID_APK-Sparsh_v2.3.3_(19.3_MB_ARM64)-FF5A1F?style=for-the-badge&logo=android&logoColor=white)](https://github.com/The-arcane/Sparsh/raw/main/releases/sparsh-latest.apk)
&nbsp;
[![Download iOS IPA](https://img.shields.io/badge/⬇_DOWNLOAD_iOS_IPA-Core_Haptics_(8.3_MB_Sideloadly)-111117?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/The-arcane/Sparsh/releases/download/ios-latest/app.ipa)
&nbsp;
[![Google Play Internal Test](https://img.shields.io/badge/▶_GOOGLE_PLAY-Internal_Test-00D68F?style=for-the-badge&logo=google-play&logoColor=white)](https://play.google.com/apps/internaltest/4701682392690679689)

[![Privacy](https://img.shields.io/badge/Internet_Permission-ZERO_(100%25_Offline)-00D68F?style=flat-square&logo=shield&logoColor=white)](#permission-justification--privacy-audit)
[![Capacity](https://img.shields.io/badge/Information_Capacity-6.17_bits%2Fmsg_(0_Collisions)-8B5CF6?style=flat-square&logo=databricks&logoColor=white)](#verification--ablation-benchmarks)
[![Engines](https://img.shields.io/badge/Native_Engines-Android_LRA_+_Apple_Core_Haptics-38BDF8?style=flat-square&logo=flutter&logoColor=white)](#zero-internet-cross-platform-architecture)
[![Tests](https://img.shields.io/badge/Automated_Tests-65%2F65_Passing-22C55E?style=flat-square&logo=dart&logoColor=white)](#build--verify-locally)
[![iOS Cloud IPA](https://img.shields.io/github/actions/workflow/status/The-arcane/Sparsh/ios-unsigned.yml?label=iOS_Cloud_IPA&style=flat-square&logo=apple)](https://github.com/The-arcane/Sparsh/actions/workflows/ios-unsigned.yml)

<br/>

<img src="docs/play_store/sparsh_feature_1024x500.png" alt="Sparsh — Feel what matters. Never look down." width="100%" />

*Signed pure `arm64-v8a` Android release (`19.3 MB`) + Native Apple Core Haptics iOS `.ipa` (`8.3 MB`) · Zero `INTERNET`, zero `READ_CONTACTS`, zero `DUMP` · **Tip:** Best felt without a thick phone cover.*

</div>

---

## 📲 Quick Install (Android & iPhone — Zero Mac Needed)

### 🤖 Android (Direct APK or Google Play)
> **[👉 Click here to Download the Signed ARM64 APK (`sparsh-latest.apk` · 19.3 MB)](https://github.com/The-arcane/Sparsh/raw/main/releases/sparsh-latest.apk)** · or join **[Google Play Internal Testing](https://play.google.com/apps/internaltest/4701682392690679689)** / **[Google Play Closed Testing](https://play.google.com/apps/testing/com.sparsh.sparsh)** *(~19 MB download while completing Google Play's mandatory 14-day testing window)*

1. Download and install **`sparsh-latest.apk`** on any Android 8.0+ (ARM64) phone.
2. Follow the **5-Chapter Guided Setup** and interactive **19-Step Spotlight Walkthrough** across all 4 tabs (**Feel · Learn · Measure · Labs**).
3. *(Optional)* Grant **Notification Access** so live Google Maps turns, VIP chats, and UPI alerts automatically translate into distinct vibrations even with your screen off.
4. *(Optional Demo Client)* Install [**PocketPilot Nav**](examples/pocket_pilot_nav/) — a separate app with **zero vibration code** that sends turn-by-turn semantic JSON over Android Intents straight to Sparsh.

### 🍎 iPhone (`iOS 14.0+` · Native Apple Core Haptics via Windows + Sideloadly)
> **[👉 Click here to Download the Unsigned iOS IPA (`app.ipa` · 8.3 MB)](https://github.com/The-arcane/Sparsh/releases/download/ios-latest/app.ipa)** *(built automatically on GitHub's `macos-latest` cloud runner — [view green build](https://github.com/The-arcane/Sparsh/actions/workflows/ios-unsigned.yml))*

1. **Install Windows Tools (one-time):** Install **iTunes (Windows 64-bit `.exe`)** and **iCloud for Windows** directly from Apple's website *(not Microsoft Store)*, plus **[Sideloadly](https://sideloadly.io/)**.
2. **Connect iPhone:** Plug your iPhone into Windows via USB, unlock it, and tap **Trust** on *"Trust This Computer?"*.
3. **Sideload `app.ipa`:** Open **Sideloadly** → verify your iPhone appears in the top box → drag & drop **`app.ipa`** → enter your free Apple ID → click **Start** *(1–2 min)*.
4. **Trust App (first time only):** On iPhone go to **Settings → General → VPN & Device Management → your Apple ID → Trust** *(and enable **Settings → Privacy & Security → Developer Mode** if prompted)*.

👉 Full illustrated iOS guide & platform feature parity notes: **[`docs/IOS_INSTALL_GUIDE.md`](docs/IOS_INSTALL_GUIDE.md)**

---

## ✨ Live Hardware Gallery (Captured on OnePlus 10R)

<div align="center">

| Feel · Spam Shield & Auto-Env | Rider Maps · 4-Slot Turn Cues | Learn · Live 3D Hardware Twin | Measure · Quiz & Motor Check |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/v5_05_feel_dark.png" width="210" /> | <img src="docs/screenshots/v5_06_rider.png" width="210" /> | <img src="docs/screenshots/v5_02_learn.png" width="210" /> | <img src="docs/screenshots/v5_03_measure.png" width="210" /> |

| Labs · Everyday Utilities | Sound Radar · Offline Emergency | Secret Touch Canvas (WhatsApp) | Feel · Warm Daylight Theme |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/v5_04_labs.png" width="210" /> | <img src="docs/screenshots/v5_07_radar.png" width="210" /> | <img src="docs/screenshots/v5_08_canvas.png" width="210" /> | <img src="docs/screenshots/v5_01_feel.png" width="210" /> |

</div>

---

## 🧠 Why Sparsh Exists

Today's phone vibrations carry **1 bit of information** (*"something buzzed"*). Whether it's a left turn in 30 meters, an urgent call from Mom, a UPI payment, or a Swiggy promo — your pocket buzzes identically, forcing riders, commuters, and eyes-free users to pull out their phone dozens of times a day.

**Sparsh HapticLang** turns vibration into a structured, hardware-adaptive **6.17-bit tactile language** (`Direction + Urgency + Distance + Confirmation`, **0 collisions across 72 navigation states** even on 1-bit budget motors) — packaged as both a polished everyday app **and** a reusable SDK that any third-party app can invoke.

---

## 🏆 Complete Feature Matrix (4 Clean Tabs: `Feel · Learn · Measure · Labs`)

| # | Pillar | What Sparsh Delivers |
| :-: | :--- | :--- |
| **1** | **Feel · Customizable Hero & Live Auto-Environment** | Choose between **3D Tactile Core**, **Touch Watch Dial**, **Spam Shield**, or **AI Studio**. Live hardware sensors (`Proximity + Ambient Light + Linear Acceleration + RAM-only 16 kHz dB`) auto-switch between *Quiet Room*, *In Pocket*, *Walking*, and *Noisy Street* to adapt pulse strength & tempo automatically. |
| **2** | **Rider Maps (Two-Wheeler & Commuter Wedge)** | Reads live Google Maps turn-by-turn notifications in your pocket and fires unmistakably distinct sculpted cues for **Left**, **Right**, **Straight**, **U-Turn**, and **Arrived** + urgency, distance & confirmation lock — while silencing promo spam. |
| **3** | **Learn · Interactive 3D Hardware Twin & Touch Ringtones** | Drag & spin a live 3D phone synced to LRA ripples. Switch between **Simple Mode** (11 distinct Touch Ringtones across 28 apps like WhatsApp, PhonePe, Swiggy) and **Pro Code** (structured HapticLang codebook + *Guess the App* practice). |
| **4** | **Measure · 60s Touch Quiz, Motor Check & Tuning** | Play the **60-Second Touch Quiz** without looking, run the **Vibration Motor Check** (200 Hz 2nd-order Laplacian high-pass accelerometer self-decode verifying motor timing clarity with zero humans), and save personal **Motor Tuning** (2-AFC JND calibration). |
| **5** | **Touch Studio & Hinglish Autopilot (`<1 ms` Offline)** | Sculpt custom sensations or type natural English/Hinglish commands (*"Bike chala raha hu, Swiggy promo band kar"*, *"Mom ko VIP bana de"*, *"Quiet hours ON"*) — executes instantly offline with zero LLM bloat. |
| **6** | **Offline Sound Radar & Find My Way** | Continuous 16 kHz RAM-only DSP alerts Deaf/Hard-of-Hearing users to **Fire Alarms**, **Doorbells**, **Door Knocks**, and **Baby Cries** via distinct emergency vibrations *(experimental — not a certified safety device)* — paired with compass-guided **Find My Way** homing to saved places. |
| **7** | **Secret Touch Canvas (Zero-Width WhatsApp Hugs)** | Draw a custom heartbeat or hug on the dark plasma pad and share it invisibly inside normal WhatsApp or SMS text using zero-width Unicode — zero ugly codes visible in chat. |
| **8** | **Everyday Eyes-Free Utilities** | **Breathe 3D** (4-phase eyes-closed calm), **Tactile Playground** (24-click Mechanical Crown, Bubble-Wrap & Beat Reflex), **Silent Alarm** (3-stage sunrise ramp), **Focus Shield**, **Safe Walk** (heartbeat check-ins + 1-tap SOS share), and **AMOLED Safe Pocket Mode**. |
| **9** | **19-Step Live Spotlight Walkthrough** | Interactive cutout spotlight tour gliding across all 4 tabs (**Feel · Learn · Measure · Labs**) with live hit-test passthrough so first-time users feel and test features right inside the guide. |
| **10** | **Research & Expert Mode (Hidden by Default)** | Keep everyday screens 100% jargon-free, or toggle **Expert Mode** in **You** to unlock the **Cross-App SDK Intent Log**, **3-Condition Controlled Study (`P01..P24` + `BLV01..BLV05`) + Raw CSV Export**, and **Prior-Art Waveform Exporters**. |

---

## 🌐 Universal Layer: SDK, Cross-App Intent API & Prior-Art Exporters

Unlike a closed standalone app, **Sparsh HapticLang** ships as a universal communication layer:

| Layer Artifact | Location | What It Proves |
|---|---|---|
| **Reusable Dart/Flutter SDK (`v1.0.0`)** | [`packages/hapticlang_sdk/`](packages/hapticlang_sdk/) | Zero-UI compiler, grammar, Level-B timing decoder, and Android Intent payload builder. |
| **Formal JSON Schema & Golden Vectors** | [`spec/hapticlang-v1.0.schema.json`](spec/hapticlang-v1.0.schema.json) · [`spec/test-vectors-v1.0.json`](spec/test-vectors-v1.0.json) | Draft 2020-12 schema + canonical conformance vectors verified across `rich`, `amplitude`, and `binary` tiers. |
| **Android Cross-App Intent API** | [`HapticLangReceiver.kt`](android/app/src/main/kotlin/com/sparsh/sparsh/HapticLangReceiver.kt) | Any app (or `adb`) broadcasts `com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC` with semantic JSON; Sparsh cancels stale queues, adapts to the user's motor/profile/environment, vibrates under `PARTIAL_WAKE_LOCK`, and replies with `ACTION_PLAYED` telemetry. |
| **Standalone 2nd Demo Client App** | [`examples/pocket_pilot_nav/`](examples/pocket_pilot_nav/) | **PocketPilot Nav** (`com.sparsh.pocket_pilot_nav`, `14.6 MB`) has **ZERO `Vibrator` imports and ZERO vibration code** — it imports `hapticlang_sdk` and delegates navigation semantics straight to Sparsh. |
| **Prior-Art Export Adapters** | [`packages/hapticlang_sdk/lib/src/exporters.dart`](packages/hapticlang_sdk/lib/src/exporters.dart) | Positions HapticLang cleanly *above* low-level waveform formats, compiling meaning out to **Android `VibrationEffect`**, **Apple Core Haptics `.ahap`**, **ISO/IEC 23090-31 descriptors**, and **`Haptic.js` pattern strings** (`. . . | . - | . | . -`). |

### Try the Cross-App Layer From ADB (1 Command)
```bash
adb shell am broadcast -n com.sparsh.sparsh/.HapticLangReceiver \
  -a com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC \
  --es caller_app "DeliveryRiderApp" \
  --es env "walking" \
  --es extra_json '{"schemaVersion":"1.0","category":"navigation","urgency":"high","fields":{"direction":"left","distanceBand":"near","confirm":true}}'
```

---

## 🏗️ Zero-Internet Cross-Platform Architecture

```mermaid
flowchart LR
    subgraph Inputs["⚡ Semantic Inputs (Zero Cloud)"]
        N["Google Maps & App Alerts<br/>(NotificationListener · RAM-only)"]
        EXT["3rd-Party Apps via SDK<br/>(PocketPilot Nav · Android Intent)"]
        SENS["Live Phone Sensors<br/>(Proximity · Lux · Accel · 16 kHz dB)"]
    end

    subgraph Core["🧠 HapticLang Compiler (<1 ms Deterministic)"]
        C["Semantic Encoder + 3-Tier Adapter<br/>(RICH LRA · AMPLITUDE · BINARY ERM)<br/>Personal JND Tempo & Contrast Boosts"]
        DEC["200 Hz Laplacian Self-Decoder<br/>(Physical Hardware Verification)"]
    end

    subgraph Outputs["📱 Native Motors & Open Exporters"]
        AND["Android HapticEngine.kt<br/>Sculpted VibrationEffect + WakeLock"]
        IOS["iOS AppDelegate.swift<br/>Apple Core Haptics (CHHapticEngine)"]
        EXP["Prior-Art Exporters<br/>Apple .ahap · ISO 23090-31 · Haptic.js"]
    end

    N --> C
    EXT --> C
    SENS --> C
    C --> AND --> DEC
    C --> IOS --> DEC
    C --> EXP
```

---

## 🔬 Verification & Ablation Benchmarks

All benchmarks run deterministically via `dart test` & `flutter test` (**65 / 65 passing · `dart analyze` 0 issues**):

1. **500-Case Motor-Physics Round-Trip Fuzzer ([`test/motor_roundtrip_fuzz_test.dart`](test/motor_roundtrip_fuzz_test.dart)):** Simulates physical LRA & budget ERM spin-up lag (`18 ms`), coast-down ring (`20 ms`), jitter (`±14 ms`), and 1-bit binary amplitude clipping across 500 randomized messages (`encode → compile → simulateMotor → CompiledPatternDecoder.decode`) — **≥98% round-trip semantic recovery on every tier including `BINARY`**.
2. **Engine & Capacity Ablation ([`test/ablation_benchmark_test.dart`](test/ablation_benchmark_test.dart)):**
   - **Why Zero-LLM Wins:** Eliminating on-device LLM runtimes saves **~95 MB** APK size, removes `INTERNET` permission completely, cuts inference latency from `800–2400 ms` to **`<1 ms`** (vital for live turns), and keeps compilation 100% deterministic & round-trip decodable.
   - **Information Capacity:** **72 unique 4-slot navigation states (6.17 bits/msg, 0 collisions)** even on 1-bit `BINARY` motors vs. **1.0 bit** for ordinary buzzes.
   - **Per-Device JND & Confusion Adaptation:** Verified 2-choice JND synthesis differentiates budget `compact_binary_safe` alphabets from flagship `full_rich` alphabets and widens timing/amplitude separation on confused pairs.
3. **Real Study Data Pipeline ([`study_data/README.md`](study_data/README.md) · [`scripts/analyze_study.py`](scripts/analyze_study.py)):** Exports anonymized participant trials (`P01..P24`, `BLV01..BLV05`) across 3 conditions (*Duration-Only Baseline* vs. *Static* vs. *Adaptive*) with 95% Wilson CI, confusion matrices, median latency, and Shannon bits/min.

### Real-Device Hardware Adaptation

| Device | OS / API | Motor Telemetry | Compiled Tier | Verification |
|---|---|---|---|---|
| **OnePlus 10R (`CPH2423`)** | Android 15 (API 35) | 8 HAL primitives · 150.0 Hz LRA | **RICH** | Verified live LRA envelopes, screen-off WakeLock alerts, continuous 16 kHz Quiet/Noisy dB detection, Laplacian accelerometer self-decode, and PocketPilot cross-app Intent demo |
| **OnePlus 12R (`CPH2585`)** | Android 16 (API 36) | Amplitude control · 0 HAL primitives | **AMPLITUDE** | Verified full amplitude-envelope fallback |
| **iPhone (`iOS 14.0+`)** | iOS 14.0+ | Apple Taptic Engine (`CHHapticEngine`) | **RICH** | Experimental Swift Core Haptics + CoreMotion engine compiled via GitHub Cloud Mac (`app.ipa`, 8.3 MB) |
| **Budget ERM Phones** | Android 8.0+ (API 26+) | On/Off binary motor | **BINARY** | Verified via 500-case ERM motor-physics fuzzer & JND `compact_binary_safe` synthesizer |

---

## 🔒 Permission Justification & Privacy Audit

| Permission | Status | Strict On-Device Justification |
|---|---|---|
| `INTERNET` | **NOT REQUESTED (ZERO)** | 100% offline. Verified via `aapt2 dump permissions`. Zero cloud servers, zero telemetry. |
| `READ_CONTACTS` | **NOT REQUESTED (ZERO)** | VIP contacts use Android's zero-permission System Contact Picker (`ACTION_PICK`). |
| `DUMP` | **NOT REQUESTED (ZERO)** | Audited on every release APK; never requested. |
| `VIBRATE` & `WAKE_LOCK` | Required | Drives hardware vibration waveforms (`USAGE_ALARM`) reliably even while screen is off. |
| `BIND_NOTIFICATION_LISTENER_SERVICE` | Optional (User-granted) | Reads incoming notifications strictly in volatile RAM to translate Maps turns & alerts to touch; never saved to disk or cloud. |
| `RECORD_AUDIO` & `FOREGROUND_SERVICE_MICROPHONE` | Optional (User-granted) | Used strictly in volatile RAM for Quiet/Noisy dB adaptation & Labs → Sound Radar; zero audio ever recorded or saved. |
| `ACCESS_FINE_LOCATION` / `COARSE` | Optional (User-granted) | Used strictly on-demand when opening Find My Way or tapping Safe Walk SOS share. |
| `POST_NOTIFICATIONS` | Optional | Visible foreground status indicator when Sound Radar is listening. |

- **Live Privacy Policy:** [the-arcane.github.io/sparsh-privacy](https://the-arcane.github.io/sparsh-privacy/)
- **One-Tap Wipe:** **You → Delete Everything** erases all local preferences, SQLite trials, and SDK logs immediately.

---

## 🛠️ Build & Verify Locally

```bash
# 1. Run standalone SDK golden vector tests (2/2)
cd packages/hapticlang_sdk && dart pub get && dart test

# 2. Run full Sparsh test suite (63/63: fuzzing, ablations, JND, 19-step tour & no-jargon audits)
cd ../.. && flutter pub get && flutter analyze && flutter test

# 3. Build verified pure arm64-v8a release APK (19.3 MB)
flutter build apk --release --target-platform android-arm64

# 4. Build standalone 2nd demo client app (PocketPilot Nav — 0 vibration code)
cd examples/pocket_pilot_nav && flutter pub get && flutter build apk --release --target-platform android-arm64
```

---

## 🖐️ A Short Request to Judges & Evaluators — Test Sparsh Live to Feel the Engineering Behind It

Because **Sparsh · HapticLang** communicates through physical touch, slides and screen recordings can only show half the story — the real magic is felt directly in your palm. We warmly encourage you to install Sparsh on any Android phone (~19 MB, zero account, zero internet permission) and experience the hardware engineering firsthand:

1. **Install in 15 seconds:** Grab the **[19.3 MB Signed ARM64 APK](https://github.com/The-arcane/Sparsh/raw/main/releases/sparsh-latest.apk)** directly, or install via **[Google Play Internal Testing](https://play.google.com/apps/internaltest/4701682392690679689)** / **[Google Play Closed Testing](https://play.google.com/apps/testing/com.sparsh.sparsh)** *(or sideload our experimental **[8.3 MB iOS Core Haptics `.ipa`](https://github.com/The-arcane/Sparsh/releases/download/ios-latest/app.ipa)** on iPhone)*.
2. **Pro Tip:** Remove any thick phone cover so you feel the crisp LRA envelopes and micro-pulses at full fidelity.
3. **3 Things to Feel Live (~60 seconds):**
   - On **Step 19** of the auto-launching Spotlight Walkthrough (or inside **You**), tap **Turn On Evaluator Mode** for subtle `i` judge badges and a 12-feature testing map.
   - Open **Rider Maps** and tap **Left**, **Right**, **Straight**, and **U-Turn** with your eyes closed — feel how unmistakably distinct each sculpted 4-slot envelope is.
   - Lay the phone flat on a wooden table in **Measure** and tap **Check My Vibration Motor** to watch the 200 Hz Laplacian accelerometer decode its own physical vibration bursts live.

---

<div align="center">

### Built with ❤️ by **Raunaq Adlakha** (`SNH-8ATHNM7J`) for **SpectoV National Hackathon 2026 (`SNH'26`)**

[![Download Android APK](https://img.shields.io/badge/⬇_GET_SPARSH_ANDROID_APK-19.3_MB_Signed_ARM64-FF5A1F?style=for-the-badge&logo=android&logoColor=white)](https://github.com/The-arcane/Sparsh/raw/main/releases/sparsh-latest.apk)
&nbsp;
[![Google Play Internal Test](https://img.shields.io/badge/▶_GOOGLE_PLAY-Internal_Test_(19_MB)-00D68F?style=for-the-badge&logo=google-play&logoColor=white)](https://play.google.com/apps/internaltest/4701682392690679689)
&nbsp;
[![Download iOS IPA](https://img.shields.io/badge/⬇_GET_SPARSH_iOS_IPA-8.3_MB_Experimental-111117?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/The-arcane/Sparsh/releases/download/ios-latest/app.ipa)

</div>
