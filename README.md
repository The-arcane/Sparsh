<div align="center">

# ✦ SPARSH 4.0
### *Feel what matters. Never look down.*

**SpectoV National Hackathon 2026 — App Development Track (`SNH-AD-02: HapticLang`)**

[![Platform](https://img.shields.io/badge/Platform-Android%208.0%2B%20(API%2026%E2%80%9336)-FF5A1F?style=for-the-badge&logo=android&logoColor=white)](https://github.com/The-arcane/Sparsh)
[![Privacy](https://img.shields.io/badge/On--Device%20AI-100%25%20Airplane--Mode-00D68F?style=for-the-badge&logo=shield&logoColor=white)](#privacy--security)
[![Tests](https://img.shields.io/badge/Automated%20Tests-58%2F58%20Passing-8B5CF6?style=for-the-badge&logo=flutter&logoColor=white)](#build--verification)
[![Analyze](https://img.shields.io/badge/Dart%20Analyze-0%20Issues-2DD4BF?style=for-the-badge)](#build--verification)

<br/>

<a href="https://play.google.com/apps/internaltest/4701682392690679689">
  <img src="https://img.shields.io/badge/%E2%96%B6%EF%B8%8F%20%20TRY%20ON%20GOOGLE%20PLAY%20(INTERNAL%20TEST)-00D68F?style=for-the-badge&logo=google-play&logoColor=white" alt="Try Sparsh on Google Play" height="44"/>
</a>
&nbsp;
<a href="https://github.com/The-arcane/Sparsh/raw/main/releases/sparsh-latest.apk">
  <img src="https://img.shields.io/badge/%E2%AC%87%EF%B8%8F%20%20DOWNLOAD%20APK%20(ARM64)-FF5A1F?style=for-the-badge&logo=android&logoColor=white" alt="Download Latest Sparsh APK" height="44"/>
</a>

*Signed ARM64 release (`v2.1.1`) · 100% on-device AI · Zero telemetry, zero cloud servers & zero contacts permissions*

</div>

---

## Why Sparsh?

Smartphone vibrations today carry roughly **1 bit of information** (*"something buzzed"*), forcing you to pull out your phone, unlock it, and read the screen — whether you're riding a bike, sitting in class, sleeping in a shared hostel room, or navigating the world as a blind, low-vision, or Deaf/Hard-of-Hearing user.

**Sparsh** turns your phone's vibration motor into a **high-bandwidth, eyes-free tactile language** powered by **HapticLang v1 + v1.1** and **100% on-device AI** — with **zero cloud servers, zero telemetry, and full Airplane-Mode operation**.

---

## What’s New in Sparsh `v2.1.1` (Sparsh AI 2.0 + Live Hardware Sensors)

- **🎛️ Sparsh Touch AI 2.0 (`Create` · `Autopilot` · `Challenge` · `Buzz Info`):**
  - **AI Touch Choreographer (`Create`):** Describe *any* sensation or English/Hinglish phrase (*"Raindrops then thunder"*, *"Cat purring"*, *"Motorcycle revving"*, *"Cricket six + crowd roar"*, *"Exam hall 5-min whisper"*) → sculpts a **brand-new multi-beat LRA waveform** with a synced live beat oscilloscope, 1-tap **Remix** (`Stronger / Softer / Faster / Slower / Reverse`), **Set for App**, and **Share Invisible Touch**.
  - **English & Hinglish Autopilot:** Type *"Bike chala raha hu, Swiggy promo band kar aur Rider Mode on kar"* or *"Mom ko VIP bana de aur WhatsApp heartbeat laga de"* → AI executes real settings changes live, syncs to background notifications, and includes 1-tap **Undo**.
  - **30-Second Blind Adaptive Challenge:** Plays 3 mystery 4-slot touches blind → measures recognition accuracy → auto-tunes your real `UserProfile` (`baseUnitMs` + `contrastBoosts`) → lets you tap **`Feel Before`** vs **`Feel After`** back-to-back.
  - **Why Did My Phone Buzz? (`Buzz Info`):** Replays any recent real notification, explains *why* it fired (app, urgency, VIP, environment), and lets you 1-tap `Silence App` or `Always Urgent`.
  - **Single Optional On-Device Neural Core (`Qwen2.5-0.5B-Instruct`, 469 MB)** via `llamadart` + **Instant Tactile Engine (`<1 ms`, works out-of-the-box with 0 MB download)** + **Import Local Model File** (Android File Picker, zero storage permissions).
- **🌍 Live Sensor Environment Adaptation (`Auto · Quiet · Pocket · Walking · Noisy`):** Uses Android's **Proximity + Ambient Light + Linear Acceleration** sensors (zero extra permissions) to display your real-time detected environment (`Now: 🤫 Quiet Room` / `👖 In Pocket` / `🚶 Walking` / `📢 Noisy Street`) and adapt vibration intensity & tempo live — both in-app and while the screen is off.
- **🧭 Interactive 4-Slot Standardized Navigation Sequence (`Rider Maps`):** Instead of a generic *"Navigation alert."*, interactively build and feel **`Direction + Urgency + Distance + Confirmation`** with animated 4-slot indicators.
- **🧠 Visible User Learning Profile (`3D Studio`):** Displays personal pace (`ms`), contrast boosts, lessons completed, and blind recognition accuracy with 1-tap `Tune Pace`, `Blind Practice`, and `AI Coach`.
- **🔋 Immediate Screen-Off Vibration Fix (`RelayListenerService.kt`):** Dedicated background executor + synchronous `PARTIAL_WAKE_LOCK` held across the full physical LRA waveform with `USAGE_ALARM` so normal notifications fire immediately when the screen is off instead of batching until unlock.

---

## Four Bespoke Spatial Instruments

| ✦ Pulse — 3D Tactile Core | 📱 3D Touch Studio | ✨ Invisible Feelings Canvas |
|---|---|---|
| <img src="docs/screenshots/v4_01_pulse.png" width="240" alt="Sparsh 4.0 Pulse 3D Core"/> | <img src="docs/screenshots/v4_02_studio.png" width="240" alt="Sparsh 4.0 3D Studio"/> | <img src="docs/screenshots/v4_03_canvas.png" width="240" alt="Sparsh 4.0 Touch Canvas"/> |

| 📡 Acoustic Sound Sense Radar | 🏍️ Rider Maps (Google Maps → Touch) | 🧘 Breathe 3D (4-Phase Calm) |
|---|---|---|
| <img src="docs/screenshots/v4_04_radar.png" width="240" alt="Sparsh 4.0 Sound Sense Radar"/> | <img src="docs/screenshots/v4_05_rider.png" width="240" alt="Sparsh 4.0 Rider Maps"/> | <img src="docs/screenshots/v4_06_breathe.png" width="240" alt="Sparsh 4.0 Breathe 3D"/> |

*All screenshots captured live on OnePlus 10R (`CPH2423`, Android 15 · RICH Tier).*

| Tab | What It Does |
|---|---|
| **✦ Pulse** | **4 Customizable Home Hero Styles** (*🌀 3D Gyroscopic Core · 🛡️ Touch Dial · 🚫 Spam Shield · ✨ AI Studio*) + **On-Device English & Hinglish AI Translator** (`Sentence → Live Sculpted Touch`) + **7 Everyday Modes (+ Tactile Lab)** + **Live Alert Timeline** with `All / VIP Only` filtering, `👍/👎` on-device AI learning, and **2-Step Verified AI Replies** (auto-ignores promos/brands, shows exact Group/Sender/Message from volatile RAM, requires explicit confirmation). |
| **📱 3D Studio** | Full-bleed drag-to-rotate **3D Smartphone Hardware Twin** synced to every vibration + swipeable studio sheet with **Simple Mode (11 Iconic Touch Ringtones across 28 Indian & global apps)** vs **Pro Code (HapticLang v1)** + **Guess the App** blind trainer. |
| **✨ Canvas** | Full-screen dark **Finger-Tracking Plasma Touch Pad** — tap or hold to compose a personal *Warm Hug*, *Heartbeat*, or *Nudge* and share via WhatsApp/SMS using **invisible zero-width Unicode** (zero ugly codes visible!). |
| **📡 Radar** | **Offline Acoustic Sound Sense** (16 kHz Parseval-normalized Goertzel DSP strictly in RAM with speech rejection & adaptive noise floor for *Fire Alarm, Doorbell, Door Knock, Baby Cry*) + **Find My Way** (compass-by-touch to Saved Places). |

---

## 7 Everyday Real-World Modes

1. **⚡ Tactile Lab (Daily Healthy Habit):** Native LRA **Mechanical Watch Crown** (24 ratchet clicks/rotation), **Infinite 4×4 Plasma Bubble-Wrap**, **Blind Beat Reflex** combo game + High Score, and persisted **Daily Streak**.
2. **🏍️ Rider Maps (Live Google Maps → Pocket Touch):** Parses live `com.google.android.apps.maps` turn-by-turn notifications into unmistakable asymmetric directional rhythms (*Turn Left, Turn Right, Keep Straight, U-Turn, Arrived*) so riders keep their eyes on the road.
3. **⏱️ Focus Shield:** Face-down deep-work & study shield — silences noisy apps, lets VIPs & emergencies through, and pulses a gentle 5-minute tactile pace cue.
4. **⏰ Silent Alarm:** 3-stage Sunrise Vibration Ramp (*Gentle Wave → Warm Heartbeat → Firm Wake*) with zero sound — wakes only you without waking hostel roommates or family.
5. **🧘 Breathe 3D:** Eyes-closed 4-phase tactile breathing (*Inhale swell → Hold stillness → Exhale fade → 2s calm Rest*) synced to a 3D Plasma Torus.
6. **🆘 Safe Walk:** Discreet 2-minute pocket heartbeat check-in + 1-tap GPS & invisible urgent touch sharing via Android Share Sheet.
7. **🖤 Safe Pocket Mode:** Pure AMOLED-black eyes-free tactile pad (*Tap = Feel alert · Double-tap = Feel Time · Swipe Right = Feel Battery · Swipe Left = Next Alert · Long-Press = Toggle Quiet Shield*) — **zero outbound messaging risk**.

---

## Cinematic Premiere, 19-Step Walkthrough & Judge Evaluator Theater

- **18.5s First-Time 4-Act Cinematic Premiere + 5-Chapter Cinematic Setup:** Fresh installs open with a choreographed 4-act tactile introduction (hold to pause or `Skip →`) flowing into a 5-chapter 3D-perspective onboarding flow, while returning launches get a snappy 2.15s tactile boot.
- **19-Step Interactive 3D Spotlight Walkthrough:** Auto-launches for first-time users (and replayable anytime via **You → Guided App Walkthrough**). Covers all 4 Home Hero Styles (with live descriptions), all 7 Daily Modes (including Tactile Lab & Safe Pocket Mode), Verified 2-Step AI Reply, 3D Studio, Canvas, Radar, and ends with a 1-tap **"Are you an Evaluator / Judge? Turn On Evaluator Mode"** button.
- **Evaluator Command Center & Full-Screen Live Demo Theater (`You → Evaluator Mode`):** Included in both hackathon and Google Play builds (OFF by default for everyday users, 1-tap ON in Walkthrough or **You → Evaluator Mode** for judges) — lights up glowing orange **`i`** storytelling badges across all 12 features (turning emerald **`✓`** as tested). Each `i` sheet tells the story & why Sparsh is better, and launches a **Full-Screen Cinematic Live Demo Theater** with bespoke 60fps animations, real-time LRA waveform oscilloscope, distinct vibrations, and judge controls. The top-bar **`EVAL X/12`** pill also gives 1-tap access to all 6 official `SNH-AD-02` research tools (*HapticLang Lab, Hardware Probe, Wilson CI & Shannon IT Insights, Blind Study, Tap-Back Decoder, Tempo Calibration*).

---

## Proven Real-Hardware Adaptation

| Device | Android / API | Motor Telemetry | Compiled Tier | Verified |
|---|---|---|---|---|
| **OnePlus 10R (`CPH2423`)** | Android 15 (API 35) | 8 HAL primitives · 150.0 Hz LRA | **RICH** | Live LRA waveforms + Google Maps Rider Mode verified via `dumpsys vibrator_manager` |
| **OnePlus 12R (`CPH2585`)** | Android 16 (API 36) | Amplitude control · 0 HAL primitives | **AMPLITUDE** | Full amplitude-envelope fallback verified |

> **Engineering Note:** Includes native OxygenOS/Oplus HAL bypass (`USAGE_ALARM` + 3-step sculpted micro-envelopes) so short tactile pulses are never swallowed or flattened into generic clicks.

---

## Privacy & Security

- **100% On-Device & Airplane-Mode Ready:** Zero backend servers, zero telemetry, zero ads, and zero user data collection. Network access (`INTERNET`) is strictly unused unless you explicitly tap **Download** once inside **Offline Touch AI** to fetch the open-source `Sparsh Neural Core` (`Qwen2.5-0.5B`, Apache-2.0) model weights.
- **Zero Contacts & Storage Permissions:** VIP People use Android's System Contact Picker (**NO `READ_CONTACTS`**), and local model import uses Android's Storage Access Framework (`ACTION_OPEN_DOCUMENT`).
- **RAM-Only Notification & Audio Processing:** Live notification previews and 16 kHz Sound Sense audio frames are processed strictly in volatile RAM — never recorded, saved to disk, or transmitted.
- **Live Privacy Policy:** [the-arcane.github.io/sparsh-privacy](https://the-arcane.github.io/sparsh-privacy/)
- **One-Tap Wipe:** **You → Delete Everything** erases all local SQLite, SharedPreferences, and native alert logs immediately.

---

## Build & Verification

```bash
flutter pub get
flutter test
flutter analyze
flutter build apk --release --target-platform android-arm64
flutter build appbundle --release
```

---

## Documentation

- [HapticLang v1 Specification](docs/HAPTICLANG_SPEC.md)
- [System Architecture](docs/ARCHITECTURE.md)
- [Google Play Store Release & Data Safety Guide](docs/PLAY_STORE_RELEASE.md)
- [Testing & Two-Device Verification Report](docs/TESTING.md)
- [Human Recognition Study Protocol](docs/STUDY_PROTOCOL.md)
- [Official SNH'26 Submission & Demo Guide](docs/SUBMISSION_GUIDE.md)
- [Third-Party & AI Disclosures](docs/THIRD_PARTY.md)
- [Development Progress Tracker](PROGRESS.md)

---

## Known Limitations

- **Android-only** release in this hackathon build (iOS Core Haptics renderer planned post-hackathon).
- **Preliminary Usability Testing:** Recognition study (`P01–P04`) evaluates sighted participants; co-design and validation with blind and deafblind users is a mandatory post-hackathon phase.
- **Wayfinding Safety:** Complementary directional homing assistant only — no obstacle detection, traffic awareness, or safe pedestrian routing.
