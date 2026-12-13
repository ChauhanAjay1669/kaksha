import 'dart:convert';

import '../../database/app_database.dart';

class BackupValidationException implements Exception {
  BackupValidationException(this.message);
  final String message;

  @override
  String toString() => 'BackupValidationException: $message';
}

class BackupService {
  BackupService(this._db);
  final AppDatabase _db;

  static const int currentFormatVersion = 1;

  /// Exports all user data into a versioned JSON string.
  Future<String> exportToJson() async {
    final profiles = await _db.select(_db.userProfiles).get();
    final subjects = await _db.select(_db.subjects).get();
    final slots = await _db.select(_db.timetableSlots).get();
    final attendance = await _db.select(_db.attendanceLogs).get();
    final tasks = await _db.select(_db.tasks).get();
    final subtasks = await _db.select(_db.subtasks).get();
    final exams = await _db.select(_db.exams).get();
    final syllabus = await _db.select(_db.syllabusTopics).get();
    final mocks = await _db.select(_db.mockTestLogs).get();
    final semesters = await _db.select(_db.semesters).get();
    final courses = await _db.select(_db.semesterCourses).get();
    final goals = await _db.select(_db.dailyGoals).get();
    final cheatsheets = await _db.select(_db.cheatsheets).get();
    final roadmaps = await _db.select(_db.roadmaps).get();
    final roadmapSteps = await _db.select(_db.roadmapSteps).get();

    final payload = {
      'app': 'Kaksha',
      'formatVersion': currentFormatVersion,
      'schemaVersion': _db.schemaVersion,
      'exportedAtUtc': DateTime.now().toUtc().toIso8601String(),
      'data': {
        'userProfiles': profiles.map((e) => e.toJson()).toList(),
        'subjects': subjects.map((e) => e.toJson()).toList(),
        'timetableSlots': slots.map((e) => e.toJson()).toList(),
        'attendanceLogs': attendance.map((e) => e.toJson()).toList(),
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'subtasks': subtasks.map((e) => e.toJson()).toList(),
        'exams': exams.map((e) => e.toJson()).toList(),
        'syllabusTopics': syllabus.map((e) => e.toJson()).toList(),
        'mockTestLogs': mocks.map((e) => e.toJson()).toList(),
        'semesters': semesters.map((e) => e.toJson()).toList(),
        'semesterCourses': courses.map((e) => e.toJson()).toList(),
        'dailyGoals': goals.map((e) => e.toJson()).toList(),
        'cheatsheets': cheatsheets.map((e) => e.toJson()).toList(),
        'roadmaps': roadmaps.map((e) => e.toJson()).toList(),
        'roadmapSteps': roadmapSteps.map((e) => e.toJson()).toList(),
      },
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Validates [jsonString] completely in memory before modifying the database.
  /// Never destroys existing data if validation or parsing fails.
  Map<String, dynamic> validateBackupJson(String jsonString) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonString);
    } catch (_) {
      throw BackupValidationException('Invalid JSON file.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw BackupValidationException('Backup root must be a JSON object.');
    }
    if (decoded['app'] != 'Kaksha') {
      throw BackupValidationException('Not a valid Kaksha backup file.');
    }
    final formatVersion = decoded['formatVersion'];
    if (formatVersion is! int || formatVersion > currentFormatVersion) {
      throw BackupValidationException(
        'Unsupported backup format version: $formatVersion',
      );
    }
    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw BackupValidationException('Missing "data" section in backup.');
    }
    const requiredLists = ['subjects', 'tasks', 'exams'];
    for (final key in requiredLists) {
      if (data[key] != null && data[key] is! List) {
        throw BackupValidationException('Invalid "$key" format in backup.');
      }
    }
    return data;
  }

  /// Validates and restores backup atomically inside a single transaction.
  Future<void> importFromJson(String jsonString) async {
    final data = validateBackupJson(jsonString);

    // Pre-parse all rows in memory before touching existing DB rows.
    final profiles = _parseList(data['userProfiles'], UserProfile.fromJson);
    final subjects = _parseList(data['subjects'], Subject.fromJson);
    final slots = _parseList(data['timetableSlots'], TimetableSlot.fromJson);
    final attendance =
        _parseList(data['attendanceLogs'], AttendanceLog.fromJson);
    final tasks = _parseList(data['tasks'], Task.fromJson);
    final subtasks = _parseList(data['subtasks'], Subtask.fromJson);
    final exams = _parseList(data['exams'], Exam.fromJson);
    final syllabus = _parseList(data['syllabusTopics'], SyllabusTopic.fromJson);
    final mocks = _parseList(data['mockTestLogs'], MockTestLog.fromJson);
    final semesters = _parseList(data['semesters'], Semester.fromJson);
    final courses =
        _parseList(data['semesterCourses'], SemesterCourse.fromJson);
    final goals = _parseList(data['dailyGoals'], DailyGoal.fromJson);
    final cheatsheets = _parseList(data['cheatsheets'], Cheatsheet.fromJson);
    final roadmaps = _parseList(data['roadmaps'], Roadmap.fromJson);
    final roadmapSteps =
        _parseList(data['roadmapSteps'], RoadmapStep.fromJson);

    await _db.transaction(() async {
      await _db.clearAllUserData(keepBundledContent: true);

      for (final row in profiles) {
        await _db.into(_db.userProfiles).insertOnConflictUpdate(row);
      }
      for (final row in subjects) {
        await _db.into(_db.subjects).insertOnConflictUpdate(row);
      }
      for (final row in slots) {
        await _db.into(_db.timetableSlots).insertOnConflictUpdate(row);
      }
      for (final row in attendance) {
        await _db.into(_db.attendanceLogs).insertOnConflictUpdate(row);
      }
      for (final row in tasks) {
        await _db.into(_db.tasks).insertOnConflictUpdate(row);
      }
      for (final row in subtasks) {
        await _db.into(_db.subtasks).insertOnConflictUpdate(row);
      }
      for (final row in exams) {
        await _db.into(_db.exams).insertOnConflictUpdate(row);
      }
      for (final row in syllabus) {
        await _db.into(_db.syllabusTopics).insertOnConflictUpdate(row);
      }
      for (final row in mocks) {
        await _db.into(_db.mockTestLogs).insertOnConflictUpdate(row);
      }
      for (final row in semesters) {
        await _db.into(_db.semesters).insertOnConflictUpdate(row);
      }
      for (final row in courses) {
        await _db.into(_db.semesterCourses).insertOnConflictUpdate(row);
      }
      for (final row in goals) {
        await _db.into(_db.dailyGoals).insertOnConflictUpdate(row);
      }
      for (final row in cheatsheets) {
        await _db.into(_db.cheatsheets).insertOnConflictUpdate(row);
      }
      for (final row in roadmaps) {
        await _db.into(_db.roadmaps).insertOnConflictUpdate(row);
      }
      for (final row in roadmapSteps) {
        await _db.into(_db.roadmapSteps).insertOnConflictUpdate(row);
      }
    });
  }

  List<T> _parseList<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (raw == null) return const [];
    if (raw is! List) {
      throw BackupValidationException('Expected list in backup data.');
    }
    try {
      return raw
          .map((e) => fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw BackupValidationException('Malformed record in backup: $e');
    }
  }
}
