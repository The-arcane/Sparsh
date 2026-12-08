# SpectoV National Hackathon 2026 (`SNH'26`) — Copy-Paste Submission Form Doc

**Submission Portal:** https://snh.hiringspectov.com/submission/  
**Presenter:** Raunaq Adlakha (`SNH-8ATHNM7J`)  
**Track:** App Development (`SNH-AD-02: HapticLang`)  
**Version:** `v2.3.3+11` (Android Signed APK + Google Play Internal & Closed Testing + Experimental iOS Core Haptics `.ipa`)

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
SNH-AD-02 — HapticLang: Universal Haptic Communication Layer. Today's smartphone vibrations convey roughly 1 bit of information ("something buzzed"), forcing people to pull out and look at their screens 150+ times a day. Promotional spam, OTPs, turn-by-turn road directions, emergency fire alarms, and urgent messages from loved ones all feel identical. Existing vibration presets have no machine-readable grammar, cannot be shared across apps as a universal layer, fail to adapt cleanly across cheap 1-bit ERM vs. flagship LRA motors, and never verify physical output or human recognition accuracy. For ~5M blind and tens of millions of low-vision Indians, ~5 lakh deafblind users, Deaf/Hard-of-Hearing students who miss fire alarms or doorbells, and everyday two-wheeler riders who cannot safely stare at Google Maps, touch remains an almost unused, silent, private communication channel.
```

---

### 7. Proposed Solution `*` *(Copy & Paste)*
```text
We built Sparsh · HapticLang, a 100% offline, cross-platform (Android + experimental iOS) universal semantic-to-haptic communication layer and flagship consumer app that upgrades 1-bit phone buzzes into a structured 6.17-bit-capacity tactile language (Direction + Urgency + Distance + Confirmation — 72 collision-free navigation states even on 1-bit binary motors, verified across 1,368 combinations and a 500-case simulated LRA/ERM motor-physics fuzzer).

Key Innovations & Built System:
1. True Universal Communication Layer (Not a Closed App): Ships as a reusable Dart/Flutter SDK (packages/hapticlang_sdk v1.0.0) backed by a Draft 2020-12 JSON Schema, golden conformance vectors, an exported Android Cross-App Broadcast Intent API (com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC), a standalone 2nd demo client app (PocketPilot Nav — 14.6 MB APK with ZERO vibration code that acts as a Google Maps-style navigation simulator and delegates live turns straight to Sparsh), and 4 Prior-Art Waveform Exporters (Android VibrationEffect, Apple Core Haptics .ahap, ISO/IEC 23090-31 descriptors, and Haptic.js).
2. Cross-Platform Native Haptic Engines (Android Kotlin + Experimental iOS Swift): Automatically probes hardware actuators and adapts waveforms across RICH LRA, AMPLITUDE, and BINARY tiers — hardware-verified on OnePlus 10R (API 35, 150 Hz LRA) and OnePlus 12R (API 36, AMPLITUDE fallback), plus an experimental native iOS 14.0+ Apple Core Haptics (CHHapticEngine) + CoreMotion build auto-compiled into an 8.3 MB unsigned app.ipa on GitHub Cloud Mac for Windows Sideloadly testing.
3. Hardware Self-Verification & Live Environment Adaptation: Features a 200 Hz 2nd-order Laplacian high-pass Accelerometer Self-Decode benchmark (a no-humans check of motor timing clarity), 2-AFC per-device JND motor tuning, and live Auto-Environment adaptation (Proximity + Ambient Light + Linear Acceleration + continuous 16 kHz RAM-only dB sensing switching Quiet Room / In Pocket / Walking / Noisy Street).
4. Four Focused Consumer Tabs (Feel · Learn · Measure · Labs) + 19-Step Spotlight Walkthrough: Everyday consumer UI keeps jargon hidden while delivering Rider Maps (distinct sculpted Left/Right/Straight/U-Turn/Arrived turns from live Google Maps), 3D Hardware Twin + 11 Touch Ringtones across 28 apps, 60-Second Touch Quiz, Vibration Motor Check, <1 ms offline Hinglish Touch Studio & Autopilot, 16 kHz RAM-only Sound Radar (Fire Alarm / Doorbell / Knock / Baby Cry — experimental, not a safety device), Invisible Zero-Width WhatsApp Hugs Canvas, Tactile Playground, Breathe 3D, Silent Alarm, Focus Shield, Safe Walk, and AMOLED Pocket Mode. An optional Evaluator Mode (Step 19 of the walkthrough or You) adds screen-by-screen judge guide badges, while Expert Mode unlocks the SDK Intent Log, 3-Condition Pilot Study + CSV export, and Waveform Exporters.

