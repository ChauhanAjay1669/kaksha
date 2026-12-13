# Kaksha — System Architecture

**Tagline:** Plan Smart. Learn Better. Grow Faster.  
**Platform:** Android-first (Flutter + Dart, Kotlin native layer)  
**Architecture Style:** Clean Architecture (Presentation, Domain, Data) with Feature-First Modularization and Offline-First Local Persistence.

---

## 1. Complete Folder Structure

```text
kaksha/
├── .env.example                          # Placeholder env var names only (no secrets)
├── .gitignore
├── CHANGELOG.md
├── LICENSE
├── README.md
├── analysis_options.yaml                 # Strict lints (flutter_lints + custom rules)
├── build.yaml                            # Drift & riverpod_generator / codegen config (if used)
├── pubspec.yaml
│
├── assets/
│   ├── data/
│   │   ├── cheatsheets/                  # Bundled starter cheatsheets (JSON)
│   │   ├── questions/                    # Bundled offline question sets (JSON, validated)
│   │   └── roadmaps/                     # Bundled Placement, Python, Data Analyst, Web Dev JSONs
│   ├── fonts/
│   │   ├── Inter-Regular.ttf             # 400
│   │   ├── Inter-Medium.ttf              # 500
│   │   ├── Inter-SemiBold.ttf            # 600
│   │   ├── Inter-Bold.ttf                # 700
│   │   ├── NotoSansDevanagari-Regular.ttf
│   │   ├── NotoSansDevanagari-SemiBold.ttf
│   │   ├── NotoSansGujarati-Regular.ttf
│   │   └── NotoSansGujarati-SemiBold.ttf
│   ├── icons/                            # Minimal vector/raster app icon & notification icons
│   └── images/                           # Minimal onboarding/brand assets (SVG/WebP)
│
├── docs/
│   ├── ANDROID_NATIVE.md
│   ├── ARCHITECTURE.md
│   ├── DATABASE.md
│   ├── PRIVACY.md
│   ├── ROADMAP.md
│   ├── SUPABASE.md
│   └── UI_UX.md
│
├── supabase/
│   ├── migrations/
│   │   ├── 0001_initial_schema.sql
│   │   ├── 0002_rls_policies.sql
│   │   └── 0003_seed_public_content.sql
│   └── README.md
│
├── android/
│   ├── app/
│   │   ├── build.gradle.kts              # R8 minify, shrinkResources, ABI splits, SDK targets
│   │   ├── proguard-rules.pro            # Keep rules for Drift/SQLite, notifications, native bridges
│   │   └── src/main/
│   │       ├── AndroidManifest.xml       # Permissions (declared only when phase activates them)
│   │       ├── kotlin/com/kaksha/app/
│   │       │   ├── MainActivity.kt       # FlutterEngine + MethodChannel/EventChannel registration
│   │       │   ├── blocker/              # Phase 2: AppBlockerService, UsageStatsHelper, Overlay
│   │       │   ├── notifications/        # Phase 2: KakshaNotificationListener, DndHelper
│   │       │   ├── receivers/            # BootCompletedReceiver, WidgetActionReceiver
│   │       │   └── widgets/              # Phase 3: TodayClassesWidget, NextTaskWidget, FocusWidget
│   │       └── res/
│   │           ├── layout/               # RemoteViews XML for Phase 3 widgets
│   │           └── xml/                  # accessibility_service_config, widget_info XMLs
│
├── lib/
│   ├── main.dart                         # Bootstrap: WidgetsBinding, Drift init, Timezone, ProviderScope
│   ├── app/
│   │   ├── kaksha_app.dart               # MaterialApp.router, theme, locale, textScaler, reducedMotion
│   │   ├── localization/
│   │   │   ├── app_en.arb                # Master English ARB
│   │   │   ├── app_hi.arb                # Hindi ARB
│   │   │   ├── app_gu.arb                # Gujarati ARB
│   │   │   └── l10n.dart                 # Localization helper
│   │   ├── router/
│   │   │   ├── app_router.dart           # GoRouter + StatefulShellRoute (5 tabs) + nested routes
│   │   │   └── route_names.dart          # Typed route path & name constants
│   │   └── theme/
│   │       ├── app_colors.dart           # Light, Dark, and Accent palettes (Teal/Blue/Purple/Emerald)
│   │       ├── app_spacing.dart          # 8-pt spacing scale, radii (12/14/16/24 dp), touch targets
│   │       ├── app_theme.dart            # Material 3 ThemeData builders
│   │       └── app_typography.dart       # Inter + Noto Sans Devanagari/Gujarati fallback chain
│   │
│   ├── core/
│   │   ├── constants/                    # App constants, limits, default targets
│   │   ├── errors/                       # Failure & AppException hierarchy
│   │   ├── extensions/                   # DateTime (UTC/local), BuildContext, String extensions
│   │   ├── helpers/                      # Attendance math, SGPA/CGPA math, spaced repetition, recurrence
│   │   ├── services/
│   │   │   ├── backup_service.dart       # JSON export/import with schema validation & atomic restore
│   │   │   ├── cloudinary_service.dart   # Phase 4: Unsigned multipart upload + local cache
│   │   │   ├── native_bridge_service.dart# Phase 2/3: MethodChannel & EventChannel wrappers
│   │   │   ├── notification_service.dart # flutter_local_notifications + exact/inexact fallback
│   │   │   ├── preferences_service.dart  # SharedPreferences wrapper for lightweight UI prefs
│   │   │   └── sync_service.dart         # Phase 4: Delta sync, tombstones, LWW conflict resolution
│   │   ├── utils/                        # UUID v4 generator, validators, debouncer
│   │   └── widgets/                      # Reusable cards, buttons, empty states, progress rings, sheets
│   │
│   ├── database/
│   │   ├── app_database.dart             # Drift @DriftDatabase entry point
│   │   ├── app_database.g.dart           # Generated Drift code
│   │   ├── daos/                         # Feature-scoped DAOs (subjects, timetable, attendance, etc.)
│   │   ├── migrations/                   # Schema versioned migration steps
│   │   └── tables/                       # Drift Table definitions (19 core + supporting tables)
│   │
│   ├── shared/
│   │   ├── models/                       # Shared value objects (SyncStatus, Priority, Category, etc.)
│   │   ├── providers/                    # Global Riverpod providers (db, prefs, theme, locale, sync)
│   │   ├── repositories/                 # Cross-cutting repository interfaces
│   │   └── widgets/                      # Persistent bottom nav shell, quick-add FAB/sheet
│   │
│   └── features/
│       ├── onboarding/                   # data/, domain/, presentation/
│       ├── dashboard/                    # Today Dashboard + customizable cards + quick actions
│       ├── subjects/                     # Subject CRUD, color/target config
│       ├── timetable/                    # Today/Weekly/Calendar views, slot editor, overlap detection
│       ├── attendance/                   # One-tap mark, history, What-If simulator, bunk math
│       ├── tasks/                        # Tasks, subtasks, quick-add sheet, recurrence, filters
│       ├── exams/                        # Exams, syllabus tracker, spaced repetition, internal marks, mocks
│       ├── practice/                     # Categories, Quick Drill, Timed Test, Review, Admin Manager
│       ├── roadmaps/                     # Built-in & custom roadmaps, step progression, practice links
│       ├── cheatsheets/                  # Searchable Markdown library, pin, quick revision, large font
│       ├── cgpa/                         # Semesters, courses, Generic/VTU/Anna presets, custom formula
│       ├── focus/                        # Phase 2: Pomodoro, Growing Tree painter, stats, app blocker UI
│       └── settings/                     # Appearance, accents, language, backup, sync, privacy, about
│
└── test/
    ├── unit/                             # Math helpers, recurrence, spaced repetition, backup, DAOs
    ├── widget/                           # Screen & component widget tests
    └── integration/                      # End-to-end user flows against in-memory/temp Drift DB
```

