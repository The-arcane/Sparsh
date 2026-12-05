# SpectoV National Hackathon 2026 (`SNH'26`) — Copy-Paste Submission Form Doc

**Submission Portal:** https://snh.hiringspectov.com/submission/  
**Deadline:** 6 December 2026  
**Track:** App Development (`SNH-AD-02: HapticLang`)

---

## Exact Copy-Paste Answers for Every Required Form Field

### 1. Registration ID `*`
> `[Paste your SNH'26 Registration ID from your confirmation email]`

### 2. Project ID `*`
> `[Paste your SNH'26 Project ID from your confirmation email]` *(Also type this onto Slide 01 of `Sparsh_SNH26_Presentation.pptx` before exporting/uploading!)*

### 3. Full Name `*`
> `[Paste your Full Name]` *(Also type this onto Slide 01 of `Sparsh_SNH26_Presentation.pptx`!)*

### 4. Email ID `*`
> `[Paste your registered SNH'26 Email ID]`

### 5. Mobile Number `*`
> `[Paste your 10-digit Indian mobile number]`

---

### 6. Problem Statement `*` *(Copy & Paste)*
```text
SNH-AD-02 — HapticLang: Universal Haptic Communication Layer. Today's smartphone vibrations convey roughly 1 bit of information ("something buzzed"), forcing people to pull out and look at their screens 150+ times a day. Promotional spam, OTPs, turn-by-turn road directions, emergency fire alarms, and urgent messages from loved ones all feel identical. Existing vibration presets have no machine-readable grammar, fail to adapt across cheap ERM vs. flagship LRA motors, and never measure human recognition accuracy. For ~5M blind and tens of millions of low-vision Indians, ~5 lakh deafblind users, Deaf/Hard-of-Hearing students who miss alarms or doorbells, and everyday eyes-busy two-wheeler riders and students, touch remains an almost completely underutilized, silent, private communication channel.
```

---

### 7. Proposed Solution `*` *(Copy & Paste)*
```text
We built Sparsh ("Sparsh — Your Sixth Sense"), a 100% offline, privacy-by-design Android tactile intelligence application implementing HapticLang v1 (formal 2–4 slot semantic grammar across 114 structured messages with Level A symbolic & Level B compiled-pattern decoders, exhaustively unit-tested across 1,368 combinations) and HapticLang v1.1 (11 iconic real-world Touch Ringtones across 28 Indian & global apps with >0.18 pairwise perceptual separation).

Key Innovations & Built System:
1. Hardware-Adaptive 3-Tier Compilation (RICH / AMPLITUDE / BINARY): Automatically probes device actuator telemetry and adapts waveforms (verified live on OnePlus 10R API 35 150 Hz LRA RICH tier + OnePlus 12R API 36 AMPLITUDE tier), including a native OxygenOS/Oplus HAL bypass using USAGE_ALARM sculpted micro-envelopes.
2. Zero-Isolate Native Kotlin Services: RelayListenerService translates screen-off notifications and live Google Maps turn-by-turn directions (asymmetric Left/Right/U-Turn/Arrived Rider Maps cues) with zero Dart-isolate overhead, blocks promotional/OTP noise, and powers 2-Step Verified AI Replies using RAM-only Group/Sender/Message previews.
3. On-Device AI & Acoustic DSP (Zero Internet): Built-in English + Hinglish Semantic AI Translator (<1 ms offline using Multinomial Naive Bayes + intent synthesis) and 16 kHz Parseval-normalized Goertzel Sound Sense Radar (speech-fundamental rejection + adaptive noise floor for Fire Alarm, Doorbell, Door Knock & Baby Cry — zero audio ever recorded or saved).
4. Four Spatial Instruments & 7 Everyday Modes: Pulse (4 live customizable Home Hero Styles), drag-to-rotate 3D Touch Studio, Zero-Width Invisible Unicode Feelings Canvas (sends hugs/heartbeats invisibly inside normal WhatsApp/SMS text), Acoustic Radar + Find My Way, plus Tactile Lab (24-click Mechanical Crown, Infinite Plasma Bubble-Wrap, Blind Beat Reflex + Streak), Rider Maps, Focus Shield, Silent 3-Stage Sunrise Alarm, Breathe 3D (4-phase torus), Safe Walk, and Safe Pocket Mode.
5. Judge & Research Suite: 18.5s First-Time 4-Act Cinematic Premiere, 19-Step 3D Spotlight Walkthrough, Evaluator Command Center (EVAL X/12) with Full-Screen 60fps Live Demo Theater & Real-Time LRA Oscilloscope, plus 1-tap access to HapticLang Lab, Hardware Probe + Haptic Echo, 2-Down-1-Up Calibration, Two-Way Tap-Back, and Blind Recognition Study (P01–P04) with Confusion Heatmap, Wilson 95% CI, Shannon Information Transfer (bits), and CSV export.

Privacy & Production Readiness: Release APK & Play-Signed AAB are aapt2-audited with ZERO android.permission.INTERNET and ZERO READ_CONTACTS, 49/49 automated tests passing, 0 flutter analyze issues, 0 live logcat errors, LIVE on Google Play Internal Testing (10 MB install size), and Closed Testing (Alpha) submitted for review across 177+ countries.
```

