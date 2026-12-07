import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../hapticlang/app_catalog.dart';
import '../hapticlang/compiler.dart';
import '../hapticlang/iconic_touches.dart';
import '../hapticlang/smart_reply.dart';
import '../hapticlang/spec.dart';
import '../hapticlang/tactile_choreographer.dart';
import '../platform/relay_bridge.dart';
import 'providers.dart';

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

/// Closed-loop adaptation result after completing a 3-round blind challenge.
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
  return SparshNeuralCoreNotifier();
});

/// Zero-bloat, zero-internet (<1 ms) Deterministic + Probabilistic Tactile Engine.
/// Replaces heavy multi-ABI LLM binaries with deterministic HapticLang compilation,
/// Multinomial Naive Bayes urgency classification, procedural choreography, and
/// English/Hinglish autopilot rules — keeping the ARM64 APK ~20 MB with zero INTERNET permission.
class SparshNeuralCoreNotifier extends ChangeNotifier {
  final TactileChoreographer _choreographer = const TactileChoreographer();

  bool get isNeuralLoaded => false;
  String get activeCoreTitle => 'HapticLang Deterministic Engine (<1 ms)';
  String get activeCoreShortPill => 'HapticLang · <1 ms';

  Future<ChoreographedTouch> choreographTouch({
    required String prompt,
    required SparshSettings settings,
    required HardwareTier tier,
    required UserProfile profile,
    required EnvironmentContext envContext,
  }) async {
    return _choreographer.composeProcedural(
      prompt: prompt,
      tier: tier,
      envContext: envContext,
      profile: profile,
      strengthScale: settings.strengthScale,
      classifier: settings.buildClassifier(),
    );
  }

  ChoreographedTouch remixTouch(ChoreographedTouch touch, TactileRemixMode mode) =>
      _choreographer.remix(touch, mode);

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

    if (RegExp(r'\b(rider|bike|scooter|scooty|helmet|ride|chala raha|driving)\b')
        .hasMatch(lower)) {
      final turnOff = RegExp(r'\b(off|stop|band|disable)\b').hasMatch(lower) &&
          !RegExp(r'\b(promo|swiggy|zomato|spam)\b.*\bband\b').hasMatch(lower);
      next = next.copyWith(riderModeEnabled: !turnOff);
      steps.add(turnOff ? 'Rider Maps turned OFF' : 'Rider Maps turned ON (turns buzz in pocket)');
    }

    if (RegExp(r'\b(promo|spam|offer|coupon|ad|marketing)\b').hasMatch(lower) &&
        RegExp(r'\b(mute|silence|block|ignore|band|off|roko)\b').hasMatch(lower)) {
      next = next.copyWith(mutePromos: true);
      steps.add('Promo & marketing spam auto-silenced');
    }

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
    String badge = 'Autopilot · Executed (<1 ms)';

    if (!didChange) {
      badge = 'Sparsh Touch AI';
      if (RegExp(r'\b(kaisa|kaise|haal|bhai|bro|yo|hi|hello|hey|namaste|sup|how are you)\b')
          .hasMatch(lower)) {
        steps.add(
          'Mast hu bhai! 🤙 Main aapki live settings control kar sakta hu — bolo jaise "Bike mode ON aur Swiggy band kar", "Mom ko VIP bana de", ya "Create" tab mein jaake koi bhi sensation ("rain & thunder", "bike rev") feel karo!',
        );
      } else if (RegExp(r'\b(who are you|what can you do|kya kar|help|madad|kaam)\b')
          .hasMatch(lower)) {
        steps.add(
          'Main Sparsh HapticLang hu — aap mujhe English ya Hinglish mein rules bol sakte ho (Rider Mode, Quiet Hours, VIP Mom/Dad, Swiggy mute, Noisy Metro boost), ya "Create" tab mein apna custom touch waveform bana sakte ho!',
        );
      } else if (RegExp(r'\b(thank|thanks|shukriya|dhanyavad|nice|mast|awesome|cool)\b')
          .hasMatch(lower)) {
        steps.add('Hamesha ready hu bhai! Tap any preset above whenever you want a quick change.');
      } else {
        steps.add(
          'Ye chat message laga, settings command nahi — custom touch feel karne ke liye "Create" tab use karo, ya command bolo jaise "Bike mode ON + mute Swiggy" ya "Mom ko VIP bana de".',
        );
      }
    }

    final confirmPat = const IconicTouchCompiler().compile(
      touch: didChange ? IconicTouchId.chaChing : IconicTouchId.bubblePop,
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
      engineBadge: badge,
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
        : '$accuracy% Recognized — Auto-Tuned $focusPair';

    final explanation = accuracy == 100
        ? 'You nailed all $total blind touches! Sparsh tightened your personal pace from ${previousProfile.baseUnitMs} ms → ${tuned.baseUnitMs} ms.'
        : 'You got $exact/$total blind touches. Sparsh adjusted your pace (${previousProfile.baseUnitMs} ms → ${tuned.baseUnitMs} ms) and widened contrast on $focusPair — tap Before vs After to feel the difference!';

    return ChallengeTuningResult(
      accuracyPercent: accuracy,
      headline: headline,
      explanation: explanation,
      previousProfile: previousProfile,
      tunedProfile: tuned,
      beforePattern: beforePat,
      afterPattern: afterPat,
      focusPairLabel: focusPair,
      engineBadge: 'Adaptive Profile · Tuned (<1 ms)',
    );
  }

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
        ? '${event.sourceLabel} was auto-silenced as promotional noise (${event.reason}).'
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
    final drafts = const SmartReplyEngine().generateContextReplies(
      message: message,
      sender: sender,
      groupName: groupName ?? '',
    );
    return drafts.length > 1 ? drafts[1] : drafts.first;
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
}
