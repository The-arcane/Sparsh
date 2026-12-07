# SpectoV National Hackathon 2026 (`SNH'26`) — Copy-Paste Submission Form Doc

**Submission Portal:** https://snh.hiringspectov.com/submission/  
**Track:** App Development (`SNH-AD-02: HapticLang`)  
**Version:** `v2.3.3+11` (Android Signed APK + Google Play AAB + Native iOS Core Haptics `.ipa`)

---

## Exact Copy-Paste Answers for Every Required Form Field

### 1. Registration ID `*`
```text
SNH-8ATHNM7J
```

### 2. Project ID `*`
```text
SNH-AD-02
```

### 3. Full Name `*`
```text
Raunaq Adlakha
```

### 4. Email ID `*`
> `[Paste your registered SNH'26 Email ID]`

### 5. Mobile Number `*`
> `[Paste your 10-digit Indian mobile number]`

---

### 6. Problem Statement `*` *(Copy & Paste)*
```text
SNH-AD-02 — HapticLang: Universal Haptic Communication Layer. Today's smartphone vibrations convey roughly 1 bit of information ("something buzzed"), forcing people to pull out and look at their screens 150+ times a day. Promotional spam, OTPs, turn-by-turn road directions, emergency fire alarms, and urgent messages from loved ones all feel identical. Existing vibration presets have no machine-readable grammar, cannot be shared across apps as a universal layer, fail to adapt cleanly across cheap 1-bit ERM vs. flagship LRA motors, and never verify physical output or human recognition accuracy. For ~5M blind and tens of millions of low-vision Indians, ~5 lakh deafblind users, Deaf/Hard-of-Hearing students who miss fire alarms or doorbells, and everyday two-wheeler riders who cannot safely stare at Google Maps, touch remains a 99% underutilized, silent, private communication channel.
```

---

### 7. Proposed Solution `*` *(Copy & Paste)*
```text
We built Sparsh · HapticLang, a 100% offline, cross-platform (Android + iOS) universal semantic-to-haptic communication layer and flagship consumer app that upgrades 1-bit phone buzzes into a structured 6.17-bit tactile language (Direction + Urgency + Distance + Confirmation — 72 collision-free navigation states even on 1-bit binary motors, verified across 1,368 combinations and a 500-case motor-physics fuzzer).

Key Innovations & Built System:
1. True Universal Communication Layer (Not a Closed App): Ships as a reusable Dart/Flutter SDK (packages/hapticlang_sdk v1.0.0) backed by a Draft 2020-12 JSON Schema, golden conformance vectors, an exported Android Cross-App Broadcast Intent API (com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC), a standalone 2nd demo client app (PocketPilot Nav — 14.6 MB APK with ZERO vibration code that delegates live turns straight to Sparsh), and 4 Prior-Art Waveform Exporters (Android VibrationEffect, Apple Core Haptics .ahap, ISO/IEC 23090-31 descriptors, and Haptic.js).
2. Cross-Platform Native Haptic Engines (Android Kotlin + iOS Swift): Automatically probes hardware actuators and adapts waveforms across RICH LRA, AMPLITUDE, and BINARY tiers — verified live on OnePlus 10R (API 35, 150 Hz LRA), OnePlus 12R (API 36, AMPLITUDE fallback), and natively implemented on iOS 14.0+ with Apple Core Haptics (CHHapticEngine) + CoreMotion (automated 8.3 MB unsigned app.ipa built on GitHub Cloud Mac for Windows Sideloadly install).
3. Hardware Self-Verification & Live Environment Adaptation: Features a 200 Hz 2nd-order Laplacian high-pass Accelerometer Self-Decode benchmark that verifies motor timing clarity with zero humans needed, 2-AFC per-device JND motor tuning, and live Auto-Environment adaptation (Proximity + Ambient Light + Linear Acceleration + continuous 16 kHz RAM-only dB sensing switching Quiet Room / In Pocket / Walking / Noisy Street).
4. Four Focused Consumer Tabs (Feel · Learn · Measure · Labs) + 19-Step Spotlight Walkthrough: Everyday consumer UI keeps jargon hidden while delivering Rider Maps (distinct sculpted Left/Right/Straight/U-Turn/Arrived turns from live Google Maps), 3D Hardware Twin + 11 Touch Ringtones across 28 apps, 60-Second Touch Quiz, Vibration Motor Check, <1 ms offline Hinglish Touch Studio & Autopilot, 16 kHz RAM-only Sound Radar (Fire Alarm / Doorbell / Knock / Baby Cry), Invisible Zero-Width WhatsApp Hugs Canvas, Tactile Playground, Breathe 3D, Silent Alarm, Focus Shield, Safe Walk, and AMOLED Pocket Mode. Toggling Expert Mode in You unlocks the SDK Intent Log, 3-Condition Controlled Study (P01..P24 + BLV01..BLV05) + CSV export, and Waveform Exporters.

Privacy & Production Proof: Signed 19.3 MB pure arm64-v8a Android APK + 43.2 MB Play-signed AAB + 8.3 MB iOS .ipa; aapt2-audited with ZERO android.permission.INTERNET, ZERO READ_CONTACTS, and ZERO DUMP; 65/65 automated tests passing; 0 dart analyze issues; LIVE on Google Play Internal Testing with a live HTTPS Privacy Policy.
```

