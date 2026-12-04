import 'spec.dart';

/// Deterministic 2-down-1-up adaptive psychophysical staircase for tempo calibration.
/// Converges toward ~70.7% discrimination threshold in <=16 trials.
/// Note: This is a deterministic adaptive algorithm, not a trained ML model.
class TempoStaircase {
  TempoStaircase({
    int startUnitMs = 85,
    this.minUnitMs = kMinBaseUnitMs,
    this.maxUnitMs = kMaxBaseUnitMs,
    this.maxTrials = 16,
    this.maxReversals = 6,
  }) : _currentMs = startUnitMs.clamp(minUnitMs, maxUnitMs);

  final int minUnitMs;
  final int maxUnitMs;
  final int maxTrials;
  final int maxReversals;

  int _currentMs;
  int _consecutiveCorrect = 0;
  int _trialCount = 0;
  int _lastDirection = 0; // -1 = faster/harder, +1 = slower/easier
  final List<int> _reversalPoints = [];

  int get currentUnitMs => _currentMs;
  int get trialCount => _trialCount;
  int get reversalCount => _reversalPoints.length;
  bool get isComplete => _trialCount >= maxTrials || _reversalPoints.length >= maxReversals;

  int get stepSizeMs => _reversalPoints.length >= 2 ? 5 : 10;

  void recordResponse({required bool correct}) {
    if (isComplete) return;
    _trialCount++;

    int newDir = 0;
    if (correct) {
      _consecutiveCorrect++;
      if (_consecutiveCorrect >= 2) {
        _consecutiveCorrect = 0;
        final next = (_currentMs - stepSizeMs).clamp(minUnitMs, maxUnitMs);
        if (next != _currentMs) {
          newDir = -1;
          _currentMs = next;
        }
      }
    } else {
      _consecutiveCorrect = 0;
      final next = (_currentMs + stepSizeMs).clamp(minUnitMs, maxUnitMs);
      if (next != _currentMs) {
        newDir = 1;
        _currentMs = next;
      }
    }

    if (newDir != 0 && _lastDirection != 0 && newDir != _lastDirection) {
      _reversalPoints.add(_currentMs);
    }
    if (newDir != 0) {
      _lastDirection = newDir;
    }
  }

  /// Final recommended base unit T (adds a small comfort margin of +5 ms above threshold).
  int get recommendedBaseUnitMs {
    final base = _reversalPoints.length >= 2
        ? (_reversalPoints.reduce((a, b) => a + b) / _reversalPoints.length).round()
        : _currentMs;
    return (base + 5).clamp(minUnitMs, maxUnitMs);
  }
}

class ConfusionPair {
  const ConfusionPair({
    required this.actual,
    required this.perceived,
    required this.errorCount,
    required this.totalActual,
  });

  final String actual;
  final String perceived;
  final int errorCount;
  final int totalActual;

  double get confusionRate => totalActual == 0 ? 0.0 : errorCount / totalActual;
}

/// Confusion-aware deterministic adapter.
/// Increases timing & amplitude contrast ONLY on confused glyph pairs (>=20% error rate
/// and >=2 errors), preserving mastered patterns untouched and maintaining 100% decodability.
class ConfusionAdapter {
  const ConfusionAdapter({
    this.confusionRateThreshold = 0.20,
    this.minErrorCount = 2,
  });

  final double confusionRateThreshold;
  final int minErrorCount;

  UserProfile applyFromConfusions({
    required UserProfile current,
    required List<ConfusionPair> confusions,
    DateTime? now,
  }) {
    final timestamp = (now ?? DateTime.now()).toIso8601String();
    final updatedBoosts = Map<String, ContrastBoost>.from(current.contrastBoosts);
    final updatedLog = List<PersonalisationChange>.from(current.changeLog);

    final qualifying = confusions
        .where((c) =>
            c.actual != c.perceived &&
            c.errorCount >= minErrorCount &&
            c.confusionRate >= confusionRateThreshold)
        .toList()
      ..sort((a, b) => b.confusionRate.compareTo(a.confusionRate));

    for (final pair in qualifying) {
      // Boost contrast asymmetrically between actual and perceived so they diverge clearly
      // while staying strictly inside decodable bounds (longFactor <= 1.30, intraGap <= 1.40).
      final existingA = updatedBoosts[pair.actual] ?? const ContrastBoost();
      final existingB = updatedBoosts[pair.perceived] ?? const ContrastBoost();

      updatedBoosts[pair.actual] = ContrastBoost(
        longDurationFactor: (existingA.longDurationFactor + 0.25).clamp(1.0, 1.30),
        intraGapFactor: (existingA.intraGapFactor + 0.30).clamp(1.0, 1.40),
        amplitudeDelta: (existingA.amplitudeDelta + 30).clamp(-40, 45),
      );
      updatedBoosts[pair.perceived] = ContrastBoost(
        longDurationFactor: existingB.longDurationFactor.clamp(1.0, 1.15),
        intraGapFactor: existingB.intraGapFactor.clamp(1.0, 1.15),
        amplitudeDelta: (existingB.amplitudeDelta - 25).clamp(-40, 45),
      );

      final pct = (pair.confusionRate * 100).round();
      updatedLog.add(
        PersonalisationChange(
          timestampIso: timestamp,
          pairA: pair.actual,
          pairB: pair.perceived,
          confusionRate: pair.confusionRate,
          adjustment: 'Increased pulse & gap contrast on ${pair.actual} vs ${pair.perceived}',
          reason:
              'Confused ${pair.actual} with ${pair.perceived} ${pair.errorCount}/${pair.totalActual} times ($pct%).',
        ),
      );
    }

    return current.copyWith(
      contrastBoosts: updatedBoosts,
      changeLog: updatedLog,
    );
  }
}
