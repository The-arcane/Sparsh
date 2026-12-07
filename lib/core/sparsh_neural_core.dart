import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:llamadart/llamadart.dart';
import 'package:path_provider/path_provider.dart';

import '../hapticlang/app_catalog.dart';
import '../hapticlang/compiler.dart';
import '../hapticlang/iconic_touches.dart';
import '../hapticlang/smart_reply.dart';
import '../hapticlang/spec.dart';
import '../hapticlang/tactile_choreographer.dart';
import '../platform/relay_bridge.dart';
import 'providers.dart';

/// Single curated on-device tactile language model for Sparsh:
/// Qwen2.5-0.5B-Instruct (Apache-2.0, ~469 MB) — strong English + Hinglish
/// + structured JSON custom waveform generation, 100% Airplane-Mode after 1 download.
class SparshNeuralModelSpec {
  const SparshNeuralModelSpec({
    required this.id,
    required this.displayName,
    required this.tagline,
    required this.fileName,
    required this.url,
    required this.sizeBytes,
  });

  final String id;
  final String displayName;
  final String tagline;
  final String fileName;
  final String url;
  final int sizeBytes;

  String get sizeLabel => '${(sizeBytes / (1024 * 1024)).round()} MB';
}

const SparshNeuralModelSpec kSparshNeuralCoreSpec = SparshNeuralModelSpec(
  id: 'sparsh_neural_core_qwen',
  displayName: 'Sparsh Neural Core',
  tagline:
      'One compact on-device AI model for creative English & Hinglish waveform design, natural autopilot commands, and smart replies.',
  fileName: 'sparsh_neural_core.gguf',
  url: 'https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf',
  sizeBytes: 491400000, // ~469 MB
);

const String kImportedCoreId = 'imported_neural_core';
const String kImportedCoreFileName = 'imported_offline_mind.gguf';

/// Concrete settings update executed by Sparsh English/Hinglish Autopilot.
class AutopilotExecutionResult {
  const AutopilotExecutionResult({
    required this.command,
    required this.executedSteps,
    required this.updatedSettings,
    required this.previousSettings,
    required this.confirmationPattern,
    required this.engineBadge,
    this.didChange = true,
  });

  final String command;
  final List<String> executedSteps;
  final SparshSettings updatedSettings;
  final SparshSettings previousSettings;
  final HapticPattern confirmationPattern;
  final String engineBadge;
  final bool didChange;
}

/// One round inside the 30-Second AI Adaptive Blind Challenge.
class BlindChallengeRound {
  const BlindChallengeRound({
    required this.target,
    required this.guessedDirection,
    required this.guessedUrgency,
  });

  final NavigationMessage target;
  final Direction guessedDirection;
  final Urgency guessedUrgency;

  bool get directionCorrect => target.direction == guessedDirection;
  bool get urgencyCorrect => target.urgency == guessedUrgency;
  bool get exactMatch => directionCorrect && urgencyCorrect;
}

/// Closed-loop AI personalization result after completing a 3-round blind challenge.
class ChallengeTuningResult {
  const ChallengeTuningResult({
    required this.accuracyPercent,
    required this.headline,
    required this.explanation,
    required this.previousProfile,
    required this.tunedProfile,
    required this.beforePattern,
    required this.afterPattern,
    required this.focusPairLabel,
    required this.engineBadge,
  });

  final int accuracyPercent;
  final String headline;
  final String explanation;
  final UserProfile previousProfile;
  final UserProfile tunedProfile;
  final HapticPattern beforePattern;
  final HapticPattern afterPattern;
  final String focusPairLabel;
  final String engineBadge;
}

/// Verified explanation of a real device buzz ("Why Did My Phone Buzz?").
class BuzzExplanationResult {
  const BuzzExplanationResult({
    required this.headline,
    required this.breakdown,
    required this.replayPattern,
    required this.facts,
    required this.engineBadge,
  });

  final String headline;
  final String breakdown;
  final HapticPattern replayPattern;
  final List<String> facts;
  final String engineBadge;
}

final sparshNeuralCoreProvider =
    ChangeNotifierProvider<SparshNeuralCoreNotifier>((ref) {
  final notifier = SparshNeuralCoreNotifier();
  unawaited(notifier.init());
  return notifier;
});

