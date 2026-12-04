# Sparsh — HapticLang Universal Haptic Communication Layer

**SpectoV National Hackathon 2026 (App Development Track — SNH-AD-02 HapticLang)**

Sparsh is an offline-first, privacy-by-design Android accessibility application that turns ordinary smartphone vibrations into **HapticLang v1**: a formal, machine-readable, hardware-adaptive, and personalised tactile language.

## Problem Statement (SNH-AD-02)
Smartphone vibrations today carry roughly 1 bit of information ("something happened"), forcing users to look at the screen or listen to audio. For blind, low-vision, and deafblind users — as well as anyone situationally unable to look or listen — touch can carry structured meaning instead.

## Key Capabilities
- **HapticLang v1 Engine:** Formal versioned JSON schema (`1.0`), deterministic semantic-to-haptic compilation pipeline, **symbolic decoding (Level A)**, and **compiled-pattern decoding (Level B)** strictly from raw timing/intensity segments.
- **Hardware-Adaptive 3-Tier Renderer (Kotlin):** Probes real Android `Vibrator` APIs (`hasAmplitudeControl`, `VibrationEffect.Composition` primitives, `getResonantFrequency`, `areEnvelopeEffectsSupported`) and compiles identically decodable patterns for **Rich**, **Amplitude**, and **Binary** tiers.
- **Psychophysical Personalisation:** 2-down-1-up adaptive tempo staircase + comfortable intensity floor + confusion-aware contrast adaptation with a transparent change log.
- **Sparsh Learn & Practice:** Progressive 5-module tactile curriculum with live synced waveforms and TalkBack text descriptions.
- **Sparsh Recognition Test & Insights:** Blind 16-trial balanced assessments, isolated participant profiles (`P01`–`P04` + `self`), 95% Wilson confidence intervals, response times, confusion matrices, Shannon Information Transfer (bits), and anonymised CSV export.
- **Sparsh Lab:** Interactive semantic composer showing JSON, glyphs, compiled waveform, live compiled-pattern decoding, and clearly labelled Developer Fallback Tier Previews.
- **Sparsh Relay:** Real Android `NotificationListenerService` with a zero-isolate precompiled pattern table (`relay_patterns.json`) for screen-off delivery and metadata-only haptic history ("What Was That?").
- **Sparsh Beacon:** Controlled directional homing to saved spots using GPS + `TYPE_ROTATION_VECTOR` heading with mandatory safety disclaimers and >30 m GPS arrival suppression.

## Privacy & Security
- **100% Offline:** Release APK contains **no `android.permission.INTERNET`** (verified via `aapt dump permissions`).
- **Zero Cloud / Zero Tracking:** No backend, no authentication, no analytics SDKs.
- **Notification Privacy:** Message text is never persisted; only category, source label, and timestamp metadata.
- **One-Tap Delete All Data:** Erases SQLite, SharedPreferences, and native Relay logs.

## Technology Stack
- **Mobile Framework:** Flutter 3.41 / Dart 3.11 (Riverpod, SQLite `sqflite`, SharedPreferences, Geolocator)
- **Native Android Layer:** Kotlin (`HapticEngine`, `RelayListenerService`, `HeadingStreamHandler`, `ContextStreamHandler`)

## Build & Verification
```bash
flutter pub get
flutter test
flutter analyze
flutter build apk --release
```

## Documentation
- [HapticLang v1 Specification](docs/HAPTICLANG_SPEC.md)
- [System Architecture](docs/ARCHITECTURE.md)
- [Human Recognition Study Protocol](docs/STUDY_PROTOCOL.md)
- [Third-Party & AI Disclosures](docs/THIRD_PARTY.md)
- [Development Progress Tracker](PROGRESS.md)

## Known Limitations
- **Android-only** release in this hackathon build (developed on Windows; iOS Core Haptics renderer planned post-hackathon).
- **Preliminary Usability Testing:** Study data is collected with sighted participants (`N = 4`); co-design and validation with blind and deafblind users is a mandatory post-hackathon phase.
- **Beacon Safety:** Beacon is a complementary directional homing assistant only — it does not provide obstacle detection, traffic awareness, or safe pedestrian routing.
- **OxygenOS / OEM Background Management:** Some Android OEMs aggressively restrict background services; battery-optimisation exemption guidance is built into Sparsh Relay.