---

## 2. Dependency List & Rationale

Every dependency is selected to minimize APK size, avoid native bloat, and maintain compatibility with the current Flutter stable release (Dart 3 sound null safety).

### Runtime Dependencies (`pubspec.yaml`)

| Package | Purpose | Rationale / Weight Note |
|---|---|---|
| `flutter_riverpod` | State management & DI | Compile-safe, zero-context-coupling, granular widget rebuilds (`select`). |
| `go_router` | Declarative navigation | Official Flutter team router; `StatefulShellRoute.indexedStack` preserves 5-tab state. |
| `drift` | Type-safe SQLite ORM | Reactive streams, transactions, foreign keys, compiled SQL queries, safe migrations. |
| `sqlite3_flutter_libs` | Bundled SQLite C library | Ensures consistent modern SQLite (partial indexes, JSON1, FK) across all Android APIs. |
| `path_provider` | App local/cache paths | Required for locating SQLite DB file, backup exports, and cached media. |
| `path` | Cross-platform path join | Tiny pure-Dart utility used with `path_provider` and `drift`. |
| `flutter_local_notifications` | Local scheduled reminders | Class, task, exam, revision, and study reminders with notification action buttons. |
| `timezone` | IANA timezone DB | Required by `flutter_local_notifications` for DST/timezone-aware `zonedSchedule`. |
| `shared_preferences` | Lightweight key-value prefs | Theme mode, accent, locale, onboarding flag, dashboard card visibility only. |
| `intl` | Date/number/l10n formatting | Required by `flutter_localizations` for EN/HI/GU pluralization and formatting. |
| `uuid` | Client-side UUID v4 | Generates deterministic offline-first primary keys without server round-trips. |
| `file_picker` | Document/JSON selection | Used for JSON backup restore, question bank JSON import, and PDF attachments. |
| `image_picker` | Camera/gallery selection | Phase 4 timetable photos and cheatsheet diagrams. |
| `flutter_image_compress` | Client-side image compression | Compresses images to WebP/JPEG under 5 MB before local cache or Cloudinary upload. |
| `http` | Lightweight HTTP client | Direct multipart uploads to Cloudinary without heavy SDKs. |
| `flutter_markdown` | Lightweight Markdown viewer | Renders Cheatsheets & Roadmap notes offline cleanly with Material 3 styling. |
| `supabase_flutter` | Optional Cloud Sync & Auth | Phase 4 only: Postgres delta sync, Google/Email Auth, RLS-protected queries. |

