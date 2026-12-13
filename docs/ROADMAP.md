# Kaksha — Phased Roadmap, Testing Strategy & Known Limitations

## 1. Phase-Wise Development Roadmap

### Phase 0 — Architecture & Planning (Current)
- Environment audit, folder structure, dependency selection, Drift & Supabase schemas, RLS, Cloudinary, UI/UX design system, Android native plan, privacy & roadmap docs.
- **Gate:** Explicit user approval before writing application code.

### Phase 1 — Complete Offline-First Core Application
- Project scaffolding (`flutter create` + Clean Architecture folders + Git init + `.env.example` + `README.md` + `CHANGELOG.md`).
- Bundled fonts (`Inter`, `NotoSansDevanagari`, `NotoSansGujarati`), Light & Dark themes, English ARB localization (`app_en.arb`).
- Drift database (all core + supporting tables, partial unique indexes, migrations).
- Onboarding (30-sec flow, blank or one-tap sample data).
- Today Dashboard (greeting, progress, next class, quick actions, attendance quick-mark, pending tasks, upcoming exams, study summary, customizable cards).
- Subjects, Timetable (Today/Weekly/Calendar, Week A/B, lab batches, overlap detection), Attendance + What-If Simulator.
- Tasks, Subtasks, Quick Add Bottom Sheet, Recurrence (no duplicates).
- Exams, Syllabus Tracker, Spaced Repetition (Day 1, 3, 7, 21), Internal Marks Calculator, Mock Test Logs.
- Study & Placement Engine: Bundled validated JSON Question Bank (Aptitude, Reasoning, Verbal, CS Core), Quick Drill (≤2 taps), Topic Practice, Timed Test, Mock Test, Incorrect Review, Local PIN-locked Admin Question Manager.
- Interactive Roadmaps (Placement, Python, Data Analyst, Web Dev + Custom Roadmaps).
- Cheatsheets Library (Markdown, Search, Pin, Quick Revision, Large Font).
- SGPA/CGPA Calculator (Generic 10-pt, VTU, Anna University + Custom formulas).
- Local Notifications (Class/Task/Exam/Revision/Study + Present/Absent actions + exact/inexact fallback).
- JSON Backup & Restore (versioned, validated, atomic).
- Release build optimization (R8, shrinkResources, ABI splits, AAB) & actual APK size measurement.
- **Gate:** All unit, widget, and integration tests pass; APK built and measured; user review.

### Phase 2 — Native Focus Mode & App Blocker
- Pomodoro timer presets (15/25/45/60/Custom) + `CustomPainter` Growing Tree + Focus Statistics.
- Kotlin `UsageStatsManager`, `AccessibilityService` overlay, `NotificationListenerService`, `NotificationManager` DND, Strict Mode, Boot persistence, Private DNS guide.
- **Gate:** Real Android hardware verification + permission disclosure UX review.

### Phase 3 — Android Home Screen Widgets & Retention
- 5 Native Android Home Screen Widgets (`TodayClasses`, `NextClass`, `PendingTasks`, `FocusTimer`, `DailyProgress`).
- Study streaks, weekly progress, monthly heatmap (`CustomPainter`), dashboard customization, accent themes (Teal/Blue/Purple/Emerald), Hindi & Gujarati ARB translations.
- **Gate:** Widget efficiency & localization verification.

### Phase 4 — Optional Cloud Sync & Cloudinary Media
- Supabase Auth (Google, Email), PostgreSQL migrations, RLS policies, delta sync, LWW conflict resolution, tombstones, public question/roadmap/cheatsheet feeds.
- Cloudinary unsigned multipart uploads (`kaksha_uploads/`, ≤5 MB, compression, local cache), optional Timetable OCR with user review.
- **Gate:** Cross-account RLS isolation & two-device sync verification.

---

## 2. Testing Strategy

### Unit Tests (`test/unit/`)
- Attendance percentage, safe bunk count, classes needed, zero-class edge cases, What-If simulator.
- SGPA & CGPA math across Generic 10-pt, VTU, Anna University, and custom presets.
- Task recurrence date generation without duplicate tasks.
- Spaced repetition schedule (Day 1 → 3 → 7 → 21).
- Question scoring, negative marking, timed test auto-submit summary.
- JSON backup schema validation & corrupt-file rejection.
- Drift DAO CRUD, partial unique index enforcement (`AttendanceLogs`), cascade deletes (`Subtasks`), and schema migration tests (`v(N-1) -> vN`).

### Widget Tests (`test/widget/`)
- Onboarding flow (skip optional fields, sample data vs blank).
- Today Dashboard rendering & quick actions.
- Quick Add Task bottom sheet.
- One-tap Attendance marking & Simulator slider.
- Timetable day/week switching & overlap warning.
- Exam screen & Syllabus topic completion.
- Question Drill flow & answer feedback.
- Light/Dark theme switching & reduced-motion behavior.

### Integration Tests (`test/integration/`)
- End-to-end flows against persistent Drift DB: Add/Edit Subject → Timetable → Mark Attendance → Create Recurring Task → Create Exam + Syllabus → Complete Mock Test → Export & Restore JSON Backup.

### Phase 2–4 Verification
- Phase 2: Manual/hardware test matrix on physical Android device for `UsageStatsManager`, `AccessibilityService`, DND, and reboot persistence.
- Phase 4: Two separate Supabase test accounts verifying RLS blocks cross-user reads/writes and LWW preserves newer local edits.

---

## 3. Known Technical & Policy Limitations

1. **Flutter SDK Missing from Current Environment PATH:** During Phase 0 inspection, `flutter` and `dart` were not found on PATH (though Android SDK `android-34`..`37.0` and Android Studio JBR are present). Flutter stable SDK must be installed/added to PATH before Phase 1 execution.
2. **Release APK < 15 MB Target:** Flutter's release engine (`libflutter.so`) + `sqlite3_flutter_libs` + bundled `Inter` / `NotoSansDevanagari` / `NotoSansGujarati` fonts create a baseline floor. ABI-split APKs (`arm64-v8a` / `armeabi-v7a`) with R8 + resource shrinking + font weight pruning will be used, and the exact measured size will be reported honestly in Phase 1.
3. **Android 14+ Exact Alarm Restrictions:** `SCHEDULE_EXACT_ALARM` is not auto-granted on Android 14+ for non-calendar/alarm apps unless declared or granted by the user. Kaksha implements automatic fallback to `inexactAllowWhileIdle`.
4. **OEM Battery Optimizations:** Xiaomi (MIUI/HyperOS), Oppo/Realme (ColorOS), Vivo (FuntouchOS), and Samsung (OneUI) aggressively kill background services and delay alarms. Kaksha avoids continuous background polling and provides a clear OEM battery-optimization tip in Notification Settings.
5. **Google Play `AccessibilityService` & `QUERY_ALL_PACKAGES` Scrutiny:** Using `AccessibilityService` for app blocking and listing installed apps requires a prominent in-app disclosure and Play Console declaration. If Play Store review rejects Accessibility for a specific build, `UsageStatsManager` + foreground overlay remains the compliant fallback.
6. **Private DNS Limitations:** Android's system Private DNS is global, requires user configuration in system settings, and cannot be toggled programmatically by third-party apps without root/ADB.
7. **Timestamp-Based LWW Sync:** Offline edits across multiple devices with skewed system clocks will resolve in favor of the later UTC timestamp.
