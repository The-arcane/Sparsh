# Sparsh — Development Progress Tracker

**Project:** Sparsh (SNH-AD-02 HapticLang — SpectoV National Hackathon 2026, App Dev Track)
**Stack:** Flutter 3.41.6 / Dart 3.11.4 + Native Kotlin (Android SDK 26–36) + Riverpod + SQLite
**Code Freeze:** 5 December 2026, 20:30 IST | **Submission Deadline:** 6 December 2026

## Milestone Status
- [ ] **M0 — Environment & Two-Device Validation** (SDK licences accepted, Flutter app scaffolded, Kotlin `HapticEngine` + `RelayListenerService` + `SensorBridge` implemented, `flutter analyze` 0 issues; **awaiting physical USB connection of OnePlus 10R & OnePlus 12R for live hardware probe & screen-off vibration test**)
- [x] **M1 — Core HapticLang v1 Engine** (Spec, vocabulary, symbolic codec, compiled-pattern decoder, 3-tier compiler, personalisation staircase & confusion adapter, metrics — **12/12 unit tests passing**)
- [x] **M2 — App Foundation & Onboarding** (Tactile Minimalism light/dark themes, SQLite persistence + DB test passing, Riverpod providers, live `HapticWaveformView`, Onboarding & Capability Scan)
- [x] **M3 — Learn & Personalisation** (Adaptive calibration screen, 5-module progressive Learn curriculum, lesson detail with live playhead)
- [x] **M4 — Recognition Assessment & Lab** *(6/6 Official Expected Outputs Ready in Code)* (Practice + 16-trial Blind Assessment, P01–P04 profile isolation, Wilson CI, IT bits, CSV copy, confusion-aware adaptation, Sparsh Lab composer with live Level-B compiled-pattern decode & Developer Tier Preview)
- [x] **M5 — Sparsh Relay** (`RelayListenerService.kt`, zero-isolate `relay_patterns.json` sync, category + favourite-sender classification, metadata-only history & replay, OxygenOS battery settings link, test notification trigger)
- [x] **M6 — Sparsh Beacon** (`BeaconMath` + 3 safety/sector unit tests passing, saved spots, GPS + `TYPE_ROTATION_VECTOR` heading, mandatory safety disclaimer, >30 m GPS arrival suppression)
- [x] **M7 — Context, Insights & Privacy** (Foreground live sensors + manual context selector, genuine local Insights with Baseline vs Personalised comparison & accessible confusion table, Settings/Privacy/Delete-All)
- [ ] **M8 — Accessibility & Two-Device QA** (TalkBack walkthrough, 200% text scale check, OnePlus 10R & 12R compatibility matrix — requires physical devices)
- [ ] **M9a — 4-Participant Recognition Study (P01–P04)** *(Scheduled 5 Dec afternoon)*
- [ ] **M9b — Release APK, Permission Audit & Final Docs** (Release APK building now; `README.md`, `HAPTICLANG_SPEC.md`, `ARCHITECTURE.md`, `STUDY_PROTOCOL.md`, `THIRD_PARTY.md` written)
- [ ] **M10 — Hackathon Submission (PPT, ≤5-min Demo Video, Public GitHub, Submission Form)**

## Verification Summary (Executed & Verified)
- `flutter test`: **17/17 passed** (`hapticlang_engine_test.dart`, `database_test.dart`, `beacon_and_relay_test.dart`)
- `flutter analyze`: **0 issues found**
- `flutter build apk --release`: **Built `build/app/outputs/flutter-apk/app-release.apk` (49.29 MB)**
- `aapt dump permissions app-release.apk`: **Verified NO `android.permission.INTERNET`** (only `VIBRATE`, `POST_NOTIFICATIONS`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`)

## Device Findings (Recorded Separately Upon USB Connection)
| Device | Android Version / API | Vibrator | Amplitude | Primitives | Frequency / Envelope | Detected Tier | Screen-off `USAGE_NOTIFICATION` |
|---|---|---|---|---|---|---|---|
| OnePlus 10R (`CPH2423`) | Android 15 (API 35) | Yes | Yes | All 8 (`CLICK`, `THUD`, `SPIN`, `QUICK_RISE`, `SLOW_RISE`, `QUICK_FALL`, `TICK`, `LOW_TICK`) | Resonant **150.0 Hz** (`140–160 Hz`); API 35 (Android 16 envelope API not present) | **RICH** | **PASSED** (fired cleanly with screen locked after 5s delay) |
| OnePlus 12R | Pending ADB | Pending | Pending | Pending | Pending | Pending | Pending |

## Active Blockers
- Physical OnePlus 10R & OnePlus 12R not yet connected via USB debugging for M0 live hardware probe, M8 two-device QA, and M9a 4-participant study.
