# Kaksha — Local Database Architecture (Drift / SQLite)

SQLite via **Drift** is the primary source of truth. All 19 core tables and supporting tables use **UUID v4 strings** as primary keys, **UTC epoch/DateTime timestamps**, **foreign keys (`PRAGMA foreign_keys = ON`)**, and **indexed queries** for budget 4 GB RAM Android devices.

---

## 1. Entity-Relationship Diagram

```mermaid
erDiagram
    Subjects ||--o{ TimetableSlots : has
    Subjects ||--o{ AttendanceLogs : tracks
    TimetableSlots ||--o{ AttendanceLogs : optional_slot
    Subjects ||--o{ Tasks : categorizes
    Tasks ||--o{ Subtasks : contains
    Subjects ||--o{ Exams : has
    Exams ||--o{ SyllabusTopics : covers
    Exams ||--o{ MockTestLogs : records
    Semesters ||--o{ SemesterCourses : contains
    QuestionSets ||--o{ Questions : contains
    Questions ||--o{ PracticeAttempts : logs
    Roadmaps ||--o{ RoadmapSteps : defines
    QuestionSets ||--o{ RoadmapSteps : optional_practice
    Subjects ||--o{ FocusSessions : tracks
```

---

## 2. Complete Drift Table Definitions

> **Conventions:**
> - `id`: `TextColumn` (UUID v4, 36 chars, primary key).
> - `createdAt` / `updatedAt`: `DateTimeColumn` stored in UTC (`DateTime.now().toUtc()`).
> - `isSynced`: `BoolColumn` defaulting to `false` (for Phase 4 delta sync).
> - `isDeleted`: Soft-delete flag or paired with `DeletedRecords` tombstone table for Phase 4 sync.

### Core Tables (19 Required)

#### 1. `subjects`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `remoteId` | `text().nullable()` | | Server UUID if synced |
| `name` | `text().withLength(min: 1, max: 120)` | NOT NULL | |
| `code` | `text().withDefault(const Constant(''))` | NOT NULL | e.g. CS301 |
| `colorHex` | `text().withDefault(const Constant('#00796B'))` | NOT NULL | |
| `teacherName` | `text().nullable()` | | |
| `category` | `text().withDefault(const Constant('academic'))` | NOT NULL | `academic`, `placement`, `competitive`, `personal` |
| `targetAttendancePercent` | `real().withDefault(const Constant(75.0))` | CHECK 0..100 | |
| `initialAttended` | `integer().withDefault(const Constant(0))` | CHECK >= 0 | |
| `initialTotal` | `integer().withDefault(const Constant(0))` | CHECK >= initialAttended | |
| `credits` | `real().withDefault(const Constant(0.0))` | CHECK >= 0 | |
| `weeklyTargetMinutes` | `integer().withDefault(const Constant(0))` | CHECK >= 0 | |
| `isArchived` | `boolean().withDefault(const Constant(false))` | NOT NULL | |
| `createdAt` | `dateTime()` | NOT NULL | UTC |
| `updatedAt` | `dateTime()` | NOT NULL | UTC |
| `isSynced` | `boolean().withDefault(const Constant(false))` | NOT NULL | |

#### 2. `timetable_slots`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `subjectId` | `text().references(Subjects, #id, onDelete: KeyAction.cascade)` | NOT NULL | FK |
| `dayOfWeek` | `integer()` | CHECK 1..7 | 1 = Mon, 7 = Sun |
| `startTimeMinutes` | `integer()` | CHECK 0..1439 | Minutes from midnight |
| `endTimeMinutes` | `integer()` | CHECK > startTimeMinutes | Minutes from midnight |
| `room` | `text().nullable()` | | Classroom / Lab |
| `slotType` | `text().withDefault(const Constant('lecture'))` | NOT NULL | `lecture`, `lab`, `self_study` |
| `weekParity` | `text().withDefault(const Constant('all'))` | NOT NULL | `all`, `week_a`, `week_b` |
| `batchTag` | `text().nullable()` | | Optional lab batch |
| `reminderMinutesBefore` | `integer().withDefault(const Constant(10))` | CHECK >= 0 | |
| `autoSilent` | `boolean().withDefault(const Constant(false))` | NOT NULL | Phase 2 |
| `updatedAt` | `dateTime()` | NOT NULL | UTC |
| `isSynced` | `boolean().withDefault(const Constant(false))` | NOT NULL | |

