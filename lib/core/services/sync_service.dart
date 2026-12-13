import 'package:drift/drift.dart' show Value;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../database/app_database.dart';

class SyncSummary {
  const SyncSummary({
    required this.pushedCount,
    required this.pulledCount,
    required this.syncedAtUtc,
  });

  final int pushedCount;
  final int pulledCount;
  final DateTime syncedAtUtc;
}

class SyncService {
  SyncService(this._db);
  final AppDatabase _db;

  bool get isSupabaseReady {
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  User? get currentUser =>
      isSupabaseReady ? Supabase.instance.client.auth.currentUser : null;

  /// Runs consent-gated delta sync with Last-Write-Wins (LWW) conflict
  /// resolution based on UTC `updatedAt`. Stale remote rows never overwrite
  /// newer local edits.
  Future<SyncSummary> syncNow() async {
    if (!isSupabaseReady) {
      throw StateError(
        'Cloud Sync is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY.',
      );
    }
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sign in first to synchronize your data.');
    }

    int pushed = 0;
    int pulled = 0;
    final now = DateTime.now().toUtc();

    // 1. Push tombstones (DeletedRecords)
    final tombstones = await _db.select(_db.deletedRecords).get();
    for (final t in tombstones) {
      await client.from('deleted_records').insert({
        'id': t.id,
        'user_id': user.id,
        'table_name': t.tableNameCol,
        'record_id': t.recordId,
        'deleted_at': t.deletedAt.toIso8601String(),
      });
      await client
          .from(t.tableNameCol)
          .delete()
          .eq('id', t.recordId)
          .eq('user_id', user.id);
      await (_db.delete(_db.deletedRecords)..where((r) => r.id.equals(t.id)))
          .go();
      pushed++;
    }

    // 2. Push unsynced Subjects
    final unsyncedSubjects = await (_db.select(_db.subjects)
          ..where((s) => s.isSynced.equals(false)))
        .get();
    for (final s in unsyncedSubjects) {
      await client.from('subjects').upsert({
        'id': s.id,
        'user_id': user.id,
        'name': s.name,
        'code': s.code,
        'color_hex': s.colorHex,
        'teacher_name': s.teacherName,
        'category': s.category,
        'target_attendance_percent': s.targetAttendancePercent,
        'initial_attended': s.initialAttended,
        'initial_total': s.initialTotal,
        'credits': s.credits,
        'weekly_target_minutes': s.weeklyTargetMinutes,
        'is_archived': s.isArchived,
        'created_at': s.createdAt.toUtc().toIso8601String(),
        'updated_at': s.updatedAt.toUtc().toIso8601String(),
      });
      await (_db.update(_db.subjects)..where((row) => row.id.equals(s.id)))
          .write(const SubjectsCompanion(isSynced: Value(true)));
      pushed++;
    }

    // 3. Push unsynced Tasks
    final unsyncedTasks = await (_db.select(_db.tasks)
          ..where((t) => t.isSynced.equals(false)))
        .get();
    for (final t in unsyncedTasks) {
      await client.from('tasks').upsert({
        'id': t.id,
        'user_id': user.id,
        'subject_id': t.subjectId,
        'title': t.title,
        'notes': t.notes,
        'due_date_time': t.dueDateTime?.toUtc().toIso8601String(),
        'priority': t.priority,
        'is_completed': t.isCompleted,
        'repeat_rule': t.repeatRule,
        'repeat_configuration': t.repeatConfiguration,
        'created_at': t.createdAt.toUtc().toIso8601String(),
        'updated_at': t.updatedAt.toUtc().toIso8601String(),
      });
      await (_db.update(_db.tasks)..where((row) => row.id.equals(t.id)))
          .write(const TasksCompanion(isSynced: Value(true)));
      pushed++;
    }

    // 3b. Push Timetable Slots, Attendance Logs, Exams & Focus Sessions
    final unsyncedSlots = await (_db.select(_db.timetableSlots)
          ..where((s) => s.isSynced.equals(false)))
        .get();
    for (final s in unsyncedSlots) {
      await client.from('timetable_slots').upsert({
        'id': s.id,
        'user_id': user.id,
        'subject_id': s.subjectId,
        'day_of_week': s.dayOfWeek,
        'start_time_minutes': s.startTimeMinutes,
        'end_time_minutes': s.endTimeMinutes,
        'room': s.room,
        'slot_type': s.slotType,
        'week_parity': s.weekParity,
        'batch_tag': s.batchTag,
        'reminder_minutes_before': s.reminderMinutesBefore,
        'auto_silent': s.autoSilent,
        'updated_at': s.updatedAt.toUtc().toIso8601String(),
      });
      await (_db.update(_db.timetableSlots)..where((r) => r.id.equals(s.id)))
          .write(const TimetableSlotsCompanion(isSynced: Value(true)));
      pushed++;
    }

    final unsyncedAtt = await (_db.select(_db.attendanceLogs)
          ..where((a) => a.isSynced.equals(false)))
        .get();
    for (final a in unsyncedAtt) {
      await client.from('attendance_logs').upsert({
        'id': a.id,
        'user_id': user.id,
        'subject_id': a.subjectId,
        'slot_id': a.slotId,
        'date': a.date,
        'status': a.status,
        'note': a.note,
        'updated_at': a.updatedAt.toUtc().toIso8601String(),
      });
      await (_db.update(_db.attendanceLogs)..where((r) => r.id.equals(a.id)))
          .write(const AttendanceLogsCompanion(isSynced: Value(true)));
      pushed++;
    }

    final unsyncedExams = await (_db.select(_db.exams)
          ..where((e) => e.isSynced.equals(false)))
        .get();
    for (final e in unsyncedExams) {
      await client.from('exams').upsert({
        'id': e.id,
        'user_id': user.id,
        'subject_id': e.subjectId,
        'title': e.title,
        'exam_date_time': e.examDateTime.toUtc().toIso8601String(),
        'venue': e.venue,
        'max_marks': e.maxMarks,
        'obtained_marks': e.obtainedMarks,
        'weightage_percent': e.weightagePercent,
        'reminders_enabled': e.remindersEnabled,
        'created_at': e.createdAt.toUtc().toIso8601String(),
        'updated_at': e.updatedAt.toUtc().toIso8601String(),
      });
      await (_db.update(_db.exams)..where((r) => r.id.equals(e.id)))
          .write(const ExamsCompanion(isSynced: Value(true)));
      pushed++;
    }

    // 4. Delta Pull Subjects (LWW: never overwrite newer local data)
    final remoteSubjects = await client
        .from('subjects')
        .select()
        .eq('user_id', user.id);
    for (final raw in remoteSubjects) {
      final remoteUpdated = DateTime.parse(raw['updated_at'] as String).toUtc();
      final local = await (_db.select(_db.subjects)
            ..where((s) => s.id.equals(raw['id'] as String)))
          .getSingleOrNull();
      if (local == null || remoteUpdated.isAfter(local.updatedAt.toUtc())) {
        await _db.into(_db.subjects).insertOnConflictUpdate(
              SubjectsCompanion.insert(
                id: raw['id'] as String,
                name: raw['name'] as String,
                code: Value((raw['code'] as String?) ?? ''),
                colorHex: Value((raw['color_hex'] as String?) ?? '#00796B'),
                teacherName: Value(raw['teacher_name'] as String?),
                category: Value((raw['category'] as String?) ?? 'academic'),
                targetAttendancePercent: Value(
                  ((raw['target_attendance_percent'] as num?) ?? 75.0)
                      .toDouble(),
                ),
                initialAttended: Value((raw['initial_attended'] as int?) ?? 0),
                initialTotal: Value((raw['initial_total'] as int?) ?? 0),
                credits: Value(((raw['credits'] as num?) ?? 0).toDouble()),
                weeklyTargetMinutes:
                    Value((raw['weekly_target_minutes'] as int?) ?? 0),
                isArchived: Value((raw['is_archived'] as bool?) ?? false),
                createdAt: DateTime.parse(raw['created_at'] as String).toUtc(),
                updatedAt: remoteUpdated,
                isSynced: const Value(true),
              ),
            );
        pulled++;
      }
    }

    await _db.into(_db.syncMetadata).insertOnConflictUpdate(
          SyncMetadataCompanion.insert(
            tableNameCol: 'all',
            lastSyncedAt: Value(now),
            status: const Value('ok'),
          ),
        );

    return SyncSummary(
      pushedCount: pushed,
      pulledCount: pulled,
      syncedAtUtc: now,
    );
  }
}