### Dev Dependencies (`pubspec.yaml`)

| Package | Purpose |
|---|---|
| `flutter_test` | Unit & widget testing framework. |
| `integration_test` | End-to-end flow testing on Android/headless harness. |
| `drift_dev` | Code generator for Drift tables, DAOs, and schema step migrations. |
| `build_runner` | Runs `drift_dev` code generation. |
| `flutter_lints` | Official recommended Dart/Flutter lint rules. |

> **Explicitly Excluded:** `lottie`, `rive`, `google_fonts` (fonts are bundled locally for offline-first & zero network dependency), `dio` (`http` suffices for Cloudinary), `hive`/`isar` (consolidated on `drift`/SQLite).

---

## 3. Complete Screen List (56 Screens)

### Main Navigation (5 Persistent Tabs)
1. **Today Dashboard** (`/today`) — Greeting, date, daily progress, next class, today's timetable, attendance quick-actions, pending tasks, upcoming exams, study summary, daily goals, quick actions.
2. **Classes** (`/classes`) — Unified entry for Today/Weekly/Calendar timetable views and Subject list.
3. **Tasks** (`/tasks`) — Task list with All/Open/Overdue/Completed/Today/Upcoming filters, search, sort, and Quick Add sheet.
4. **Exams** (`/exams`) — Exam dashboard, countdowns, revision queue shortcut, and exam list.
5. **Study** (`/study`) — Hub for Practice Engine, Interactive Roadmaps, Cheatsheets, SGPA/CGPA Calculator, and Focus Mode.

