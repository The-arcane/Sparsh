import AVFoundation
import CoreHaptics
import CoreLocation
import CoreMotion
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var iosHapticEngine: SparshCoreHapticsEngine?
  private var contextHandler: SparshIosContextStreamHandler?
  private var headingHandler: SparshIosHeadingStreamHandler?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UIDevice.current.isBatteryMonitoringEnabled = true
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SparshNativeBridge") else {
      return
    }
    let messenger = registrar.messenger()
    let haptics = SparshCoreHapticsEngine()
    self.iosHapticEngine = haptics

    let hapticChannel = FlutterMethodChannel(
      name: "com.sparsh.app/haptics",
      binaryMessenger: messenger
    )
    hapticChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "getCapabilities":
        result(haptics.getCapabilities())
      case "playPattern":
        if let args = call.arguments as? [String: Any] {
          result(haptics.playPattern(args))
        } else {
          result(FlutterError(code: "INVALID_ARGS", message: "Expected pattern map", details: nil))
        }
      case "cancel":
        haptics.cancel()
        result(true)
      case "scheduleDelayedTest":
        if let args = call.arguments as? [String: Any],
           let pattern = args["pattern"] as? [String: Any] {
          let delayMs = (args["delayMs"] as? NSNumber)?.doubleValue ?? 4000.0
          DispatchQueue.main.asyncAfter(deadline: .now() + min(max(delayMs, 500.0), 15000.0) / 1000.0) {
            _ = haptics.playPattern(pattern)
          }
          result(true)
        } else {
          result(false)
        }
      case "getBatteryPercent":
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        result(level < 0 ? 100 : Int(round(level * 100.0)))
      case "runHapticEchoCheck":
        haptics.runHapticEchoCheck { echoMap in
          result(echoMap)
        }
      case "runSelfDecodeBenchmark":
        if let pattern = call.arguments as? [String: Any] {
          haptics.runSelfDecodeBenchmark(pattern) { benchMap in
            result(benchMap)
          }
        } else {
          result(["supported": false, "reason": "invalid_args"])
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    // Cross-platform Relay/Share bridge (Android NotificationListener APIs safely no-op on iOS; Share Sheet works natively!)
    let relayChannel = FlutterMethodChannel(
      name: "com.sparsh.app/relay",
      binaryMessenger: messenger
    )
    relayChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "isListenerEnabled", "isListenerConnected", "isSoundSenseRunning":
        result(false)
      case "getNativeEvents", "getSdkEvents":
        result([String]())
      case "syncRelayData", "clearNativeEvents", "stopSoundSense":
        result(true)
      case "openListenerSettings", "openBatterySettings", "startSoundSense",
           "triggerTestNotification", "replyToAlert", "sendDemoSdkBroadcast":
        result(false)
      case "getReplyContext", "consumeLaunchTarget", "pickContact", "pickGgufModel":
        result(nil)
      case "shareFeeling":
        let args = call.arguments as? [String: Any]
        let text = (args?["text"] as? String) ?? ""
        DispatchQueue.main.async {
          guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                let rootVC = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            result(false)
            return
          }
          let activityVC = UIActivityViewController(activityItems: [text], applicationActivities: nil)
          activityVC.popoverPresentationController?.sourceView = rootVC.view
          rootVC.present(activityVC, animated: true) { result(true) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let ctxHandler = SparshIosContextStreamHandler()
    self.contextHandler = ctxHandler
    FlutterEventChannel(name: "com.sparsh.app/context", binaryMessenger: messenger)
      .setStreamHandler(ctxHandler)

    let hdgHandler = SparshIosHeadingStreamHandler()
    self.headingHandler = hdgHandler
    FlutterEventChannel(name: "com.sparsh.app/heading", binaryMessenger: messenger)
      .setStreamHandler(hdgHandler)

    FlutterEventChannel(name: "com.sparsh.app/sound_sense", binaryMessenger: messenger)
      .setStreamHandler(SparshEmptyStreamHandler())
  }
}

/// Real Apple Core Haptics (CHHapticEngine) + CoreMotion Accelerometer Self-Decode Engine for iOS.
final class SparshCoreHapticsEngine {
  private var engine: CHHapticEngine?
  private var activePlayer: CHHapticPatternPlayer?
  private let motionManager = CMMotionManager()
  private let supportsHaptics: Bool

  init() {
    self.supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    prepareEngine()
  }

