import 'dart:math' as math;

import 'spec.dart';

class UrgencyPrediction {
  const UrgencyPrediction({
    required this.urgency,
    required this.confidence,
    required this.probabilities,
    required this.matchedSignals,
    required this.latencyMicros,
  });

  final Urgency urgency;
  final double confidence;
  final Map<Urgency, double> probabilities;
  final List<String> matchedSignals;
  final int latencyMicros;
}

class UserTaughtExample {
  const UserTaughtExample({required this.text, required this.urgency});

  factory UserTaughtExample.fromJson(Map<String, dynamic> j) => UserTaughtExample(
        text: (j['text'] as String?) ?? '',
        urgency: Urgency.values.firstWhere(
          (u) => u.name == j['urgency'],
          orElse: () => Urgency.normal,
        ),
      );

  final String text;
  final Urgency urgency;

  Map<String, dynamic> toJson() => {'text': text, 'urgency': urgency.name};
}

/// Lightweight, 100% offline, on-device Multinomial Naive Bayes notification urgency classifier
/// with Laplace smoothing (alpha = 1.0), Softmax calibration, and live on-device online learning.
/// Runs strictly in RAM (<1 ms, 0 network calls); never persists incoming notification text.
class OfflineUrgencyClassifier {
  OfflineUrgencyClassifier({List<UserTaughtExample> userExamples = const []}) {
    _userExamples.addAll(userExamples);
    _train();
  }

  static const Map<Urgency, List<String>> baseTrainingCorpus = {
    Urgency.high: [
      'call me asap emergency help needed now',
      'urgent please call back immediately stuck outside',
      'hospital accident emergency come fast please',
      'missed call mom dad urgent pick up phone',
      'your otp is 482910 do not share bank transaction',
      'fraud alert card debited unauthorized upi payment',
      'upi rs 15000 debited from account if not you block card',
      'gate is closing hurry up flight train boarding now',
      'delivery partner arriving in 2 mins come outside gate',
      'cab driver has arrived waiting outside pickup point',
      'fire alarm warning severe weather alert evacuate',
      'meeting interview starting now join immediately',
      'dead battery critical low power shutting down',
      'security alert new login detected on your account',
      'where are you come fast waiting at main gate',
      'exam hall viva starting in 5 mins hurry',
      'medicines needed urgently call immediately',
      'sos alert location shared emergency contact',
    ],
    Urgency.normal: [
      'hey are we still meeting for lunch today',
      'sent you the notes and presentation slides pdf',
      'reminder team standup at 10 am tomorrow',
      'your order has been shipped arriving tomorrow',
      'can you send me the address when free',
      'happy birthday have a great day ahead',
      'class rescheduled to room 204 at 2 pm',
      'dinner tonight at 8 pm let me know',
      'check your email for project feedback comments',
      'calendar event starts in 15 minutes',
      'reached home safely talk to you later',
      'shared a photo album with you',
      'assignment submission deadline is tomorrow evening',
      'package out for delivery today by evening',
      'new message in college group chat',
      'electricity bill payment due next week',
      'thanks for the help see you Monday',
      'voice note sent 15 seconds',
    ],
    Urgency.low: [
      'flat 50 percent off sale today only shop now',
      'exclusive deal cashback coupon offer expires soon',
      'new recommended videos trending for you watch',
      'weekly digest newsletter summary top stories',
      'someone liked your photo reel story',
      'play now claim your daily bonus coins reward',
      'flash sale mega discount festive offer buy now',
      'memories from 3 years ago view your photos',
      'rate your recent delivery experience 5 stars',
      'app update available download new version',
      'subscribe premium membership free trial upgrade',
      'suggested friends you may know connect',
      'extra 20 percent discount on fashion electronics',
      'craving biryani order now flat 125 off coupon',
      'limited time super saver deal hurry shop',
      'you have unread promotional offers waiting',
      'win exciting prizes spin wheel daily streak',
      'trending posts near you explore now',
    ],
  };

  final List<UserTaughtExample> _userExamples = [];
  final Map<Urgency, double> _logPrior = {};
  final Map<Urgency, Map<String, double>> _logLikelihood = {};
  final Map<Urgency, double> _unseenLogLikelihood = {};
  final Set<String> _vocab = {};

