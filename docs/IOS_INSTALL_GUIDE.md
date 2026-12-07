# Installing Sparsh HapticLang on iPhone (iOS 14.0+ · Windows + Sideloadly)

**Sparsh HapticLang** runs natively on iPhone using **Apple Core Haptics (`CHHapticEngine`)** for precision Taptic Engine waveforms, **CoreMotion** for live environment adaptation & accelerometer self-decode, and **CoreLocation** for directional heading — with **zero Mac required on your desk**!

---

## Step 1: Download `app.ipa` (Built Free on GitHub Cloud Mac)

Choose either option:
- **1-Click Direct Download (Latest Release):**  
  [Download `app.ipa` (Unsigned iOS Build)](https://github.com/The-arcane/Sparsh/releases/download/ios-latest/app.ipa)
- **OR Download from GitHub Actions Artifacts:**
  1. Open the [**Actions** tab](https://github.com/The-arcane/Sparsh/actions/workflows/ios-unsigned.yml) in this repository.
  2. Click the latest green ✅ **`Build Unsigned iOS IPA`** run.
  3. Scroll down to **Artifacts** and download **`unsigned-ipa`**.
  4. Extract the `.zip` file on Windows to get **`app.ipa`**.

---

## Step 2: Install on iPhone from Windows using Sideloadly

### 1. Install Required Windows Tools (One-Time Setup)
- Download and install **iTunes (Windows 64-bit `.exe` installer)** and **iCloud for Windows** directly from Apple's website *(do **not** use the Microsoft Store versions)*.
- Download and install **[Sideloadly](https://sideloadly.io/)**.

### 2. Connect Your iPhone
- Plug your iPhone into your Windows PC via USB cable.
- Unlock your iPhone and tap **Trust** when **"Trust This Computer?"** appears.

### 3. Sideload `app.ipa`
1. Open **Sideloadly** on Windows — verify your iPhone appears in the top **iDevice** box.
2. Drag & drop **`app.ipa`** into Sideloadly's IPA box.
3. Enter your normal free **Apple ID** (the same one logged into your iPhone) and click **Start** (enter your Apple ID password / 2FA code if prompted).
4. Wait **1–2 minutes** until Sideloadly shows **Done** — the **Sparsh** icon will appear on your iPhone Home Screen!

### 4. Trust the App on iPhone (First Time Only)
1. On your iPhone, go to **Settings → General → VPN & Device Management**.
2. Tap your **Apple ID** under *Developer App* and tap **Trust**.
3. If prompted for **Developer Mode**, go to **Settings → Privacy & Security → Developer Mode**, toggle it **ON**, and restart your iPhone once.

> **Note on Free Apple IDs:** Sideloaded apps signed with a free Apple ID remain valid for **7 days**. Simply reopen Sideloadly and click **Start** again to refresh (your saved Sparsh profile & trials remain intact).

---

## iOS vs. Android Feature Notes
- **Full Native Parity on iPhone:** 4-Slot HapticLang Compiler, Apple Core Haptics Taptic Engine playback (`RICH` tier), Rider Maps tactile composer, 3D Hardware Twin, Per-Device JND Calibration, 60-Second Blind Challenge, 3-Condition Study + CSV Export, Accelerometer Self-Decode, Breathe 3D, Invisible Feelings Canvas (native iOS Share Sheet), and Prior-Art Exporters (`.ahap`, `ISO-23090-31`, `Haptic.js`).
- **Android-Exclusive OS Hooks:** Background third-party notification interception (`NotificationListenerService`) and Cross-App Android Intent broadcasts (`ACTION_PLAY_SEMANTIC`) are Android OS features and safely no-op on iOS.
