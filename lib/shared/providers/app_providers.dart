import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/app_colors.dart';
import '../../core/services/backup_service.dart';
import '../../core/services/preferences_service.dart';
import '../../core/services/seed_service.dart';
import '../../database/app_database.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Must be overridden in ProviderScope');
});

final preferencesServiceProvider = Provider<PreferencesService>((ref) {
  return PreferencesService(ref.watch(sharedPreferencesProvider));
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref.watch(appDatabaseProvider));
});

final seedServiceProvider = Provider<SeedService>((ref) {
  return SeedService(
    ref.watch(appDatabaseProvider),
    ref.watch(preferencesServiceProvider),
  );
});

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(preferencesServiceProvider).themeMode;

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await ref.read(preferencesServiceProvider).setThemeMode(mode);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class AccentNotifier extends Notifier<KakshaAccent> {
  @override
  KakshaAccent build() =>
      KakshaAccent.fromKey(ref.watch(preferencesServiceProvider).accentKey);

  Future<void> setAccent(KakshaAccent accent) async {
    state = accent;
    await ref.read(preferencesServiceProvider).setAccentKey(accent.name);
  }
}

final accentProvider = NotifierProvider<AccentNotifier, KakshaAccent>(
  AccentNotifier.new,
);

class ReducedMotionNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(preferencesServiceProvider).reducedMotion;

  Future<void> setReducedMotion(bool val) async {
    state = val;
    await ref.read(preferencesServiceProvider).setReducedMotion(val);
  }
}

final reducedMotionProvider = NotifierProvider<ReducedMotionNotifier, bool>(
  ReducedMotionNotifier.new,
);

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() => Locale(ref.watch(preferencesServiceProvider).localeCode);

  Future<void> setLocaleCode(String code) async {
    state = Locale(code);
    await ref.read(preferencesServiceProvider).setLocaleCode(code);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

class OnboardingDoneNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(preferencesServiceProvider).onboardingDone;

  Future<void> complete() async {
    state = true;
    await ref.read(preferencesServiceProvider).setOnboardingDone(true);
  }
}

final onboardingDoneProvider = NotifierProvider<OnboardingDoneNotifier, bool>(
  OnboardingDoneNotifier.new,
);

class DashboardCardsNotifier extends Notifier<List<String>> {
  @override
  List<String> build() =>
      ref.watch(preferencesServiceProvider).visibleDashboardCards;

  Future<void> toggle(String cardKey) async {
    final next = List<String>.from(state);
    if (next.contains(cardKey)) {
      next.remove(cardKey);
    } else {
      next.add(cardKey);
    }
    state = next;
    await ref.read(preferencesServiceProvider).setVisibleDashboardCards(next);
  }
}

final visibleDashboardCardsProvider =
    NotifierProvider<DashboardCardsNotifier, List<String>>(
  DashboardCardsNotifier.new,
);

// Reactive DB Streams
final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.userProfiles).watch().map((rows) => rows.firstOrNull);
});

final subjectsStreamProvider = StreamProvider<List<Subject>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.subjects)
        ..where((t) => t.isArchived.equals(false))
        ..orderBy([(t) => OrderingTerm.asc(t.name)]))
      .watch();
});

final allSubjectsStreamProvider = StreamProvider<List<Subject>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.subjects)..orderBy([(t) => OrderingTerm.asc(t.name)]))
      .watch();
});

final timetableSlotsStreamProvider = StreamProvider<List<TimetableSlot>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.timetableSlots)
        ..orderBy([
          (t) => OrderingTerm.asc(t.dayOfWeek),
          (t) => OrderingTerm.asc(t.startTimeMinutes),
        ]))
      .watch();
});

final attendanceLogsStreamProvider = StreamProvider<List<AttendanceLog>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.attendanceLogs)
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .watch();
});

final tasksStreamProvider = StreamProvider<List<Task>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.tasks)
        ..orderBy([
          (t) => OrderingTerm.asc(t.isCompleted),
          (t) => OrderingTerm.asc(t.dueDateTime),
        ]))
      .watch();
});

final examsStreamProvider = StreamProvider<List<Exam>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.exams)..orderBy([(t) => OrderingTerm.asc(t.examDateTime)]))
      .watch();
});

final semestersStreamProvider = StreamProvider<List<Semester>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.semesters)
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
      .watch();
});

final questionSetsStreamProvider = StreamProvider<List<QuestionSet>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.questionSets)..orderBy([(t) => OrderingTerm.asc(t.title)]))
      .watch();
});

final roadmapsStreamProvider = StreamProvider<List<Roadmap>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.roadmaps)..orderBy([(t) => OrderingTerm.asc(t.title)]))
      .watch();
});

final cheatsheetsStreamProvider = StreamProvider<List<Cheatsheet>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.cheatsheets)
        ..orderBy([
          (t) => OrderingTerm.desc(t.isPinned),
          (t) => OrderingTerm.asc(t.title),
        ]))
      .watch();
});