  private func prepareEngine() {
    guard supportsHaptics else { return }
    do {
      let eng = try CHHapticEngine()
      eng.isAutoShutdownEnabled = true
      eng.resetHandler = { [weak self] in
        try? self?.engine?.start()
      }
      try eng.start()
      self.engine = eng
    } catch {
      self.engine = nil
    }
  }

  func getCapabilities() -> [String: Any] {
    let tier = supportsHaptics ? "rich" : "binary"
    let primMap: [String: Bool] = [
      "click": supportsHaptics,
      "tick": supportsHaptics,
      "thud": supportsHaptics,
      "quick_rise": supportsHaptics,
      "low_tick": supportsHaptics,
      "spin": supportsHaptics,
      "slow_rise": supportsHaptics
    ]
    return [
      "model": UIDevice.current.model,
      "manufacturer": "Apple",
      "device": UIDevice.current.name,
      "sdkInt": 35,
      "androidRelease": "iOS \(UIDevice.current.systemVersion)",
      "hasVibrator": true,
      "hasAmplitudeControl": supportsHaptics,
      "supportsComposition": supportsHaptics,
      "supportedPrimitives": primMap,
      "hasFrequencyControl": supportsHaptics,
      "resonantFrequencyHz": supportsHaptics ? (230.0 as Any) : (NSNull() as Any),
      "areEnvelopeEffectsSupported": supportsHaptics,
      "detectedTier": tier
    ]
  }

  func cancel() {
    try? activePlayer?.stop(atTime: CHHapticTimeImmediate)
    activePlayer = nil
  }

  func playPattern(_ pattern: [String: Any]) -> [String: Any] {
    guard let rawSegments = pattern["segments"] as? [[String: Any]], !rawSegments.isEmpty else {
      return ["played": false, "reason": "empty_segments"]
    }
    let sorted = rawSegments.sorted {
      (($0["startMs"] as? NSNumber)?.doubleValue ?? 0.0) < (($1["startMs"] as? NSNumber)?.doubleValue ?? 0.0)
    }

    guard supportsHaptics else {
      let gen = UIImpactFeedbackGenerator(style: .heavy)
      gen.impactOccurred()
      return ["played": true, "mode": "ios_impact_fallback", "scheduledAtMs": Int(Date().timeIntervalSince1970 * 1000)]
    }

    if engine == nil { prepareEngine() }
    guard let eng = engine else {
      return ["played": false, "reason": "engine_unavailable"]
    }

    var events: [CHHapticEvent] = []
    for seg in sorted {
      let startSec = max(0.0, ((seg["startMs"] as? NSNumber)?.doubleValue ?? 0.0) / 1000.0)
      let durSec = max(0.025, ((seg["durationMs"] as? NSNumber)?.doubleValue ?? 70.0) / 1000.0)
      let rawAmp = ((seg["amplitude"] as? NSNumber)?.floatValue ?? 200.0) / 255.0
      let intensityVal = min(max(rawAmp, 0.15), 1.0)
      let prim = (seg["primitive"] as? String)?.uppercased() ?? ""
      let sharpnessVal: Float = {
        switch prim {
        case "CLICK", "TICK": return 0.90
        case "LOW_TICK", "THUD": return 0.25
        case "QUICK_RISE", "SPIN": return 0.65
        default: return durSec <= 0.085 ? 0.82 : 0.38
        }
      }()

      let params = [
        CHHapticEventParameter(parameterID: .hapticIntensity, value: intensityVal),
        CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpnessVal)
      ]
      if durSec <= 0.055 {
        events.append(CHHapticEvent(eventType: .hapticTransient, parameters: params, relativeTime: startSec))
      } else {
        events.append(CHHapticEvent(eventType: .hapticContinuous, parameters: params, relativeTime: startSec, duration: durSec))
      }
    }