#### 3. `attendance_logs`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `subjectId` | `text().references(Subjects, #id, onDelete: KeyAction.cascade)` | NOT NULL | FK |
| `slotId` | `text().nullable().references(TimetableSlots, #id, onDelete: KeyAction.setNull)` | NULLABLE FK | Null for extra/manual classes |
| `date` | `text()` | NOT NULL | ISO `YYYY-MM-DD` local date key |
| `status` | `text()` | NOT NULL | `present`, `absent`, `cancelled` |
| `note` | `text().nullable()` | | |
| `updatedAt` | `dateTime()` | NOT NULL | UTC |
| `isSynced` | `boolean().withDefault(const Constant(false))` | NOT NULL | |

> **Unique Constraint Strategy for Nullable `slotId`:**
> In SQLite, `UNIQUE(subject_id, slot_id, date)` allows multiple `NULL` `slot_id` rows on the same date. To prevent duplicate extra/manual entries while allowing multiple *distinct* timetable slots on the same day, we enforce **two partial unique indexes** via `customStatement` in `onCreate`:
> 1. `CREATE UNIQUE INDEX idx_attendance_slot_unique ON attendance_logs(subject_id, slot_id, date) WHERE slot_id IS NOT NULL;`
> 2. `CREATE UNIQUE INDEX idx_attendance_manual_unique ON attendance_logs(subject_id, date) WHERE slot_id IS NULL;`

#### 4. `tasks`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `subjectId` | `text().nullable().references(Subjects, #id, onDelete: KeyAction.setNull)` | NULLABLE FK | |
| `title` | `text().withLength(min: 1, max: 200)` | NOT NULL | |
| `notes` | `text().nullable()` | | |
| `dueDateTime` | `dateTime().nullable()` | | UTC |
| `priority` | `text().withDefault(const Constant('medium'))` | NOT NULL | `low`, `medium`, `high` |
| `isCompleted` | `boolean().withDefault(const Constant(false))` | NOT NULL | |
| `repeatRule` | `text().withDefault(const Constant('none'))` | NOT NULL | `none`, `daily`, `weekly`, `custom` |
| `repeatConfiguration` | `text().nullable()` | | e.g. `{"interval":2,"unit":"days","weekdays":[1,3,5]}` |
| `createdAt` | `dateTime()` | NOT NULL | UTC |
| `updatedAt` | `dateTime()` | NOT NULL | UTC |
| `isSynced` | `boolean().withDefault(const Constant(false))` | NOT NULL | |

#### 5. `subtasks`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `taskId` | `text().references(Tasks, #id, onDelete: KeyAction.cascade)` | NOT NULL | Cascades on task delete |
| `title` | `text().withLength(min: 1, max: 200)` | NOT NULL | |
| `isDone` | `boolean().withDefault(const Constant(false))` | NOT NULL | |
| `sortOrder` | `integer().withDefault(const Constant(0))` | NOT NULL | |

#### 6. `exams`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `subjectId` | `text().nullable().references(Subjects, #id, onDelete: KeyAction.setNull)` | NULLABLE FK | |
| `title` | `text().withLength(min: 1, max: 150)` | NOT NULL | |
| `examDateTime` | `dateTime()` | NOT NULL | UTC |
| `venue` | `text().nullable()` | | |
| `maxMarks` | `real().withDefault(const Constant(100.0))` | CHECK > 0 | |
| `obtainedMarks` | `real().nullable()` | | |
| `weightagePercent` | `real().withDefault(const Constant(100.0))` | CHECK 0..100 | |
| `remindersEnabled` | `boolean().withDefault(const Constant(true))` | NOT NULL | |
| `reminderOffsetsJson` | `text().withDefault(const Constant('[10080,1440,60]'))` | NOT NULL | Minutes before (7d, 1d, 1h) |
| `createdAt` | `dateTime()` | NOT NULL | UTC |
| `updatedAt` | `dateTime()` | NOT NULL | UTC |
| `isSynced` | `boolean().withDefault(const Constant(false))` | NOT NULL | |

