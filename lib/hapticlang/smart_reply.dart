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

  /// Three natural, everyday replies for a given category.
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
        return const ['Got it, thanks 👍', 'Sure, will check soon', 'Busy right now, will reply shortly'];
    }
  }

  /// Context-aware on-device AI reply drafts that actually read the live message
  /// (English + Hinglish) from volatile RAM and tailor 3 natural options.
  List<String> generateContextReplies({
    required String message,
    String sender = '',
    String groupName = '',
  }) {
    final lower = message.toLowerCase().trim();
    if (lower.isEmpty) return suggestionsFor(SmartReplyCategory.general);

    if (RegExp(r'\b(kahan|kidhar|where|reached|pahunche|gate|aaja|aa ja|waiting)\b')
        .hasMatch(lower)) {
      return const [
        'Bas raste mein hu, 5 mins mein pahunch raha hu 🚶',
        'Reached! Coming right now',
        'Give me 10 mins, on my way',
      ];
    }
    if (RegExp(r'\b(kab|when|time|baje|meeting|standup|class|lecture|join|zoom|meet|schedule)\b')
        .hasMatch(lower)) {
      return const [
        'Haan, time pe join kar lunga 👍',
        'Joining in 5 mins!',
        'Thoda late ho sakta hu, update karta hu',
      ];
    }
    if (RegExp(r'\b(call|phone|ring|pick up|baat karni|missed)\b').hasMatch(lower)) {
      return const [
        'Abhi call karta hu 📞',
        'Thoda busy hu, 10 mins mein call back karta hu',
        'Text kar do, abhi call nahi utha paunga',
      ];
    }
    if (RegExp(r'\b(send|bhej|upi|pay|paise|notes|pdf|link|photo|file)\b').hasMatch(lower)) {
      return const [
        'Bhej raha hu abhi 👍',
        'Done, check kar lo ✅',
        'Thodi der mein share karta hu',
      ];
    }
    if (RegExp(r'\b(thank|thanks|thx|shukriya|congrats|happy birthday|awesome|great)\b')
        .hasMatch(lower)) {
      return const [
        'Thank you so much! 😊',
        'Most welcome! 👍',
        'Anytime!',
      ];
    }
    if (RegExp(r'\b(sorry|maaf|apologies)\b').hasMatch(lower)) {
      return const [
        'No worries at all! 😊',
        'It\'s completely fine 👍',
        'All good, don\'t worry',
      ];
    }
    if (lower.contains('?') ||
        RegExp(r'\b(kya|can you|are you|will you|free ho|ready|done)\b').hasMatch(lower)) {
      return const [
        'Haan bilkul 👍',
        'Check karke batata hu',
        'Abhi thoda busy hu, thodi der mein reply karta hu',
      ];
    }
    return suggestionsFor(classifyInMemory(message));
  }
}
