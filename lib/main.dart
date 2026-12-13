import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/kaksha_app.dart';
import 'core/services/notification_service.dart';
import 'shared/providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await NotificationService.instance.init();

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
  );

  // Ensure bundled offline question bank, roadmaps, and cheatsheets are seeded.
  await container.read(seedServiceProvider).ensureBundledContentSeeded();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const KakshaApp(),
    ),
  );
}
