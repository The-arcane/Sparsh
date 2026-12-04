import 'dart:math' as math;

import '../../hapticlang/spec.dart';

class BeaconMath {
  static const double _earthRadiusM = 6371000.0;

  static double haversineDistanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_toRad(lat1)) * math.cos(_toRad(lat2)) * math.pow(math.sin(dLon / 2), 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusM * c;
  }

  static double initialBearingDegrees(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final phi1 = _toRad(lat1);
    final phi2 = _toRad(lat2);
    final dLon = _toRad(lon2 - lon1);
    final y = math.sin(dLon) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(dLon);
    return (_toDeg(math.atan2(y, x)) + 360.0) % 360.0;
  }

  /// Normalises signed angle delta (-180..+180] from current heading to target bearing.
  static double relativeAngleDegrees(double targetBearingDeg, double headingDeg) {
    var diff = (targetBearingDeg - headingDeg) % 360.0;
    if (diff > 180.0) diff -= 360.0;
    if (diff <= -180.0) diff += 360.0;
    return diff;
  }

  static Direction relativeDirection(double targetBearingDeg, double headingDeg) {
    final delta = relativeAngleDegrees(targetBearingDeg, headingDeg);
    if (delta.abs() <= 45.0) return Direction.ahead;
    if (delta > 45.0 && delta <= 135.0) return Direction.right;
    if (delta < -45.0 && delta >= -135.0) return Direction.left;
    return Direction.behind;
  }

  static DistanceBand distanceToBand(double meters) {
    if (meters < 20.0) return DistanceBand.near;
    if (meters <= 100.0) return DistanceBand.mid;
    return DistanceBand.far;
  }

  /// Mandatory safety rule: suppress arrival confirmation when GPS accuracy > 30m.
  static bool isSafeArrival({
    required double distanceMeters,
    required double gpsAccuracyMeters,
  }) {
    if (gpsAccuracyMeters > 30.0) return false;
    final threshold = math.max(12.0, gpsAccuracyMeters + 5.0);
    return distanceMeters <= threshold;
  }

  static double _toRad(double deg) => deg * math.pi / 180.0;
  static double _toDeg(double rad) => rad * 180.0 / math.pi;
}
