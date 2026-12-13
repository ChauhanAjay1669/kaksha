class QuestionScoreInput {
  const QuestionScoreInput({
    required this.marks,
    required this.negativeMarks,
    required this.isAttempted,
    required this.isCorrect,
  });

  final double marks;
  final double negativeMarks;
  final bool isAttempted;
  final bool isCorrect;
}

class QuizScoreSummary {
  const QuizScoreSummary({
    required this.totalQuestions,
    required this.attempted,
    required this.correct,
    required this.incorrect,
    required this.unattempted,
    required this.rawScore,
    required this.maxScore,
    required this.accuracyPercent,
  });

  final int totalQuestions;
  final int attempted;
  final int correct;
  final int incorrect;
  final int unattempted;
  final double rawScore;
  final double maxScore;
  final double accuracyPercent;
}

abstract final class QuestionScorer {
  static QuizScoreSummary evaluate(
    List<QuestionScoreInput> items, {
    required bool applyNegativeMarking,
  }) {
    int attempted = 0;
    int correct = 0;
    int incorrect = 0;
    double rawScore = 0;
    double maxScore = 0;

    for (final item in items) {
      maxScore += item.marks;
      if (!item.isAttempted) continue;
      attempted++;
      if (item.isCorrect) {
        correct++;
        rawScore += item.marks;
      } else {
        incorrect++;
        if (applyNegativeMarking) {
          rawScore -= item.negativeMarks;
        }
      }
    }

    final accuracy = attempted == 0 ? 0.0 : (correct / attempted) * 100.0;
    return QuizScoreSummary(
      totalQuestions: items.length,
      attempted: attempted,
      correct: correct,
      incorrect: incorrect,
      unattempted: items.length - attempted,
      rawScore: rawScore,
      maxScore: maxScore,
      accuracyPercent: accuracy,
    );
  }
}
