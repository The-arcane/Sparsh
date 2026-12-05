/// Privacy-safe smart reply categories.
/// Raw notification text is classified strictly in RAM and discarded;
/// only the category enum is ever stored in alert metadata.
enum SmartReplyCategory {
  location,
  callRequest,
  yesNo,
  thanks,
  meeting,
  urgentHelp,
  general,
}

class SmartReplyEngine {
  const SmartReplyEngine();

  /// Classifies raw notification text in RAM into a privacy-safe reply category.
  SmartReplyCategory classifyInMemory(String rawText) {
    final lower = rawText.toLowerCase();
    if (RegExp(r'\b(emergency|stuck|help|accident|hospital|urgent|asap)\b').hasMatch(lower)) {
      return SmartReplyCategory.urgentHelp;
    }
    if (RegExp(r'\b(where|reached|location|eta|coming|kahan|kidhar|pahunche)\b').hasMatch(lower)) {
      return SmartReplyCategory.location;
    }
    if (RegExp(r'\b(call me|ring|phone|pick up|missed call|baat)\b').hasMatch(lower)) {
      return SmartReplyCategory.callRequest;
    }
    if (RegExp(r'\b(meeting|standup|class|lecture|join|zoom|meet|10 am|tomorrow)\b').hasMatch(lower)) {
      return SmartReplyCategory.meeting;
    }
    if (RegExp(r'\b(thank|thanks|thx|shukriya|awesome|great)\b').hasMatch(lower)) {
      return SmartReplyCategory.thanks;
    }
    if (lower.contains('?') || RegExp(r'\b(done|ready|free|ok|can you|are you)\b').hasMatch(lower)) {
      return SmartReplyCategory.yesNo;
    }
    return SmartReplyCategory.general;
  }

  SmartReplyCategory fromName(String? name) {
    for (final c in SmartReplyCategory.values) {
      if (c.name == name) return c;
    }
    return SmartReplyCategory.general;
  }

  /// Primary 1-tap / swipe-up smart reply for a given category.
  String primaryReplyFor(SmartReplyCategory category) =>
      suggestionsFor(category).first;

  /// Three natural, everyday 1-tap replies for the Today card & Pocket Mode.
  List<String> suggestionsFor(SmartReplyCategory category) {
    switch (category) {
      case SmartReplyCategory.urgentHelp:
        return const ['Calling you right now!', 'On my way immediately 🚶', 'Are you safe?'];
      case SmartReplyCategory.location:
        return const ['On my way, reaching soon 🚶', 'Just reached!', 'Give me 10 minutes'];
      case SmartReplyCategory.callRequest:
        return const ['Calling you in 2 mins 📞', 'In a bit, will call back', 'Busy right now, text me?'];
      case SmartReplyCategory.meeting:
        return const ['Joining in 2 mins', 'On my way!', 'Running 5 mins late'];
      case SmartReplyCategory.thanks:
        return const ['You’re welcome! 😊', 'Anytime 👍', 'Happy to help!'];
      case SmartReplyCategory.yesNo:
        return const ['Yes 👍', 'Done ✅', 'Give me a few mins'];
      case SmartReplyCategory.general:
        return const ['OK 👍', 'On my way 🚶', 'Busy, will call you later'];
    }
  }
}