### Academic (7 Nested Screens)
6. **Subject List** (`/classes/subjects`)
7. **Add / Edit Subject** (`/classes/subjects/form`)
8. **Subject Details** (`/classes/subjects/:id`)
9. **Timetable** (`/classes/timetable` — Today / Weekly / Calendar switcher)
10. **Timetable Editor** (`/classes/timetable/edit`)
11. **Attendance Details** (`/classes/attendance/:subjectId`)
12. **Attendance Simulator** (`/classes/attendance/:subjectId/simulator`)

### Productivity (5 Nested Screens)
13. **Task List** (`/tasks` — primary tab view)
14. **Add / Quick Add Task** (Modal Bottom Sheet + full form `/tasks/form`)
15. **Task Details** (`/tasks/:id` — notes, subtasks, repeat rule)
16. **Calendar** (`/classes/calendar` or `/tasks/calendar` — unified day view)
17. **Daily Goals** (`/today/goals`)

### Examination (6 Nested Screens)
18. **Exam List** (`/exams` — primary tab view)
19. **Exam Details** (`/exams/:id`)
20. **Syllabus Tracker** (`/exams/:id/syllabus`)
21. **Revision Queue** (`/exams/revisions`)
22. **Internal Marks Calculator** (`/exams/internal-marks`)
23. **Mock Test History** (`/exams/:id/mocks`)

### Study & Placement (12 Nested Screens)
24. **Practice Categories** (`/study/practice`)
25. **Question List** (`/study/practice/sets/:setId`)
26. **Question Screen** (`/study/practice/question`)
27. **Quick Drill** (`/study/practice/quick-drill` — 10 questions in ≤2 taps)
28. **Timed Test** (`/study/practice/timed-test`)
29. **Test Results** (`/study/practice/results/:attemptBatchId`)
30. **Incorrect Answers Review** (`/study/practice/review-incorrect`)
31. **Roadmap Library** (`/study/roadmaps`)
32. **Roadmap Details** (`/study/roadmaps/:id`)
33. **Roadmap Progress** (`/study/roadmaps/:id/progress` + Custom Roadmap Builder)
34. **Cheatsheet Library** (`/study/cheatsheets`)
35. **Cheatsheet Details** (`/study/cheatsheets/:id` — Markdown + Quick Revision + Large Font)
*(Plus Admin Question Manager `/study/practice/admin` gated by local PIN disclosure)*

### Academic Calculators (4 Nested Screens)
36. **Semester List** (`/study/cgpa`)
37. **Semester Details** (`/study/cgpa/:semesterId`)
38. **SGPA Calculator** (`/study/cgpa/sgpa`)
39. **CGPA Calculator** (`/study/cgpa/overview`)

### Focus (6 Nested Screens — Phase 2)
40. **Focus Setup** (`/study/focus`)
41. **Focus Timer** (`/study/focus/timer` — Growing Tree + Countdown)
42. **Focus Summary** (`/study/focus/summary`)
43. **Focus Statistics** (`/study/focus/stats`)
44. **App Blocker** (`/study/focus/blocker`)
45. **Blocked Applications** (`/study/focus/blocker/apps`)

### General & Settings (11 Screens)
46. **Onboarding** (`/onboarding` — 30-second flow, usage type, optional profile, blank or sample data)
47. **Profile** (`/settings/profile`)
48. **Settings** (`/settings`)
49. **Theme Settings** (`/settings/theme`)
50. **Language Settings** (`/settings/language`)
51. **Notification Settings** (`/settings/notifications`)
52. **Backup and Restore** (`/settings/backup`)
53. **Cloud Sync** (`/settings/sync` — Phase 4)
54. **Privacy Policy** (`/settings/privacy`)
55. **Permission Information** (`/settings/permissions`)
56. **About Kaksha** (`/settings/about`)

