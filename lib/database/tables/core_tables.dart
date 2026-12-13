import 'package:drift/drift.dart';

/// 1. Subjects
class Subjects extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get code => text().withDefault(const Constant(''))();
  TextColumn get colorHex => text().withDefault(const Constant('#00796B'))();
  TextColumn get teacherName => text().nullable()();
  TextColumn get category => text().withDefault(const Constant('academic'))();
  RealColumn get targetAttendancePercent =>
      real().withDefault(const Constant(75.0))();
  IntColumn get initialAttended => integer().withDefault(const Constant(0))();
  IntColumn get initialTotal => integer().withDefault(const Constant(0))();
  RealColumn get credits => real().withDefault(const Constant(0.0))();
  IntColumn get weeklyTargetMinutes =>
      integer().withDefault(const Constant(0))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 2. TimetableSlots
class TimetableSlots extends Table {
  TextColumn get id => text()();
  TextColumn get subjectId =>
      text().references(Subjects, #id, onDelete: KeyAction.cascade)();
  IntColumn get dayOfWeek => integer()(); // 1=Mon .. 7=Sun
  IntColumn get startTimeMinutes => integer()(); // 0..1439
  IntColumn get endTimeMinutes => integer()(); // > startTimeMinutes
  TextColumn get title => text().nullable()(); // Kaam / Activity title
  TextColumn get detail => text().nullable()(); // Detailed notes
  TextColumn get room => text().nullable()();
  TextColumn get slotType => text().withDefault(const Constant('lecture'))();
  TextColumn get weekParity => text().withDefault(const Constant('all'))();
  TextColumn get batchTag => text().nullable()();
  IntColumn get reminderMinutesBefore =>
      integer().withDefault(const Constant(10))();
  BoolColumn get autoSilent => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 3. AttendanceLogs (partial unique indexes created in AppDatabase.onCreate)
class AttendanceLogs extends Table {
  TextColumn get id => text()();
  TextColumn get subjectId =>
      text().references(Subjects, #id, onDelete: KeyAction.cascade)();
  TextColumn get slotId =>
      text().nullable().references(TimetableSlots, #id, onDelete: KeyAction.setNull)();
  TextColumn get date => text()(); // YYYY-MM-DD local date key
  TextColumn get status => text()(); // present, absent, cancelled
  TextColumn get note => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 4. Tasks
class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get subjectId =>
      text().nullable().references(Subjects, #id, onDelete: KeyAction.setNull)();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get dueDateTime => dateTime().nullable()();
  TextColumn get priority => text().withDefault(const Constant('medium'))();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  TextColumn get repeatRule => text().withDefault(const Constant('none'))();
  TextColumn get repeatConfiguration => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 5. Subtasks
class Subtasks extends Table {
  TextColumn get id => text()();
  TextColumn get taskId =>
      text().references(Tasks, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 6. Exams
class Exams extends Table {
  TextColumn get id => text()();
  TextColumn get subjectId =>
      text().nullable().references(Subjects, #id, onDelete: KeyAction.setNull)();
  TextColumn get title => text().withLength(min: 1, max: 150)();
  DateTimeColumn get examDateTime => dateTime()();
  TextColumn get venue => text().nullable()();
  RealColumn get maxMarks => real().withDefault(const Constant(100.0))();
  RealColumn get obtainedMarks => real().nullable()();
  RealColumn get weightagePercent =>
      real().withDefault(const Constant(100.0))();
  BoolColumn get remindersEnabled =>
      boolean().withDefault(const Constant(true))();
  TextColumn get reminderOffsetsJson =>
      text().withDefault(const Constant('[10080,1440,60]'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 7. SyllabusTopics
class SyllabusTopics extends Table {
  TextColumn get id => text()();
  TextColumn get examId =>
      text().references(Exams, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  IntColumn get revisionStage => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastRevisedAt => dateTime().nullable()();
  DateTimeColumn get nextRevisionDate => dateTime().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 8. MockTestLogs
class MockTestLogs extends Table {
  TextColumn get id => text()();
  TextColumn get examId =>
      text().references(Exams, #id, onDelete: KeyAction.cascade)();
  TextColumn get testName => text().withLength(min: 1, max: 150)();
  RealColumn get score => real()();
  RealColumn get maxScore => real()();
  RealColumn get accuracyPercent => real()();
  DateTimeColumn get testDate => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 9. Semesters
class Semesters extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get academicYear => text().withDefault(const Constant(''))();
  TextColumn get calculationPreset =>
      text().withDefault(const Constant('generic_10'))();
  RealColumn get sgpa => real().withDefault(const Constant(0.0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 10. SemesterCourses
class SemesterCourses extends Table {
  TextColumn get id => text()();
  TextColumn get semesterId =>
      text().references(Semesters, #id, onDelete: KeyAction.cascade)();
  TextColumn get courseName => text().withLength(min: 1, max: 120)();
  TextColumn get courseCode => text().withDefault(const Constant(''))();
  RealColumn get credits => real()();
  TextColumn get grade => text()();
  RealColumn get gradePoints => real()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 11. QuestionSets
class QuestionSets extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get category => text()();
  TextColumn get topic => text()();
  TextColumn get difficulty => text().withDefault(const Constant('medium'))();
  IntColumn get totalQuestions => integer().withDefault(const Constant(0))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  BoolColumn get isDownloaded => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 12. Questions
class Questions extends Table {
  TextColumn get id => text()();
  TextColumn get questionSetId =>
      text().references(QuestionSets, #id, onDelete: KeyAction.cascade)();
  TextColumn get questionText => text()();
  TextColumn get questionType =>
      text().withDefault(const Constant('mcq_single'))();
  TextColumn get optionsJson => text()();
  TextColumn get correctAnswerJson => text()();
  TextColumn get explanation => text()();
  RealColumn get marks => real().withDefault(const Constant(1.0))();
  RealColumn get negativeMarks => real().withDefault(const Constant(0.0))();
  TextColumn get difficulty => text().withDefault(const Constant('medium'))();
  TextColumn get topic => text()();
  TextColumn get source =>
      text().withDefault(const Constant('Kaksha Bank'))();
  BoolColumn get isBookmarked => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 13. PracticeAttempts
class PracticeAttempts extends Table {
  TextColumn get id => text()();
  TextColumn get questionId =>
      text().references(Questions, #id, onDelete: KeyAction.cascade)();
  TextColumn get sessionBatchId => text().nullable()();
  TextColumn get selectedAnswerJson => text()();
  BoolColumn get isCorrect => boolean()();
  IntColumn get timeTakenSeconds => integer().withDefault(const Constant(0))();
  DateTimeColumn get attemptedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 14. Roadmaps
class Roadmaps extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  TextColumn get category => text()();
  IntColumn get totalSteps => integer().withDefault(const Constant(0))();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 15. RoadmapSteps
class RoadmapSteps extends Table {
  TextColumn get id => text()();
  TextColumn get roadmapId =>
      text().references(Roadmaps, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get description => text()();
  TextColumn get notes => text().nullable()();
  TextColumn get prerequisites => text().nullable()();
  IntColumn get sortOrder => integer()();
  IntColumn get estimatedMinutes => integer().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  BoolColumn get isBookmarked => boolean().withDefault(const Constant(false))();
  TextColumn get relatedQuestionSetId => text()
      .nullable()
      .references(QuestionSets, #id, onDelete: KeyAction.setNull)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 16. Cheatsheets
class Cheatsheets extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get category => text()();
  TextColumn get markdownContent => text()();
  TextColumn get imageUrl => text().nullable()();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 17. Attachments
class Attachments extends Table {
  TextColumn get id => text()();
  TextColumn get parentType => text()();
  TextColumn get parentId => text()();
  TextColumn get title => text()();
  TextColumn get localPath => text().nullable()();
  TextColumn get cloudinaryUrl => text().nullable()();
  TextColumn get fileType => text()();
  DateTimeColumn get uploadedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 18. FocusSessions
class FocusSessions extends Table {
  TextColumn get id => text()();
  TextColumn get subjectId =>
      text().nullable().references(Subjects, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime().nullable()();
  IntColumn get durationMinutes => integer()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  TextColumn get sessionType => text().withDefault(const Constant('pomodoro'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 19. BlockedApps
class BlockedApps extends Table {
  TextColumn get id => text()();
  TextColumn get packageName => text().unique()();
  TextColumn get appLabel => text()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  TextColumn get category => text().withDefault(const Constant('custom'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Supporting 20. UserProfiles
class UserProfiles extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text()();
  TextColumn get usageType => text()();
  TextColumn get institutionName => text().nullable()();
  TextColumn get courseOrClass => text().nullable()();
  TextColumn get semester => text().nullable()();
  TextColumn get academicYear => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Supporting 21. DailyGoals
class DailyGoals extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  IntColumn get targetCount => integer().withDefault(const Constant(1))();
  IntColumn get completedCount => integer().withDefault(const Constant(0))();
  TextColumn get date => text()(); // YYYY-MM-DD
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Supporting 22. DeletedRecords (Phase 4 Sync Tombstones)
class DeletedRecords extends Table {
  TextColumn get id => text()();
  TextColumn get tableNameCol => text()();
  TextColumn get recordId => text()();
  DateTimeColumn get deletedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Supporting 23. SyncMetadata (Phase 4)
class SyncMetadata extends Table {
  TextColumn get tableNameCol => text()();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  TextColumn get status => text().withDefault(const Constant('idle'))();

  @override
  Set<Column> get primaryKey => {tableNameCol};
}

/// Supporting 24. NotificationLogs
class NotificationLogs extends Table {
  IntColumn get notificationId => integer()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  DateTimeColumn get scheduledAtUtc => dateTime()();

  @override
  Set<Column> get primaryKey => {notificationId};
}