#### 7. `syllabus_topics`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `examId` | `text().references(Exams, #id, onDelete: KeyAction.cascade)` | NOT NULL | FK |
| `title` | `text().withLength(min: 1, max: 200)` | NOT NULL | |
| `isCompleted` | `boolean().withDefault(const Constant(false))` | NOT NULL | |
| `revisionStage` | `integer().withDefault(const Constant(0))` | NOT NULL | 0=none, 1=Day1, 2=Day3, 3=Day7, 4=Day21 |
| `lastRevisedAt` | `dateTime().nullable()` | | UTC |
| `nextRevisionDate` | `dateTime().nullable()` | | UTC |
| `sortOrder` | `integer().withDefault(const Constant(0))` | NOT NULL | |

#### 8. `mock_test_logs`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `examId` | `text().references(Exams, #id, onDelete: KeyAction.cascade)` | NOT NULL | FK |
| `testName` | `text().withLength(min: 1, max: 150)` | NOT NULL | |
| `score` | `real()` | NOT NULL | |
| `maxScore` | `real()` | CHECK > 0 | |
| `accuracyPercent` | `real()` | CHECK 0..100 | |
| `testDate` | `dateTime()` | NOT NULL | UTC |

#### 9. `semesters`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `name` | `text().withLength(min: 1, max: 80)` | NOT NULL | e.g. Semester 5 |
| `academicYear` | `text().withDefault(const Constant(''))` | NOT NULL | e.g. 2026-27 |
| `calculationPreset` | `text().withDefault(const Constant('generic_10'))` | NOT NULL | `generic_10`, `vtu`, `anna`, `custom` |
| `sgpa` | `real().withDefault(const Constant(0.0))` | NOT NULL | Cached calculation |
| `createdAt` | `dateTime()` | NOT NULL | UTC |
| `updatedAt` | `dateTime()` | NOT NULL | UTC |

#### 10. `semester_courses`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `semesterId` | `text().references(Semesters, #id, onDelete: KeyAction.cascade)` | NOT NULL | FK |
| `courseName` | `text().withLength(min: 1, max: 120)` | NOT NULL | |
| `courseCode` | `text().withDefault(const Constant(''))` | NOT NULL | |
| `credits` | `real()` | CHECK > 0 | |
| `grade` | `text()` | NOT NULL | e.g. `A+`, `O`, `S` |
| `gradePoints` | `real()` | CHECK >= 0 | |

#### 11. `question_sets`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `remoteId` | `text().nullable()` | | |
| `title` | `text()` | NOT NULL | |
| `description` | `text().withDefault(const Constant(''))` | NOT NULL | |
| `category` | `text()` | NOT NULL | `aptitude`, `reasoning`, `verbal`, `cs_core` |
| `topic` | `text()` | NOT NULL | |
| `difficulty` | `text().withDefault(const Constant('medium'))` | NOT NULL | `easy`, `medium`, `hard` |
| `totalQuestions` | `integer().withDefault(const Constant(0))` | NOT NULL | |
| `version` | `integer().withDefault(const Constant(1))` | NOT NULL | |
| `isDownloaded` | `boolean().withDefault(const Constant(true))` | NOT NULL | Bundled = true |
| `updatedAt` | `dateTime()` | NOT NULL | UTC |

