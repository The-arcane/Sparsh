# SpectoV National Hackathon 2026 (`SNH'26`) — Form-Ready Submission Sheet

**Submission Portal:** https://snh.hiringspectov.com/submission/  
**Exact Form Match:** Sized to fit every textarea and single-line input box cleanly.

---

### `REGISTRATION ID *`
```text
SNH-8ATHNM7J
```

### `PROJECT ID *`
```text
SNH-AD-02
```

### `FULL NAME *`
```text
Raunaq Adlakha
```

---

### `PROBLEM STATEMENT *` *(Multi-line Box — 590 chars)*
```text
SNH-AD-02 (HapticLang): Modern smartphone vibrations carry only ~1 bit of information ("something buzzed"), forcing 150+ daily screen glances because spam promos, OTPs, Google Maps turns, fire alarms, and urgent calls all feel identical. Existing presets lack a machine-readable grammar, cannot be shared across apps, fail across cheap 1-bit ERM vs. flagship LRA motors, and never verify physical motor output. For ~5M+ blind/low-vision Indians, Deaf/Hard-of-Hearing users, and two-wheeler riders who cannot safely stare at screens, touch remains an underused, private communication channel.
```

---

### `PROPOSED SOLUTION *` *(Multi-line Box — includes Play Store links & Judge Live-Test Request)*
```text
Sparsh · HapticLang is a 100% offline, cross-platform (Android + experimental iOS) universal semantic-to-haptic communication layer and consumer app that upgrades 1-bit buzzes into a structured 6.17-bit-capacity tactile language (72 collision-free navigation states across Direction, Urgency, Distance & Confirmation, verified across 65/65 automated tests and a 500-case simulated LRA/ERM motor fuzzer).

What We Built:
• Universal Layer & SDK: Reusable hapticlang_sdk package, Draft 2020-12 JSON Schema, Cross-App Android Intent API (ACTION_PLAY_SEMANTIC), standalone 2nd app PocketPilot Nav (0 vibration code; Google Maps-style simulator delegating turns straight to Sparsh), plus 4 exporters (VibrationEffect, Apple .ahap, ISO-23090-31, Haptic.js).
• Adaptive Native Engines & Verification: Android Kotlin LRA/Amplitude/Binary engine (verified on OnePlus 10R & 12R) + experimental iOS Apple Core Haptics (.ipa via Cloud Mac), 200 Hz Laplacian Accelerometer Motor Check, and 16 kHz RAM-only Auto-Environment (Quiet/Pocket/Noisy).
• Everyday Consumer App (4 Tabs · Feel, Learn, Measure, Labs): Rider Maps pocket turn cues, 3D Hardware Twin, 11 Touch Ringtones, <1 ms offline Hinglish Autopilot, RAM-only Sound Radar (experimental, not a safety device), Secret WhatsApp Touch Canvas, and 19-Step Spotlight Walkthrough — aapt2-verified ZERO INTERNET & ZERO READ_CONTACTS (19.3 MB APK).

Note to Judges — Please Test Sparsh Live to Feel the Engineering:
Touch cannot be fully experienced through slides or video alone. Please install Sparsh (best felt without a thick cover), tap "Evaluator Mode" on Step 19 for judge badges, and feel Rider Maps & Motor Check live:
• Play Store Internal Test (~19 MB, 14-day testing window): https://play.google.com/apps/internaltest/4701682392690679689
• Play Store Closed Test: https://play.google.com/apps/testing/com.sparsh.sparsh
• Direct Signed Android APK (19.3 MB): https://github.com/The-arcane/Sparsh/raw/main/releases/sparsh-latest.apk
• Experimental iOS Core Haptics IPA (8.3 MB): https://github.com/The-arcane/Sparsh/releases/download/ios-latest/app.ipa
```

---

### `TECHNOLOGIES USED *` *(Single-Line Input — 221 chars)*
```text
Flutter, Dart, hapticlang_sdk, Android Kotlin (VibrationEffect, 16 kHz DSP, 200 Hz Laplacian), iOS Swift (Core Haptics), Riverpod, SQLite, Offline Naive Bayes & Hinglish NLP, JSON Schema, Apple .ahap, ISO-23090-31, Haptic.js
```

---

### `PPT (DRIVE LINK) *`
- Upload `Downloads\Sparsh_PlayStore_Assets\Sparsh_SNH26_Presentation.pdf` (or `.pptx`) to Google Drive → set **Anyone with the link → Viewer** → paste link.

### `GITHUB / SOURCE CODE REPOSITORY LINK *`
```text
https://github.com/The-arcane/Sparsh
```

### `DEMO VIDEO *`
- Upload your recorded ~4-min demo video to **YouTube (Unlisted)** or **Google Drive (Anyone with the link → Viewer)** and paste link.
