import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../shared/providers/app_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final accent = ref.watch(accentProvider);
    final reducedMotion = ref.watch(reducedMotionProvider);
    final locale = ref.watch(localeProvider);
    final prefs = ref.watch(preferencesServiceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          KakshaCard(
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/logo/kaksha-final-icon.png',
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kaksha',
                          style: Theme.of(context).textTheme.titleLarge),
                      Text(
                        'Plan Smart. Learn Better. Grow Faster.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          KakshaCard(
            child: Column(
              children: [
                ListTile(
                  title: const Text('Theme Mode'),
                  trailing: DropdownButton<ThemeMode>(
                    value: themeMode,
                    items: const [
                      DropdownMenuItem(
                          value: ThemeMode.system, child: Text('System')),
                      DropdownMenuItem(
                          value: ThemeMode.light, child: Text('Light')),
                      DropdownMenuItem(
                          value: ThemeMode.dark, child: Text('Dark')),
                    ],
                    onChanged: (m) {
                      if (m != null) {
                        ref.read(themeModeProvider.notifier).setThemeMode(m);
                      }
                    },
                  ),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Accent Theme'),
                  trailing: DropdownButton<KakshaAccent>(
                    value: accent,
                    items: KakshaAccent.values
                        .map((a) =>
                            DropdownMenuItem(value: a, child: Text(a.label)))
                        .toList(),
                    onChanged: (a) {
                      if (a != null) {
                        ref.read(accentProvider.notifier).setAccent(a);
                      }
                    },
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Reduced Motion'),
                  subtitle: const Text('Minimize UI animations'),
                  value: reducedMotion,
                  onChanged: (v) => ref
                      .read(reducedMotionProvider.notifier)
                      .setReducedMotion(v),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Language'),
                  trailing: DropdownButton<String>(
                    value: locale.languageCode,
                    items: const [
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                      DropdownMenuItem(value: 'gu', child: Text('ગુજરાતી')),
                    ],
                    onChanged: (code) {
                      if (code != null) {
                        ref.read(localeProvider.notifier).setLocaleCode(code);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Notifications', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          KakshaCard(
            child: ListTile(
              leading: const Icon(Icons.notifications_outlined),
              title: const Text('Enable Local Reminders'),
              subtitle: const Text(
                'Requests Android notification permission if not yet granted.',
              ),
              onTap: () async {
                final granted =
                    await NotificationService.instance.requestPermission();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(granted
                          ? 'Notifications enabled.'
                          : 'Notification permission denied.'),
                    ),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Data & Backup', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          KakshaCard(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.cloud_sync_outlined),
                  title: const Text('Cloud Sync & Media'),
                  subtitle: const Text('Optional Supabase sync & Cloudinary uploads'),
                  onTap: () => context.push('/settings/sync'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Export JSON Backup'),
                  subtitle: const Text('Save local workspace to Documents'),
                  onTap: () => _exportBackup(context, ref),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.restore_outlined),
                  title: const Text('Restore JSON Backup'),
                  subtitle: const Text('Validates schema before restoring'),
                  onTap: () => _importBackup(context, ref),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined),
                  title: const Text('Delete All Local Data'),
                  onTap: () => _confirmClearData(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Privacy & About',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          KakshaCard(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy Policy'),
                  onTap: () => _showInfoDialog(
                    context,
                    'Privacy Policy',
                    'Kaksha is offline-first and privacy-first. Your subjects, '
                        'attendance, tasks, exams, and notes stay on your device. '
                        'No analytics or personal data are collected or uploaded.',
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.security_outlined),
                  title: const Text('Permission Information'),
                  onTap: () => _showInfoDialog(
                    context,
                    'Permissions',
                    'Notifications are used strictly for local class, task, '
                        'exam, and revision reminders. UsageStats, Accessibility, '
                        'and DND are optional and used locally only for Focus Mode.',
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Terms of Use'),
                  onTap: () => _showInfoDialog(
                    context,
                    'Terms of Use',
                    'Kaksha is provided as an educational productivity planner. '
                        'You retain full ownership of your local and synced data.',
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.article_outlined),
                  title: const Text('Open Source Licenses'),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Kaksha',
                    applicationVersion: '1.0.2',
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('About Kaksha'),
                  subtitle: const Text('Plan Smart. Learn Better. Grow Faster.'),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Kaksha',
                    applicationVersion: '1.0.0',
                    applicationIcon: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/logo/kaksha-final-icon.png',
                        width: 48,
                        height: 48,
                      ),
                    ),
                    children: [
                      Text('Language: English (Default)'),
                      Text('Admin Local PIN: ${prefs.adminLocalPin}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    try {
      final jsonStr = await ref.read(backupServiceProvider).exportToJson();
      final ts = DateTime.now().toIso8601String().replaceAll(':', '-');
      final fileName = 'kaksha_backup_$ts.json';
      final savedPath = await FilePicker.saveFile(
        dialogTitle: 'Save Kaksha Backup',
        fileName: fileName,
        bytes: utf8.encode(jsonStr),
      );
      if (savedPath != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup saved: $savedPath')),
        );
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, fileName));
      await file.writeAsString(jsonStr);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup saved: ${file.path}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (files.isEmpty) return;
    if (!context.mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Backup?'),
        content: const Text(
          'This replaces current local records after validating the backup file.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final f = files.first;
      if (f.path == null) return;
      final jsonStr = await File(f.path!).readAsString();
      await ref.read(backupServiceProvider).importFromJson(jsonStr);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored successfully.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed (data preserved): $e')),
        );
      }
    }
  }

  Future<void> _confirmClearData(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete All Local Data?'),
        content: const Text(
          'All subjects, timetable slots, attendance logs, tasks, and exams will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref
          .read(appDatabaseProvider)
          .clearAllUserData(keepBundledContent: true);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Local user data deleted.')),
        );
      }
    }
  }

  void _showInfoDialog(BuildContext context, String title, String body) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