#### 12. `questions`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `questionSetId` | `text().references(QuestionSets, #id, onDelete: KeyAction.cascade)` | NOT NULL | FK |
| `questionText` | `text()` | NOT NULL | |
| `questionType` | `text().withDefault(const Constant('mcq_single'))` | NOT NULL | `mcq_single`, `mcq_multi` |
| `optionsJson` | `text()` | NOT NULL | JSON array of options |
| `correctAnswerJson` | `text()` | NOT NULL | JSON index/array |
| `explanation` | `text()` | NOT NULL | |
| `marks` | `real().withDefault(const Constant(1.0))` | NOT NULL | |
| `negativeMarks` | `real().withDefault(const Constant(0.0))` | NOT NULL | |
| `difficulty` | `text().withDefault(const Constant('medium'))` | NOT NULL | |
| `topic` | `text()` | NOT NULL | |
| `source` | `text().withDefault(const Constant('Kaksha Bank'))` | NOT NULL | |
| `isBookmarked` | `boolean().withDefault(const Constant(false))` | NOT NULL | |

#### 13. `practice_attempts`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `questionId` | `text().references(Questions, #id, onDelete: KeyAction.cascade)` | NOT NULL | FK |
| `sessionBatchId` | `text().nullable()` | | Groups drill/timed-test attempts |
| `selectedAnswerJson` | `text()` | NOT NULL | |
| `isCorrect` | `boolean()` | NOT NULL | |
| `timeTakenSeconds` | `integer().withDefault(const Constant(0))` | NOT NULL | |
| `attemptedAt` | `dateTime()` | NOT NULL | UTC |

#### 14. `roadmaps`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `remoteId` | `text().nullable()` | | |
| `title` | `text()` | NOT NULL | |
| `description` | `text()` | NOT NULL | |
| `category` | `text()` | NOT NULL | `placement`, `python`, `data_analyst`, `web`, `custom` |
| `totalSteps` | `integer().withDefault(const Constant(0))` | NOT NULL | |
| `isCustom` | `boolean().withDefault(const Constant(false))` | NOT NULL | |
| `updatedAt` | `dateTime()` | NOT NULL | UTC |

#### 15. `roadmap_steps`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `roadmapId` | `text().references(Roadmaps, #id, onDelete: KeyAction.cascade)` | NOT NULL | FK |
| `title` | `text()` | NOT NULL | |
| `description` | `text()` | NOT NULL | |
| `notes` | `text().nullable()` | | User/step notes |
| `prerequisites` | `text().nullable()` | | |
| `sortOrder` | `integer()` | NOT NULL | |
| `estimatedMinutes` | `integer().nullable()` | | |
| `isCompleted` | `boolean().withDefault(const Constant(false))` | NOT NULL | |
| `isBookmarked` | `boolean().withDefault(const Constant(false))` | NOT NULL | |
| `relatedQuestionSetId` | `text().nullable().references(QuestionSets, #id, onDelete: KeyAction.setNull)` | NULLABLE FK | |

#### 16. `cheatsheets`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `remoteId` | `text().nullable()` | | |
| `title` | `text()` | NOT NULL | |
| `category` | `text()` | NOT NULL | Aptitude, Math, Python, SQL, DSA, DBMS, OS, CN, Interview, Personal |
| `markdownContent` | `text()` | NOT NULL | |
| `imageUrl` | `text().nullable()` | | Local or cached Cloudinary URL |
| `isPinned` | `boolean().withDefault(const Constant(false))` | NOT NULL | |
| `updatedAt` | `dateTime()` | NOT NULL | UTC |

#### 17. `attachments`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `parentType` | `text()` | NOT NULL | `timetable`, `exam`, `cheatsheet`, `task` |
| `parentId` | `text()` | NOT NULL | UUID of parent entity |
| `title` | `text()` | NOT NULL | |
| `localPath` | `text().nullable()` | | |
| `cloudinaryUrl` | `text().nullable()` | | |
| `fileType` | `text()` | NOT NULL | `jpg`, `png`, `webp`, `pdf` |
| `uploadedAt` | `dateTime().nullable()` | | UTC |
| `updatedAt` | `dateTime()` | NOT NULL | UTC |

