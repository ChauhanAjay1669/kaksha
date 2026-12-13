import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaksha/app/kaksha_app.dart';
import 'package:kaksha/core/services/cloudinary_service.dart';
import 'package:kaksha/database/app_database.dart';
import 'package:kaksha/features/focus/presentation/focus_screen.dart';
import 'package:kaksha/features/focus/presentation/study_streak_heatmap.dart';
import 'package:kaksha/features/onboarding/presentation/onboarding_screen.dart';
import 'package:kaksha/features/settings/presentation/cloud_sync_screen.dart';
import 'package:kaksha/shared/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Onboarding renders and supports Blank Workspace',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const MaterialApp(home: OnboardingScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kaksha'), findsOneWidget);
    expect(find.text('Who are you?'), findsOneWidget);
    expect(find.text('Start Blank Workspace'), findsOneWidget);

    await db.close();
  });

  testWidgets('KakshaApp boots to Today Dashboard when onboarding is done',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_done': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const KakshaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Quick Actions'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Classes'), findsOneWidget);
    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Exams'), findsOneWidget);
    expect(find.text('Study'), findsOneWidget);

    await db.close();
  });

  testWidgets('FocusScreen, Heatmap, and CloudSyncScreen render offline',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const MaterialApp(home: FocusScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Focus & Pomodoro'), findsOneWidget);
    expect(find.text('25m'), findsOneWidget);
    expect(find.text('Start Focus Session'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StudyStreakHeatmap(minutesByDayKey: {'2026-12-13': 45}),
        ),
      ),
    );
    expect(find.text('Study Streak Heatmap'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const MaterialApp(home: CloudSyncScreen()),
      ),
    );
    expect(find.text('Cloud Sync & Media'), findsOneWidget);

    expect(
      CloudinaryService.optimizedImageUrl(
        'https://res.cloudinary.com/demo/image/upload/v1/sample.jpg',
      ),
      'https://res.cloudinary.com/demo/image/upload/f_auto,q_auto/v1/sample.jpg',
    );

    await db.close();
  });
}
