import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/services/sync_service.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../shared/providers/app_providers.dart';

class CloudSyncScreen extends ConsumerStatefulWidget {
  const CloudSyncScreen({super.key});

  @override
  ConsumerState<CloudSyncScreen> createState() => _CloudSyncScreenState();
}

class _CloudSyncScreenState extends ConsumerState<CloudSyncScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _busy = false;
  String _status = 'Offline-only mode active. Cloud Sync is optional.';

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final sync = SyncService(db);
    final user = sync.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Cloud Sync & Media')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          KakshaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user == null ? 'Not Signed In' : 'Signed in as ${user.email}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(_status, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: AppSpacing.md),
                if (!sync.isSupabaseReady)
                  const Text(
                    'To enable Cloud Sync, configure SUPABASE_URL and SUPABASE_ANON_KEY in your build environment.',
                  )
                else if (user == null) ...[
                  TextField(
                    controller: _emailCtrl,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _busy ? null : _signIn,
                          child: const Text('Sign In'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _busy ? null : _signUp,
                          child: const Text('Create Account'),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _busy ? null : () => _runSync(sync),
                          icon: const Icon(Icons.sync),
                          label: const Text('Sync Now'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () async {
                                await Supabase.instance.client.auth.signOut();
                                setState(() => _status = 'Signed out.');
                              },
                        child: const Text('Sign Out'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          KakshaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cloudinary Media Attachments',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Upload timetable photos, PYQ PDFs, or diagrams (≤ 5 MB, unsigned preset, kaksha_uploads/).',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton.icon(
                  onPressed: _busy ? null : _pickAndUploadMedia,
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: const Text('Select File to Upload'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _signIn() async {
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
      setState(() => _status = 'Signed in. Ready to sync.');
    } catch (e) {
      setState(() => _status = 'Sign in failed: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _signUp() async {
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.signUp(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
      setState(() => _status = 'Account created. Check email if confirmation is enabled.');
    } catch (e) {
      setState(() => _status = 'Sign up failed: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _runSync(SyncService sync) async {
    setState(() => _busy = true);
    try {
      final summary = await sync.syncNow();
      setState(() {
        _status =
            'Synced: ${summary.pushedCount} pushed, ${summary.pulledCount} pulled.';
      });
    } catch (e) {
      setState(() => _status = 'Sync error: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _pickAndUploadMedia() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: CloudinaryService.allowedExtensions,
    );
    if (files.isEmpty || files.first.path == null) return;

    const cloudName = String.fromEnvironment('CLOUDINARY_CLOUD_NAME');
    const preset = String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET');
    final service = CloudinaryService(
      cloudName: cloudName,
      uploadPreset: preset,
    );

    setState(() => _busy = true);
    try {
      final res = await service.uploadAttachment(File(files.first.path!));
      setState(() => _status = 'Uploaded & cached: ${res.secureUrl}');
    } catch (e) {
      setState(() => _status = 'Upload notice: $e');
    } finally {
      setState(() => _busy = false);
    }
  }
}
