import 'app_catalog.dart';
import 'iconic_touches.dart';
import 'intent_parser.dart';
import 'urgency_classifier.dart';

enum TellActionType {
  setAppLevel,
  setAppTouch,
  addVip,
  setQuietHours,
  previewTouch,
  previewMessage,
}

class TellRuleResult {
  const TellRuleResult({
    required this.type,
    required this.replyMessage,
    this.appProfile,
    this.level,
    this.touch,
    this.vipName,
    this.quietStartHour,
    this.quietEndHour,
    this.parsedIntent,
  });

  final TellActionType type;
  final String replyMessage;
  final AppProfile? appProfile;
  final String? level; // important | normal | mute
  final IconicTouchId? touch;
  final String? vipName;
  final int? quietStartHour;
  final int? quietEndHour;
  final ParsedIntentResult? parsedIntent;
}

/// Offline natural-sentence command & rule parser for the "Tell Sparsh…" bar.
/// Turns everyday requests ("Ignore Swiggy offers", "Make Gmail feel like a heartbeat",
/// "Buzz strongly when Mom messages", "Quiet from 11pm to 7am") into instant on-device rules.
class TellRuleParser {
  TellRuleParser([OfflineUrgencyClassifier? classifier])
      : _classifier = classifier ?? OfflineUrgencyClassifier();

  final OfflineUrgencyClassifier _classifier;

  TellRuleResult parse(String input) {
    final text = input.trim();
    final lower = text.toLowerCase();

    // 1. Quiet hours: "quiet from 11pm to 7am" / "sleep 23 to 7"
    if (RegExp(r'\b(quiet|sleep|night|dnd|do not disturb)\b').hasMatch(lower)) {
      final matches = RegExp(r'(\d{1,2})\s*(am|pm)?').allMatches(lower).toList();
      if (matches.length >= 2) {
        final start = _to24Hour(int.parse(matches[0].group(1)!), matches[0].group(2));
        final end = _to24Hour(int.parse(matches[1].group(1)!), matches[1].group(2));
        return TellRuleResult(
          type: TellActionType.setQuietHours,
          quietStartHour: start,
          quietEndHour: end,
          replyMessage:
              'Quiet hours set: ${_fmtHour(start)} to ${_fmtHour(end)}. Only important alerts will buzz.',
        );
      }
      return const TellRuleResult(
        type: TellActionType.setQuietHours,
        quietStartHour: 23,
        quietEndHour: 7,
        replyMessage: 'Quiet hours turned on (11 PM to 7 AM). Only important alerts will buzz.',
      );
    }

    // 2. Preview a touch: "what does a call feel like?" / "feel doorbell"
    final mentionedTouch = _findTouchMentioned(lower);
    if (mentionedTouch != null &&
        RegExp(r'\b(what does|feel like|show me|play|try|preview)\b').hasMatch(lower) &&
        !lower.contains('make ')) {
      final spec = iconicTouchById(mentionedTouch);
      return TellRuleResult(
        type: TellActionType.previewTouch,
        touch: mentionedTouch,
        replyMessage: 'Playing ${spec.name}: ${spec.feelLine}.',
      );
    }

    // 3. Add a VIP person first so "when Mom messages" doesn't collide with the Messages app
    final vip = _extractVipName(text);
    if (vip != null) {
      return TellRuleResult(
        type: TellActionType.addVip,
        vipName: vip,
        touch: IconicTouchId.hug,
        replyMessage: '$vip is now a VIP — they will always get the warm Hug touch, even with screen off.',
      );
    }

    // 4. Change an app's touch: "make Gmail feel like a heartbeat"
    final app = findAppMentionedInText(lower);
    if (app != null && mentionedTouch != null) {
      final spec = iconicTouchById(mentionedTouch);
      return TellRuleResult(
        type: TellActionType.setAppTouch,
        appProfile: app,
        touch: mentionedTouch,
        replyMessage: '${app.name} will now feel like ${spec.name} (${spec.emoji}).',
      );
    }

    // 5. Mute / ignore / prioritise an app: "ignore Swiggy offers", "always buzz PhonePe"
    if (app != null) {
      if (RegExp(r'\b(ignore|mute|silence|stop|block|promo|offer|spam)\b').hasMatch(lower)) {
        return TellRuleResult(
          type: TellActionType.setAppLevel,
          appProfile: app,
          level: 'mute',
          replyMessage: 'Got it — ${app.name} is now silenced.',
        );
      }
      if (RegExp(r'\b(important|urgent|strong|always|loud|priority|vip)\b').hasMatch(lower)) {
        return TellRuleResult(
          type: TellActionType.setAppLevel,
          appProfile: app,
          level: 'important',
          replyMessage: 'Got it — ${app.name} will always buzz as Important.',
        );
      }
      return TellRuleResult(
        type: TellActionType.previewTouch,
        appProfile: app,
        touch: app.defaultTouch,
        replyMessage:
            '${app.name} feels like ${iconicTouchById(app.defaultTouch).name}. Playing it now.',
      );
    }

    // 6. Fallback: understand any everyday sentence via offline Intent Parser & feel it
    final parsed = OfflineIntentParser(_classifier).parse(text);
    final label = parsed.message.urgency.name == 'high'
        ? 'Important'
        : (parsed.message.urgency.name == 'low' ? 'Can ignore' : 'Normal');
    return TellRuleResult(
      type: TellActionType.previewMessage,
      parsedIntent: parsed,
      replyMessage: 'Understood as $label — playing the touch now.',
    );
  }

