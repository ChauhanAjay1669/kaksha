enum CgpaPreset {
  generic10('Generic 10-Point', 'Percentage ≈ CGPA × 9.5'),
  vtu('VTU (Belagavi)', 'Percentage = (CGPA - 0.75) × 10'),
  anna('Anna University', 'Percentage = CGPA × 10'),
  custom('Custom Formula', 'User-defined scale & multiplier');

  const CgpaPreset(this.label, this.formulaDescription);
  final String label;
  final String formulaDescription;

  static CgpaPreset fromKey(String key) {
    return CgpaPreset.values.firstWhere(
      (e) => e.name == key || (key == 'generic_10' && e == CgpaPreset.generic10),
      orElse: () => CgpaPreset.generic10,
    );
  }

  String get dbKey => switch (this) {
        CgpaPreset.generic10 => 'generic_10',
        CgpaPreset.vtu => 'vtu',
        CgpaPreset.anna => 'anna',
        CgpaPreset.custom => 'custom',
      };
}

class CourseGradeInput {
  const CourseGradeInput({
    required this.credits,
    required this.gradePoints,
  });

  final double credits;
  final double gradePoints;
}

class SemesterSummaryInput {
  const SemesterSummaryInput({
    required this.sgpa,
    required this.totalCredits,
  });

  final double sgpa;
  final double totalCredits;
}

abstract final class CgpaCalculator {
  static const Map<String, double> generic10Grades = {
    'O (10)': 10.0,
    'A+ (9)': 9.0,
    'A (8)': 8.0,
    'B+ (7)': 7.0,
    'B (6)': 6.0,
    'C (5)': 5.0,
    'P (4)': 4.0,
    'F (0)': 0.0,
  };

  static const Map<String, double> vtuGrades = {
    'S (10)': 10.0,
    'A (9)': 9.0,
    'B (8)': 8.0,
    'C (7)': 7.0,
    'D (6)': 6.0,
    'E (4)': 4.0,
    'F (0)': 0.0,
  };

  static const Map<String, double> annaGrades = {
    'O (10)': 10.0,
    'A+ (9)': 9.0,
    'A (8)': 8.0,
    'B+ (7)': 7.0,
    'B (6)': 6.0,
    'C (5)': 5.0,
    'U (0)': 0.0,
  };

  static Map<String, double> gradeMapForPreset(CgpaPreset preset) {
    return switch (preset) {
      CgpaPreset.vtu => vtuGrades,
      CgpaPreset.anna => annaGrades,
      _ => generic10Grades,
    };
  }

  static double calculateSgpa(List<CourseGradeInput> courses) {
    double totalCredits = 0;
    double weightedPoints = 0;
    for (final c in courses) {
      if (c.credits <= 0) continue;
      totalCredits += c.credits;
      weightedPoints += c.credits * c.gradePoints;
    }
    if (totalCredits <= 0) return 0.0;
    return weightedPoints / totalCredits;
  }

  static double calculateCgpa(List<SemesterSummaryInput> semesters) {
    double totalCredits = 0;
    double weightedSgpa = 0;
    for (final s in semesters) {
      if (s.totalCredits <= 0) continue;
      totalCredits += s.totalCredits;
      weightedSgpa += s.totalCredits * s.sgpa;
    }
    if (totalCredits <= 0) return 0.0;
    return weightedSgpa / totalCredits;
  }

  static double convertToPercentage(
    double cgpa,
    CgpaPreset preset, {
    double customMultiplier = 9.5,
    double customOffset = 0.0,
  }) {
    if (cgpa <= 0) return 0.0;
    final raw = switch (preset) {
      CgpaPreset.generic10 => cgpa * 9.5,
      CgpaPreset.vtu => (cgpa - 0.75) * 10.0,
      CgpaPreset.anna => cgpa * 10.0,
      CgpaPreset.custom => (cgpa * customMultiplier) + customOffset,
    };
    return raw.clamp(0.0, 100.0);
  }
}