---

### 8. Technologies Used `*` *(Copy & Paste)*
```text
Flutter 3.41, Dart 3.11, Reusable hapticlang_sdk Package, Native Android Kotlin (VibrationEffect / USAGE_ALARM, BroadcastReceiver Intent API, NotificationListenerService + RemoteInput, AudioRecord 16 kHz RAM-only DSP, SensorManager 200 Hz Laplacian Filter, TileService), Native iOS Swift (Apple Core Haptics CHHapticEngine, CoreMotion, CoreLocation), GitHub Actions macOS Cloud IPA Pipeline, Riverpod, SQLite (sqflite), On-Device Multinomial Naive Bayes & Hinglish NLP (<1 ms), Zero-Width Unicode Steganography, JSON Schema (Draft 2020-12), Exporters (Apple .ahap, ISO/IEC 23090-31, Haptic.js), R8 Shrinking & Google Play AAB
```

---

### 9. PPT (Drive Link) `*`
- **Editable PPTX:** `C:\Users\rauna\Downloads\Sparsh_PlayStore_Assets\Sparsh_SNH26_Presentation.pptx` (also in `docs/Sparsh_SNH26_Presentation.pptx`)
- **Ready PDF:** `C:\Users\rauna\Downloads\Sparsh_PlayStore_Assets\Sparsh_SNH26_Presentation.pdf` (also in `docs/Sparsh_SNH26_Presentation.pdf`)
- **Quick 10-second step before uploading to Google Drive:**
  1. Open `Sparsh_SNH26_Presentation.pptx` in PowerPoint.
  2. Replace `[Enter Your Full Name]` and `[Enter Your SNH'26 Project ID]` on **Slide 01**.
  3. Save/Export PDF, upload to Google Drive, set sharing to **"Anyone with the link → Viewer"**, and paste the Drive link into the form!

---

### 10. GitHub / Source Code Repository Link `*`
```text
https://github.com/The-arcane/Sparsh
```
*(Contains full Android + iOS source code, reusable `packages/hapticlang_sdk`, standalone `examples/pocket_pilot_nav` demo app, 65/65 passing tests, 1-click Android APK `19.3 MB` & Cloud-built iOS `.ipa` `8.3 MB` download buttons, `docs/IOS_INSTALL_GUIDE.md`, `docs/DEMO_VIDEO_SCRIPT.md`, and live screenshots.)*

---

### 11. Demo Video `*` *(4–5 Minutes — Google Drive / Unlisted YouTube Link)*
- Follow the full word-for-word second-by-second script in **`docs/DEMO_VIDEO_SCRIPT.md`** (also copied to `C:\Users\rauna\Downloads\Sparsh_PlayStore_Assets\DEMO_VIDEO_SCRIPT.md`)!

---

## Live Links Reference
- **GitHub Repo (1-Click Android APK + iOS IPA):** https://github.com/The-arcane/Sparsh
- **Direct Android APK (19.3 MB Signed ARM64):** https://github.com/The-arcane/Sparsh/raw/main/releases/sparsh-latest.apk
- **Direct iOS IPA (8.3 MB Core Haptics · Sideloadly):** https://github.com/The-arcane/Sparsh/releases/download/ios-latest/app.ipa
- **Google Play Internal Testing (LIVE):** https://play.google.com/apps/internaltest/4701682392690679689
- **Standalone Privacy Policy (LIVE):** https://the-arcane.github.io/sparsh-privacy/