Privacy & Production Evidence: Signed 19.3 MB pure arm64-v8a Android APK + 43.2 MB Play-signed AAB + 8.3 MB experimental iOS .ipa; aapt2-audited with ZERO android.permission.INTERNET, ZERO READ_CONTACTS, and ZERO DUMP; 65/65 automated tests passing (63 app + 2 SDK); 0 dart analyze issues; LIVE on Google Play Internal Testing (~19 MB download size, completing Play's mandatory 14-day testing window for production release) with a live HTTPS Privacy Policy.

A Short Request to Judges — Test Sparsh Live to Feel the Engineering Behind It:
Because Sparsh communicates through physical touch, slides and videos can only show half the story — the real LRA waveform sculpting and hardware adaptation can only be truly appreciated in your palm. We kindly request judges to install Sparsh on any Android phone (best felt without a thick phone cover), optionally tap "Turn On Evaluator Mode" at Step 19 of the walkthrough, and try Rider Maps and Measure -> Check My Vibration Motor live on a flat wooden desk:
- Google Play Internal Testing (LIVE, ~19 MB): https://play.google.com/apps/internaltest/4701682392690679689
- Google Play Closed Testing (Alpha): https://play.google.com/apps/testing/com.sparsh.sparsh
- 1-Click Direct Signed Android APK (19.3 MB): https://github.com/The-arcane/Sparsh/raw/main/releases/sparsh-latest.apk
- Experimental iOS Core Haptics IPA (8.3 MB): https://github.com/The-arcane/Sparsh/releases/download/ios-latest/app.ipa
```

---

### 8. Technologies Used `*` *(Copy & Paste)*
```text
Flutter 3.41, Dart 3.11, Reusable hapticlang_sdk Package, Native Android Kotlin (VibrationEffect / USAGE_ALARM, BroadcastReceiver Intent API, NotificationListenerService + RemoteInput, AudioRecord 16 kHz RAM-only DSP, SensorManager 200 Hz Laplacian Filter, TileService), Experimental Native iOS Swift (Apple Core Haptics CHHapticEngine, CoreMotion, CoreLocation), GitHub Actions macOS Cloud IPA Pipeline, Riverpod, SQLite (sqflite), On-Device Multinomial Naive Bayes & Hinglish NLP (<1 ms), Zero-Width Unicode Steganography, JSON Schema (Draft 2020-12), Exporters (Apple .ahap, ISO/IEC 23090-31, Haptic.js), R8 Shrinking & Google Play AAB
```

---

### 9. PPT (Google Drive Link) `*`
- **Ready PPTX (0 placeholders, Slide 03 fixed, Judge Live-Test Note on Slide 06):** `docs/Sparsh_SNH26_Presentation.pptx` *(also in `Downloads\Sparsh_PlayStore_Assets\Sparsh_SNH26_Presentation.pptx`)*
- **Ready PDF:** `docs/Sparsh_SNH26_Presentation.pdf` *(also in `Downloads\Sparsh_PlayStore_Assets\Sparsh_SNH26_Presentation.pdf`)*
- **Upload Steps:** Upload `Sparsh_SNH26_Presentation.pdf` (or `.pptx`) to Google Drive → set access to **"Anyone with the link → Viewer"** → paste Drive link into the form!

---

### 10. GitHub / Source Code Repository Link `*`
```text
https://github.com/The-arcane/Sparsh
```
*(Full Android + experimental iOS source, reusable `packages/hapticlang_sdk`, standalone `examples/pocket_pilot_nav` demo app, 65/65 passing tests, 1-click Android APK `19.3 MB`, Google Play Internal & Closed Testing links, experimental iOS `.ipa` `8.3 MB`, `docs/IOS_INSTALL_GUIDE.md`, and live screenshots.)*

---

### 11. Demo Video Link `*` *(Google Drive / Unlisted YouTube Link)*
- Upload your freshly recorded ~4-minute demo video to **Google Drive** (set **"Anyone with the link → Viewer"**) or **Unlisted YouTube** and paste the link into the form!

---

## Live Links Quick Reference
- **Submission Portal:** https://snh.hiringspectov.com/submission/
- **GitHub Repo (1-Click APK + Play + iOS IPA):** https://github.com/The-arcane/Sparsh
- **Google Play Internal Testing (LIVE `v2.3.3` · ~19 MB):** https://play.google.com/apps/internaltest/4701682392690679689
- **Google Play Closed Testing (Alpha):** https://play.google.com/apps/testing/com.sparsh.sparsh
- **Direct Signed Android APK (`19.3 MB`):** https://github.com/The-arcane/Sparsh/raw/main/releases/sparsh-latest.apk
- **Experimental iOS Core Haptics `.ipa` (`8.3 MB`):** https://github.com/The-arcane/Sparsh/releases/download/ios-latest/app.ipa
- **Standalone Privacy Policy (LIVE):** https://the-arcane.github.io/sparsh-privacy/
