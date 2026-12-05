# Publishing Sparsh to Google Play Store

Sparsh is pre-configured for Google Play Console production publishing with **R8 code shrinking**, **resource shrinking**, **Android 15/16 (targetSdk 36)** compliance, and **zero network/contacts permissions**.

---

## 1. Create Your Upload Keystore (One-Time)

Run in PowerShell from `c:\SpectoV\sparsh`:

```powershell
keytool -genkey -v -keystore android/sparsh-upload.jks `
  -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 `
  -alias sparsh-upload
```

> **Important:** Keep `sparsh-upload.jks` and `android/key.properties` **outside Git** (never commit private keys).

Create `c:\SpectoV\sparsh\android\key.properties`:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=sparsh-upload
storeFile=../sparsh-upload.jks
```

`android/app/build.gradle.kts` automatically detects `android/key.properties` and signs the release build with your Play upload key.

---

## 2. Build the Play Store Android App Bundle (`.aab`)

```powershell
flutter clean
flutter pub get
flutter test
flutter analyze
flutter build appbundle --release --dart-define=PLAY_STORE_BUILD=true
```

> Passing `--dart-define=PLAY_STORE_BUILD=true` automatically compiles out Hackathon Evaluator Mode (`kEnableEvaluatorModeOption = false`) with zero manual code edits, while regular builds keep Evaluator Mode available for hackathon judging.

Output bundle:
- `build/app/outputs/bundle/release/app-release.aab`

---

## 3. Google Play Data Safety Form (Exact Answers)

Because Sparsh omits `android.permission.INTERNET` and `android.permission.READ_CONTACTS`:

| Play Console Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | **No** |
| Is all of the user data collected by your app encrypted in transit? | N/A (zero network transmission) |
| Do you provide a way for users to request that their data is deleted? | Yes — in-app **You → Delete Everything** wipes all local SQLite & SharedPreferences immediately. |

---

## 4. Permission Declarations for Play Review

- **`BIND_NOTIFICATION_LISTENER_SERVICE`**: Core accessibility & tactile alert feature — translates incoming notifications (including Google Maps turns and VIP messages) into distinct on-device vibration patterns and enables eyes-free quick replies via Android `RemoteInput`.
- **`RECORD_AUDIO` & `FOREGROUND_SERVICE_MICROPHONE`**: Strictly optional runtime permission requested **only** when the user explicitly enables **Sound Sense** (detects Fire Alarm, Doorbell, Door Knock, Baby Cry for Deaf/Hard-of-Hearing users). Audio is analyzed in real time in RAM only; zero audio is ever recorded, stored, or transmitted.
- **`ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION`**: Strictly optional runtime permission requested **only** when the user uses **Find My Way** (Saved Places compass) or **Safe Walk** (1-tap GPS share via Android Share Sheet).
- **`POST_NOTIFICATIONS`**: Used only for the visible foreground service notification while Sound Sense is actively listening.

---

## 5. Pre-Submission Checklist

- [x] `targetSdk = 36`, `compileSdk = 36`, `minSdk = 26`
- [x] `isMinifyEnabled = true` and `isShrinkResources = true` with `proguard-rules.pro`
- [x] `android:allowBackup="false"` in `AndroidManifest.xml`
- [x] Zero `INTERNET` and zero `READ_CONTACTS` permissions verified via `aapt dump permissions`
- [x] 100% Dark + Light + 200% font-scale accessibility verified
- [x] In-app Privacy & Data Safety summary + 1-tap Delete Everything
- [ ] Set `kEnableEvaluatorModeOption = false` in `lib/core/providers.dart` to remove Hackathon Evaluator Mode for public release
- [ ] Add hosted Privacy Policy URL in Play Console (e.g. GitHub Pages link to this repo's privacy statement)
- [ ] Upload 2–8 clean Play Store phone screenshots (1080×2400) and 512×512 app icon
