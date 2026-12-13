/// Implements the Day 1, Day 3, Day 7, Day 21 spaced repetition intervals.
abstract final class SpacedRepetition {
  static const List<int> intervalsDays = [1, 3, 7, 21];

  /// Given the current [currentStage] (0..4) and [revisedAtUtc], returns the
  /// next stage and the next scheduled UTC DateTime.
  static ({int nextStage, DateTime? nextRevisionUtc}) advance({
    required int currentStage,
    required DateTime revisedAtUtc,
  }) {
    final nextStage = (currentStage + 1).clamp(1, intervalsDays.length);
    final days = intervalsDays[nextStage - 1];
    final nextDate = DateTime.utc(
      revisedAtUtc.year,
      revisedAtUtc.month,
      revisedAtUtc.day,
      9, // 09:00 UTC reminder anchor
    ).add(Duration(days: days));

    return (nextStage: nextStage, nextRevisionUtc: nextDate);
  }

  static String stageLabel(int stage) {
    return switch (stage) {
      0 => 'Not revised',
      1 => 'Day 1',
      2 => 'Day 3',
      3 => 'Day 7',
      4 => 'Day 21 (Mastered)',
      _ => 'Stage $stage',
    };
  }
}
