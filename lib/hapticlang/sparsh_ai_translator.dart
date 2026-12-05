import 'feeling_codec.dart';
import 'iconic_touches.dart';
import 'intent_parser.dart';
import 'maps_nav_parser.dart';
import 'spec.dart';
import 'urgency_classifier.dart';

/// Result of Sparsh's on-device Semantic AI Translator:
/// turns any English or Hinglish sentence into structured intent, emotion,
/// urgency confidence, smart replies, and a sculpted HapticLang waveform.
class SparshAiTranslation {
  const SparshAiTranslation({
    required this.inputText,
    required this.intentLabel,
    required this.emotionLabel,
    required this.urgencyPercent,
    required this.summaryLine,
    required this.touchName,
    required this.accentHex,
    required this.pattern,
    required this.suggestedReplies,
    required this.invisibleShareText,
    required this.isUrgent,
  });

  final String inputText;
  final String intentLabel;
  final String emotionLabel;
  final int urgencyPercent;
  final String summaryLine;
  final String touchName;
  final int accentHex;
  final HapticPattern pattern;
  final List<String> suggestedReplies;
  final String invisibleShareText;
  final bool isUrgent;
}

/// 100% On-Device Semantic AI Translator (English + Hinglish -> HapticLang Touch).
/// Combines:
///  1. Directional Navigation parser (Google Maps / street directions)
///  2. Multinomial Naive Bayes Urgency Classifier (probabilistic urgency score)
///  3. English + Hinglish Emotion & Context Semantic Engine
///  4. Dynamic HapticLang Waveform Synthesizer + Invisible Zero-Width Encoder
class SparshAiTranslator {
  const SparshAiTranslator();

  static const List<String> demoPrompts = [
    'Turn left in 50m, heavy traffic',
    'Mom calling — pick up urgent!',
    'Bhai jaldi gate pe aa',
    '₹2,450 received on PhonePe',
    'Miss you, sending a warm hug',
    'Fire alarm! Leave building now',
  ];

  static String _buildInvisibleShare({
    required String label,
    required HapticPattern pattern,
    String senderName = '',
  }) {
    final pulses = <FeelingPulse>[];
    var prevEnd = 0;
    for (final s in pattern.segments.take(8)) {
      final gap = (s.startMs - prevEnd).clamp(0, 385);
      final strength = s.amplitude >= 200 ? 3 : (s.amplitude >= 120 ? 2 : 1);
      pulses.add(FeelingPulse(gapBeforeMs: gap, durationMs: s.durationMs, strength: strength));
      prevEnd = s.endMs;
    }
    return const FeelingCodec().buildShareText(
      senderName: senderName,
      label: label,
      pulses: pulses,
    );
  }