    do {
      try eng.start()
      cancel()
      let chPattern = try CHHapticPattern(events: events, parameters: [])
      let player = try eng.makePlayer(with: chPattern)
      self.activePlayer = player
      try player.start(atTime: CHHapticTimeImmediate)
      return [
        "played": true,
        "mode": "ios_core_haptics",
        "scheduledAtMs": Int(Date().timeIntervalSince1970 * 1000)
      ]
    } catch {
      return ["played": false, "reason": error.localizedDescription]
    }
  }

  func runHapticEchoCheck(onComplete: @escaping ([String: Any]) -> Void) {
    let pulse: [String: Any] = [
      "totalMs": 260,
      "segments": [["startMs": 0, "durationMs": 250, "amplitude": 255]]
    ]
    runSelfDecodeBenchmark(pulse) { res in
      let base = (res["baselinePeakMs2"] as? Double) ?? 0.0
      let peak = (res["vibrationPeakMs2"] as? Double) ?? 0.0
      onComplete([
        "supported": (res["supported"] as? Bool) ?? false,
        "detected": peak > (base + 0.12),
        "baselinePeakMs2": base,
        "vibrationPeakMs2": peak,
        "sampleCount": (res["sampleCount"] as? Int) ?? 0
      ])
    }
  }

  func runSelfDecodeBenchmark(_ pattern: [String: Any], onComplete: @escaping ([String: Any]) -> Void) {
    guard motionManager.isAccelerometerAvailable else {
      onComplete(["supported": false, "reason": "accelerometer_unavailable"])
      return
    }
    let expectedTotalMs = min(max(((pattern["totalMs"] as? NSNumber)?.doubleValue ?? 1400.0), 300.0), 4500.0)
    let baselineMs = 280.0
    var samples: [(Double, Double)] = []
    var prev2: (Double, Double, Double)?
    var prev1: (Double, Double, Double)?
    var firstSensorSec: Double?
    var playOffsetMs = baselineMs
    var firstWallSec = CACurrentMediaTime()

    motionManager.accelerometerUpdateInterval = 0.01 // 100 Hz safe on iOS
    motionManager.startAccelerometerUpdates(to: .main) { data, _ in
      guard let d = data else { return }
      let acc = d.acceleration
      if firstSensorSec == nil {
        firstSensorSec = d.timestamp
        firstWallSec = CACurrentMediaTime()
      }
      let x = acc.x * 9.81
      let y = acc.y * 9.81
      let z = acc.z * 9.81
      if let p1 = prev1, let p2 = prev2, let fSec = firstSensorSec {
        let ddx = x - 2.0 * p1.0 + p2.0
        let ddy = y - 2.0 * p1.1 + p2.1
        let ddz = z - 2.0 * p1.2 + p2.2
        let mag = sqrt(ddx * ddx + ddy * ddy + ddz * ddz)
        let tMs = max(0.0, (d.timestamp - fSec) * 1000.0)
        samples.append((tMs, mag))
      }
      prev2 = prev1
      prev1 = (x, y, z)
    }

    DispatchQueue.main.asyncAfter(deadline: .now() + baselineMs / 1000.0) {
      playOffsetMs = min(max((CACurrentMediaTime() - firstWallSec) * 1000.0, 140.0), baselineMs + 160.0)
      _ = self.playPattern(pattern)
    }

    DispatchQueue.main.asyncAfter(deadline: .now() + (baselineMs + expectedTotalMs + 480.0) / 1000.0) {
      self.motionManager.stopAccelerometerUpdates()
      // 18ms sliding-window RMS envelope of 2nd-order Laplacian high-pass signal
      var env: [(Double, Double)] = []
      var winStart = 0
      for i in 0..<samples.count {
        let ti = samples[i].0
        while winStart < i && ti - samples[winStart].0 > 18.0 {
          winStart += 1
        }
        var sumSq = 0.0
        let cnt = max(1, i - winStart + 1)
        for j in winStart...i {
          let v = samples[j].1
          sumSq += v * v
        }
        env.append((ti, sqrt(sumSq / Double(cnt))))
      }

      let baseSorted = env.filter { $0.0 >= 35.0 && $0.0 < playOffsetMs - 30.0 }.map { $0.1 }.sorted()
      let baseMedian = baseSorted.isEmpty ? 0.03 : baseSorted[baseSorted.count / 2]
      let baseP90 = baseSorted.isEmpty ? 0.06 : baseSorted[((baseSorted.count - 1) * 9) / 10]
      let basePeak = baseSorted.last ?? 0.08
      let active = env.filter { $0.0 >= playOffsetMs }
      let overallPeak = active.map { $0.1 }.max() ?? 0.0
      let noiseCeil = max(0.08, baseP90 * 2.3 + 0.06)
      let onThresh = max(baseP90 * 1.65 + 0.03, min(noiseCeil, baseMedian + (overallPeak - baseMedian) * 0.22))
      let offThresh = max(baseP90 * 1.3 + 0.02, onThresh * 0.55)

      var bursts: [(Double, Double, Double)] = []
      if overallPeak > noiseCeil * 1.15 {
        var inBurst = false
        var bStart = 0.0
        var bEnd = 0.0
        var bPeak = 0.0
        for (t, rmsVal) in active {
          let rel = t - playOffsetMs
          if !inBurst {
            if rmsVal >= onThresh {
              inBurst = true
              bStart = rel
              bEnd = rel
              bPeak = rmsVal
            }
          } else {
            if rmsVal >= offThresh {
              bEnd = rel
              if rmsVal > bPeak { bPeak = rmsVal }
            } else if (rel - bEnd) >= 42.0 {
              if bEnd - bStart >= 26.0 {
                bursts.append((max(0.0, bStart), bEnd, bPeak))
              }
              inBurst = false
            }
          }
        }
        if inBurst && (bEnd - bStart >= 26.0) {
          bursts.append((max(0.0, bStart), bEnd, bPeak))
        }
      }

      let measuredSegs: [[String: Any]] = bursts.map { b in
        [
          "startMs": Int(b.0),
          "durationMs": max(30, Int(b.1 - b.0)),
          "peakAccelMs2": (b.2 * 100.0).rounded() / 100.0
        ]
      }
      let snr = baseMedian > 0.001 ? ((overallPeak / baseMedian) * 10.0).rounded() / 10.0 : 0.0
      onComplete([
        "supported": true,
        "sampleCount": samples.count,
        "baselinePeakMs2": (basePeak * 100.0).rounded() / 100.0,
        "vibrationPeakMs2": (overallPeak * 100.0).rounded() / 100.0,
        "snrRatio": snr,
        "measuredSegments": measuredSegs
      ])
    }
  }
}

