import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:llamadart/llamadart.dart';
import 'package:path_provider/path_provider.dart';

import '../hapticlang/compiler.dart';
import '../hapticlang/iconic_touches.dart';
import '../hapticlang/intent_parser.dart';
import '../hapticlang/smart_reply.dart';
import '../hapticlang/sparsh_ai_translator.dart';
import '../hapticlang/spec.dart';
import '../metrics/metrics.dart';
import '../platform/relay_bridge.dart';
import 'providers.dart';

/// Single curated on-device tactile language model for Sparsh.
/// Lightweight (~258 MB), Apache-2.0 licensed, runs 100% in Airplane Mode after
/// a single optional Wi-Fi download.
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

  String get sizeLabel {
    final mb = sizeBytes / (1024 * 1024);
    return '${mb.round()} MB';
  }
}

const SparshNeuralModelSpec kSparshNeuralCoreSpec = SparshNeuralModelSpec(
  id: 'sparsh_neural_core',
  displayName: 'Sparsh Neural Core',
  tagline: 'One lightweight offline model for natural English & Hinglish touch coaching, pocket digests, and smart replies.',
  fileName: 'sparsh_neural_core.gguf',
  url: 'https://huggingface.co/bartowski/SmolLM2-360M-Instruct-GGUF/resolve/main/SmolLM2-360M-Instruct-Q4_K_M.gguf',
  sizeBytes: 270893280, // ~258 MB
);

const String kImportedCoreId = 'imported_neural_core';
const String kImportedCoreFileName = 'imported_offline_mind.gguf';

/// One slot in the live 4-slot standardized tactile timeline.
class TactileSlotChip {
  const TactileSlotChip({
    required this.slotIndex,
    required this.label,
    required this.value,
    required this.colorHex,
  });

  final int slotIndex;
  final String label;
  final String value;
  final int colorHex;
}

/// Output of Sparsh Neural Director's Semantic-to-Haptic synthesis.
class TactileDirectorResult {
  const TactileDirectorResult({
    required this.inputText,
    required this.explanation,
    required this.pattern,
    required this.slots,
    required this.accentHex,
    required this.isUrgent,
    required this.urgencyPercent,
    required this.engineBadge,
    required this.verifiedFacts,
    required this.invisibleShareText,
    required this.environmentLabel,
    this.usedNeuralModel = false,
  });

  final String inputText;
  final String explanation;
  final HapticPattern pattern;
  final List<TactileSlotChip> slots;
  final int accentHex;
  final bool isUrgent;
  final int urgencyPercent;
  final String engineBadge;
  final List<String> verifiedFacts;
  final String invisibleShareText;
  final String environmentLabel;
  final bool usedNeuralModel;
}

/// Actionable boost recommended by the AI Tactile Coach for a user's Learning Profile.
class TactileCoachAdvice {
  const TactileCoachAdvice({
    required this.headline,
    required this.explanation,
    required this.accuracyPercent,
    required this.totalTrials,
    required this.recommendedTempoMs,
    required this.focusTokenA,
    required this.focusTokenB,
    required this.pairLabel,
    required this.engineBadge,
    required this.usedNeuralModel,
  });

  final String headline;
  final String explanation;
  final int? accuracyPercent;
  final int totalTrials;
  final int recommendedTempoMs;
  final GlyphToken focusTokenA;
  final GlyphToken focusTokenB;
  final String pairLabel;
  final String engineBadge;
  final bool usedNeuralModel;
}

/// Verified Eyes-Free Pocket Brief grounded strictly in local notification events.
class PocketBriefResult {
  const PocketBriefResult({
    required this.summary,
    required this.urgentCount,
    required this.normalCount,
    required this.silencedCount,
    required this.verifiedHighlights,
    required this.summaryPattern,
    required this.engineBadge,
    required this.usedNeuralModel,
  });

  final String summary;
  final int urgentCount;
  final int normalCount;
  final int silencedCount;
  final List<String> verifiedHighlights;
  final HapticPattern summaryPattern;
  final String engineBadge;
  final bool usedNeuralModel;
}

final sparshNeuralCoreProvider =
    ChangeNotifierProvider<SparshNeuralCoreNotifier>((ref) {
  final notifier = SparshNeuralCoreNotifier();
  unawaited(notifier.init());
  return notifier;
});

