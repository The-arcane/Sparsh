# Privacy Policy — Sparsh

**Last updated:** December 7, 2026  
**Package ID:** `com.sparsh.sparsh`

Sparsh is built from the ground up with **Offline-First, Privacy-by-Design** architecture.

## 1. Zero Data Collection & Optional One-Time Model Download
- Sparsh operates **100% locally on your device** with **zero backend servers, zero cloud analytics, zero ads, and zero third-party tracking SDKs**.
- **Optional On-Device Neural Core (`INTERNET` permission):** Network access is **strictly unused** unless you explicitly open **Offline Touch AI** and tap **Download** once to fetch the open-source `Sparsh Neural Core` model weights (`~469 MB`, Apache-2.0) to your phone. Zero user data, prompts, notifications, or telemetry are ever uploaded; after downloading (or when importing your own local model file), Sparsh runs 100% in Airplane Mode.
- We do not collect, store on external servers, sell, or share any personal data.

## 2. How Permissions Are Used Strictly On-Device
- **Notification Access (`BIND_NOTIFICATION_LISTENER_SERVICE`):** Used solely in volatile RAM on your device to identify the source app, urgency, VIP status, Google Maps turn-by-turn directions, and promotional noise so Sparsh can play custom vibrations. Live message previews for 2-step verified replies are held **strictly in RAM** and are never written to disk, SQLite, or any external service.
- **Microphone (`RECORD_AUDIO` & `FOREGROUND_SERVICE_MICROPHONE` — Optional):** Requested only if you explicitly turn on **Sound Sense** (Fire Alarm, Doorbell, Door Knock, Baby Cry detection). Audio is analyzed in real time strictly in RAM via on-device signal processing; **zero audio is ever recorded, saved to storage, or transmitted**.
- **Location (`ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` — Optional):** Requested only if you explicitly use **Find My Way** (directional compass to Saved Places) or tap **Send Location / Urgent SOS** in **Safe Walk** (which hands off coordinates directly to Android's native Share Sheet under your control).
- **Contacts:** Sparsh **does not request `android.permission.READ_CONTACTS`**. Adding VIP contacts uses Android's zero-permission System Contact Picker (`ACTION_PICK`).
- **Vibration & Notifications (`VIBRATE`, `WAKE_LOCK`, `POST_NOTIFICATIONS`):** Used to drive your device's vibration actuator (`USAGE_ALARM`) and show the visible foreground status indicator when Sound Sense is active.

## 3. Local Data & Instant Deletion
- User preferences (Touch Ringtones, Hero Style, VIP names, Tactile Lab streak, optional calibration/study data) are stored exclusively in app-private storage (`SharedPreferences` / local SQLite) with `android:allowBackup="false"` and Android 12+ `dataExtractionRules` blocking cloud and device-to-device extraction.
- You can permanently erase all local data at any time in one tap via **You → Delete Everything** or by uninstalling Sparsh.

## 4. Contact
For privacy questions or support, please open an issue on the official Sparsh repository:  
https://github.com/The-arcane/Sparsh
