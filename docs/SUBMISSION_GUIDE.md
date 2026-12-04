# Sparsh — SNH'26 Official Submission & Demo Guide

**Deadline:** 6 December 2026 (submit by early afternoon IST; no exact time published).
**Official Judging Rubric:** Technical Implementation **25%** · Innovation & Originality **20%** · Problem Solving & Impact **20%** · User Experience **15%** · Scalability & Feasibility **10%** · Presentation & Demo **10%**.

---

## 1. Official PPT Deck Outline (Exact SNH'26 Format)

### Slide 01 — Basic Information
- **Full Name:** `[Your Name]`
- **Track Name:** App Development
- **Project ID:** `[Your SNH'26 Project ID]`
- **Project Title:** Sparsh — HapticLang Universal Haptic Communication Layer

### Slide 02 — Problem & Context
- **Problem Statement (SNH-AD-02):** Smartphone vibrations convey ~1 bit ("look at me"), forcing visual or audio attention.
- **Target Users / Stakeholders:** Blind & low-vision users (~4.95–5M blind in India, tens of millions moderate-to-severe), deafblind users (~5 lakh estimate, Sense International India), and situationally eyes/ears-busy users (riders, students, noisy workplaces).
- **Why It Matters:** Touch is an underutilised, private, zero-audio channel. Existing vibration presets carry no structured grammar, do not adapt across actuator hardware, and never measure human recognition accuracy.
- **Mapped Hackathon Challenge:** SNH-AD-02 — HapticLang: Universal Haptic Communication Layer.

### Slide 03 — Solution Overview
- **Architecture / Workflow Diagram:**
  `Structured Semantic Message (JSON v1.0) → Validation → Semantic Encoding (Glyphs) → Personalisation (Tempo T + Confusion Contrast) → Context Adaptation → 3-Tier Hardware Compiler (Rich / Amplitude / Binary) → Native Android VibrationEffect Playback`
- **Key Technologies / Frameworks:** Flutter 3.41 (Dart 3.11), Native Android Kotlin, Riverpod, SQLite (`sqflite`), SharedPreferences, Geolocator, Android `Vibrator` / `VibrationEffect.Composition` / `VibrationAttributes`, `NotificationListenerService`, `SensorManager`.
- **What Was Built During the Hackathon:**
  1. Formal HapticLang v1 spec + bidirectional symbolic (Level A) & compiled-pattern (Level B) decoders (exhaustively unit-tested across 1,368 combinations).
  2. Native Kotlin 3-tier hardware-adaptive renderer + Haptic Echo physical actuator sensor check (Level C) + Two-Way Tap-Back rhythm decoder.
  3. Psychophysical 2-down-1-up staircase calibration + confusion-aware adaptation.
  4. Progressive Learn curriculum, Blind Recognition Test (Wilson 95% CI, Shannon Information Transfer bits, CSV export), and Sparsh Lab semantic composer.
  5. Sparsh Relay (zero-isolate screen-off notification translation) & Sparsh Beacon (safe directional homing).

### Slide 04 — App Development Track Guidance
- **Mobile Application Architecture:** Offline-first Flutter UI + Riverpod state + local SQLite paired with native Kotlin hardware services via `MethodChannel` and `EventChannel`.
- **App → Native Service → Local Storage Workflow:** Dart compiles patterns & writes `relay_patterns.json` to app-private storage; Kotlin `RelayListenerService` reads & plays directly on screen-off notifications with zero Dart-isolate dependency; metadata-only history & recognition trials persist locally in SQLite.
- **Key Mobile Functionalities:** Capability Probe, Adaptive Calibration, Learn, Blind Assessment, Sparsh Lab, Two-Way Tap-Back, Tactile Time/Battery, Sparsh Relay, Sparsh Beacon, Insights.

### Slide 05 — Impact & Demo Summary
- **Expected Impact:** Shifts phone vibration from 1 bit to multi-slot structured messages (who, what, urgency, direction, distance, confirmation) on ordinary Android phones at ₹0 hardware cost and zero cloud dependency.
- **Key Differentiators / Innovation:**
  - Formal machine-readable grammar & compiled-pattern decoding (not presets).
  - Genuine hardware-tier adaptation (verified on OnePlus 10R `CPH2423`, Android 15, 150 Hz LRA, 8 primitives, + OnePlus 12R).
  - Four distinct decoding levels (Symbolic, Compiled, Tap-Back/Haptic Echo, Human).
  - Verifiable privacy: **no `INTERNET` permission** in release APK (`aapt` audited).
