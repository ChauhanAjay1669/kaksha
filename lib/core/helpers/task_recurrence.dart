import 'dart:convert';

abstract final class TaskRecurrence {
  /// Computes the next occurrence [DateTime] (preserving time-of-day) from
  /// [currentDue] according to [repeatRule] and optional [repeatConfigJson].
  /// Returns null if [repeatRule] is 'none' or invalid.
  static DateTime? nextOccurrence({
    required DateTime currentDue,
    required String repeatRule,
    String? repeatConfigJson,
  }) {
    switch (repeatRule) {
      case 'daily':
        return currentDue.add(const Duration(days: 1));
      case 'weekly':
        return currentDue.add(const Duration(days: 7));
      case 'custom':
        if (repeatConfigJson == null || repeatConfigJson.isEmpty) {
          return currentDue.add(const Duration(days: 1));
        }
        try {
          final decoded = jsonDecode(repeatConfigJson) as Map<String, dynamic>;
          final interval = (decoded['interval'] as num?)?.toInt() ?? 1;
          final unit = (decoded['unit'] as String?) ?? 'days';
          final safeInterval = interval < 1 ? 1 : interval;
          if (unit == 'weeks') {
            return currentDue.add(Duration(days: 7 * safeInterval));
          }
          return currentDue.add(Duration(days: safeInterval));
        } catch (_) {
          return currentDue.add(const Duration(days: 1));
        }
      case 'none':
      default:
        return null;
    }
  }
}
