/// HapticLang v1.0 — Universal Semantic-to-Haptic Communication SDK.
///
/// Any Flutter or Dart app can import this zero-dependency core package to:
/// 1. Construct schema-validated semantic messages (`Direction + Urgency + Distance + Confirmation`).
/// 2. Encode & compile to hardware-adapted waveforms (`rich`, `amplitude`, `binary`) with
///    environmental scaling (`quiet`, `pocket`, `walking`, `noisy`) and user learning profiles.
/// 3. Deterministically decode raw compiled timing envelopes back into semantic messages (Level-B).
/// 4. Export waveforms to Android `VibrationEffect`, Apple `AHAP`, ISO/IEC 23090-31 descriptors,
///    or `Haptic.js` pattern strings.
/// 5. Emit standardized Android Intent payloads (`com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC`).
library hapticlang_sdk;

export 'src/exporters.dart';
export 'src/hapticlang_core.dart';
