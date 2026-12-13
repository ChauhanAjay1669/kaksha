import 'package:flutter_test/flutter_test.dart';
import 'package:kaksha/core/helpers/attendance_calculator.dart';
import 'package:kaksha/core/helpers/cgpa_calculator.dart';
import 'package:kaksha/core/helpers/question_scorer.dart';
import 'package:kaksha/core/helpers/routine_parser.dart';
import 'package:kaksha/core/helpers/spaced_repetition.dart';
import 'package:kaksha/core/helpers/task_recurrence.dart';

void main() {
  group('AttendanceStats', () {
    test('handles zero classes safely', () {
      const stats = AttendanceStats(
        attended: 0,
        totalConducted: 0,
        targetPercent: 75,
      );
      expect(stats.currentPercent, 0.0);
      expect(stats.isAboveOrAtTarget, false);
      expect(stats.safeBunkCount, 0);
      expect(stats.classesNeededForTarget, 0);
    });

    test('calculates safe bunk count accurately', () {
      const stats = AttendanceStats(
        attended: 16,
        totalConducted: 20,
        targetPercent: 75,
      );
      expect(stats.currentPercent, 80.0);
      expect(stats.isAboveOrAtTarget, true);
      // 16 / (20 + 1) = 76.19% >= 75%; 16 / 22 = 72.7%
      expect(stats.safeBunkCount, 1);
    });

    test('calculates classes needed to reach target', () {
      const stats = AttendanceStats(
        attended: 10,
        totalConducted: 20,
        targetPercent: 75,
      );
      expect(stats.isAboveOrAtTarget, false);
      // (10 + 20) / (20 + 20) = 30 / 40 = 75%
      expect(stats.classesNeededForTarget, 20);
    });

    test('simulates what-if attend and bunk', () {
      const stats = AttendanceStats(
        attended: 15,
        totalConducted: 20,
        targetPercent: 75,
      );
      final sim = stats.simulate(extraAttend: 3, extraBunk: 2);
      expect(sim.attended, 18);
      expect(sim.totalConducted, 25);
      expect(sim.currentPercent, closeTo(72.0, 0.01));
    });
  });

  group('CgpaCalculator', () {
    test('computes SGPA and CGPA accurately', () {
      final sgpa1 = CgpaCalculator.calculateSgpa(const [
        CourseGradeInput(credits: 4, gradePoints: 9),
        CourseGradeInput(credits: 3, gradePoints: 8),
      ]);
      // (36 + 24) / 7 = 60 / 7 = 8.5714
      expect(sgpa1, closeTo(8.5714, 0.001));

      final cgpa = CgpaCalculator.calculateCgpa([
        SemesterSummaryInput(sgpa: sgpa1, totalCredits: 7),
        const SemesterSummaryInput(sgpa: 9.0, totalCredits: 10),
      ]);
      // (60 + 90) / 17 = 8.8235
      expect(cgpa, closeTo(8.8235, 0.001));
    });

    test('converts percentage according to university preset', () {
      expect(
        CgpaCalculator.convertToPercentage(8.5, CgpaPreset.generic10),
        closeTo(80.75, 0.01),
      );
      expect(
        CgpaCalculator.convertToPercentage(8.5, CgpaPreset.vtu),
        closeTo(77.5, 0.01),
      );
      expect(
        CgpaCalculator.convertToPercentage(8.5, CgpaPreset.anna),
        closeTo(85.0, 0.01),
      );
    });
  });

  group('TaskRecurrence', () {
    test('calculates daily, weekly, and custom intervals', () {
      final base = DateTime.utc(2026, 12, 13, 9, 0);
      expect(
        TaskRecurrence.nextOccurrence(currentDue: base, repeatRule: 'daily'),
        DateTime.utc(2026, 12, 14, 9, 0),
      );
      expect(
        TaskRecurrence.nextOccurrence(currentDue: base, repeatRule: 'weekly'),
        DateTime.utc(2026, 12, 20, 9, 0),
      );
      expect(
        TaskRecurrence.nextOccurrence(
          currentDue: base,
          repeatRule: 'custom',
          repeatConfigJson: '{"interval":3,"unit":"days"}',
        ),
        DateTime.utc(2026, 12, 16, 9, 0),
      );
      expect(
        TaskRecurrence.nextOccurrence(currentDue: base, repeatRule: 'none'),
        isNull,
      );
    });
  });

  group('SpacedRepetition', () {
    test('follows Day 1, Day 3, Day 7, Day 21 progression', () {
      final t0 = DateTime.utc(2026, 12, 1, 14, 30);
      final s1 = SpacedRepetition.advance(currentStage: 0, revisedAtUtc: t0);
      expect(s1.nextStage, 1);
      expect(s1.nextRevisionUtc, DateTime.utc(2026, 12, 2, 9));

      final s2 = SpacedRepetition.advance(currentStage: 1, revisedAtUtc: t0);
      expect(s2.nextStage, 2);
      expect(s2.nextRevisionUtc, DateTime.utc(2026, 12, 4, 9));

      final s3 = SpacedRepetition.advance(currentStage: 2, revisedAtUtc: t0);
      expect(s3.nextStage, 3);
      expect(s3.nextRevisionUtc, DateTime.utc(2026, 12, 8, 9));

      final s4 = SpacedRepetition.advance(currentStage: 3, revisedAtUtc: t0);
      expect(s4.nextStage, 4);
      expect(s4.nextRevisionUtc, DateTime.utc(2026, 12, 22, 9));
    });
  });

  group('QuestionScorer', () {
    test('evaluates score with and without negative marking', () {
      const items = [
        QuestionScoreInput(
          marks: 1,
          negativeMarks: 0.25,
          isAttempted: true,
          isCorrect: true,
        ),
        QuestionScoreInput(
          marks: 1,
          negativeMarks: 0.25,
          isAttempted: true,
          isCorrect: false,
        ),
        QuestionScoreInput(
          marks: 1,
          negativeMarks: 0.25,
          isAttempted: false,
          isCorrect: false,
        ),
      ];
      final noNeg = QuestionScorer.evaluate(items, applyNegativeMarking: false);
      expect(noNeg.rawScore, 1.0);
      expect(noNeg.accuracyPercent, 50.0);
      expect(noNeg.unattempted, 1);

      final withNeg =
          QuestionScorer.evaluate(items, applyNegativeMarking: true);
      expect(withNeg.rawScore, 0.75);
    });
  });

  group('RoutineParser', () {
    test('parses Time | Kaam | Detail table and Aaj ka Goal lines', () {
      const sample = '''
Time\tKaam\tDetail
10:00 – 10:30\tWarm-up\tKal ke strings (reverse, palindrome, vowels count) bina dekhe dobara likho
12:45 – 1:45\tWeak topics\tDiamond pattern, prime, Armstrong
8:00 – 8:30 PM\tWeekly review\tCode GitHub par push karo
Aaj ka Goal
Kam se kam 8-10 problems
Strings ka topic poora khatam
''';
      final parsed = RoutineParser.parse(sample);
      expect(parsed.slots.length, 3);
      expect(parsed.slots[0].startMinutes, 10 * 60);
      expect(parsed.slots[0].kaam, 'Warm-up');
      expect(parsed.slots[1].startMinutes, 12 * 60 + 45);
      expect(parsed.slots[1].endMinutes, 13 * 60 + 45);
      expect(parsed.slots[2].startMinutes, 20 * 60);
      expect(parsed.slots[2].endMinutes, 20 * 60 + 30);
      expect(parsed.goals.length, 2);
      expect(parsed.goals.first, 'Kam se kam 8-10 problems');
    });
  });
}
