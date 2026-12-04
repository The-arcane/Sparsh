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

/// Lightweight, 100% offline, on-device Multinomial Naive Bayes notification urgency classifier.
/// Trained on a transparent labelled corpus of short mobile notification texts (emergency/urgent,
/// personal/actionable, and low-priority/promotional). Runs strictly in RAM (<1 ms); never stores text.
class OfflineUrgencyClassifier {
  OfflineUrgencyClassifier() {
    _train();
  }

  static const Map<Urgency, List<String>> trainingCorpus = {
    Urgency.high: [
      'call me asap emergency help needed now',
      'urgent please call back immediately stuck outside',
      'hospital accident emergency come fast',
      'missed call mom dad urgent',
      'your otp is 482910 do not share bank transaction alert',
      'fraud alert card debited unauthorized payment',
      'gate is closing hurry up flight boarding now',
      'reaching in 2 mins come down outside gate',
      'fire alarm warning severe weather alert',
      'meeting starting now join immediately',
      'dead battery critical low power warning',
      'please pick up phone urgent issue',
    ],
    Urgency.normal: [
      'hey are we still meeting for lunch today',
      'sent you the notes and presentation slides',
      'reminder team standup at 10 am tomorrow',
      'your order has been shipped arriving tomorrow',
      'can you send me the address when free',
      'happy birthday have a great day',
      'class rescheduled to room 204',
      'dinner tonight at 8 pm',
      'check your email for project feedback',
      'calendar event starts in 15 minutes',
      'reached home safely talk later',
      'shared a photo with you',
    ],
    Urgency.low: [
      'flat 50 percent off sale today only shop now',
      'exclusive deal cashback coupon offer expires soon',
      'new recommended videos trending for you',
      'weekly digest newsletter summary',
      'someone liked your photo story',
      'play now claim your daily bonus coins',
      'flash sale mega discount festive offer',
      'memories from 3 years ago view photos',
      'rate your recent delivery experience',
      'app update available download new version',
      'subscribe premium membership free trial',
      'suggested friends you may know',
    ],
  };

  final Map<Urgency, double> _logPrior = {};
  final Map<Urgency, Map<String, double>> _logLikelihood = {};
  final Map<Urgency, double> _unseenLogLikelihood = {};
  final Set<String> _vocab = {};

  static List<String> tokenize(String text) {
    final cleaned = text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    return cleaned.split(RegExp(r'\s+')).where((t) => t.length >= 2).toList();
  }

  void _train() {
    final tokenCounts = {for (final u in Urgency.values) u: <String, int>{}};
    final totalTokens = {for (final u in Urgency.values) u: 0};
    var totalDocs = 0;

    for (final entry in trainingCorpus.entries) {
      totalDocs += entry.value.length;
      for (final doc in entry.value) {
        for (final tok in tokenize(doc)) {
          _vocab.add(tok);
          tokenCounts[entry.key]![tok] = (tokenCounts[entry.key]![tok] ?? 0) + 1;
          totalTokens[entry.key] = totalTokens[entry.key]! + 1;
        }
      }
    }

    final vSize = _vocab.length;
    for (final u in Urgency.values) {
      final docCount = trainingCorpus[u]!.length;
      _logPrior[u] = math.log(docCount / totalDocs);
      final denom = totalTokens[u]! + vSize; // Laplace smoothing alpha = 1.0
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

    // Softmax normalisation for calibrated probabilities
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

  /// Exports compact Naive Bayes weights for zero-isolate Kotlin execution in RelayListenerService.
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