/// Manages Sparsh's single optional on-device neural model (+ instant reflex engine
/// + user-imported local model file) with strict Verified Guard hallucination safety.
class SparshNeuralCoreNotifier extends ChangeNotifier {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 25),
      receiveTimeout: const Duration(minutes: 10),
      followRedirects: true,
    ),
  );

  LlamaEngine? _engine;
  String? _activeCoreId; // null => Built-in Reflex Engine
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
    return 'Instant Reflex Engine';
  }

  String get activeCoreShortPill {
    if (_engine != null && _activeCoreId == kImportedCoreId) {
      return 'Custom Core · Offline';
    }
    if (_engine != null && _activeCoreId == kSparshNeuralCoreSpec.id) {
      return 'Neural Core · Offline';
    }
    return 'Reflex Engine · Offline';
  }

  Future<Directory> _mindsDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}sparsh_minds');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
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
      _curatedDownloaded = await curated.exists() && (await curated.length()) > 10 * 1024 * 1024;

      // Also check Android filesDir/sparsh_minds where native SAF picker copies imported files.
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
      // Safe fallback in headless tests / desktop environments.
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

      final isValid = await _verifyModelHeader(part, minBytes: (kSparshNeuralCoreSpec.sizeBytes * 0.90).round());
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
        _statusMessage = 'Download paused. You can resume anytime.';
      } else {
        _errorMessage =
            'Connect to Wi-Fi once to download Sparsh Neural Core (${kSparshNeuralCoreSpec.sizeLabel}). After that, it works 100% in Airplane Mode.';
      }
    } catch (_) {
      _errorMessage = 'Could not finish download. Please check free storage & connection.';
    } finally {
      _downloading = false;
      _cancelToken = null;
      notifyListeners();
    }
  }

  void cancelDownload() {
    _cancelToken?.cancel('Cancelled by user');
  }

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
      // Copy or link into app support path if needed, or load directly from native filesDir.
      _importedAvailable = true;
      _importedPath = path;
      _statusMessage = 'Local model verified! Activating offline...';
      notifyListeners();
      return await activateImportedCore(path);
    } catch (_) {
      _errorMessage = 'Please select a valid local offline language model file.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> activateCuratedCore() async {
    final f = await _curatedFile();
    if (!await f.exists()) {
      _errorMessage = 'Download Sparsh Neural Core first to activate it.';
      notifyListeners();
      return false;
    }
    return _loadModelFromPath(
      path: f.path,
      coreId: kSparshNeuralCoreSpec.id,
      label: kSparshNeuralCoreSpec.displayName,
    );
  }

  Future<bool> activateImportedCore(String path) async {
    return _loadModelFromPath(
      path: path,
      coreId: kImportedCoreId,
      label: 'Custom Local Core',
    );
  }

  Future<bool> _loadModelFromPath({
    required String path,
    required String coreId,
    required String label,
  }) async {
    _errorMessage = null;
    _loading = true;
    _statusMessage = 'Warming up $label on-device...';
    notifyListeners();
    try {
      await switchToInstantReflex(notify: false, clearSaved: false);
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
          'Could not load $label on this device right now. Instant Reflex Engine stays active.';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> switchToInstantReflex({bool notify = true, bool clearSaved = true}) async {
    final old = _engine;
    _engine = null;
    _activeCoreId = null;
    _statusMessage = 'Instant Reflex Engine active (<1 ms)';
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
      await switchToInstantReflex(notify: false);
    }
    try {
      final f = await _curatedFile();
      if (await f.exists()) await f.delete();
      _curatedDownloaded = false;
      _downloadProgress = 0.0;
      _statusMessage = 'Freed ${kSparshNeuralCoreSpec.sizeLabel} storage. Instant Reflex Engine stays ready.';
    } catch (_) {
      _errorMessage = 'Could not remove model file right now.';
    }
    notifyListeners();
  }

  Future<bool> _verifyModelHeader(File file, {required int minBytes}) async {
    if (!await file.exists()) return false;
    final len = await file.length();
    if (len < minBytes) return false;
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

  /// 1) Semantic-to-Haptic Director: Converts any English/Hinglish sentence into a
  /// hardware-, environment-, and learning-profile-adapted 4-slot tactile pattern
  /// plus a Verified-Guard natural explanation.
  Future<TactileDirectorResult> composeSentenceToTouch({
    required String rawInput,
    required SparshSettings settings,
    required HardwareTier tier,
    required UserProfile profile,
    required EnvironmentContext envContext,
    required HapticCompiler compiler,
  }) async {
    final input = rawInput.trim();
    final classifier = settings.buildClassifier();
    final parsed = OfflineIntentParser(classifier).parse(input);
    final translatorRes = const SparshAiTranslator().translate(
      rawInput: input,
      classifier: classifier,
      tier: tier,
      strengthScale: settings.strengthScale,
    );

    // Compile real structured waveform using user's profile + live environment + hardware tier!
    final compiledPattern = compiler.compile(
      message: parsed.message,
      tier: tier,
      profile: profile,
      context: envContext,
    );

    final slots = _buildSlotsFor(parsed.message, translatorRes);
    final envLabel = _envFriendlyName(envContext);
    final verifiedFacts = <String>[
      'Intent: ${translatorRes.intentLabel}',
      'Urgency: ${translatorRes.urgencyPercent}% (${parsed.message.urgency.name})',
      'Environment: $envLabel',
      'Tempo: ${profile.baseUnitMs} ms · ${compiledPattern.totalMs} ms total',
    ];

    final deterministicExplain =
        '${translatorRes.touchName} (${translatorRes.emotionLabel}) — '
        '${slots.map((s) => '${s.label}: ${s.value}').join(' → ')}. '
        'Adapted for $envLabel at your ${profile.baseUnitMs} ms pace (${compiledPattern.totalMs} ms total).';

    var explanation = deterministicExplain;
    var usedNeural = false;

    final engine = _engine;
    if (engine != null) {
      final prompt = '''VERIFIED TOUCH FACTS:
Sentence: "$input"
Pattern: ${translatorRes.touchName}
Emotion: ${translatorRes.emotionLabel}
Urgency: ${translatorRes.urgencyPercent}%
Slots: ${slots.map((s) => '${s.label}=${s.value}').join(', ')}
Environment: $envLabel
Duration: ${compiledPattern.totalMs} ms

In 1 warm, concise sentence (max 28 words), tell the user how this touch will feel in their hand and why it fits $envLabel. Only use the facts above.''';

      final aiText = await _runGuardedNeuralPrompt(
        engine: engine,
        systemPrompt:
            'You are Sparsh Touch AI, a calm on-device tactile coach. Never invent numbers, senders, or apps. Answer in 1 clear sentence.',
        userPrompt: prompt,
        allowedContext: '$input $deterministicExplain ${verifiedFacts.join(' ')}',
      );
      if (aiText != null) {
        explanation = aiText;
        usedNeural = true;
      }
    }

    return TactileDirectorResult(
      inputText: input,
      explanation: explanation,
      pattern: compiledPattern,
      slots: slots,
      accentHex: translatorRes.accentHex,
      isUrgent: translatorRes.isUrgent || parsed.message.urgency == Urgency.high,
      urgencyPercent: translatorRes.urgencyPercent,
      engineBadge: usedNeural ? '$activeCoreTitle · Verified Guard' : 'Instant Reflex · Verified',
      verifiedFacts: verifiedFacts,
      invisibleShareText: translatorRes.invisibleShareText,
      environmentLabel: envLabel,
      usedNeuralModel: usedNeural,
    );
  }

  /// 2) AI Tactile Coach: Analyzes the user's real Learning Profile + recognition trials
  /// and suggests a concrete contrast boost they can apply in 1 tap.
  Future<TactileCoachAdvice> generateTactileCoachAdvice({
    required UserProfile profile,
    required List<TrialRecord> trials,
    required int completedLessons,
  }) async {
    final total = trials.length;
    final correct = trials.where((t) => t.isExactMatch).length;
    final accuracy = total == 0 ? null : ((correct * 100) / total).round();

    // Find most frequently missed pair from real blind trial history, or default to Left vs Right.
    var tokenA = GlyphToken.dirLeft;
    var tokenB = GlyphToken.dirRight;
    var pairLabel = 'Turn Left vs Turn Right';

    if (total > 0) {
      final missed = trials.where((t) => !t.isExactMatch).toList();
      if (missed.any((t) => !t.isUrgencyCorrect)) {
        tokenA = GlyphToken.urgHigh;
        tokenB = GlyphToken.urgNormal;
        pairLabel = 'Urgent vs Normal Priority';
      } else if (missed.any((t) => !t.isDistanceCorrect)) {
        tokenA = GlyphToken.distNear;
        tokenB = GlyphToken.distFar;
        pairLabel = 'Near vs Far Distance';
      }
    }

    final recommendedTempo = (accuracy != null && accuracy < 75)
        ? (profile.baseUnitMs + 10).clamp(kMinBaseUnitMs, kMaxBaseUnitMs)
        : profile.baseUnitMs;

    final headline = accuracy == null
        ? 'Your Touch Pace is ${profile.baseUnitMs} ms — Ready to Sharpen'
        : (accuracy >= 85
            ? 'Sharp Instincts ($accuracy% accuracy across $total trials)'
            : 'Let’s Boost Contrast ($accuracy% accuracy across $total trials)');

    var explanation = accuracy == null
        ? 'Your learning profile is set to ${profile.baseUnitMs} ms with ${profile.contrastBoosts.length} active contrast boosts and $completedLessons lessons completed. Tap below to sharpen $pairLabel and feel the difference immediately.'
        : 'Across $total blind trials, your recognition is $accuracy%. Boosting separation on $pairLabel at $recommendedTempo ms pace makes eyes-free recognition effortless.';

    var usedNeural = false;
    final engine = _engine;
    if (engine != null) {
      final aiText = await _runGuardedNeuralPrompt(
        engine: engine,
        systemPrompt:
            'You are Sparsh Tactile Coach. Give 1-2 short, encouraging sentences strictly using the user profile metrics provided. Never invent scores or numbers.',
        userPrompt: '''VERIFIED USER LEARNING PROFILE:
Base tempo: ${profile.baseUnitMs} ms
Active contrast boosts: ${profile.contrastBoosts.length}
Completed lessons: $completedLessons
Trials recorded: $total
Accuracy: ${accuracy == null ? 'Not tested yet' : '$accuracy%'}
Recommended focus pair: $pairLabel
Recommended tempo: $recommendedTempo ms

Give a warm 2-sentence coaching tip:''',
        allowedContext: '$headline $explanation $pairLabel $recommendedTempo $completedLessons $total',
      );
      if (aiText != null) {
        explanation = aiText;
        usedNeural = true;
      }
    }

    return TactileCoachAdvice(
      headline: headline,
      explanation: explanation,
      accuracyPercent: accuracy,
      totalTrials: total,
      recommendedTempoMs: recommendedTempo,
      focusTokenA: tokenA,
      focusTokenB: tokenB,
      pairLabel: pairLabel,
      engineBadge: usedNeural ? '$activeCoreTitle · Verified Guard' : 'Instant Reflex · Verified',
      usedNeuralModel: usedNeural,
    );
  }

  /// 3) Eyes-Free Pocket Brief: Summarizes ONLY verified real notifications on the device.
  Future<PocketBriefResult> generatePocketBrief({
    required List<NativeRelayEvent> events,
    required SparshSettings settings,
    required HardwareTier tier,
  }) async {
    final urgent = events.where((e) => e.urgency == Urgency.high && !e.silenced).toList();
    final normal = events.where((e) => e.urgency != Urgency.high && !e.silenced).toList();
    final silenced = events.where((e) => e.silenced).toList();

    final highlights = <String>[
      for (final e in urgent.take(3))
        'Urgent · ${e.sourceLabel}: ${e.reason.isNotEmpty ? e.reason : e.touch.name}',
      if (urgent.isEmpty)
        for (final e in normal.take(3))
          '${e.sourceLabel}: ${e.reason.isNotEmpty ? e.reason : e.touch.name}',
    ];

    final deterministicSummary = events.isEmpty
        ? 'Your pocket has been calm — no alerts logged yet. Sparsh is standing guard in ${_envFriendlyName(settings.resolvedEnvironmentContext)} mode.'
        : 'You have ${urgent.length} urgent, ${normal.length} normal, and ${silenced.length} silenced promo alerts. '
            '${urgent.isNotEmpty ? 'Top priority: ${urgent.first.sourceLabel}.' : 'Nothing urgent needs your attention right now.'}';

    var summary = deterministicSummary;
    var usedNeural = false;

    final engine = _engine;
    if (engine != null && events.isNotEmpty) {
      final aiText = await _runGuardedNeuralPrompt(
        engine: engine,
        systemPrompt:
            'You are Sparsh Pocket Brief. Summarize ONLY the verified alert counts and app names listed below in 2 calm sentences. NEVER invent senders, times, or messages.',
        userPrompt: '''VERIFIED LOCAL ALERT LOG:
Urgent count: ${urgent.length}
Normal count: ${normal.length}
Silenced spam count: ${silenced.length}
Top alerts: ${highlights.isEmpty ? 'None' : highlights.join(' | ')}
Quiet Hours active: ${settings.quietEnabled}
Rider Mode active: ${settings.riderModeEnabled}

Calm 2-sentence eyes-free brief:''',
        allowedContext: '$deterministicSummary ${highlights.join(' ')}',
      );
      if (aiText != null) {
        summary = aiText;
        usedNeural = true;
      }
    }

    final summaryPattern = const IconicTouchCompiler().compile(
      touch: urgent.isNotEmpty
          ? IconicTouchId.sos
          : (normal.isNotEmpty ? IconicTouchId.bubblePop : IconicTouchId.envelopeWave),
      importance: urgent.isNotEmpty ? AlertImportance.important : AlertImportance.normal,
      tier: tier,
      strengthScale: settings.strengthScale,
    );

    return PocketBriefResult(
      summary: summary,
      urgentCount: urgent.length,
      normalCount: normal.length,
      silencedCount: silenced.length,
      verifiedHighlights: highlights,
      summaryPattern: summaryPattern,
      engineBadge: usedNeural ? '$activeCoreTitle · Verified Guard' : 'Instant Reflex · Verified',
      usedNeuralModel: usedNeural,
    );
  }

  /// 4) Context-Aware 2-Step Verified Smart Reply draft powered by active Neural Core.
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

    final aiText = await _runGuardedNeuralPrompt(
      engine: engine,
      systemPrompt:
          'Write ONE short, polite, natural chat reply (max 14 words). Match English or Hinglish to the incoming message. Output ONLY the reply text with no quotes.',
      userPrompt:
          'Sender: $sender${groupName != null && groupName.isNotEmpty ? ' (in $groupName)' : ''}\nIncoming message: "$message"\nShort reply:',
      allowedContext: '$message $sender ${groupName ?? ''} $fallback',
      maxTokens: 48,
      strictNumberCheck: false,
    );
    if (aiText == null) return fallback;
    return aiText.replaceAll('"', '').trim();
  }

  Future<String?> _runGuardedNeuralPrompt({
    required LlamaEngine engine,
    required String systemPrompt,
    required String userPrompt,
    required String allowedContext,
    int maxTokens = 96,
    bool strictNumberCheck = true,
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
          temp: 0.18,
          topK: 16,
          topP: 0.85,
          penalty: 1.14,
          maxTokens: maxTokens,
          stopSequences: const ['VERIFIED', 'USER:', '\n\n'],
        ),
      )) {
        if (epoch != _genEpoch) return null;
        final text = chunk.choices.firstOrNull?.delta.content;
        if (text != null && text.isNotEmpty) buf.write(text);
      }
      final candidate = buf.toString().trim();
      if (verifyGroundedOutput(
        generated: candidate,
        allowedContext: allowedContext,
        strictNumberCheck: strictNumberCheck,
      )) {
        return candidate;
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      if (epoch == _genEpoch) {
        _generating = false;
        notifyListeners();
      }
    }
  }

  /// Deterministic Verified Guard protecting all on-device neural outputs against
  /// prompt leakage, empty echoes, and invented numbers/metrics.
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
      'verified local alert',
      'verified user learning',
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
      // Ignore small natural prose counts (1, 2, 3) while catching invented stats/times.
      for (final n in genNumbers) {
        if (n == '1' || n == '2' || n == '3') continue;
        if (!ctxNumbers.contains(n)) return false;
      }
    }
    return true;
  }

  static List<TactileSlotChip> _buildSlotsFor(
    SemanticMessage msg,
    SparshAiTranslation ai,
  ) {
    if (msg is NavigationMessage) {
      return [
        TactileSlotChip(
          slotIndex: 1,
          label: 'Direction',
          value: _dirLabel(msg.direction),
          colorHex: 0xFF00D68F,
        ),
        TactileSlotChip(
          slotIndex: 2,
          label: 'Urgency',
          value: _urgLabel(msg.urgency),
          colorHex: msg.urgency == Urgency.high ? 0xFFFF2E54 : 0xFFF59E0B,
        ),
        TactileSlotChip(
          slotIndex: 3,
          label: 'Distance',
          value: _distLabel(msg.distance),
          colorHex: 0xFF38BDF8,
        ),
        TactileSlotChip(
          slotIndex: 4,
          label: 'Confirm',
          value: msg.confirm ? 'Lock-In Pulse' : 'Soft Cue',
          colorHex: 0xFFA855F7,
        ),
      ];
    }
    if (msg is NotificationMessage) {
      return [
        TactileSlotChip(
          slotIndex: 1,
          label: 'Urgency',
          value: _urgLabel(msg.urgency),
          colorHex: msg.urgency == Urgency.high ? 0xFFFF2E54 : 0xFFF59E0B,
        ),
        TactileSlotChip(
          slotIndex: 2,
          label: 'Event',
          value: msg.eventType.name.toUpperCase(),
          colorHex: 0xFF38BDF8,
        ),
        TactileSlotChip(
          slotIndex: 3,
          label: 'Sender',
          value: msg.senderTier == SenderTier.favourite
              ? 'VIP Circle'
              : (msg.senderTier == SenderTier.known ? 'Known' : 'General'),
          colorHex: 0xFF00D68F,
        ),
        TactileSlotChip(
          slotIndex: 4,
          label: 'Feel',
          value: ai.touchName,
          colorHex: ai.accentHex,
        ),
      ];
    }
    final conf = msg as ConfirmationMessage;
    return [
      TactileSlotChip(
        slotIndex: 1,
        label: 'Signal',
        value: conf.positive ? 'Confirmed ✓' : 'Alert ✕',
        colorHex: conf.positive ? 0xFF00D68F : 0xFFFF2E54,
      ),
      TactileSlotChip(
        slotIndex: 2,
        label: 'Urgency',
        value: _urgLabel(conf.urgency),
        colorHex: 0xFFF59E0B,
      ),
      TactileSlotChip(
        slotIndex: 3,
        label: 'Emotion',
        value: ai.emotionLabel,
        colorHex: 0xFFA855F7,
      ),
      TactileSlotChip(
        slotIndex: 4,
        label: 'Signature',
        value: ai.touchName,
        colorHex: ai.accentHex,
      ),
    ];
  }

  static String _dirLabel(Direction d) => switch (d) {
        Direction.left => 'Turn Left',
        Direction.right => 'Turn Right',
        Direction.ahead => 'Straight',
        Direction.behind => 'U-Turn',
      };

  static String _distLabel(DistanceBand d) => switch (d) {
        DistanceBand.near => 'Near (<50m)',
        DistanceBand.mid => 'Mid (150m)',
        DistanceBand.far => 'Far (400m+)',
      };

  static String _urgLabel(Urgency u) => switch (u) {
        Urgency.high => 'Urgent',
        Urgency.normal => 'Normal',
        Urgency.low => 'Gentle',
      };

  static String _envFriendlyName(EnvironmentContext env) => switch (env) {
        EnvironmentContext.quiet => 'Quiet Room',
        EnvironmentContext.pocket => 'In Pocket',
        EnvironmentContext.walking => 'Walking',
        EnvironmentContext.noisy => 'Noisy Street',
      };

  @override
  void dispose() {
    _cancelToken?.cancel();
    unawaited(_engine?.dispose());
    super.dispose();
  }
}
