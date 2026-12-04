import 'dart:math' as math;

import '../hapticlang/personalization.dart';

class TrialRecord {
  const TrialRecord({
    required this.sessionId,
    required this.participantId,
    required this.blockType, // 'baseline' | 'personalised' | 'practice'
    required this.deviceModel,
    required this.hardwareTier,
    required this.trialIndex,
    required this.category,
    required this.actualDirection,
    required this.perceivedDirection,
    required this.actualUrgency,
    required this.perceivedUrgency,
    required this.actualDistance,
    required this.perceivedDistance,
    required this.responseTimeMs,
    required this.timestampIso,
  });

  factory TrialRecord.fromMap(Map<String, Object?> m) => TrialRecord(
        sessionId: m['session_id'] as String,
        participantId: m['participant_id'] as String,
        blockType: m['block_type'] as String,
        deviceModel: m['device_model'] as String,
        hardwareTier: m['hardware_tier'] as String,
        trialIndex: (m['trial_index'] as num).toInt(),
        category: m['category'] as String,
        actualDirection: m['actual_direction'] as String,
        perceivedDirection: m['perceived_direction'] as String,
        actualUrgency: m['actual_urgency'] as String,
        perceivedUrgency: m['perceived_urgency'] as String,
        actualDistance: m['actual_distance'] as String,
        perceivedDistance: m['perceived_distance'] as String,
        responseTimeMs: (m['response_time_ms'] as num).toInt(),
        timestampIso: m['timestamp_iso'] as String,
      );

  final String sessionId;
  final String participantId;
  final String blockType;
  final String deviceModel;
  final String hardwareTier;
  final int trialIndex;
  final String category;
  final String actualDirection;
  final String perceivedDirection;
  final String actualUrgency;
  final String perceivedUrgency;
  final String actualDistance;
  final String perceivedDistance;
  final int responseTimeMs;
  final String timestampIso;

  bool get isDirectionCorrect => actualDirection == perceivedDirection;
  bool get isUrgencyCorrect => actualUrgency == perceivedUrgency;
  bool get isDistanceCorrect => actualDistance == perceivedDistance;
  bool get isExactMatch => isDirectionCorrect && isUrgencyCorrect && isDistanceCorrect;

  Map<String, Object?> toMap() => {
        'session_id': sessionId,
        'participant_id': participantId,
        'block_type': blockType,
        'device_model': deviceModel,
        'hardware_tier': hardwareTier,
        'trial_index': trialIndex,
        'category': category,
        'actual_direction': actualDirection,
        'perceived_direction': perceivedDirection,
        'actual_urgency': actualUrgency,
        'perceived_urgency': perceivedUrgency,
        'actual_distance': actualDistance,
        'perceived_distance': perceivedDistance,
        'response_time_ms': responseTimeMs,
        'timestamp_iso': timestampIso,
      };
}

class WilsonInterval {
  const WilsonInterval({required this.point, required this.lower, required this.upper});
  final double point;
  final double lower;
  final double upper;
}

class ConfusionMatrixResult {
  const ConfusionMatrixResult({
    required this.labels,
    required this.counts,
    required this.accuracy,
    required this.informationTransferBits,
    required this.maxTheoreticalBits,
    required this.confusions,
  });

  final List<String> labels;
  final List<List<int>> counts;
  final double accuracy;
  final double informationTransferBits;
  final double maxTheoreticalBits;
  final List<ConfusionPair> confusions;
}

class SessionMetrics {
  const SessionMetrics({
    required this.totalTrials,
    required this.exactCorrect,
    required this.exactAccuracyCi,
    required this.directionAccuracyCi,
    required this.urgencyAccuracyCi,
    required this.distanceAccuracyCi,
    required this.meanResponseTimeMs,
    required this.directionMatrix,
    required this.urgencyMatrix,
    required this.distanceMatrix,
  });

  final int totalTrials;
  final int exactCorrect;
  final WilsonInterval exactAccuracyCi;
  final WilsonInterval directionAccuracyCi;
  final WilsonInterval urgencyAccuracyCi;
  final WilsonInterval distanceAccuracyCi;
  final double meanResponseTimeMs;
  final ConfusionMatrixResult directionMatrix;
  final ConfusionMatrixResult urgencyMatrix;
  final ConfusionMatrixResult distanceMatrix;

  double get totalInformationTransferBits =>
      directionMatrix.informationTransferBits +
      urgencyMatrix.informationTransferBits +
      distanceMatrix.informationTransferBits;
}

class RecognitionMetrics {
  /// 95% Wilson score confidence interval (z = 1.95996398454).
  static WilsonInterval wilson95(int successes, int total) {
    if (total <= 0) {
      return const WilsonInterval(point: 0.0, lower: 0.0, upper: 0.0);
    }
    const z = 1.95996398454;
    final n = total.toDouble();
    final p = (successes / n).clamp(0.0, 1.0);
    final z2 = z * z;
    final denom = 1.0 + z2 / n;
    final center = (p + z2 / (2.0 * n)) / denom;
    final half = (z * math.sqrt((p * (1.0 - p) + z2 / (4.0 * n)) / n)) / denom;
    return WilsonInterval(
      point: p,
      lower: (center - half).clamp(0.0, 1.0),
      upper: (center + half).clamp(0.0, 1.0),
    );
  }