  int get vocabSize => _vocab.length;
  int get baseDocCount => baseTrainingCorpus.values.fold(0, (a, b) => a + b.length);
  int get userTaughtCount => _userExamples.length;
  List<UserTaughtExample> get userExamples => List.unmodifiable(_userExamples);

  static List<String> tokenize(String text) {
    final cleaned = text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    return cleaned.split(RegExp(r'\s+')).where((t) => t.length >= 2).toList();
  }

  /// On-device online learning: teaches the model a new user-labelled phrase
  /// (weighted 3x so personal vocabulary like "hostel" or "viva" adapts immediately).
  void teachExample(String text, Urgency urgency) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _userExamples.add(UserTaughtExample(text: trimmed, urgency: urgency));
    _train();
  }

  void clearUserExamples() {
    _userExamples.clear();
    _train();
  }

  void _train() {
    _vocab.clear();
    final tokenCounts = {for (final u in Urgency.values) u: <String, int>{}};
    final totalTokens = {for (final u in Urgency.values) u: 0};
    final docCounts = {for (final u in Urgency.values) u: 0};
    var totalDocs = 0;

    void addDoc(Urgency u, String doc, int weight) {
      docCounts[u] = docCounts[u]! + weight;
      totalDocs += weight;
      for (final tok in tokenize(doc)) {
        _vocab.add(tok);
        tokenCounts[u]![tok] = (tokenCounts[u]![tok] ?? 0) + weight;
        totalTokens[u] = totalTokens[u]! + weight;
      }
    }

    for (final entry in baseTrainingCorpus.entries) {
      for (final doc in entry.value) {
        addDoc(entry.key, doc, 1);
      }
    }
    for (final ex in _userExamples) {
      addDoc(ex.urgency, ex.text, 3);
    }

    final vSize = _vocab.length;
    for (final u in Urgency.values) {
      _logPrior[u] = math.log(docCounts[u]! / totalDocs);
      final denom = totalTokens[u]! + vSize;
      _unseenLogLikelihood[u] = math.log(1.0 / denom);
      _logLikelihood[u] = {
        for (final word in _vocab)
          word: math.log(((tokenCounts[u]![word] ?? 0) + 1.0) / denom),
      };
    }
  }

  UrgencyPrediction predict(String text) {
    final sw = Stopwatch()..start();
    final tokens = tokenize(text);
    final scores = <Urgency, double>{};
    final matched = <String>[];

    for (final tok in tokens) {
      if (_vocab.contains(tok) && !matched.contains(tok)) {
        matched.add(tok);
      }
    }

    for (final u in Urgency.values) {
      var logProb = _logPrior[u]!;
      for (final tok in tokens) {
        logProb += _logLikelihood[u]![tok] ?? _unseenLogLikelihood[u]!;
      }
      scores[u] = logProb;
    }

    final maxScore = scores.values.reduce(math.max);
    final expScores = {
      for (final e in scores.entries) e.key: math.exp(e.value - maxScore),
    };
    final sumExp = expScores.values.reduce((a, b) => a + b);
    final probs = {
      for (final e in expScores.entries) e.key: e.value / sumExp,
    };

    var bestUrgency = Urgency.normal;
    var bestProb = -1.0;
    for (final e in probs.entries) {
      if (e.value > bestProb) {
        bestProb = e.value;
        bestUrgency = e.key;
      }
    }

    sw.stop();
    return UrgencyPrediction(
      urgency: bestUrgency,
      confidence: bestProb,
      probabilities: probs,
      matchedSignals: matched.take(5).toList(),
      latencyMicros: sw.elapsedMicroseconds,
    );
  }

  Map<String, dynamic> exportWeightsJson() => {
        'logPrior': {for (final e in _logPrior.entries) e.key.name: e.value},
        'unseenLogLikelihood': {
          for (final e in _unseenLogLikelihood.entries) e.key.name: e.value,
        },
        'logLikelihood': {
          for (final e in _logLikelihood.entries) e.key.name: e.value,
        },
      };
}
