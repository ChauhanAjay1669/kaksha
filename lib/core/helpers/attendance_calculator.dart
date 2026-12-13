import 'dart:math' as math;

class AttendanceStats {
  const AttendanceStats({
    required this.attended,
    required this.totalConducted,
    required this.targetPercent,
  });

  final int attended;
  final int totalConducted;
  final double targetPercent;

  double get currentPercent =>
      totalConducted <= 0 ? 0.0 : (attended / totalConducted) * 100.0;

  bool get isAboveOrAtTarget =>
      totalConducted > 0 && currentPercent >= targetPercent;

  /// How many consecutive classes the student can safely miss while staying
  /// >= [targetPercent]. Returns 0 if already below target or target >= 100.
  int get safeBunkCount {
    if (totalConducted <= 0 || targetPercent <= 0) return totalConducted;
    if (targetPercent >= 100) return 0;
    if (currentPercent < targetPercent) return 0;

    final targetRatio = targetPercent / 100.0;
    // (attended) / (total + bunks) >= targetRatio
    // => bunks <= (attended / targetRatio) - total
    final maxTotal = (attended / targetRatio).floor();
    return math.max(0, maxTotal - totalConducted);
  }

  /// How many consecutive classes must be attended to reach [targetPercent].
  /// Returns 0 if already at or above target.
  int get classesNeededForTarget {
    if (targetPercent <= 0) return 0;
    if (totalConducted > 0 && currentPercent >= targetPercent) return 0;
    if (targetPercent >= 100) {
      // If any class was missed, 100% is mathematically unreachable.
      return attended == totalConducted ? 1 : -1;
    }

    final targetRatio = targetPercent / 100.0;
    // (attended + x) / (total + x) >= targetRatio
    // => x >= (targetRatio * total - attended) / (1 - targetRatio)
    final numerator = (targetRatio * totalConducted) - attended;
    if (numerator <= 0) return 0;
    return (numerator / (1.0 - targetRatio)).ceil();
  }

  /// Simulates attending [extraAttend] and bunking [extraBunk] upcoming classes.
  AttendanceStats simulate({int extraAttend = 0, int extraBunk = 0}) {
    final safeAttend = math.max(0, extraAttend);
    final safeBunk = math.max(0, extraBunk);
    return AttendanceStats(
      attended: attended + safeAttend,
      totalConducted: totalConducted + safeAttend + safeBunk,
      targetPercent: targetPercent,
    );
  }
}
