import 'dart:async';

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/services/native_bridge_service.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';
import 'growing_tree_painter.dart';

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  static const List<int> _presets = [15, 25, 45, 60];
  int _selectedMinutes = 25;
  String? _subjectId;
  bool _strictMode = false;
  bool _enableBlocker = false;
  bool _enableDnd = false;

  bool _isRunning = false;
  bool _isPaused = false;
  int _remainingSeconds = 25 * 60;
  DateTime? _sessionStartUtc;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _startSession() async {
    if (_enableBlocker) {
      final hasUsage =
          await NativeBridgeService.instance.hasUsageStatsPermission();
      if (!hasUsage && mounted) {
        await _showDisclosureDialog(
          title: 'Usage Access Required for App Blocker',
          body: 'Kaksha checks the current foreground app package locally '
              'during your active Focus session to block distracting apps. '
              'Zero app lists or usage data ever leave your device.',
          onProceed: () =>
              NativeBridgeService.instance.openUsageStatsSettings(),
        );
      }
      final blocked = await ref.read(appDatabaseProvider).select(
            ref.read(appDatabaseProvider).blockedApps,
          ).get();
      await NativeBridgeService.instance.startFocusBlocker(
        blockedPackages:
            blocked.where((b) => b.isEnabled).map((b) => b.packageName).toList(),
        durationMinutes: _selectedMinutes,
        strictMode: _strictMode,
      );
    }

    if (_enableDnd) {
      final hasDnd = await NativeBridgeService.instance.hasDndAccess();
      if (hasDnd) {
        await NativeBridgeService.instance.setDndEnabled(true);
      }
    }

    setState(() {
      _isRunning = true;
      _isPaused = false;
      _remainingSeconds = _selectedMinutes * 60;
      _sessionStartUtc = DateTime.now().toUtc();
    });

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (_isPaused) return;
      if (_enableBlocker && _remainingSeconds % 3 == 0) {
        final blockedPkg =
            await NativeBridgeService.instance.checkBlockedForeground();
        if (blockedPkg != null) {
          await NativeBridgeService.instance.bringToFront();
        }
      }
      if (_remainingSeconds <= 1) {
        t.cancel();
        _finishSession(completed: true);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  Future<void> _requestStopSession() async {
    if (_strictMode) {
      final ctrl = TextEditingController();
      const phrase = 'END FOCUS';
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Strict Mode Active'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Type "END FOCUS" to exit early:'),
              const SizedBox(height: 8),
              TextField(controller: ctrl),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep Focusing'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(ctx, ctrl.text.trim().toUpperCase() == phrase),
              child: const Text('End Session'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    await _finishSession(completed: false);
  }

  Future<void> _finishSession({required bool completed}) async {
    _timer?.cancel();
    await NativeBridgeService.instance.stopFocusBlocker();
    if (_enableDnd) {
      await NativeBridgeService.instance.setDndEnabled(false);
    }

    final start = _sessionStartUtc ?? DateTime.now().toUtc();
    final elapsedMinutes =
        ((_selectedMinutes * 60 - _remainingSeconds) / 60).round().clamp(0, 240);

    if (elapsedMinutes > 0 || completed) {
      final db = ref.read(appDatabaseProvider);
      await db.into(db.focusSessions).insert(
            FocusSessionsCompanion.insert(
              id: const Uuid().v4(),
              subjectId: Value(_subjectId),
              startTime: start,
              endTime: Value(DateTime.now().toUtc()),
              durationMinutes: completed ? _selectedMinutes : elapsedMinutes,
              completed: Value(completed),
            ),
          );
    }

    if (mounted) {
      setState(() {
        _isRunning = false;
        _isPaused = false;
        _remainingSeconds = _selectedMinutes * 60;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            completed
                ? 'Focus session complete! Great work.'
                : 'Session ended early. Progress saved without penalty.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final subjects = ref.watch(subjectsStreamProvider).value ?? [];
    final tokens = context.kakshaColors;

    final totalSeconds = _selectedMinutes * 60;
    final progress = _isRunning
        ? (totalSeconds - _remainingSeconds) / totalSeconds
        : 0.2;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus & Pomodoro'),
        actions: [
          IconButton(
            tooltip: 'App Blocker List',
            icon: const Icon(Icons.block_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BlockedAppsScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Private DNS Guide',
            icon: const Icon(Icons.dns_outlined),
            onPressed: () => _showPrivateDnsGuide(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          KakshaCard(
            color: tokens.selectedBg,
            child: Column(
              children: [
                GrowingTreeView(progress: _isRunning ? progress : 0.65),
                const SizedBox(height: AppSpacing.md),
                Text(
                  '${(_remainingSeconds ~/ 60).toString().padLeft(2, '0')}:${(_remainingSeconds % 60).toString().padLeft(2, '0')}',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontSize: 44,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (!_isRunning) ...[
                  Wrap(
                    spacing: 8,
                    children: [
                      ..._presets.map(
                        (m) => ChoiceChip(
                          label: Text('${m}m'),
                          selected: _selectedMinutes == m,
                          onSelected: (_) => setState(() {
                            _selectedMinutes = m;
                            _remainingSeconds = m * 60;
                          }),
                        ),
                      ),
                      ActionChip(
                        label: const Text('Custom'),
                        onPressed: () => _pickCustomMinutes(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (subjects.isNotEmpty)
                    DropdownButtonFormField<String?>(
                      initialValue: _subjectId,
                      decoration: const InputDecoration(
                        labelText: 'Study Subject (Optional)',
                      ),
                      items: [
                        const DropdownMenuItem(
                            value: null, child: Text('General Study')),
                        ...subjects.map(
                          (s) =>
                              DropdownMenuItem(value: s.id, child: Text(s.name)),
                        ),
                      ],
                      onChanged: (v) => setState(() => _subjectId = v),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _startSession,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start Focus Session'),
                    ),
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              setState(() => _isPaused = !_isPaused),
                          icon: Icon(
                              _isPaused ? Icons.play_arrow : Icons.pause),
                          label: Text(_isPaused ? 'Resume' : 'Pause'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _requestStopSession,
                          icon: const Icon(Icons.stop_rounded),
                          label: const Text('End'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          KakshaCard(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('App Blocker Overlay'),
                  subtitle: const Text(
                    'Uses local UsageStats / Accessibility only while focusing',
                  ),
                  value: _enableBlocker,
                  onChanged: (v) => setState(() => _enableBlocker = v),
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Auto Do Not Disturb'),
                  subtitle: const Text('Requires DND policy access'),
                  value: _enableDnd,
                  onChanged: (v) async {
                    if (v) {
                      final has =
                          await NativeBridgeService.instance.hasDndAccess();
                      if (!has && context.mounted) {
                        await _showDisclosureDialog(
                          title: 'Do Not Disturb Access',
                          body: 'Kaksha uses DND access only to silence '
                              'notifications during Focus sessions you start.',
                          onProceed: () =>
                              NativeBridgeService.instance.openDndSettings(),
                        );
                      }
                    }
                    setState(() => _enableDnd = v);
                  },
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Strict Mode'),
                  subtitle:
                      const Text('Require typing challenge to end session early'),
                  value: _strictMode,
                  onChanged: (v) => setState(() => _strictMode = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Focus Statistics', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          StreamBuilder<List<FocusSession>>(
            stream: (db.select(db.focusSessions)
                  ..orderBy([(f) => OrderingTerm.desc(f.startTime)]))
                .watch(),
            builder: (context, snap) {
              final sessions = snap.data ?? [];
              final totalMin = sessions.fold<int>(
                  0, (sum, s) => sum + s.durationMinutes);
              final longest = sessions.isEmpty
                  ? 0
                  : sessions
                      .map((s) => s.durationMinutes)
                      .reduce((a, b) => a > b ? a : b);
              return KakshaCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatCol(
                      value: '${(totalMin / 60).toStringAsFixed(1)}h',
                      label: 'Total Focus',
                    ),
                    _StatCol(
                      value: '${sessions.length}',
                      label: 'Sessions',
                    ),
                    _StatCol(
                      value: '${longest}m',
                      label: 'Longest',
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickCustomMinutes(BuildContext context) async {
    final ctrl = TextEditingController(text: _selectedMinutes.toString());
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Custom Duration (Minutes)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final m = (int.tryParse(ctrl.text) ?? 25).clamp(1, 180);
              setState(() {
                _selectedMinutes = m;
                _remainingSeconds = m * 60;
              });
              Navigator.pop(ctx);
            },
            child: const Text('Set'),
          ),
        ],
      ),
    );
  }

  Future<void> _showDisclosureDialog({
    required String title,
    required String body,
    required Future<void> Function() onProceed,
  }) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Not Now'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await onProceed();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _showPrivateDnsGuide(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Android Private DNS Guide'),
        content: const Text(
          'To reduce distracting web content without a VPN:\n'
          '1. Open Android Settings → Network & Internet → Private DNS.\n'
          '2. Select "Private DNS provider hostname".\n'
          '3. Enter a family-safe DNS (e.g. family.adguard-dns.com) and save.\n'
          '4. Switch back to Automatic anytime to disable.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  const _StatCol({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.titleLarge),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class BlockedAppsScreen extends ConsumerStatefulWidget {
  const BlockedAppsScreen({super.key});

  @override
  ConsumerState<BlockedAppsScreen> createState() => _BlockedAppsScreenState();
}

class _BlockedAppsScreenState extends ConsumerState<BlockedAppsScreen> {
  static const _presets = [
    ('com.instagram.android', 'Instagram', 'social'),
    ('com.google.android.youtube', 'YouTube', 'social'),
    ('com.whatsapp', 'WhatsApp', 'social'),
    ('com.zhiliaoapp.musically', 'TikTok', 'social'),
    ('com.dts.freefireth', 'Free Fire', 'games'),
  ];

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Blocked Applications')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          for (final (pkg, label, cat) in _presets) {
            await db.into(db.blockedApps).insertOnConflictUpdate(
                  BlockedAppsCompanion.insert(
                    id: pkg,
                    packageName: pkg,
                    appLabel: label,
                    category: Value(cat),
                  ),
                );
          }
        },
        icon: const Icon(Icons.playlist_add),
        label: const Text('Add Social/Game Presets'),
      ),
      body: StreamBuilder<List<BlockedApp>>(
        stream: db.select(db.blockedApps).watch(),
        builder: (context, snap) {
          final apps = snap.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickInstalledApp(context, db),
                      icon: const Icon(Icons.apps),
                      label: const Text('Pick Installed App'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (apps.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(
                    child: Text(
                      'Tap "Pick Installed App" or "Add Social/Game Presets" to block distracting apps.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                ...apps.map(
                  (app) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: KakshaCard(
                      child: SwitchListTile(
                        title: Text(app.appLabel),
                        subtitle: Text('${app.packageName} • ${app.category}'),
                        value: app.isEnabled,
                        onChanged: (v) async {
                          await (db.update(db.blockedApps)
                                ..where((a) => a.id.equals(app.id)))
                              .write(BlockedAppsCompanion(isEnabled: Value(v)));
                        },
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickInstalledApp(BuildContext context, AppDatabase db) async {
    final installed = await NativeBridgeService.instance.getInstalledApps();
    if (!context.mounted) return;
    if (installed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No launchable apps returned on this platform.'),
        ),
      );
      return;
    }
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select App to Block'),
        content: SizedBox(
          width: double.maxFinite,
          height: 360,
          child: ListView.builder(
            itemCount: installed.length,
            itemBuilder: (_, i) {
              final app = installed[i];
              return ListTile(
                title: Text(app.label),
                subtitle: Text(app.packageName),
                onTap: () async {
                  await db.into(db.blockedApps).insertOnConflictUpdate(
                        BlockedAppsCompanion.insert(
                          id: app.packageName,
                          packageName: app.packageName,
                          appLabel: app.label,
                          category: const Value('custom'),
                        ),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              );
            },
          ),
        ),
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
