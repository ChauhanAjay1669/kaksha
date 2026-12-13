import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaksha/core/services/backup_service.dart';
import 'package:kaksha/database/app_database.dart';

void main() {
  late AppDatabase db;
  late BackupService backup;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    backup = BackupService(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('subjects, attendance partial unique constraint, and cascade delete',
      () async {
    final now = DateTime.now().toUtc();
    await db.into(db.subjects).insert(
          SubjectsCompanion.insert(
            id: 'sub-1',
            name: 'Operating Systems',
            createdAt: now,
            updatedAt: now,
          ),
        );

    await db.into(db.timetableSlots).insert(
          TimetableSlotsCompanion.insert(
            id: 'slot-1',
            subjectId: 'sub-1',
            dayOfWeek: 1,
            startTimeMinutes: 540,
            endTimeMinutes: 600,
            updatedAt: now,
          ),
        );

    await db.into(db.attendanceLogs).insert(
          AttendanceLogsCompanion.insert(
            id: 'att-1',
            subjectId: 'sub-1',
            slotId: const Value('slot-1'),
            date: '2026-12-13',
            status: 'present',
            updatedAt: now,
          ),
        );

    // Duplicate (subjectId, slotId, date) must fail via partial unique index
    await expectLater(
      db.into(db.attendanceLogs).insert(
            AttendanceLogsCompanion.insert(
              id: 'att-dup',
              subjectId: 'sub-1',
              slotId: const Value('slot-1'),
              date: '2026-12-13',
              status: 'absent',
              updatedAt: now,
            ),
          ),
      throwsException,
    );

    // Subtask cascade delete
    await db.into(db.tasks).insert(
          TasksCompanion.insert(
            id: 'task-1',
            title: 'Lab Assignment',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.subtasks).insert(
          SubtasksCompanion.insert(
            id: 'st-1',
            taskId: 'task-1',
            title: 'Write report',
          ),
        );
    await (db.delete(db.tasks)..where((t) => t.id.equals('task-1'))).go();
    final remainingSubtasks = await db.select(db.subtasks).get();
    expect(remainingSubtasks, isEmpty);
  });

  test('backup export, invalid backup rejection, and atomic restore', () async {
    final now = DateTime.now().toUtc();
    await db.into(db.subjects).insert(
          SubjectsCompanion.insert(
            id: 'sub-keep',
            name: 'DBMS',
            createdAt: now,
            updatedAt: now,
          ),
        );

    final exported = await backup.exportToJson();
    expect(exported.contains('DBMS'), isTrue);

    // Invalid JSON must throw and preserve existing data
    await expectLater(
      backup.importFromJson('{"app":"OtherApp"}'),
      throwsA(isA<BackupValidationException>()),
    );
    final stillThere = await db.select(db.subjects).get();
    expect(stillThere.length, 1);

    // Clear and restore
    await db.clearAllUserData();
    expect(await db.select(db.subjects).get(), isEmpty);

    await backup.importFromJson(exported);
    final restored = await db.select(db.subjects).get();
    expect(restored.length, 1);
    expect(restored.first.name, 'DBMS');
  });
}
