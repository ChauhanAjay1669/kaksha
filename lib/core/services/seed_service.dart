import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../database/app_database.dart';
import 'preferences_service.dart';

class SeedService {
  SeedService(this._db, this._prefs);

  final AppDatabase _db;
  final PreferencesService _prefs;
  static const _uuid = Uuid();

  /// Seeds bundled offline Question Sets, Roadmaps, and Cheatsheets once.
  /// Never overwrites user edits or user-created content.
  Future<void> ensureBundledContentSeeded() async {
    if (_prefs.bundledSeeded) return;

    await _seedQuestionFile('assets/data/questions/aptitude_starter.json');
    await _seedQuestionFile(
        'assets/data/questions/reasoning_verbal_starter.json');
    await _seedQuestionFile('assets/data/questions/cs_core_starter.json');
    await _seedRoadmaps('assets/data/roadmaps/roadmaps.json');
    await _seedCheatsheets('assets/data/cheatsheets/cheatsheets.json');

    await _prefs.setBundledSeeded(true);
  }

  Future<void> _seedQuestionFile(String assetPath) async {
    final raw = await rootBundle.loadString(assetPath);
    final list = jsonDecode(raw) as List<dynamic>;
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      for (final item in list) {
        final setMap = item as Map<String, dynamic>;
        final setId = setMap['id'] as String;
        final questions = setMap['questions'] as List<dynamic>;

        await _db.into(_db.questionSets).insertOnConflictUpdate(
              QuestionSetsCompanion.insert(
                id: setId,
                title: setMap['title'] as String,
                description: Value((setMap['description'] as String?) ?? ''),
                category: setMap['category'] as String,
                topic: setMap['topic'] as String,
                difficulty: Value((setMap['difficulty'] as String?) ?? 'medium'),
                totalQuestions: Value(questions.length),
                version: const Value(1),
                isDownloaded: const Value(true),
                updatedAt: now,
              ),
            );

        for (final qItem in questions) {
          final q = qItem as Map<String, dynamic>;
          await _db.into(_db.questions).insertOnConflictUpdate(
                QuestionsCompanion.insert(
                  id: q['id'] as String,
                  questionSetId: setId,
                  questionText: q['questionText'] as String,
                  optionsJson: jsonEncode(q['options']),
                  correctAnswerJson: jsonEncode([q['correctIndex']]),
                  explanation: q['explanation'] as String,
                  marks: Value(((q['marks'] as num?) ?? 1.0).toDouble()),
                  negativeMarks:
                      Value(((q['negativeMarks'] as num?) ?? 0.25).toDouble()),
                  difficulty: Value((q['difficulty'] as String?) ?? 'medium'),
                  topic: q['topic'] as String,
                  source: Value((q['source'] as String?) ?? 'Kaksha Bank'),
                ),
              );
        }
      }
    });
  }

  Future<void> _seedRoadmaps(String assetPath) async {
    final raw = await rootBundle.loadString(assetPath);
    final list = jsonDecode(raw) as List<dynamic>;
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      for (final item in list) {
        final rm = item as Map<String, dynamic>;
        final steps = rm['steps'] as List<dynamic>;
        final rmId = rm['id'] as String;

        await _db.into(_db.roadmaps).insertOnConflictUpdate(
              RoadmapsCompanion.insert(
                id: rmId,
                title: rm['title'] as String,
                description: rm['description'] as String,
                category: rm['category'] as String,
                totalSteps: Value(steps.length),
                isCustom: const Value(false),
                updatedAt: now,
              ),
            );

        for (var i = 0; i < steps.length; i++) {
          final st = steps[i] as Map<String, dynamic>;
          await _db.into(_db.roadmapSteps).insertOnConflictUpdate(
                RoadmapStepsCompanion.insert(
                  id: st['id'] as String,
                  roadmapId: rmId,
                  title: st['title'] as String,
                  description: st['description'] as String,
                  sortOrder: i,
                  estimatedMinutes: Value(st['estimatedMinutes'] as int?),
                  relatedQuestionSetId:
                      Value(st['relatedQuestionSetId'] as String?),
                ),
              );
        }
      }
    });
  }

  Future<void> _seedCheatsheets(String assetPath) async {
    final raw = await rootBundle.loadString(assetPath);
    final list = jsonDecode(raw) as List<dynamic>;
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      for (final item in list) {
        final cs = item as Map<String, dynamic>;
        await _db.into(_db.cheatsheets).insertOnConflictUpdate(
              CheatsheetsCompanion.insert(
                id: cs['id'] as String,
                title: cs['title'] as String,
                category: cs['category'] as String,
                markdownContent: cs['markdownContent'] as String,
                isPinned: Value((cs['isPinned'] as bool?) ?? false),
                updatedAt: now,
              ),
            );
      }
    });
  }

  /// Loads optional sample academic workspace when user chooses
  /// "Load Sample Data" during onboarding.
  Future<void> loadSampleWorkspace() async {
    final now = DateTime.now().toUtc();
    final todayWeekday = DateTime.now().weekday;
    final sub1Id = _uuid.v4();
    final sub2Id = _uuid.v4();
    final sub3Id = _uuid.v4();
    final exam1Id = _uuid.v4();

    await _db.transaction(() async {
      await _db.into(_db.subjects).insert(
            SubjectsCompanion.insert(
              id: sub1Id,
              name: 'Data Structures & Algorithms',
              code: const Value('CS301'),
              colorHex: const Value('#00796B'),
              teacherName: const Value('Prof. Sharma'),
              category: const Value('academic'),
              targetAttendancePercent: const Value(75.0),
              initialAttended: const Value(14),
              initialTotal: const Value(16),
              credits: const Value(4.0),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await _db.into(_db.subjects).insert(
            SubjectsCompanion.insert(
              id: sub2Id,
              name: 'Database Management Systems',
              code: const Value('CS302'),
              colorHex: const Value('#1976D2'),
              teacherName: const Value('Dr. Patel'),
              category: const Value('academic'),
              targetAttendancePercent: const Value(75.0),
              initialAttended: const Value(11),
              initialTotal: const Value(15),
              credits: const Value(4.0),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await _db.into(_db.subjects).insert(
            SubjectsCompanion.insert(
              id: sub3Id,
              name: 'Placement Aptitude Prep',
              code: const Value('PL101'),
              colorHex: const Value('#ED9B16'),
              category: const Value('placement'),
              targetAttendancePercent: const Value(80.0),
              initialAttended: const Value(8),
              initialTotal: const Value(10),
              credits: const Value(2.0),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _db.into(_db.timetableSlots).insert(
            TimetableSlotsCompanion.insert(
              id: _uuid.v4(),
              subjectId: sub1Id,
              dayOfWeek: todayWeekday,
              startTimeMinutes: 9 * 60 + 30,
              endTimeMinutes: 10 * 60 + 30,
              room: const Value('LH-204'),
              slotType: const Value('lecture'),
              updatedAt: now,
            ),
          );
      await _db.into(_db.timetableSlots).insert(
            TimetableSlotsCompanion.insert(
              id: _uuid.v4(),
              subjectId: sub2Id,
              dayOfWeek: todayWeekday,
              startTimeMinutes: 11 * 60,
              endTimeMinutes: 12 * 60,
              room: const Value('Lab-3'),
              slotType: const Value('lab'),
              updatedAt: now,
            ),
          );

      await _db.into(_db.tasks).insert(
            TasksCompanion.insert(
              id: _uuid.v4(),
              subjectId: Value(sub1Id),
              title: 'Solve 5 Binary Tree recursion problems',
              dueDateTime: Value(DateTime.now().add(const Duration(hours: 6)).toUtc()),
              priority: const Value('high'),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await _db.into(_db.tasks).insert(
            TasksCompanion.insert(
              id: _uuid.v4(),
              subjectId: Value(sub2Id),
              title: 'Revise BCNF & Transaction ACID notes',
              dueDateTime: Value(DateTime.now().add(const Duration(days: 1)).toUtc()),
              priority: const Value('medium'),
              repeatRule: const Value('weekly'),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _db.into(_db.exams).insert(
            ExamsCompanion.insert(
              id: exam1Id,
              subjectId: Value(sub1Id),
              title: 'Mid-Semester DSA Exam',
              examDateTime: DateTime.now().add(const Duration(days: 12)).toUtc(),
              venue: const Value('Main Auditorium'),
              maxMarks: const Value(50.0),
              weightagePercent: const Value(30.0),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await _db.into(_db.syllabusTopics).insert(
            SyllabusTopicsCompanion.insert(
              id: _uuid.v4(),
              examId: exam1Id,
              title: 'Trees, BST & AVL Rotations',
              sortOrder: const Value(0),
            ),
          );
      await _db.into(_db.syllabusTopics).insert(
            SyllabusTopicsCompanion.insert(
              id: _uuid.v4(),
              examId: exam1Id,
              title: 'Graph Traversals (BFS / DFS) & Shortest Paths',
              sortOrder: const Value(1),
            ),
          );
    });
  }
}