  SparshAiTranslation translate({
    required String rawInput,
    required OfflineUrgencyClassifier classifier,
    required HardwareTier tier,
    double strengthScale = 1.0,
    String senderName = '',
  }) {
    final text = rawInput.trim();
    final lower = text.toLowerCase();
    const iconicCompiler = IconicTouchCompiler();
    const mapsParser = MapsNavParser();

    // 1. Probabilistic urgency score from on-device Naive Bayes classifier
    final nb = classifier.predict(text);
    var urgencyPct = (nb.confidence * 100).round().clamp(18, 99);
    if (nb.urgency == Urgency.low) {
      urgencyPct = (100 - urgencyPct).clamp(12, 38);
    } else if (nb.urgency == Urgency.normal) {
      urgencyPct = urgencyPct.clamp(42, 72);
    } else {
      urgencyPct = urgencyPct.clamp(78, 99);
    }

    // 2. Check Emergency / Danger (English + Hinglish)
    final isEmergency = RegExp(
      r'\b(fire|alarm|sos|help|emergency|danger|accident|hospital|ambulance|bachao|aag|jaldi niklo)\b',
    ).hasMatch(lower);
    if (isEmergency) {
      final pat = iconicCompiler.compile(
        touch: IconicTouchId.sos,
        importance: AlertImportance.important,
        tier: tier,
        strengthScale: (strengthScale * 1.15).clamp(0.6, 1.35),
      );
      return SparshAiTranslation(
        inputText: text,
        intentLabel: 'Emergency Alert',
        emotionLabel: 'Critical',
        urgencyPercent: 99,
        summaryLine: 'High-priority SOS pulse composed for immediate eyes-free reaction.',
        touchName: 'SOS Emergency Pulse',
        accentHex: 0xFFFF2E54,
        pattern: pat,
        suggestedReplies: const ['Calling emergency now', 'I am safe', 'Need help!'],
        invisibleShareText: _buildInvisibleShare(
          label: text,
          pattern: pat,
          senderName: senderName,
        ),
        isUrgent: true,
      );
    }

    // 3. Check Navigation / Turns (English + Hinglish)
    final parsedTurn = mapsParser.parse(text);
    final hasHinglishTurn =
        RegExp(r'\b(baaye|daaye|seedha|mud|turn|left|right|u-?turn|meters|meter|50m|100m)\b')
            .hasMatch(lower);
    if (parsedTurn != null || hasHinglishTurn) {
      final cue = parsedTurn?.cue ??
          (lower.contains('right') || lower.contains('daaye')
              ? RiderTurnCue.right
              : (lower.contains('u-turn') || lower.contains('uturn')
                  ? RiderTurnCue.uTurn
                  : RiderTurnCue.left));
      final pat = mapsParser.compileTurn(cue, tier: tier);
      final dirLabel = switch (cue) {
        RiderTurnCue.left => 'Navigation · Turn Left',
        RiderTurnCue.right => 'Navigation · Turn Right',
        RiderTurnCue.uTurn => 'Navigation · U-Turn',
        RiderTurnCue.arrived => 'Navigation · Arrived',
        RiderTurnCue.straight => 'Navigation · Keep Straight',
      };
      return SparshAiTranslation(
        inputText: text,
        intentLabel: dirLabel,
        emotionLabel: 'Focused',
        urgencyPercent: urgencyPct.clamp(74, 94),
        summaryLine: 'Directional pocket pulse synthesized so you keep eyes on the road.',
        touchName: pat.humanDescription,
        accentHex: 0xFF00D68F,
        pattern: pat,
        suggestedReplies: const ['On my way 🚶', 'Reached!', '5 mins away'],
        invisibleShareText: _buildInvisibleShare(
          label: text,
          pattern: pat,
          senderName: senderName,
        ),
        isUrgent: true,
      );
    }

    // 4. Check Payment / UPI / OTP
    final isMoney = RegExp(
      r'(₹|rs\.?\s*\d|inr|upi|phonepe|gpay|paytm|credited|debited|received|paid|otp|bank)',
    ).hasMatch(lower);
    if (isMoney) {
      final isOtp = lower.contains('otp');
      final pat = iconicCompiler.compile(
        touch: isOtp ? IconicTouchId.knock : IconicTouchId.chaChing,
        importance: isOtp ? AlertImportance.important : AlertImportance.normal,
        tier: tier,
        strengthScale: strengthScale,
      );
      return SparshAiTranslation(
        inputText: text,
        intentLabel: isOtp ? 'Security OTP' : 'UPI Payment',
        emotionLabel: isOtp ? 'Alert' : 'Celebratory',
        urgencyPercent: isOtp ? 92 : 76,
        summaryLine: isOtp
            ? 'Crisp double-knock alerts you to a time-sensitive verification code.'
            : 'Rising Cha-Ching cadence confirms payment without pulling out your phone.',
        touchName: isOtp ? 'Crisp Knock' : 'Payment Cha-Ching',
        accentHex: 0xFFF59E0B,
        pattern: pat,
        suggestedReplies: const ['Received, thanks! 👍', 'Checking now'],
        invisibleShareText: _buildInvisibleShare(
          label: text,
          pattern: pat,
          senderName: senderName,
        ),
        isUrgent: isOtp,
      );
    }

    // 5. Check Warm / Emotional / Love / Apology (English + Hinglish)
    final isWarm = RegExp(
      r'\b(love|miss you|hug|sorry|proud|thank|thanks|congrats|happy|care|pyaar|yaad|maaf|shukriya|❤️|🤗)\b',
    ).hasMatch(lower);
    if (isWarm) {
      final pat = iconicCompiler.compile(
        touch: IconicTouchId.hug,
        importance: AlertImportance.normal,
        tier: tier,
        strengthScale: strengthScale,
      );
      return SparshAiTranslation(
        inputText: text,
        intentLabel: 'Personal Feeling',
        emotionLabel: 'Warm & Caring',
        urgencyPercent: 64,
        summaryLine: 'Soft rising-and-falling Warm Hug envelope crafted for emotional closeness.',
        touchName: 'Warm Hug',
        accentHex: 0xFFFF4D6D,
        pattern: pat,
        suggestedReplies: const ['Sending a hug back 🤗', 'Miss you too!', 'Thank you ❤️'],
        invisibleShareText: _buildInvisibleShare(
          label: text,
          pattern: pat,
          senderName: senderName,
        ),
        isUrgent: false,
      );
    }

    // 6. Check VIP Call / Urgent Hinglish ("jaldi", "mom", "dad", "bhai", "gate pe")
    final isVipUrgent = RegExp(
      r'\b(mom|dad|maa|papa|urgent|asap|call|calling|pick up|jaldi|gate|waiting|khada|aaja|aa ja|turant)\b',
    ).hasMatch(lower);
    if (isVipUrgent || nb.urgency == Urgency.high) {
      final isCall = lower.contains('call') || lower.contains('pick up');
      final pat = iconicCompiler.compile(
        touch: isCall ? IconicTouchId.ringRing : IconicTouchId.heartbeat,
        importance: AlertImportance.important,
        tier: tier,
        strengthScale: strengthScale,
      );
      return SparshAiTranslation(
        inputText: text,
        intentLabel: isCall ? 'VIP Call' : 'Urgent Ping',
        emotionLabel: 'Urgent',
        urgencyPercent: urgencyPct.clamp(84, 97),
        summaryLine: isCall
            ? 'Distinct Ring-Ring vibration cuts through pocket noise for an urgent call.'
            : 'Firm double-heartbeat rhythm signals someone important needs you right now.',
        touchName: isCall ? 'Classic Ring-Ring' : 'Urgent Heartbeat',
        accentHex: 0xFFFF5A1F,
        pattern: pat,
        suggestedReplies: const ['Coming right now! 🏃', 'Calling you back', '2 mins!'],
        invisibleShareText: _buildInvisibleShare(
          label: text,
          pattern: pat,
          senderName: senderName,
        ),
        isUrgent: true,
      );
    }

    // 7. General OfflineIntentParser fallback -> Expressive Envelope Wave
    final parsed = OfflineIntentParser(classifier).parse(text);
    final isLow = nb.urgency == Urgency.low || parsed.message.urgency == Urgency.low;
    final pat = iconicCompiler.compile(
      touch: isLow ? IconicTouchId.whisper : IconicTouchId.envelopeWave,
      importance: AlertImportance.normal,
      tier: tier,
      strengthScale: isLow ? (strengthScale * 0.65).clamp(0.45, 1.0) : strengthScale,
    );
    return SparshAiTranslation(
      inputText: text,
      intentLabel: isLow ? 'Low-Priority Promo' : 'Everyday Message',
      emotionLabel: isLow ? 'Quiet' : 'Calm',
      urgencyPercent: urgencyPct,
      summaryLine: isLow
          ? 'Soft whisper-only touch — Sparsh automatically quiets promotional clutter.'
          : 'Smooth Envelope Wave composed for clean eyes-free awareness.',
      touchName: isLow ? 'Soft Whisper' : 'Envelope Wave',
      accentHex: isLow ? 0xFF38BDF8 : 0xFF8B5CF6,
      pattern: pat,
      suggestedReplies: const ['OK 👍', 'Got it', 'Will check soon'],
      invisibleShareText: _buildInvisibleShare(
        label: text,
        pattern: pat,
        senderName: senderName,
      ),
      isUrgent: false,
    );
  }
}