---

### 8. Technologies Used `*` *(Copy & Paste)*
```text
Flutter 3.41, Dart 3.11, Native Android Kotlin, Riverpod, SQLite (sqflite), SharedPreferences, Android Vibrator / VibrationEffect.Composition / VibrationAttributes (USAGE_ALARM), NotificationListenerService & RemoteInput, AudioRecord (16 kHz RAM-only Goertzel DSP), SensorManager (Rotation Vector, Linear Acceleration, Proximity, Light), Geolocator (GPS), Android Quick Settings TileService, On-Device Multinomial Naive Bayes & Hinglish NLP, Zero-Width Unicode Steganography, R8 Shrinking & Google Play App Bundle (AAB)
```

---

### 9. PPT (Drive Link) `*`
- **Editable PPTX:** `C:\Users\rauna\Downloads\Sparsh_PlayStore_Assets\Sparsh_SNH26_Presentation.pptx` (also saved in `docs/Sparsh_SNH26_Presentation.pptx`)
- **Ready PDF:** `C:\Users\rauna\Downloads\Sparsh_PlayStore_Assets\Sparsh_SNH26_Presentation.pdf` (also saved in `docs/Sparsh_SNH26_Presentation.pdf`)
- **Quick 10-second step before uploading to Google Drive:**
  1. Open `Sparsh_SNH26_Presentation.pptx` in PowerPoint.
  2. Replace `[Enter Your Full Name]` and `[Enter Your SNH'26 Project ID]` on **Slide 01**.
  3. Export/Save as PDF (or upload the `.pptx`), upload to Google Drive, set sharing to **"Anyone with the link → Viewer"**, and paste the Drive link into the form!

---

### 10. GitHub / Source Code Repository Link `*`
```text
https://github.com/The-arcane/Sparsh
```
*(Contains full source code, 49/49 passing tests, 1-click latest ARM64 APK download button, 6 live OnePlus 10R screenshots, `docs/HAPTICLANG_SPEC.md`, `docs/ARCHITECTURE.md`, `docs/PLAY_STORE_RELEASE.md`, and `PRIVACY_POLICY.md`.)*

---

### 11. Demo Video `*` *(Max 5 Minutes — Google Drive / Unlisted YouTube Link)*
- **Recommended 4:45 Demo Flow:**
  - `0:00–0:55`: Show Sparsh 18.5s First-Time Premiere / Pulse 3D Core + real screen-off WhatsApp/Maps haptic alert + Rider Maps asymmetric Left vs Right turns.
  - `0:55–2:05`: Tap `EVAL` → open any `i` badge → launch **Full-Screen Live Demo Theater** showing the live 60fps LRA Oscilloscope & distinct vibrations.
  - `2:05–3:10`: Open `EVAL → HapticLang Lab` (JSON → Glyphs → Level B Decoder + 3-Tier Fallback) + `Hardware Probe` (OnePlus 10R RICH 150 Hz LRA) + `Tap-Back` + `Calibration`.
  - `3:10–4:10`: Show **Hinglish AI Translator** (`"Bhai jaldi gate pe aa"`), **Invisible WhatsApp Feeling Canvas**, **Sound Sense Radar** (speech-rejecting DSP), and **Tactile Lab** (Watch Crown + Bubble-Wrap).
  - `4:10–4:45`: Show `aapt2` **0 `INTERNET` / 0 `READ_CONTACTS`** proof + **Google Play Internal Testing Live Link** (`https://play.google.com/apps/internaltest/4701682392690679689`)!

---

## Live Links Reference
- **GitHub Repo (with 1-Click APK Download):** https://github.com/The-arcane/Sparsh
- **Google Play Internal Testing (LIVE):** https://play.google.com/apps/internaltest/4701682392690679689
- **Google Play Closed Testing (In Review):** https://play.google.com/apps/testing/com.sparsh.sparsh
- **Standalone Zero-Code Privacy Policy (LIVE):** https://the-arcane.github.io/sparsh-privacy/