/// Real iOS Proximity + CoreMotion Acceleration Environment Detector.
final class SparshIosContextStreamHandler: NSObject, FlutterStreamHandler {
  private let motion = CMMotionManager()
  private var sink: FlutterEventSink?
  private var motionEnergy: Double = 0.0
  private var proximityNear: Bool = false

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.sink = events
    UIDevice.current.isProximityMonitoringEnabled = true
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(proximityChanged),
      name: UIDevice.proximityStateDidChangeNotification,
      object: nil
    )
    if motion.isDeviceMotionAvailable {
      motion.deviceMotionUpdateInterval = 0.4
      motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
        guard let self = self, let ua = data?.userAcceleration else { return }
        let mag = sqrt(ua.x * ua.x + ua.y * ua.y + ua.z * ua.z) * 9.81
        self.motionEnergy = self.motionEnergy * 0.65 + mag * 0.35
        self.emit()
      }
    }
    emit()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    UIDevice.current.isProximityMonitoringEnabled = false
    NotificationCenter.default.removeObserver(self)
    motion.stopDeviceMotionUpdates()
    sink = nil
    return nil
  }

  @objc private func proximityChanged() {
    proximityNear = UIDevice.current.proximityState
    emit()
  }

  private func emit() {
    let detectedEnv: String
    let reason: String
    if proximityNear {
      detectedEnv = "pocket"
      reason = "Proximity covered"
    } else if motionEnergy >= 1.15 {
      detectedEnv = "walking"
      reason = String(format: "Moving · %.1f m/s²", motionEnergy)
    } else {
      detectedEnv = "quiet"
      reason = "Still · iPhone sensors"
    }
    sink?([
      "proximityNear": proximityNear,
      "lightLux": 120.0,
      "motionEnergy": motionEnergy,
      "ambientDb": -1.0,
      "detectedEnv": detectedEnv,
      "reason": reason
    ])
  }
}

/// Real iOS Magnetic Compass Stream for Find My Way.
final class SparshIosHeadingStreamHandler: NSObject, FlutterStreamHandler, CLLocationManagerDelegate {
  private let loc = CLLocationManager()
  private var sink: FlutterEventSink?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    loc.delegate = self
    if CLLocationManager.headingAvailable() {
      loc.startUpdatingHeading()
    } else {
      events(["azimuthDeg": NSNull(), "accuracy": 0, "available": false])
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    loc.stopUpdatingHeading()
    sink = nil
    return nil
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
    let deg = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
    sink?([
      "azimuthDeg": deg,
      "accuracy": newHeading.headingAccuracy >= 0 ? 3 : 0,
      "available": true
    ])
  }
}

final class SparshEmptyStreamHandler: NSObject, FlutterStreamHandler {
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? { nil }
  func onCancel(withArguments arguments: Any?) -> FlutterError? { nil }
}
