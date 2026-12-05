# Sparsh 2.0 — Ringtones for Your Skin & Your Phone's Sixth Sense

**SpectoV National Hackathon 2026 (App Development Track — SNH-AD-02 HapticLang)**

Sparsh is an offline-first, privacy-by-design Android accessibility application that gives every app its own iconic touch — and uses on-device AI to buzz only what matters, let you reply without looking, share feelings through WhatsApp, and feel real-world sounds you can't hear. Underneath sits **HapticLang v1 + v1.1**: a formal, machine-readable, hardware-adaptive tactile language.

## Problem Statement (SNH-AD-02)
Smartphone vibrations today carry roughly 1 bit of information ("something happened"), forcing users to look at the screen or listen to audio. For blind, low-vision, and deafblind users — as well as anyone situationally unable to look or listen — touch can carry structured, unmistakable meaning instead.

## Key Capabilities (Sparsh 2.0)
- **Two Feel Styles Chosen at Setup (Zero Morse Friction):**
  - **Simple · Touch Ringtones (Default, HapticLang v1.1 Iconic Dialect):** 12 distinct amplitude-envelope touches (*Bubble Pop* for WhatsApp, *Envelope Wave* for Gmail, *Heartbeat* for Instagram, *Cha-Ching* for PhonePe/GPay/UPI/OTPs, *Doorbell* for Swiggy/Zomato/Amazon, *Warm Hug* for VIPs) with built-in defaults for 28 Indian & global apps — formally unit-tested for pairwise distinctness and template decodability.
  - **Pro Code (HapticLang v1 Structured Dialect):** Formal versioned JSON schema (`1.0`), deterministic 3-slot semantic compilation, **Level A symbolic decoding**, and **Level B compiled-pattern decoding** exhaustively verified across **1,368 combinations** (`114 messages × 3 tiers × 4 contexts`).
- **Reply Without Looking (`RemoteInput`) & Offline Smart Reply:** Draw simple eyes-free gestures in AMOLED-black **Pocket Mode** (or tap smart reply chips on **Today**) to send `"OK 👍"`, `"On my way 🚶"`, `"Busy, will call later"`, or an AI-matched Smart Reply directly through WhatsApp/Messages — zero SMS permission, zero internet.
- **Send a Feeling (`✦SP1·...✦`):** Tap your own rhythm or pick a preset (*Warm Hug, Heartbeat, I'm Home Safe*) and share via WhatsApp — any friend with Sparsh feels your exact touch automatically, even with the screen off.
- **On-Device Sound Sense (For Deaf & Hard-of-Hearing Users):** Real-time 16 kHz DSP acoustic detector strictly in RAM (zero audio saved, zero internet) turning **Smoke/Fire Alarms (SOS)**, **Doorbells**, **Door Knocks**, and **Baby Cries** into instant touches.
- **Today Constellation & Aurora Glass UI:** Night Aurora Dark + Sunrise Light + Auto themes, drifting 60fps Aurora backdrop, **Constellation Orb** (today's real alerts orbiting in each app's brand color), full-screen **See What You Feel** synced ripples, **Tell Sparsh…** offline rule parser (*"Ignore Swiggy offers"*, *"Make Gmail feel like a heartbeat"*, *"Quiet from 11pm to 7am"*), **4 Quick Settings Tiles** (Feel Time, Feel Battery, Quiet Mode, Pocket Mode), and **60-Second Story Mode**.
- **Human-First Copy + Expert Mode:** Everyday screens are 100% jargon-free (enforced by an automated No-Jargon test). Flip **You → Expert Mode** ON for 1-tap judge access to all 6 official HapticLang outputs (Sparsh Lab, Official Recognition Test `P01`–`P04`, Insights + Wilson CI + Shannon IT + CSV export, Two-Way Tap-Back, Adaptive Tempo Calibration, and Phone Vibration Check).
- **Proven Two-Device Real Hardware Adaptation:**
  - **OnePlus 10R (`CPH2423`, Android 15 / API 35):** 8 primitives + 150.0 Hz resonant frequency → **RICH Tier**.
  - **OnePlus 12R (`CPH2585`, Android 16 / API 36):** Amplitude control, 0 HAL primitives, `NaN` resonant frequency → **AMPLITUDE Tier**.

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
