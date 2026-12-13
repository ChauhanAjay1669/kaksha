import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaksha/app/kaksha_app.dart';
import 'package:kaksha/database/app_database.dart';
import 'package:kaksha/features/onboarding/presentation/onboarding_screen.dart';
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
}
