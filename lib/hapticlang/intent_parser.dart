import 'spec.dart';
import 'urgency_classifier.dart';

class ParsedIntentResult {
  const ParsedIntentResult({
    required this.message,
    required this.urgencyPrediction,
    required this.extractedHints,
  });

  final SemanticMessage message;
  final UrgencyPrediction urgencyPrediction;
  final List<String> extractedHints;
}

/// 100% Offline Natural-Text -> HapticLang Semantic Intent Parser.
/// Combines [OfflineUrgencyClassifier] (Multinomial Naive Bayes) with deterministic
/// slot extraction so a user can type plain English ("Turn left in 15m urgent!")
/// and compile a structured HapticLang v1 message without any cloud LLM.
class OfflineIntentParser {
  OfflineIntentParser(this.urgencyClassifier);

  final OfflineUrgencyClassifier urgencyClassifier;

  ParsedIntentResult parse(String input) {
    final lower = input.toLowerCase();
    final urgPred = urgencyClassifier.predict(input);
    final hints = <String>[];

    // Check explicit urgency keywords to assist Naive Bayes on short navigation commands
    var urgency = urgPred.urgency;
    if (RegExp(r'\b(urgent|asap|emergency|immediately|hurry|alert|otp|fraud)\b')
        .hasMatch(lower)) {
      urgency = Urgency.high;
      hints.add('Urgency: High');
    } else if (RegExp(r'\b(gentle|quiet|low|spam|sale|coupon|promo)\b').hasMatch(lower)) {
      urgency = Urgency.low;
      hints.add('Urgency: Low');
    } else {
      hints.add('Urgency (AI): ${urgency.name}');
    }

    // 1. Navigation intent detection
    Direction? dir;
    if (RegExp(r'\b(left)\b').hasMatch(lower)) dir = Direction.left;
    if (RegExp(r'\b(right)\b').hasMatch(lower)) dir = Direction.right;
    if (RegExp(r'\b(ahead|straight|forward)\b').hasMatch(lower)) dir = Direction.ahead;
    if (RegExp(r'\b(behind|back|turn around|u-turn)\b').hasMatch(lower)) dir = Direction.behind;

    final hasNavCue = dir != null ||
        RegExp(r'\b(meters|metres|walk|navigate|destination|arrived|reached)\b').hasMatch(lower);

    if (hasNavCue) {
      final resolvedDir = dir ?? Direction.ahead;
      final confirm = RegExp(r'\b(arrived|reached|confirm|here)\b').hasMatch(lower);
      var dist = DistanceBand.mid;
      final meterMatch = RegExp(r'(\d+)\s*(m|meter|metre|meters|metres)\b').firstMatch(lower);
      if (meterMatch != null) {
        final meters = int.tryParse(meterMatch.group(1)!) ?? 50;
        dist = meters < 20
            ? DistanceBand.near
            : (meters <= 100 ? DistanceBand.mid : DistanceBand.far);
        hints.add('Distance: ${meters}m (${dist.name})');
      } else if (RegExp(r'\b(near|close|here|arrived)\b').hasMatch(lower)) {
        dist = DistanceBand.near;
        hints.add('Distance: Near');
      } else if (RegExp(r'\b(far|long|away)\b').hasMatch(lower)) {
        dist = DistanceBand.far;
        hints.add('Distance: Far');
      }
      hints.add('Direction: ${resolvedDir.name}');
      if (confirm) hints.add('Confirmed/Arrived');

      return ParsedIntentResult(
        message: NavigationMessage(
          direction: resolvedDir,
          distance: dist,
          urgency: urgency,
          confirm: confirm,
        ),
        urgencyPrediction: urgPred,
        extractedHints: hints,
      );
    }

    // 2. Standalone Confirmation intent
    if (RegExp(r'\b(yes|ok|okay|done|confirmed|success|approved)\b').hasMatch(lower) &&
        !RegExp(r'\b(call|message|whatsapp|sms|meeting|calendar|otp|bank)\b').hasMatch(lower)) {
      hints.add('Type: Positive Confirmation');
      return ParsedIntentResult(
        message: ConfirmationMessage(positive: true, urgency: urgency),
        urgencyPrediction: urgPred,
        extractedHints: hints,
      );
    }
    if (RegExp(r'\b(no|cancel|stop|error|failed|denied|wrong)\b').hasMatch(lower) &&
        !RegExp(r'\b(call|message|whatsapp|sms|meeting|calendar|otp|bank)\b').hasMatch(lower)) {
      hints.add('Type: Negative Confirmation');
      return ParsedIntentResult(
        message: ConfirmationMessage(positive: false, urgency: urgency),
        urgencyPrediction: urgPred,
        extractedHints: hints,
      );
    }

    // 3. Notification intent (default for messages, calls, calendar, alerts)
    var eventType = NotifyEventType.message;
    if (RegExp(r'\b(call|calling|ring|missed call|phone)\b').hasMatch(lower)) {
      eventType = NotifyEventType.call;
    } else if (RegExp(r'\b(calendar|meeting|reminder|standup|class|exam|viva|alarm)\b')
        .hasMatch(lower)) {
      eventType = NotifyEventType.calendar;
    } else if (RegExp(r'\b(alert|otp|bank|upi|fraud|battery|warning|sale|offer|coupon)\b')
        .hasMatch(lower)) {
      eventType = NotifyEventType.alert;
    }

    var sender = SenderTier.known;
    if (RegExp(r'\b(mom|dad|family|sister|brother|wife|husband|vip|boss)\b').hasMatch(lower)) {
      sender = SenderTier.favourite;
    } else if (RegExp(r'\b(sale|offer|coupon|promo|bank|upi|app|update)\b').hasMatch(lower)) {
      sender = SenderTier.other;
    }

    hints.add('Event: ${eventType.name}');
    hints.add('Sender: ${sender.name}');

    return ParsedIntentResult(
      message: NotificationMessage(
        eventType: eventType,
        senderTier: sender,
        urgency: urgency,
      ),
      urgencyPrediction: urgPred,
      extractedHints: hints,
    );
  }
}