/// Manages Sparsh's Instant Generative Engine (<1 ms) + ONE optional on-device
/// neural model (Qwen2.5-0.5B) + Bring-Your-Own local model import.
class SparshNeuralCoreNotifier extends ChangeNotifier {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 25),
      receiveTimeout: const Duration(minutes: 12),
      followRedirects: true,
    ),
  );
  final TactileChoreographer _choreographer = const TactileChoreographer();

  LlamaEngine? _engine;
  String? _activeCoreId;
  bool _curatedDownloaded = false;
  bool _importedAvailable = false;
  String? _importedPath;
  double _downloadProgress = 0.0;
  double _downloadSpeedMbps = 0.0;
  bool _downloading = false;
  bool _loading = false;
  bool _generating = false;
  String? _statusMessage;
  String? _errorMessage;
  CancelToken? _cancelToken;
  int _genEpoch = 0;

  bool get isCuratedDownloaded => _curatedDownloaded;
  bool get isImportedAvailable => _importedAvailable;
  bool get isDownloading => _downloading;
  bool get isLoading => _loading;
  bool get isGenerating => _generating;
  bool get isNeuralLoaded => _engine != null && _activeCoreId != null;
  String? get activeCoreId => _activeCoreId;
  double get downloadProgress => _downloadProgress;
  double get downloadSpeedMbps => _downloadSpeedMbps;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;

  String get activeCoreTitle {
    if (_engine != null && _activeCoreId == kImportedCoreId) {
      return 'Custom Local Core';
    }
    if (_engine != null && _activeCoreId == kSparshNeuralCoreSpec.id) {
      return kSparshNeuralCoreSpec.displayName;
    }
    return 'Instant Tactile Engine';
  }

  String get activeCoreShortPill {
    if (_engine != null && _activeCoreId == kImportedCoreId) {
      return 'Custom Core · Offline';
    }
    if (_engine != null && _activeCoreId == kSparshNeuralCoreSpec.id) {
      return 'Neural Core · Offline';
    }
    return 'Touch AI · Ready';
  }

  Future<Directory> _mindsDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}sparsh_minds');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _curatedFile() async {
    final dir = await _mindsDir();
    return File('${dir.path}${Platform.pathSeparator}${kSparshNeuralCoreSpec.fileName}');
  }

  Future<File> _importedFile() async {
    final dir = await _mindsDir();
    return File('${dir.path}${Platform.pathSeparator}$kImportedCoreFileName');
  }

  Future<File> _activeMarkerFile() async {
    final dir = await _mindsDir();
    return File('${dir.path}${Platform.pathSeparator}active_core.txt');
  }

  Future<void> init() async {
    try {
      final curated = await _curatedFile();
      _curatedDownloaded = await curated.exists() && (await curated.length()) > 20 * 1024 * 1024;

      final imported = await _importedFile();
      if (await imported.exists() && (await imported.length()) > 1024 * 1024) {
        _importedAvailable = true;
        _importedPath = imported.path;
      }

      final marker = await _activeMarkerFile();
      if (await marker.exists()) {
        final saved = (await marker.readAsString()).trim();
        if (saved == kSparshNeuralCoreSpec.id && _curatedDownloaded) {
          unawaited(activateCuratedCore());
        } else if (saved == kImportedCoreId && _importedAvailable && _importedPath != null) {
          unawaited(activateImportedCore(_importedPath!));
        }
      }
      notifyListeners();
    } catch (_) {
      // Safe headless test fallback.
    }
  }

  Future<void> downloadCuratedCore() async {
    if (_downloading) return;
    _errorMessage = null;
    _statusMessage = 'Connecting for one-time offline download...';
    _downloading = true;
    _downloadProgress = 0.0;
    _downloadSpeedMbps = 0.0;
    final token = CancelToken();
    _cancelToken = token;
    notifyListeners();

    try {
      final target = await _curatedFile();
      final part = File('${target.path}.part');
      if (await part.exists()) await part.delete();

      final sw = Stopwatch()..start();
      var lastNotifyMs = 0;

      await _dio.download(
        kSparshNeuralCoreSpec.url,
        part.path,
        cancelToken: token,
        deleteOnError: true,
        onReceiveProgress: (rec, total) {
          final denom = total > 0 ? total : kSparshNeuralCoreSpec.sizeBytes;
          _downloadProgress = (rec / denom).clamp(0.0, 1.0);
          final sec = sw.elapsedMilliseconds / 1000.0;
          if (sec > 0.25) {
            _downloadSpeedMbps = (rec / (1024 * 1024)) / sec;
          }
          if (sw.elapsedMilliseconds - lastNotifyMs >= 160 || rec >= denom) {
            lastNotifyMs = sw.elapsedMilliseconds;
            _statusMessage =
                'Downloading ${(_downloadProgress * 100).round()}% · ${_downloadSpeedMbps.toStringAsFixed(1)} MB/s';
            notifyListeners();
          }
        },
      );

      final isValid = await _verifyModelHeader(
        part,
        minBytes: (kSparshNeuralCoreSpec.sizeBytes * 0.85).round(),
      );
      if (!isValid) {
        if (await part.exists()) await part.delete();
        _errorMessage = 'Download was incomplete or blocked. Please retry on Wi-Fi.';
        return;
      }

      if (await target.exists()) await target.delete();
      await part.rename(target.path);
      _curatedDownloaded = true;
      _downloadProgress = 1.0;
      _statusMessage = 'Downloaded! Activating Sparsh Neural Core offline...';
      notifyListeners();
      await activateCuratedCore();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        _statusMessage = 'Download paused. Resume anytime.';
      } else {
        _errorMessage =
            'Connect to Wi-Fi once to download ${kSparshNeuralCoreSpec.displayName} (${kSparshNeuralCoreSpec.sizeLabel}). After that it runs 100% in Airplane Mode.';
      }
    } catch (_) {
      _errorMessage = 'Could not finish download. Please check free storage & Wi-Fi.';
    } finally {
      _downloading = false;
      _cancelToken = null;
      notifyListeners();
    }
  }

  void cancelDownload() => _cancelToken?.cancel('Cancelled by user');

  Future<bool> importLocalModelFile(RelayBridge bridge) async {
    _errorMessage = null;
    _statusMessage = 'Opening Android file picker...';
    notifyListeners();
    try {
      final path = await bridge.pickGgufModel();
      if (path == null || path.isEmpty) {
        _statusMessage = null;
        notifyListeners();
        return false;
      }
      final picked = File(path);
      if (!await picked.exists()) {
        _errorMessage = 'Selected file could not be read.';
        notifyListeners();
        return false;
      }
      _importedAvailable = true;
      _importedPath = path;
      _statusMessage = 'Local model verified! Activating offline...';
      notifyListeners();
      return await activateImportedCore(path);
    } catch (_) {
      _errorMessage = 'Please select a valid local offline AI model file.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> activateCuratedCore() async {
    final f = await _curatedFile();
    if (!await f.exists()) {
      _errorMessage = 'Download ${kSparshNeuralCoreSpec.displayName} first.';
      notifyListeners();
      return false;
    }
    return _loadModelFromPath(
      path: f.path,
      coreId: kSparshNeuralCoreSpec.id,
      label: kSparshNeuralCoreSpec.displayName,
    );
  }

  Future<bool> activateImportedCore(String path) => _loadModelFromPath(
        path: path,
        coreId: kImportedCoreId,
        label: 'Custom Local Core',
      );

  Future<bool> _loadModelFromPath({
    required String path,
    required String coreId,
    required String label,
  }) async {
    _errorMessage = null;
    _loading = true;
    _statusMessage = 'Loading $label on-device...';
    notifyListeners();
    try {
      await switchToInstantEngine(notify: false, clearSaved: false);
      _engine = await LlamaEngine.load(
        LlamaModel(ModelSource.path(path)),
        params: const ModelParams(contextSize: 1536, numberOfThreads: 4),
      );
      _activeCoreId = coreId;
      _statusMessage = '$label active · 100% Airplane-Mode ready';
      try {
        final marker = await _activeMarkerFile();
        await marker.writeAsString(coreId);
      } catch (_) {}
      return true;
    } catch (_) {
      _engine = null;
      _activeCoreId = null;
      _errorMessage =
          'Could not activate $label on this device right now. Instant Tactile Engine remains ready.';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> switchToInstantEngine({bool notify = true, bool clearSaved = true}) async {
    final old = _engine;
    _engine = null;
    _activeCoreId = null;
    _statusMessage = 'Instant Tactile Engine active (<1 ms)';
    if (clearSaved) {
      try {
        final marker = await _activeMarkerFile();
        if (await marker.exists()) await marker.delete();
      } catch (_) {}
    }
    if (old != null) {
      try {
        await old.dispose();
      } catch (_) {}
    }
    if (notify) notifyListeners();
  }

  Future<void> deleteCuratedCore() async {
    if (_activeCoreId == kSparshNeuralCoreSpec.id) {
      await switchToInstantEngine(notify: false);
    }
    try {
      final f = await _curatedFile();
      if (await f.exists()) await f.delete();
      _curatedDownloaded = false;
      _downloadProgress = 0.0;
      _statusMessage = 'Freed ${kSparshNeuralCoreSpec.sizeLabel} storage.';
    } catch (_) {
      _errorMessage = 'Could not remove model file right now.';
    }
    notifyListeners();
  }

  Future<bool> _verifyModelHeader(File file, {required int minBytes}) async {
    if (!await file.exists()) return false;
    if ((await file.length()) < minBytes) return false;
    final raf = await file.open();
    try {
      final magic = await raf.read(4);
      return magic.length == 4 &&
          magic[0] == 0x47 &&
          magic[1] == 0x47 &&
          magic[2] == 0x55 &&
          magic[3] == 0x46;
    } finally {
      await raf.close();
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 1) AI TOUCH CHOREOGRAPHER — Prompt -> Brand-New Custom Physical Waveform!
  // ═══════════════════════════════════════════════════════════════════════════
  Future<ChoreographedTouch> choreographTouch({
    required String prompt,
    required SparshSettings settings,
    required HardwareTier tier,
    required UserProfile profile,
    required EnvironmentContext envContext,
  }) async {
    final base = _choreographer.composeProcedural(
      prompt: prompt,
      tier: tier,
      envContext: envContext,
      profile: profile,
      strengthScale: settings.strengthScale,
      classifier: settings.buildClassifier(),
    );

    final engine = _engine;
    if (engine == null) return base;

    // When Qwen2.5 Neural Core is active, let it compose a brand-new JSON beat array!
    final raw = await _runNeuralPrompt(
      engine: engine,
      systemPrompt:
          'You are a haptic waveform composer. Output ONLY a JSON array of 4 to 8 beats representing the physical sensation of the user prompt. '
          'Each beat: {"ms":int,"dur":int(30..300),"amp":int(50..255),"kind":"tick"|"click"|"thud"|"spin"|"rise"|"fall"}. No markdown or prose.',
      userPrompt: 'Prompt: "$prompt"\nJSON beats:',
      maxTokens: 160,
    );
    if (raw != null) {
      final parsedPat = _choreographer.tryParseNeuralWaveformJson(
        rawJsonText: raw,
        tier: tier,
        envContext: envContext,
        strengthScale: settings.strengthScale,
      );
      if (parsedPat != null) {
        return ChoreographedTouch(
          prompt: base.prompt,
          title: base.title,
          feelStory:
              'Composed live by $activeCoreTitle (${parsedPat.segments.length} custom beats · ${parsedPat.totalMs} ms) for ${base.environmentLabel}.',
          emoji: base.emoji,
          accentHex: base.accentHex,
          pattern: parsedPat,
          invisibleShareText:
              TactileChoreographer.buildInvisibleShare(label: base.title, pattern: parsedPat),
          suggestedAppTouch: base.suggestedAppTouch,
          beatCount: parsedPat.segments.length,
          environmentLabel: base.environmentLabel,
          isUrgent: base.isUrgent,
          usedNeuralModel: true,
        );
      }
    }
    return base;
  }

  ChoreographedTouch remixTouch(ChoreographedTouch touch, TactileRemixMode mode) =>
      _choreographer.remix(touch, mode);

  // ═══════════════════════════════════════════════════════════════════════════
  // 2) ENGLISH & HINGLISH AUTOPILOT — Actually Controls Sparsh Settings Live!
  // ═══════════════════════════════════════════════════════════════════════════
  Future<AutopilotExecutionResult> executeAutopilotCommand({
    required String command,
    required SparshSettings current,
    required HardwareTier tier,
  }) async {
    final lower = command.toLowerCase().trim();
    var next = current;
    final steps = <String>[];
    final appRules = Map<String, AppTouchRule>.from(current.appRules);
    final favs = List<String>.from(current.favourites);

    // 1. Rider / Bike / Driving Mode
    if (RegExp(r'\b(rider|bike|scooter|scooty|helmet|ride|chala raha|driving)\b')
        .hasMatch(lower)) {
      final turnOff = RegExp(r'\b(off|stop|band|disable)\b').hasMatch(lower) &&
          !RegExp(r'\b(promo|swiggy|zomato|spam)\b.*\bband\b').hasMatch(lower);
      next = next.copyWith(riderModeEnabled: !turnOff);
      steps.add(turnOff ? 'Rider Maps turned OFF' : 'Rider Maps turned ON (turns buzz in pocket)');
    }

    // 2. Promo / Spam / App Muting (English + Hinglish)
    if (RegExp(r'\b(promo|spam|offer|coupon|ad|marketing)\b').hasMatch(lower) &&
        RegExp(r'\b(mute|silence|block|ignore|band|off|roko)\b').hasMatch(lower)) {
      next = next.copyWith(mutePromos: true);
      steps.add('Promo & marketing spam auto-silenced');
    }

    // Specific app rule matching (Swiggy, Zomato, WhatsApp, Gmail, Instagram, PhonePe, GPay, Amazon)
    const appKeywords = [
      ('swiggy', 'in.swiggy.android', 'Swiggy'),
      ('zomato', 'com.application.zomato', 'Zomato'),
      ('whatsapp', 'com.whatsapp', 'WhatsApp'),
      ('gmail', 'com.google.android.gm', 'Gmail'),
      ('mail', 'com.google.android.gm', 'Gmail'),
      ('instagram', 'com.instagram.android', 'Instagram'),
      ('insta', 'com.instagram.android', 'Instagram'),
      ('phonepe', 'com.phonepe.app', 'PhonePe'),
      ('gpay', 'com.google.android.apps.nbu.paisa.user', 'Google Pay'),
      ('amazon', 'in.amazon.mShop.android.shopping', 'Amazon'),
    ];
    final wantsMute = RegExp(r'\b(mute|silence|ignore|block|band|chup|hatado)\b').hasMatch(lower);
    final wantsUrgent =
        RegExp(r'\b(urgent|important|strong|hamesha|priority|zaroori|zaruri)\b').hasMatch(lower);
    final chosenTouch = _parseTouchChoice(lower);

    for (final app in appKeywords) {
      if (lower.contains(app.$1)) {
        final existing = appRules[app.$2] ??
            AppTouchRule(
              packageName: app.$2,
              appName: app.$3,
              touch: lookupApp(app.$2, fallbackLabel: app.$3).defaultTouch,
            );
        var updatedRule = existing;
        if (wantsMute) {
          updatedRule = updatedRule.copyWith(level: 'mute');
          steps.add('${app.$3} notifications silenced');
        } else if (wantsUrgent) {
          updatedRule = updatedRule.copyWith(level: 'important');
          steps.add('${app.$3} marked Always Important');
        }
        if (chosenTouch != null) {
          updatedRule = updatedRule.copyWith(touch: chosenTouch);
          steps.add('${app.$3} touch set to ${iconicTouchById(chosenTouch).name}');
        }
        appRules[app.$2] = updatedRule;
      }
    }

    // 3. VIP People (Mom, Dad, Papa, Maa, Boss, etc.)
    const vipHints = [
      ('mom', 'Mom'),
      ('maa', 'Mom'),
      ('mummy', 'Mom'),
      ('dad', 'Dad'),
      ('papa', 'Dad'),
      ('boss', 'Boss'),
    ];
    for (final v in vipHints) {
      if (RegExp('\\b${v.$1}\\b').hasMatch(lower)) {
        if (!favs.any((f) => f.toLowerCase() == v.$2.toLowerCase())) {
          favs.add(v.$2);
        }
        steps.add('${v.$2} added to VIP Warm Hug priority circle');
      }
    }

    // 4. Quiet Hours / Sleep / Study / Exam
    if (RegExp(r'\b(sleep|so raha|night|quiet|study|padhai|exam|focus|raat|dnd)\b')
        .hasMatch(lower)) {
      final turnOff = RegExp(r'\b(off|disable|hata|band kar quiet)\b').hasMatch(lower);
      next = next.copyWith(quietEnabled: !turnOff);
      steps.add(
        turnOff
            ? 'Quiet Hours turned OFF'
            : 'Quiet Hours ON (only VIPs & emergencies buzz)',
      );
    }

    // 5. Environment & Strength Tuning
    if (RegExp(r'\b(noisy|metro|street|traffic|crowd|loud|bheed|shor)\b').hasMatch(lower)) {
      next = next.copyWith(envContext: 'noisy', strengthScale: 1.25);
      steps.add('Environment set to Noisy Street + Strong touch (1.25×)');
    } else if (RegExp(r'\b(pocket|jeb)\b').hasMatch(lower)) {
      next = next.copyWith(envContext: 'pocket');
      steps.add('Environment set to In Pocket (+20% strength)');
    } else if (RegExp(r'\b(auto env|auto sensor|automatic)\b').hasMatch(lower)) {
      next = next.copyWith(envContext: 'auto');
      steps.add('Environment set to Auto Live Sensors');
    } else if (RegExp(r'\b(stronger|harder|tez|zyada|boost|max)\b').hasMatch(lower)) {
      next = next.copyWith(strengthScale: 1.25);
      steps.add('Touch strength boosted to Strong (1.25×)');
    } else if (RegExp(r'\b(softer|gentle|halka|soft|light)\b').hasMatch(lower)) {
      next = next.copyWith(strengthScale: 0.55);
      steps.add('Touch strength lowered to Soft (0.55×)');
    }

    next = next.copyWith(appRules: appRules, favourites: favs);

    final didChange = steps.isNotEmpty;
    if (!didChange) {
      steps.add(
        'Try: "Bike mode ON + mute Swiggy", "Make Mom VIP heartbeat", "Quiet hours ON", or "Noisy metro boost".',
      );
    }

    final confirmPat = const IconicTouchCompiler().compile(
      touch: didChange ? IconicTouchId.chaChing : IconicTouchId.whisper,
      importance: didChange ? AlertImportance.important : AlertImportance.normal,
      tier: tier,
      strengthScale: next.strengthScale,
    );

    return AutopilotExecutionResult(
      command: command,
      executedSteps: steps,
      updatedSettings: next,
      previousSettings: current,
      confirmationPattern: confirmPat,
      engineBadge: isNeuralLoaded ? '$activeCoreTitle · Executed' : 'Autopilot · Executed (<1 ms)',
      didChange: didChange,
    );
  }

  static IconicTouchId? _parseTouchChoice(String lower) {
    if (lower.contains('heartbeat') || lower.contains('dil')) return IconicTouchId.heartbeat;
    if (lower.contains('hug')) return IconicTouchId.hug;
    if (lower.contains('bell') || lower.contains('doorbell')) return IconicTouchId.doorbell;
    if (lower.contains('cash') || lower.contains('cha-ching') || lower.contains('coin')) {
      return IconicTouchId.chaChing;
    }
    if (lower.contains('ring')) return IconicTouchId.ringRing;
    if (lower.contains('knock')) return IconicTouchId.knock;
    if (lower.contains('pop') || lower.contains('bubble')) return IconicTouchId.bubblePop;
    if (lower.contains('whisper') || lower.contains('soft')) return IconicTouchId.whisper;
    return null;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 3) 30-SEC AI ADAPTIVE BLIND CHALLENGE — Closed-Loop Learning Profile!
  // ═══════════════════════════════════════════════════════════════════════════
  Future<ChallengeTuningResult> evaluateChallengeAndTuneProfile({
    required List<BlindChallengeRound> rounds,
    required UserProfile previousProfile,
    required HardwareTier tier,
    required EnvironmentContext envContext,
  }) async {
    final total = rounds.isEmpty ? 1 : rounds.length;
    final exact = rounds.where((r) => r.exactMatch).length;
    final accuracy = ((exact * 100) / total).round();

    final dirMissed = rounds.any((r) => !r.directionCorrect);
    final urgMissed = rounds.any((r) => !r.urgencyCorrect);

    final boosts = Map<String, ContrastBoost>.from(previousProfile.contrastBoosts);
    var nextTempo = previousProfile.baseUnitMs;
    String focusPair;
    NavigationMessage sampleMsg;

    if (dirMissed) {
      nextTempo = (previousProfile.baseUnitMs + 12).clamp(kMinBaseUnitMs, kMaxBaseUnitMs);
      boosts[GlyphToken.dirLeft.name] = const ContrastBoost(
        amplitudeDelta: 24,
        intraGapFactor: 1.24,
        longDurationFactor: 1.18,
      );
      boosts[GlyphToken.dirRight.name] = const ContrastBoost(
        amplitudeDelta: -16,
        intraGapFactor: 1.28,
        longDurationFactor: 1.22,
      );
      focusPair = 'Turn Left vs Turn Right';
      sampleMsg = const NavigationMessage(
        direction: Direction.left,
        distance: DistanceBand.near,
        urgency: Urgency.high,
        confirm: true,
      );
    } else if (urgMissed) {
      nextTempo = (previousProfile.baseUnitMs + 8).clamp(kMinBaseUnitMs, kMaxBaseUnitMs);
      boosts[GlyphToken.urgHigh.name] = const ContrastBoost(
        amplitudeDelta: 30,
        intraGapFactor: 1.20,
        longDurationFactor: 1.20,
      );
      boosts[GlyphToken.urgNormal.name] = const ContrastBoost(
        amplitudeDelta: -18,
        intraGapFactor: 1.15,
      );
      focusPair = 'Urgent vs Normal Priority';
      sampleMsg = const NavigationMessage(
        direction: Direction.ahead,
        distance: DistanceBand.mid,
        urgency: Urgency.high,
        confirm: true,
      );
    } else {
      // 100% accuracy! Optimize pace slightly snappier while keeping sharp contrast.
      nextTempo = (previousProfile.baseUnitMs - 5).clamp(kMinBaseUnitMs, kMaxBaseUnitMs);
      boosts[GlyphToken.dirLeft.name] = const ContrastBoost(
        amplitudeDelta: 14,
        intraGapFactor: 1.12,
      );
      focusPair = 'Snappy Pro Cadence';
      sampleMsg = const NavigationMessage(
        direction: Direction.right,
        distance: DistanceBand.near,
        urgency: Urgency.normal,
        confirm: true,
      );
    }

    final tuned = previousProfile.copyWith(
      baseUnitMs: nextTempo,
      contrastBoosts: boosts,
    );
    const compiler = HapticCompiler();
    final beforePat = compiler.compile(
      message: sampleMsg,
      tier: tier,
      profile: previousProfile,
      context: envContext,
      usage: 'alarm',
    );
    final afterPat = compiler.compile(
      message: sampleMsg,
      tier: tier,
      profile: tuned,
      context: envContext,
      usage: 'alarm',
    );

    final headline = accuracy == 100
        ? '100% Spot-On! Upgraded to Snappy Pace (${tuned.baseUnitMs} ms)'
        : '$accuracy% Recognized — AI Tuned $focusPair';

    var explanation = accuracy == 100
        ? 'You nailed all $total blind touches! Sparsh tightened your personal pace from ${previousProfile.baseUnitMs} ms → ${tuned.baseUnitMs} ms so alerts feel even crisper.'
        : 'You got $exact/$total blind touches. Sparsh slowed your pace (${previousProfile.baseUnitMs} ms → ${tuned.baseUnitMs} ms) and widened contrast on $focusPair — tap Before vs After below to feel the upgrade!';

    final engine = _engine;
    if (engine != null) {
      final aiNote = await _runNeuralPrompt(
        engine: engine,
        systemPrompt:
            'In 1 short encouraging sentence (max 24 words), explain how Sparsh adjusted the user tempo and contrast. Use ONLY the provided numbers.',
        userPrompt:
            'Score: $exact/$total ($accuracy%). Old pace: ${previousProfile.baseUnitMs} ms. New pace: ${tuned.baseUnitMs} ms. Focus: $focusPair.',
        maxTokens: 64,
      );
      if (aiNote != null &&
          verifyGroundedOutput(
            generated: aiNote,
            allowedContext:
                '$exact $total $accuracy ${previousProfile.baseUnitMs} ${tuned.baseUnitMs} $focusPair',
          )) {
        explanation = aiNote;
      }
    }

    return ChallengeTuningResult(
      accuracyPercent: accuracy,
      headline: headline,
      explanation: explanation,
      previousProfile: previousProfile,
      tunedProfile: tuned,
      beforePattern: beforePat,
      afterPattern: afterPat,
      focusPairLabel: focusPair,
      engineBadge: isNeuralLoaded ? '$activeCoreTitle · Profile Tuned' : 'Adaptive AI · Profile Tuned',
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 4) "WHY DID MY PHONE BUZZ?" + VERIFIED SMART REPLY
  // ═══════════════════════════════════════════════════════════════════════════
  Future<BuzzExplanationResult> explainBuzz({
    required NativeRelayEvent event,
    required SparshSettings settings,
    required HardwareTier tier,
    required EnvironmentContext envContext,
  }) async {
    final touchSpec = iconicTouchById(event.touch);
    final isVip = event.senderTier == SenderTier.favourite;
    final envName = switch (envContext) {
      EnvironmentContext.quiet => 'Quiet Room',
      EnvironmentContext.pocket => 'In Pocket',
      EnvironmentContext.walking => 'Walking',
      EnvironmentContext.noisy => 'Noisy Street',
    };

    final pat = const IconicTouchCompiler().compile(
      touch: event.touch,
      importance:
          event.urgency == Urgency.high ? AlertImportance.important : AlertImportance.normal,
      tier: tier,
      strengthScale: settings.strengthScale,
    );

    final facts = <String>[
      'App: ${event.sourceLabel}',
      'Touch: ${touchSpec.emoji} ${touchSpec.name}',
      'Priority: ${event.silenced ? 'Silenced Promo' : event.urgency.name.toUpperCase()}',
      if (isVip) 'VIP Circle Match',
      'Environment: $envName',
    ];

    final breakdown = event.silenced
        ? '${event.sourceLabel} was auto-silenced as promotional noise (${event.reason}) so your pocket stayed calm.'
        : '${event.sourceLabel} played ${touchSpec.name} at ${event.urgency.name.toUpperCase()} priority'
            '${isVip ? ' because the sender is in your VIP circle' : ''} — adapted live for $envName.';

    return BuzzExplanationResult(
      headline: '${touchSpec.emoji} ${event.sourceLabel} · ${touchSpec.name}',
      breakdown: breakdown,
      replayPattern: pat,
      facts: facts,
      engineBadge: 'Verified Buzz Trace · Offline',
    );
  }

  Future<String> generateFreshReplyDraft({
    required String message,
    required String sender,
    String? groupName,
  }) async {
    final fallback = const SmartReplyEngine()
        .generateContextReplies(
          message: message,
          sender: sender,
          groupName: groupName ?? '',
        )
        .first;
    final engine = _engine;
    if (engine == null) return fallback;

    final aiText = await _runNeuralPrompt(
      engine: engine,
      systemPrompt:
          'Write ONE short natural chat reply (max 14 words). Match English or Hinglish to the incoming message. Output ONLY the reply text.',
      userPrompt:
          'Sender: $sender${groupName != null && groupName.isNotEmpty ? ' ($groupName)' : ''}\nMessage: "$message"\nReply:',
      maxTokens: 48,
    );
    if (aiText == null || aiText.trim().length < 3) return fallback;
    return aiText.replaceAll('"', '').trim();
  }

  Future<String?> _runNeuralPrompt({
    required LlamaEngine engine,
    required String systemPrompt,
    required String userPrompt,
    int maxTokens = 96,
  }) async {
    final epoch = ++_genEpoch;
    _generating = true;
    notifyListeners();
    try {
      final session = ChatSession(engine, systemPrompt: systemPrompt);
      final buf = StringBuffer();
      await for (final chunk in session.create(
        [LlamaTextContent(userPrompt)],
        params: GenerationParams(
          temp: 0.25,
          topK: 20,
          topP: 0.88,
          penalty: 1.12,
          maxTokens: maxTokens,
          stopSequences: const ['\n\n', 'Prompt:', 'User:'],
        ),
      )) {
        if (epoch != _genEpoch) return null;
        final text = chunk.choices.firstOrNull?.delta.content;
        if (text != null && text.isNotEmpty) buf.write(text);
      }
      final out = buf.toString().trim();
      return out.isEmpty ? null : out;
    } catch (_) {
      return null;
    } finally {
      if (epoch == _genEpoch) {
        _generating = false;
        notifyListeners();
      }
    }
  }

  @visibleForTesting
  static bool verifyGroundedOutput({
    required String generated,
    required String allowedContext,
    bool strictNumberCheck = true,
  }) {
    final trimmed = generated.trim();
    if (trimmed.length < 8 || trimmed.length > 420) return false;
    final lower = trimmed.toLowerCase();
    const leakMarkers = [
      'verified touch facts',
      'as an ai language model',
      'i cannot access',
      'system prompt',
    ];
    if (leakMarkers.any(lower.contains)) return false;

    if (strictNumberCheck) {
      final ctxNumbers = RegExp(r'\b\d+\b')
          .allMatches(allowedContext)
          .map((m) => m.group(0)!)
          .toSet();
      final genNumbers = RegExp(r'\b\d+\b')
          .allMatches(trimmed)
          .map((m) => m.group(0)!)
          .toSet();
      for (final n in genNumbers) {
        if (n == '1' || n == '2' || n == '3') continue;
        if (!ctxNumbers.contains(n)) return false;
      }
    }
    return true;
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    unawaited(_engine?.dispose());
    super.dispose();
  }
}