  IconicTouchId? _findTouchMentioned(String lower) {
    if (lower.contains('ring') || lower.contains('call')) return IconicTouchId.ringRing;
    if (lower.contains('bubble') || lower.contains('pop')) return IconicTouchId.bubblePop;
    if (lower.contains('wave') || lower.contains('envelope')) return IconicTouchId.envelopeWave;
    if (lower.contains('heart')) return IconicTouchId.heartbeat;
    if (lower.contains('cha-ching') || lower.contains('coin') || lower.contains('money')) {
      return IconicTouchId.chaChing;
    }
    if (lower.contains('doorbell') || lower.contains('bell')) return IconicTouchId.doorbell;
    if (lower.contains('tick') || lower.contains('clock')) return IconicTouchId.tickTock;
    if (lower.contains('arrow') || lower.contains('swoosh')) return IconicTouchId.arrow;
    if (lower.contains('knock')) return IconicTouchId.knock;
    if (lower.contains('hug') || lower.contains('squeeze')) return IconicTouchId.hug;
    if (lower.contains('whisper')) return IconicTouchId.whisper;
    return null;
  }

  String? _extractVipName(String text) {
    final m1 = RegExp(r'\bwhen\s+([A-Z][a-zA-Z]{1,18})\s+(messages?|calls?|texts?|pings?)')
        .firstMatch(text);
    if (m1 != null) return m1.group(1);

    final m2 = RegExp(
      r'\b(?:make|add|prioriti[sz]e)\s+([A-Za-z]{2,18})\s+(?:a\s+)?(?:vip|important|priority)\b',
      caseSensitive: false,
    ).firstMatch(text);
    if (m2 != null) {
      final candidate = m2.group(1)!;
      if (!const {'my', 'the', 'all', 'this', 'that', 'every'}.contains(candidate.toLowerCase())) {
        return '${candidate[0].toUpperCase()}${candidate.substring(1)}';
      }
    }

    for (final kin in const ['Mom', 'Mum', 'Maa', 'Dad', 'Papa', 'Boss']) {
      if (RegExp('\\b$kin\\b', caseSensitive: false).hasMatch(text) &&
          RegExp(r'\b(strong|vip|important|urgent|always|priority)\b', caseSensitive: false)
              .hasMatch(text)) {
        return kin;
      }
    }
    return null;
  }

  int _to24Hour(int hour, String? ampm) {
    final h = hour.clamp(0, 23);
    if (ampm == 'pm' && h < 12) return h + 12;
    if (ampm == 'am' && h == 12) return 0;
    return h;
  }

  String _fmtHour(int h24) {
    final suffix = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h12 $suffix';
  }
}
