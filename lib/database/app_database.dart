import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/core_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Subjects,
    TimetableSlots,
    AttendanceLogs,
    Tasks,
    Subtasks,
    Exams,
    SyllabusTopics,
    MockTestLogs,
    Semesters,
    SemesterCourses,
    QuestionSets,
    Questions,
    PracticeAttempts,
    Roadmaps,
    RoadmapSteps,
    Cheatsheets,
    Attachments,
    FocusSessions,
    BlockedApps,
    UserProfiles,
    DailyGoals,
    DeletedRecords,
    SyncMetadata,
    NotificationLogs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createIndexes();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(timetableSlots, timetableSlots.title);
            await m.addColumn(timetableSlots, timetableSlots.detail);
          }
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

  Future<void> _createIndexes() async {
    const statements = [
      'CREATE INDEX IF NOT EXISTS idx_timetable_day ON timetable_slots(day_of_week, start_time_minutes);',
      'CREATE INDEX IF NOT EXISTS idx_timetable_subject ON timetable_slots(subject_id);',
      'CREATE INDEX IF NOT EXISTS idx_attendance_subject_date ON attendance_logs(subject_id, date);',
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_attendance_slot_unique ON attendance_logs(subject_id, slot_id, date) WHERE slot_id IS NOT NULL;',
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_attendance_manual_unique ON attendance_logs(subject_id, date) WHERE slot_id IS NULL;',
      'CREATE INDEX IF NOT EXISTS idx_tasks_due_completed ON tasks(is_completed, due_date_time);',
      'CREATE INDEX IF NOT EXISTS idx_tasks_subject ON tasks(subject_id);',
      'CREATE INDEX IF NOT EXISTS idx_subtasks_task ON subtasks(task_id, sort_order);',
      'CREATE INDEX IF NOT EXISTS idx_exams_date ON exams(exam_date_time);',
      'CREATE INDEX IF NOT EXISTS idx_syllabus_revision ON syllabus_topics(next_revision_date, is_completed);',
      'CREATE INDEX IF NOT EXISTS idx_questions_set ON questions(question_set_id);',
      'CREATE INDEX IF NOT EXISTS idx_questions_topic_diff ON questions(topic, difficulty);',
      'CREATE INDEX IF NOT EXISTS idx_attempts_question ON practice_attempts(question_id, attempted_at);',
      'CREATE INDEX IF NOT EXISTS idx_attempts_batch ON practice_attempts(session_batch_id);',
      'CREATE INDEX IF NOT EXISTS idx_cheatsheets_cat_pin ON cheatsheets(category, is_pinned);',
      'CREATE INDEX IF NOT EXISTS idx_focus_start ON focus_sessions(start_time);',
    ];
    for (final sql in statements) {
      await customStatement(sql);
    }
  }

  /// Clears all local user data while preserving bundled offline study content
  /// if [keepBundledContent] is true.
  Future<void> clearAllUserData({bool keepBundledContent = false}) async {
    await transaction(() async {
      await delete(notificationLogs).go();
      await delete(dailyGoals).go();
      await delete(focusSessions).go();
      await delete(blockedApps).go();
      await delete(attachments).go();
      await delete(practiceAttempts).go();
      await delete(semesterCourses).go();
      await delete(semesters).go();
      await delete(mockTestLogs).go();
      await delete(syllabusTopics).go();
      await delete(exams).go();
      await delete(subtasks).go();
      await delete(tasks).go();
      await delete(attendanceLogs).go();
      await delete(timetableSlots).go();
      await delete(subjects).go();
      await delete(userProfiles).go();
      await delete(deletedRecords).go();
      await delete(syncMetadata).go();
      if (!keepBundledContent) {
        await delete(roadmapSteps).go();
        await delete(roadmaps).go();
        await delete(questions).go();
        await delete(questionSets).go();
        await delete(cheatsheets).go();
      }
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'kaksha.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