#### 18. `focus_sessions`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `subjectId` | `text().nullable().references(Subjects, #id, onDelete: KeyAction.setNull)` | NULLABLE FK | |
| `startTime` | `dateTime()` | NOT NULL | UTC |
| `endTime` | `dateTime().nullable()` | | UTC |
| `durationMinutes` | `integer()` | CHECK >= 0 | |
| `completed` | `boolean().withDefault(const Constant(false))` | NOT NULL | |
| `sessionType` | `text().withDefault(const Constant('pomodoro'))` | NOT NULL | `pomodoro`, `custom` |

#### 19. `blocked_apps`
| Column | Drift Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `text()` | PK | UUID v4 |
| `packageName` | `text().unique()` | NOT NULL | Android package ID |
| `appLabel` | `text()` | NOT NULL | |
| `isEnabled` | `boolean().withDefault(const Constant(true))` | NOT NULL | |
| `category` | `text().withDefault(const Constant('custom'))` | NOT NULL | `social`, `games`, `custom` |

---

### Supporting Tables

#### 20. `user_profiles`
Stores local onboarding profile (`id`, `displayName`, `usageType`, `institutionName`, `courseOrClass`, `semester`, `academicYear`, `updatedAt`, `isSynced`).

#### 21. `daily_goals`
Tracks user daily study/task goals (`id`, `title`, `targetCount`, `completedCount`, `date`, `updatedAt`).

#### 22. `deleted_records` (Sync Tombstones — Phase 4)
Tracks locally deleted records so delta sync propagates deletions (`id`, `tableName`, `recordId`, `deletedAt`).

#### 23. `sync_metadata` (Phase 4)
Stores per-table `lastSyncedAt` UTC timestamps and sync status.

#### 24. `notification_logs`
Maps scheduled notification IDs (`notificationId` int PK, `entityType`, `entityId`, `scheduledAtUtc`).

---

## 3. Indexes & Performance Constraints

Created in `AppDatabase` (`@TableIndex` or `onCreate` statements) to keep queries fast on 4 GB RAM devices:

- `idx_timetable_day`: `timetable_slots(day_of_week, start_time_minutes)`
- `idx_timetable_subject`: `timetable_slots(subject_id)`
- `idx_attendance_subject_date`: `attendance_logs(subject_id, date)`
- `idx_attendance_slot_unique`: `UNIQUE (subject_id, slot_id, date) WHERE slot_id IS NOT NULL`
- `idx_attendance_manual_unique`: `UNIQUE (subject_id, date) WHERE slot_id IS NULL`
- `idx_tasks_due_completed`: `tasks(is_completed, due_date_time)`
- `idx_tasks_subject`: `tasks(subject_id)`
- `idx_subtasks_task`: `subtasks(task_id, sort_order)`
- `idx_exams_date`: `exams(exam_date_time)`
- `idx_syllabus_revision`: `syllabus_topics(next_revision_date, is_completed)`
- `idx_questions_set`: `questions(question_set_id)`
- `idx_questions_topic_diff`: `questions(topic, difficulty)`
- `idx_attempts_question`: `practice_attempts(question_id, attempted_at)`
- `idx_attempts_batch`: `practice_attempts(session_batch_id)`
- `idx_cheatsheets_cat_pin`: `cheatsheets(category, is_pinned)`
- `idx_focus_start`: `focus_sessions(start_time)`

---

## 4. Migration Strategy

- `schemaVersion` starts at `1` in Phase 1.
- `beforeOpen`: Always executes `await customStatement('PRAGMA foreign_keys = ON;');` and verifies integrity.
- **Step-by-Step Migrations:** Using Drift's `stepByStep` migration generator (`drift_dev schema steps`), every schema change increments `schemaVersion` and implements an explicit additive migration (`m.addColumn`, `m.createTable`, `m.createIndex`) wrapped in a transaction.
- **Non-Destructive Rule:** Never drop tables or columns in production migrations without copying data to a temporary table first.
- **Migration Testing:** Every schema bump requires an automated unit test creating a v(N-1) database, seeding sample rows, upgrading to v(N), and asserting zero data loss.
