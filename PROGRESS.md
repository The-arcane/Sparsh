# Sparsh — Development Progress Tracker

**Project:** Sparsh (SNH-AD-02 HapticLang — SpectoV National Hackathon 2026, App Dev Track)
**Stack:** Flutter 3.41.6 / Dart 3.11.4 + Native Kotlin (Android SDK 26–36) + Riverpod + SQLite
**Code Freeze:** 5 December 2026, 20:30 IST | **Submission Deadline:** 6 December 2026

## Milestone Status
- [x] **M0 (Both Devices Verified!):**
  - **Device 1 — OnePlus 10R (`CPH2423`, Android 15 / API 35):** All 8 primitives + `150.0 Hz` resonant frequency → **RICH tier**, foreground + screen-off `USAGE_NOTIFICATION` passed.
  - **Device 2 — OnePlus 12R (`CPH2585`, Android 16 / API 36):** Amplitude control supported, **0 Composition primitives (`[]`)**, `NaN` resonant frequency → **AMPLITUDE tier**. Proves genuine real-world hardware-tier adaptation across two physical phones without simulation!
- [x] **M1 — Core HapticLang v1 Engine:** Formal v1.0 schema, symbolic codec (Level A), compiled-pattern decoder (Level B), 3-tier compiler, 3.8× S/L psychophysical tuning (`0.85×T` vs `3.2×T`), staircase & confusion adapter, Wilson CI & Shannon IT metrics (**12/12 tests passing**).
- [x] **M2 — App Foundation & Onboarding:** Tactile Minimalism light/dark themes, original adaptive Sparsh icon & dark launch screen, SQLite persistence (**DB test passing**), Riverpod providers, live `HapticWaveformView`.
- [x] **M3 — Learn & Personalisation:** Adaptive calibration (verified on 10R), 5-module progressive Learn curriculum, lesson detail with live waveform.
- [x] **M4 — Recognition Assessment & Lab** *(6/6 Official Expected Outputs Ready)*: Practice + 16-trial Blind Assessment, P01–P04 isolation, Wilson CI, IT bits, CSV copy + file save, confusion-aware adaptation, Sparsh Lab with live Level-B compiled decode & Developer Tier Preview.
- [x] **M5 — Sparsh Relay:** Zero-isolate `RelayListenerService.kt` verified live on OnePlus 10R (caught real WhatsApp/Photos/Google notifications into metadata-only history with zero message text stored).
- [x] **M6 — Sparsh Beacon:** `BeaconMath` (**4/4 tests passing**), live GPS + `TYPE_ROTATION_VECTOR` verified on OnePlus 10R, mandatory safety disclaimer, >30 m GPS arrival suppression.
- [x] **M7 — Context, Insights, Privacy & Practical Extras:** Foreground sensors + manual context, Insights accessible heatmap + CSV file save, Delete-All-Data, **Two-Way Tap-Back Rhythm Decoder (Level C, verified live `[L]·[S-L]`)**, **Eyes-Free Time & Battery Cues (verified live `61%`)**, **Haptic Echo 200 Hz raw-accel check** (honest Nyquist finding documented).
- [ ] **M8 — Accessibility (TalkBack) & OnePlus 12R Two-Device QA** *(Scheduled 5 Dec morning)*
- [ ] **M9a — 4-Participant Recognition Study (`P01`–`P04`)** *(Scheduled 5 Dec afternoon)*
- [ ] **M9b — Final Release APK, `aapt` Permission Audit & Study Results in Docs** *(5 Dec evening before 20:30 IST code freeze)*
- [ ] **M10 — Hackathon Submission (PPT, ≤5-min Demo Video, Public GitHub, Form)** *(6 Dec morning)*

## Verification Summary (Executed & Verified)
- `flutter test`: **28/28 passed** (HapticLang v1 codec & 1,368 compiled-pattern decodes, SQLite persistence, Beacon safety, Offline Naive Bayes AI + online learning, Natural-Sentence Intent Parser, and Light/Dark/200%-text-scale widget tests)
- `flutter analyze`: **0 issues found**
- `aapt dump permissions` (`app-release.apk`, 19.8 MB ARM64): **Verified NO `android.permission.INTERNET` and NO `android.permission.READ_CONTACTS`**
- Live ADB E2E verified on **BOTH** physical phones:
  - **OnePlus 10R (`CPH2423`, Android 15):** `RICH` tier (8 primitives, 150 Hz), foreground + screen-off `USAGE_NOTIFICATION` / `USAGE_ALARM`, real WhatsApp/app Relay, Beacon, Tap-Back `[L]·[S-L]`, Time & Battery, and 3.8× S/L tactile feel.
  - **OnePlus 12R (`CPH2585`, Android 16):** `AMPLITUDE` tier (0 HAL primitives, `NaN` frequency), verified automatic `amplitude_waveform` fallback & identical Level-B compiled decoding.
- 9 privacy-safe real device screenshots committed in `docs/screenshots/`.

## Exact Next Steps (5 Dec Morning)
1. Add a 1-tap **Smart AI** quick-access button on the top screen so users & judges reach Offline Naive Bayes Urgency + Live Teaching in 1 tap.
2. Run TalkBack accessibility walkthrough & 200% text-scale check.
3. Run 4-participant study (`P01`–`P04`) in the afternoon on OnePlus 10R → export genuine CSV → update `README.md` & PPT with real results.
4. Build final ARM64 release APK (with screen-off VIP fix + Smart AI shortcut), re-verify `aapt` (no `INTERNET`, no `READ_CONTACTS`), install on both OnePlus 10R & 12R, push to public GitHub, record ≤5-min demo video, and submit on 6 Dec.
