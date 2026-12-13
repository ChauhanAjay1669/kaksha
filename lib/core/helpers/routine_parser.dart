class ParsedRoutineSlot {
  const ParsedRoutineSlot({
    required this.startMinutes,
    required this.endMinutes,
    required this.kaam,
    required this.detail,
  });

  final int startMinutes;
  final int endMinutes;
  final String kaam;
  final String detail;
}

class ParsedRoutineResult {
  const ParsedRoutineResult({
    required this.slots,
    required this.goals,
  });

  final List<ParsedRoutineSlot> slots;
  final List<String> goals;
}

/// Parses daily routine schedules in `Time | Kaam | Detail` format,
/// plus optional `Aaj ka Goal` lines.
abstract final class RoutineParser {
  static final _timeRangeRegex = RegExp(
    r'^\s*(\d{1,2}):(\d{2})\s*(AM|PM)?\s*[–\-to]+\s*(\d{1,2}):(\d{2})\s*(AM|PM)?\s*(?:\t+|\s{2,}|\|)(.+)$',
    caseSensitive: false,
  );

  static ParsedRoutineResult parse(String raw) {
    final lines = raw.split(RegExp(r'\r?\n'));
    final slots = <ParsedRoutineSlot>[];
    final goals = <String>[];
    bool inGoalsSection = false;
    int lastStartMin = 0;

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      final lower = line.toLowerCase();
      if (lower.startsWith('time') && lower.contains('kaam')) {
        continue; // Skip header row
      }
      if (lower.contains('aaj ka goal') || lower == 'goals' || lower == 'goal') {
        inGoalsSection = true;
        continue;
      }

      if (inGoalsSection) {
        goals.add(line);
        continue;
      }

      final match = _timeRangeRegex.firstMatch(rawLine);
      if (match != null) {
        final sH = int.parse(match.group(1)!);
        final sM = int.parse(match.group(2)!);
        final sAmPm = match.group(3)?.toUpperCase();
        final eH = int.parse(match.group(4)!);
        final eM = int.parse(match.group(5)!);
        final eAmPm = match.group(6)?.toUpperCase();
        final rest = match.group(7)!.trim();

        var startMin = _toMinutes24(sH, sM, sAmPm ?? eAmPm, minAfter: lastStartMin);
        var endMin = _toMinutes24(eH, eM, eAmPm, minAfter: startMin);
        if (endMin <= startMin) {
          endMin = (startMin + 30).clamp(0, 1439);
        }
        lastStartMin = startMin;

        // Split `Kaam` and `Detail` by tab, `|`, or 2+ spaces
        final parts = rest.split(RegExp(r'\t+|\s*\|\s*|\s{2,}'));
        final kaam = parts.first.trim();
        final detail = parts.length > 1 ? parts.sublist(1).join(' • ').trim() : '';

        if (kaam.isNotEmpty) {
          slots.add(
            ParsedRoutineSlot(
              startMinutes: startMin,
              endMinutes: endMin,
              kaam: kaam,
              detail: detail,
            ),
          );
        }
      }
    }

    return ParsedRoutineResult(slots: slots, goals: goals);
  }

  static int _toMinutes24(
    int hour,
    int minute,
    String? amPm, {
    required int minAfter,
  }) {
    var h = hour;
    if (amPm == 'PM' && h < 12) {
      h += 12;
    } else if (amPm == 'AM' && h == 12) {
      h = 0;
    } else if (amPm == null && h < 12) {
      // Infer PM if 12-hour clock rolled over (e.g., 12:45 -> 1:45)
      final asAm = h * 60 + minute;
      if (asAm < minAfter && (h + 12) * 60 + minute >= minAfter) {
        h += 12;
      }
    }
    return (h * 60 + minute).clamp(0, 1439);
  }
}
