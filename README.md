# Sparsh — HapticLang Universal Haptic Communication Layer

**SpectoV National Hackathon 2026 (App Development Track — SNH-AD-02 HapticLang)**

Sparsh is an offline-first, privacy-by-design Android accessibility application that turns ordinary smartphone vibrations into **HapticLang v1**: a formal, machine-readable, hardware-adaptive, and personalised tactile language.

## Problem Statement (SNH-AD-02)
Smartphone vibrations today carry roughly 1 bit of information ("something happened"), forcing users to look at the screen or listen to audio. For blind, low-vision, and deafblind users — as well as anyone situationally unable to look or listen — touch can carry structured meaning instead.

## Key Capabilities
- **HapticLang v1 Engine:** Formal versioned JSON schema (`1.0`), deterministic semantic-to-haptic compilation pipeline, **symbolic decoding (Level A)**, and **compiled-pattern decoding (Level B)** strictly from raw timing/intensity segments (exhaustively unit-tested across 1,368 combinations).
- **Hardware-Adaptive 3-Tier Renderer (Kotlin):** Probes real Android `Vibrator` APIs (`hasAmplitudeControl`, `VibrationEffect.Composition`, `getResonantFrequency`, `areEnvelopeEffectsSupported`) and compiles identically decodable patterns for **Rich**, **Amplitude**, and **Binary** tiers.
- **Proven Two-Device Real Hardware Adaptation:**
  - **OnePlus 10R (`CPH2423`, Android 15 / API 35):** 8 primitives + 150.0 Hz resonant frequency → **RICH Tier**.
  - **OnePlus 12R (`CPH2585`, Android 16 / API 36):** Amplitude control, 0 HAL primitives, `NaN` resonant frequency → **AMPLITUDE Tier**.
- **On-Device Offline AI & Intent Parser (<1 ms, 0 Internet):**
  - **Multinomial Naive Bayes Urgency Classifier** with live on-device online learning (*Teach: Urgent / Normal / Spam*) running strictly in RAM inside `RelayListenerService` — elevates emergencies, OTPs & UPI alerts to High Urgency and auto-mutes promo spam without ever storing message text.
  - **Offline Natural-Sentence Intent Parser** (*"Turn left in 15m urgent!"* → extracts structured HapticLang fields & vibrates).
- **Psychophysical Personalisation:** 2-down-1-up adaptive tempo staircase + comfortable intensity floor + confusion-aware contrast adaptation with a transparent change log.
- **Two-Way Tap-Back Rhythm Decoder (Level C) & Eyes-Free Status Cues:** Tap rhythms directly onto a tactile pad to decode & echo back, or feel current Time & real Android Battery level silently.
- **Sparsh Relay:** Zero-isolate `NotificationListenerService` with zero-permission Android System Contact Picker for VIP Priority Contacts, per-category sync toggles (Calls, WhatsApp/SMS, Calendar, Alerts), screen-off VIP delivery (`PARTIAL_WAKE_LOCK` + `USAGE_ALARM`), and metadata-only haptic history ("What Was That?").
- **Sparsh Beacon:** Controlled directional homing to saved spots using GPS + `TYPE_ROTATION_VECTOR` heading with mandatory safety disclaimers and `> 30 m` GPS arrival suppression.
- **3D Tactile Orb & Flagship Tactile Minimalism UI (Light & Dark Modes):** Pure-Flutter 60/120fps 3D perspective Fibonacci-sphere + orbital shockwaves (`TactileOrb3D`) synced in real time to every tap and HapticLang vibration, cinematic 1.45s launch intro (auto-skips on reduced motion), intuitive real-world touch metaphors (zero Morse-code jargon), 1-tap Light/Dark toggle, Quick-Reference Touch Cheat Sheet (`?`), clean **Haptic Studio** hub, TalkBack semantics, and 200% text-scale verified layouts.

## Real Device Screenshots (Captured Live on OnePlus 10R & 12R)
| Home — 3D Tactile Orb (Dark) | Home — 3D Tactile Orb (Light) | Smart Offline AI (<1 ms) |
|---|---|---|
| ![Home Dark](docs/screenshots/01_learn.png) | ![Home Light](docs/screenshots/13_learn_light.png) | ![Smart AI](docs/screenshots/15_smart_ai_results_dark.png) |

| Haptic Studio | Touch Guide (Real-World Metaphors) | Smart Offline AI (Light) |
|---|---|---|
| ![Studio](docs/screenshots/11_studio_dark.png) | ![Cheat Sheet](docs/screenshots/12_cheat_sheet_dark.png) | ![Smart AI Light](docs/screenshots/14_smart_ai_light.png) |

| OnePlus 10R (Android 15 · RICH) | OnePlus 12R (Android 16 · AMPLITUDE) | Sparsh Relay (Metadata-Only) |
|---|---|---|
| ![10R](docs/screenshots/05_hardware_echo.png) | ![12R](docs/screenshots/09_oneplus12r_hardware_capabilities.png) | ![Relay](docs/screenshots/04_relay.png) |

## Privacy & Security (Audited via `aapt dump permissions`)
- **100% Offline:** Release APK contains **NO `android.permission.INTERNET`**.
- **Zero Contacts Permission:** Priority Contacts use Android's System Contact Picker (**NO `READ_CONTACTS`**).
- **Notification Privacy:** Message text is evaluated strictly in RAM and never saved; only category, app label, and timestamp metadata are logged.
- **One-Tap Delete All Data:** Erases SQLite, SharedPreferences, and native Relay logs.

## Build & Verification
```bash
flutter pub get
flutter test
flutter analyze
flutter build apk --release --target-platform android-arm64
```

## Documentation
- [HapticLang v1 Specification](docs/HAPTICLANG_SPEC.md)
- [System Architecture](docs/ARCHITECTURE.md)
- [Testing & Two-Device Verification Report](docs/TESTING.md)
- [Human Recognition Study Protocol](docs/STUDY_PROTOCOL.md)
- [Official SNH'26 Submission & Demo Guide](docs/SUBMISSION_GUIDE.md)
- [Third-Party & AI Disclosures](docs/THIRD_PARTY.md)
- [Development Progress Tracker](PROGRESS.md)

## Known Limitations
- **Android-only** release in this hackathon build (developed on Windows; iOS Core Haptics renderer planned post-hackathon).
- **Preliminary Usability Testing:** Recognition study (`P01`–`P04`) evaluates sighted participants; co-design and validation with blind and deafblind users is a mandatory post-hackathon phase.
- **Beacon Safety:** Complementary directional homing assistant only — no obstacle detection, traffic awareness, or safe pedestrian routing.