  /// Computes N×N confusion matrix and Shannon Information Transfer (bits).
  /// IT = sum_{i,j} P(S_i, R_j) * log2( P(S_i, R_j) / (P(S_i) * P(R_j)) )
  static ConfusionMatrixResult computeConfusionMatrix({
    required List<String> labels,
    required List<(String actual, String perceived)> pairs,
    Map<String, String>? glyphTokenMap,
  }) {
    final k = labels.length;
    final indexMap = {for (var i = 0; i < k; i++) labels[i]: i};
    final counts = List.generate(k, (_) => List<int>.filled(k, 0));

    var validTotal = 0;
    var correct = 0;
    for (final (actual, perceived) in pairs) {
      final r = indexMap[actual];
      final c = indexMap[perceived];
      if (r != null && c != null) {
        counts[r][c]++;
        validTotal++;
        if (r == c) correct++;
      }
    }

    final rowSums = List<int>.generate(k, (r) => counts[r].reduce((a, b) => a + b));
    final colSums = List<int>.generate(
      k,
      (c) => List<int>.generate(k, (r) => counts[r][c]).reduce((a, b) => a + b),
    );

    double itBits = 0.0;
    if (validTotal > 0) {
      for (var r = 0; r < k; r++) {
        for (var c = 0; c < k; c++) {
          final nRC = counts[r][c];
          if (nRC > 0 && rowSums[r] > 0 && colSums[c] > 0) {
            final pJoint = nRC / validTotal;
            final pRow = rowSums[r] / validTotal;
            final pCol = colSums[c] / validTotal;
            itBits += pJoint * (math.log(pJoint / (pRow * pCol)) / math.ln2);
          }
        }
      }
    }

    final confusions = <ConfusionPair>[];
    for (var r = 0; r < k; r++) {
      if (rowSums[r] == 0) continue;
      for (var c = 0; c < k; c++) {
        if (r != c && counts[r][c] > 0) {
          final aLabel = glyphTokenMap?[labels[r]] ?? labels[r];
          final pLabel = glyphTokenMap?[labels[c]] ?? labels[c];
          confusions.add(ConfusionPair(
            actual: aLabel,
            perceived: pLabel,
            errorCount: counts[r][c],
            totalActual: rowSums[r],
          ));
        }
      }
    }

    return ConfusionMatrixResult(
      labels: labels,
      counts: counts,
      accuracy: validTotal == 0 ? 0.0 : correct / validTotal,
      informationTransferBits: itBits < 0 ? 0.0 : itBits,
      maxTheoreticalBits: k > 1 ? math.log(k) / math.ln2 : 0.0,
      confusions: confusions,
    );
  }

  static SessionMetrics evaluateSession(List<TrialRecord> trials) {
    final total = trials.length;
    final exact = trials.where((t) => t.isExactMatch).length;
    final dirOk = trials.where((t) => t.isDirectionCorrect).length;
    final urgOk = trials.where((t) => t.isUrgencyCorrect).length;
    final distOk = trials.where((t) => t.isDistanceCorrect).length;
    final meanRt = total == 0
        ? 0.0
        : trials.map((t) => t.responseTimeMs).reduce((a, b) => a + b) / total;

    const dirGlyphMap = {
      'ahead': 'dirAhead',
      'left': 'dirLeft',
      'right': 'dirRight',
      'behind': 'dirBehind',
    };
    const urgGlyphMap = {
      'low': 'urgLow',
      'normal': 'urgNormal',
      'high': 'urgHigh',
    };
    const distGlyphMap = {
      'near': 'distNear',
      'mid': 'distMid',
      'far': 'distFar',
    };

    return SessionMetrics(
      totalTrials: total,
      exactCorrect: exact,
      exactAccuracyCi: wilson95(exact, total),
      directionAccuracyCi: wilson95(dirOk, total),
      urgencyAccuracyCi: wilson95(urgOk, total),
      distanceAccuracyCi: wilson95(distOk, total),
      meanResponseTimeMs: meanRt,
      directionMatrix: computeConfusionMatrix(
        labels: const ['ahead', 'left', 'right', 'behind'],
        pairs: trials.map((t) => (t.actualDirection, t.perceivedDirection)).toList(),
        glyphTokenMap: dirGlyphMap,
      ),
      urgencyMatrix: computeConfusionMatrix(
        labels: const ['low', 'normal', 'high'],
        pairs: trials.map((t) => (t.actualUrgency, t.perceivedUrgency)).toList(),
        glyphTokenMap: urgGlyphMap,
      ),
      distanceMatrix: computeConfusionMatrix(
        labels: const ['near', 'mid', 'far'],
        pairs: trials.map((t) => (t.actualDistance, t.perceivedDistance)).toList(),
        glyphTokenMap: distGlyphMap,
      ),
    );
  }

  static String exportCsv(List<TrialRecord> trials) {
    final sb = StringBuffer();
    sb.writeln(
      'session_id,participant_id,block_type,device_model,hardware_tier,trial_index,'
      'category,actual_direction,perceived_direction,dir_correct,'
      'actual_urgency,perceived_urgency,urg_correct,'
      'actual_distance,perceived_distance,dist_correct,'
      'exact_match,response_time_ms,timestamp_iso',
    );
    for (final t in trials) {
      sb.writeln(
        '${t.sessionId},${t.participantId},${t.blockType},${_csvEscape(t.deviceModel)},'
        '${t.hardwareTier},${t.trialIndex},${t.category},'
        '${t.actualDirection},${t.perceivedDirection},${t.isDirectionCorrect ? 1 : 0},'
        '${t.actualUrgency},${t.perceivedUrgency},${t.isUrgencyCorrect ? 1 : 0},'
        '${t.actualDistance},${t.perceivedDistance},${t.isDistanceCorrect ? 1 : 0},'
        '${t.isExactMatch ? 1 : 0},${t.responseTimeMs},${t.timestampIso}',
      );
    }
    return sb.toString();
  }

  static String _csvEscape(String v) =>
      v.contains(',') || v.contains('"') ? '"${v.replaceAll('"', '""')}"' : v;
}