---

## 4. Navigation Flow

Kaksha uses `GoRouter` with a `StatefulShellRoute.indexedStack` for the 5 persistent bottom tabs so each tab preserves its scroll position and nested stack:

```text
App Launch
  ├── [onboardingComplete == false] ──▶ /onboarding ──▶ /today
  └── [onboardingComplete == true]  ──▶ /today (StatefulShellRoute)
                                          ├── Tab 0: /today      ──▶ /today/goals, /settings/*, Quick Actions
                                          ├── Tab 1: /classes    ──▶ subjects/*, timetable/*, attendance/*
                                          ├── Tab 2: /tasks      ──▶ tasks/:id, tasks/form
                                          ├── Tab 3: /exams      ──▶ exams/:id, syllabus, revisions, mocks
                                          └── Tab 4: /study      ──▶ practice/*, roadmaps/*, cheatsheets/*, cgpa/*, focus/*
```

- **Deep Linking from Notifications / Widgets:** Notification payloads encode `{route, entityId}` (e.g., `/classes/attendance/:subjectId`, `/tasks/:id`, `/exams/:id`). Tapping a notification routes cleanly via `appRouter.go(...)`.
- **Two-Tap Rule:** From `/today`, Quick Action chips open Quick Add Task (bottom sheet, 1 tap), Mark Attendance (inline card, 1 tap), Quick Drill (2 taps), Focus Setup (1 tap), Add Note/Cheatsheet (1 tap), Add Exam (1 tap).

---

## 5. Notification Architecture

Implemented in Phase 1 via `flutter_local_notifications` + `timezone`.

### Notification Channels (Android 8.0+)
1. `kaksha_classes` — Class Reminders (High importance, supports `Present` / `Absent` action buttons).
2. `kaksha_tasks` — Task Reminders (Default/High importance).
3. `kaksha_exams` — Exam Countdowns (High importance: 7d, 1d, 1h before).
4. `kaksha_revisions` — Spaced Repetition Queue (Default importance: Day 1, 3, 7, 21).
5. `kaksha_study` — Daily Study & Focus Reminders (Default importance).

### Scheduling & Fallback Strategy
- **Deterministic IDs:** Computed from `hash32("$entityType:$entityId:$triggerKey") & 0x7FFFFFFF` so updating or cancelling a class/task/exam deterministically replaces or cancels its scheduled alarm without duplicate notifications.
- **Timezone-Aware:** Local IANA timezone initialized at startup via `tz.initializeTimeZones()`. Stored DB timestamps are UTC; converted to `tz.TZDateTime.from(utc, tz.local)` at schedule time.
- **Exact vs Inexact Alarm Handling (Android 12–15+):**
  - Never assume `SCHEDULE_EXACT_ALARM` is granted.
  - Check `canScheduleExactNotifications()`. If granted, schedule with `AndroidScheduleMode.exactAllowWhileIdle` for time-critical class/exam alerts.
  - If denied, fall back gracefully to `AndroidScheduleMode.inexactAllowWhileIdle` and surface an optional, non-blocking prompt in Notification Settings explaining exact alarms.
- **Notification Action Buttons (Present / Absent):**
  - Handled via top-level `@pragma('vm:entry-point')` background callback `notificationTapBackground` (or foreground handler).
  - Opens Drift DB, checks unique `(subjectId, slotId, date)` constraint, inserts/updates attendance atomically, and cancels/updates the notification to confirm.
- **Rescheduling on Boot / Timezone Change:**
  - Lightweight `BroadcastReceiver` on `ACTION_BOOT_COMPLETED` / `ACTION_TIMEZONE_CHANGED` triggers a one-shot Kotlin `WorkManager` / `MethodChannel` reschedule of upcoming 7 days of reminders without continuous background polling.