- **Measured Recognition Results (Preliminary Usability Study, N = 4 sighted participants, P01–P04):**
  - `[INSERT REAL MEASURED BLOCK A vs BLOCK B ACCURACY, WILSON 95% CI, MEAN RT, AND IT BITS FROM EXPORTED CSV — NEVER FABRICATE]`
  - Explicitly note fixed-order learning-effect confound and sighted-participant limitation.
- **Demo Flow Overview:** Real Relay screen-off delivery (12R → 10R) → Sparsh Lab JSON-to-waveform-to-compiled-decode → Hardware Probe & Haptic Echo → Calibration & Tap-Back → Controlled Beacon orientation test → Genuine P01–P04 Insights & `aapt` privacy proof.

### Slide 06 — App Development Track Checklist (Official Required Slide)
- **Platform:** Android (minSdk 26, targetSdk 36; tested on OnePlus 10R & OnePlus 12R)
- **Framework:** Flutter 3.41 (Dart 3.11) + Native Android Kotlin
- **Backend & APIs:** None (100% offline, on-device processing; ₹0 infrastructure cost)
- **Database:** Local SQLite (`sqflite`) + `SharedPreferences` + app-private JSON pattern table
- **Authentication:** None required (local-first privacy design)
- **Device Capabilities / APIs Used:** `Vibrator`, `VibrationEffect.Composition`, `VibrationEffect.createWaveform`, `VibrationAttributes.USAGE_NOTIFICATION`, `NotificationListenerService`, `Sensor.TYPE_ROTATION_VECTOR`, `TYPE_LINEAR_ACCELERATION`, `TYPE_PROXIMITY`, `TYPE_LIGHT`, `BatteryManager`, GPS (`geolocator`)
- **Architecture:** Modular Offline-First Flutter + Kotlin Platform Channels with zero-isolate background Relay
- **Deployment / Build Details:** Release APK (`flutter build apk --release`), `aapt` verified without `android.permission.INTERNET`, attached to GitHub Release with installation guide

---

## 2. Demo Video Script (Max 5:00 — Strict Time Limit)
- **0:00–0:35 (Cold Open — Real Relay):** OnePlus 10R screen locked. Send a clean demo message from OnePlus 12R. User identifies *"Favourite sender, high-priority message"* by touch alone; unlock & show Sparsh Relay "What Was That?" metadata-only log.
- **0:35–1:10 (Problem & Accessibility):** 1-bit buzz problem, Indian blind/deafblind context, Tactile Minimalism design.
- **1:10–2:05 (Sparsh Lab & Hardware Adaptation):** Compose *Right · Mid · Urgent · Confirm* → show JSON, glyphs, waveform, live **Compiled-Pattern Decoded Output (Level B)**. Show real Hardware Probe on OnePlus 10R (RICH, 8 primitives, 150 Hz) + **Haptic Echo** real accelerometer check + clearly labelled Developer Binary Preview.
- **2:05–2:50 (Personalisation & Two-Way Tap-Back):** Show 2-down-1-up calibration staircase + confusion-aware adaptation log + live **Tap-Back Rhythm Decoder** (`[L] · [S-L]` decoded & echoed back).
- **2:50–3:40 (Controlled Safe Beacon & Status Cues):** Stationary 4-direction orientation test showing safety notice, live heading arrow, GPS accuracy, and Tactile Time/Battery cue.
- **3:40–4:35 (Genuine P01–P04 Study Evidence & Privacy):** Show Insights confusion heatmap, Wilson 95% CI, IT bits, CSV export, and `aapt dump permissions` proving zero `INTERNET` permission.
- **4:35–5:00 (Vision):** Post-hackathon roadmap (iOS Core Haptics, public HapticLang SDK, deafblind co-design).

---

## 3. Pre-Submission Incognito Verification Checklist
- [ ] Public GitHub repo opens in incognito with `README.md`, `docs/`, `PROGRESS.md`, anonymised study CSV, real screenshots, and release APK.
- [ ] Google Drive PPT link set to *"Anyone with the link can view"* and verified in incognito.
- [ ] Demo video ≤ 5:00, viewable in incognito, zero private notifications/locations/identities visible.
- [ ] Submission form completed with Registration ID, Project ID, Problem Statement (`SNH-AD-02`), Proposed Solution, Technologies Used, and all 3 verified links.
