import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/helpers/attendance_calculator.dart';
import '../../../core/widgets/attendance_ring.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';

class AttendanceDetailScreen extends ConsumerStatefulWidget {
  const AttendanceDetailScreen({
    super.key,
    required this.subjectId,
    this.initialSimulator = false,
  });

  final String subjectId;
  final bool initialSimulator;

  @override
  ConsumerState<AttendanceDetailScreen> createState() =>
      _AttendanceDetailScreenState();
}

class _AttendanceDetailScreenState
    extends ConsumerState<AttendanceDetailScreen> {
  int _extraAttend = 0;
  int _extraBunk = 0;

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(allSubjectsStreamProvider).value ?? [];
    final subject =
        subjects.where((s) => s.id == widget.subjectId).firstOrNull;
    final logs = (ref.watch(attendanceLogsStreamProvider).value ?? [])
        .where((l) => l.subjectId == widget.subjectId)
        .toList();
    final tokens = context.kakshaColors;

    if (subject == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Attendance')),
        body: const Center(child: Text('Subject not found.')),
      );
    }

    final presentCount = logs.where((l) => l.status == 'present').length;
    final conductedCount = logs.where((l) => l.status != 'cancelled').length;
    final stats = AttendanceStats(
      attended: subject.initialAttended + presentCount,
      totalConducted: subject.initialTotal + conductedCount,
      targetPercent: subject.targetAttendancePercent,
    );
    final simulated = stats.simulate(
      extraAttend: _extraAttend,
      extraBunk: _extraBunk,
    );

    return Scaffold(
      appBar: AppBar(title: Text(subject.name)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          KakshaCard(
            child: Row(
              children: [
                AttendanceRing(
                  percent: stats.currentPercent,
                  targetPercent: stats.targetPercent,
                  reducedMotion: ref.watch(reducedMotionProvider),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${stats.attended} / ${stats.totalConducted} Attended',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Target: ${stats.targetPercent.toStringAsFixed(0)}%',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        stats.isAboveOrAtTarget
                            ? 'You can safely bunk ${stats.safeBunkCount} classes.'
                            : (stats.classesNeededForTarget < 0
                                ? '100% target cannot be reached after a miss.'
                                : 'Attend next ${stats.classesNeededForTarget} classes to reach target.'),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: stats.isAboveOrAtTarget
                                  ? tokens.success
                                  : tokens.error,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Manual Today Quick Mark
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _logManual(subject.id, 'present'),
                  icon: const Icon(Icons.check),
                  label: const Text('Mark Present'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _logManual(subject.id, 'absent'),
                  icon: const Icon(Icons.close),
                  label: const Text('Mark Absent'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // What-If Simulator
          KakshaCard(
            color: tokens.selectedBg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'What-If Attendance Simulator',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Projected: ${simulated.currentPercent.toStringAsFixed(1)}% (${simulated.attended}/${simulated.totalConducted})',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: simulated.isAboveOrAtTarget
                            ? tokens.success
                            : tokens.error,
                      ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Attend upcoming classes: $_extraAttend'),
                Slider(
                  value: _extraAttend.toDouble(),
                  min: 0,
                  max: 20,
                  divisions: 20,
                  onChanged: (v) => setState(() => _extraAttend = v.toInt()),
                ),
                Text('Bunk upcoming classes: $_extraBunk'),
                Slider(
                  value: _extraBunk.toDouble(),
                  min: 0,
                  max: 20,
                  divisions: 20,
                  onChanged: (v) => setState(() => _extraBunk = v.toInt()),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Attendance History (${logs.length})',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          if (logs.isEmpty)
            KakshaCard(
              child: Text(
                'No logged classes yet. Cancelled classes never count as conducted.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            ...logs.map(
              (log) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: KakshaCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(log.date,
                                style: Theme.of(context).textTheme.titleMedium),
                            Text(
                              log.status.toUpperCase(),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      DropdownButton<String>(
                        value: log.status,
                        items: const [
                          DropdownMenuItem(value: 'present', child: Text('Present')),
                          DropdownMenuItem(value: 'absent', child: Text('Absent')),
                          DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
                        ],
                        onChanged: (v) async {
                          if (v == null) return;
                          final db = ref.read(appDatabaseProvider);
                          await (db.update(db.attendanceLogs)
                                ..where((t) => t.id.equals(log.id)))
                              .write(AttendanceLogsCompanion(
                            status: Value(v),
                            updatedAt: Value(DateTime.now().toUtc()),
                          ));
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final db = ref.read(appDatabaseProvider);
                          await (db.delete(db.attendanceLogs)
                                ..where((t) => t.id.equals(log.id)))
                              .go();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _logManual(String subjectId, String status) async {
    final db = ref.read(appDatabaseProvider);
    final dateKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final now = DateTime.now().toUtc();
    final existing = await (db.select(db.attendanceLogs)
          ..where((t) => t.subjectId.equals(subjectId))
          ..where((t) => t.slotId.isNull())
          ..where((t) => t.date.equals(dateKey)))
        .getSingleOrNull();

    if (existing != null) {
      await (db.update(db.attendanceLogs)
            ..where((t) => t.id.equals(existing.id)))
          .write(AttendanceLogsCompanion(
        status: Value(status),
        updatedAt: Value(now),
      ));
    } else {
      await db.into(db.attendanceLogs).insert(
            AttendanceLogsCompanion.insert(
              id: const Uuid().v4(),
              subjectId: subjectId,
              date: dateKey,
              status: status,
              updatedAt: now,
            ),
          );
    }
  }
}
