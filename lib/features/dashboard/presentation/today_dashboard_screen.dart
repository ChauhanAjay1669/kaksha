import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/helpers/attendance_calculator.dart';
import '../../../core/services/native_bridge_service.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';
import '../../tasks/presentation/quick_add_task_sheet.dart';

class TodayDashboardScreen extends ConsumerWidget {
  const TodayDashboardScreen({super.key});

  String _greeting(AppLocalizations l10n, int hour) {
    if (hour < 12) return l10n.greetingMorning;
    if (hour < 17) return l10n.greetingAfternoon;
    return l10n.greetingEvening;
  }

  String _formatMinutes(int totalMinutes) {
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    final period = h >= 12 ? 'PM' : 'AM';
    final displayH = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$displayH:${m.toString().padLeft(2, '0')} $period';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.kakshaColors;
    final cs = Theme.of(context).colorScheme;
    final profile = ref.watch(userProfileProvider).value;
    final subjects = ref.watch(subjectsStreamProvider).value ?? [];
    final slots = ref.watch(timetableSlotsStreamProvider).value ?? [];
    final logs = ref.watch(attendanceLogsStreamProvider).value ?? [];
    final tasks = ref.watch(tasksStreamProvider).value ?? [];
    final exams = ref.watch(examsStreamProvider).value ?? [];
    final visibleCards = ref.watch(visibleDashboardCardsProvider);

    final now = DateTime.now();
    final todayKey = DateFormat('yyyy-MM-dd').format(now);
    final nowMinutes = now.hour * 60 + now.minute;
    final subjectMap = {for (final s in subjects) s.id: s};

    final todaySlots = slots
        .where((s) => s.dayOfWeek == now.weekday && subjectMap.containsKey(s.subjectId))
        .toList()
      ..sort((a, b) => a.startTimeMinutes.compareTo(b.startTimeMinutes));

    final nextSlot = todaySlots
        .where((s) => s.endTimeMinutes > nowMinutes)
        .firstOrNull;

    final pendingTasks = tasks.where((t) => !t.isCompleted).toList();
    final completedTodayTasks = tasks.where((t) => t.isCompleted).length;
    final totalTasks = tasks.length;

    final upcomingExams = exams
        .where((e) => e.examDateTime.toLocal().isAfter(now))
        .take(3)
        .toList();

    // Sync Android Home Screen Widgets whenever Today Dashboard builds.
    NativeBridgeService.instance.updateHomeWidgets(
      todayClassesSummary: todaySlots.isEmpty
          ? l10n.emptyNoClassesToday
          : '${todaySlots.length} classes today${nextSlot != null ? ' • Next ${_formatMinutes(nextSlot.startTimeMinutes)}' : ''}',
      nextTaskTitle: pendingTasks.isEmpty
          ? l10n.emptyNoTasks
          : pendingTasks.first.title,
      focusSummary: 'Tap to start Pomodoro',
      progressSummary: '$completedTodayTasks / $totalTasks tasks done',
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/logo/kaksha-final-icon.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_greeting(l10n, now.hour)}, ${profile?.displayName ?? 'Student'}',
                    style: Theme.of(context).textTheme.titleLarge,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    DateFormat('EEEE, d MMM yyyy').format(now),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Customize Dashboard',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _showCustomizeSheet(context, ref),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // Quick Actions (Always accessible in 1-2 taps)
          Text(l10n.quickActionsTitle,
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _QuickChip(
                  icon: Icons.add_task_rounded,
                  label: l10n.actionAddTask,
                  onTap: () => showQuickAddTaskSheet(context),
                ),
                const SizedBox(width: AppSpacing.sm),
                _QuickChip(
                  icon: Icons.bolt_rounded,
                  label: l10n.actionQuickDrill,
                  onTap: () => context.push('/study/practice/quick-drill'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _QuickChip(
                  icon: Icons.how_to_reg_outlined,
                  label: l10n.navClasses,
                  onTap: () => context.go('/classes'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _QuickChip(
                  icon: Icons.note_add_outlined,
                  label: l10n.actionAddNote,
                  onTap: () => context.push('/study/cheatsheets'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _QuickChip(
                  icon: Icons.calculate_outlined,
                  label: l10n.actionCgpa,
                  onTap: () => context.push('/study/cgpa'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          if (visibleCards.contains('progress')) ...[
            KakshaCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily Progress',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$completedTodayTasks of $totalTasks tasks done • ${todaySlots.length} classes today',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: totalTasks == 0
                                ? 0
                                : completedTodayTasks / totalTasks,
                            minHeight: 8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          if (visibleCards.contains('next_class')) ...[
            KakshaCard(
              color: tokens.selectedBg,
              onTap: nextSlot == null
                  ? null
                  : () => context.push('/classes/attendance/${nextSlot.subjectId}'),
              child: Row(
                children: [
                  Icon(Icons.schedule_rounded, color: cs.primary, size: 28),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Next Upcoming Class',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: cs.primary,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          nextSlot == null
                              ? 'No more classes scheduled today'
                              : '${(nextSlot.title != null && nextSlot.title!.isNotEmpty) ? nextSlot.title! : (subjectMap[nextSlot.subjectId]?.name ?? 'Class')} • ${_formatMinutes(nextSlot.startTimeMinutes)}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (nextSlot?.room != null &&
                            nextSlot!.room!.isNotEmpty)
                          Text(
                            'Room: ${nextSlot.room}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          if (visibleCards.contains('timetable')) ...[
            _SectionHeader(
              title: "Today's Timetable & Attendance",
              actionLabel: 'See All',
              onAction: () => context.go('/classes'),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (todaySlots.isEmpty)
              KakshaCard(
                child: Text(
                  'No classes scheduled for today. Tap Classes to add your timetable.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else
              ...todaySlots.map((slot) {
                final subj = subjectMap[slot.subjectId]!;
                final existingLog = logs
                    .where((l) =>
                        l.subjectId == subj.id &&
                        l.slotId == slot.id &&
                        l.date == todayKey)
                    .firstOrNull;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: KakshaCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (slot.title != null && slot.title!.isNotEmpty)
                                    ? slot.title!
                                    : subj.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                '${_formatMinutes(slot.startTimeMinutes)} - ${_formatMinutes(slot.endTimeMinutes)}'
                                '${slot.detail != null && slot.detail!.isNotEmpty ? ' • ${slot.detail}' : ''}'
                                '${slot.room != null && slot.room!.isNotEmpty ? ' • ${slot.room}' : ''}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        _AttBtn(
                          label: 'P',
                          selected: existingLog?.status == 'present',
                          color: tokens.success,
                          onTap: () => _markAttendance(
                              ref, subj.id, slot.id, todayKey, 'present'),
                        ),
                        const SizedBox(width: 6),
                        _AttBtn(
                          label: 'A',
                          selected: existingLog?.status == 'absent',
                          color: tokens.error,
                          onTap: () => _markAttendance(
                              ref, subj.id, slot.id, todayKey, 'absent'),
                        ),
                        const SizedBox(width: 6),
                        _AttBtn(
                          label: 'C',
                          selected: existingLog?.status == 'cancelled',
                          color: tokens.secondaryText,
                          onTap: () => _markAttendance(
                              ref, subj.id, slot.id, todayKey, 'cancelled'),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: AppSpacing.md),
          ],

          if (visibleCards.contains('attendance') && subjects.isNotEmpty) ...[
            _SectionHeader(
              title: 'Attendance Overview',
              actionLabel: 'Simulator',
              onAction: () =>
                  context.push('/classes/attendance/${subjects.first.id}/simulator'),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: subjects.length,
                separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, i) {
                  final s = subjects[i];
                  final subLogs = logs.where((l) => l.subjectId == s.id);
                  final presentCount = subLogs
                      .where((l) => l.status == 'present')
                      .length;
                  final conductedCount = subLogs
                      .where((l) => l.status != 'cancelled')
                      .length;
                  final stats = AttendanceStats(
                    attended: s.initialAttended + presentCount,
                    totalConducted: s.initialTotal + conductedCount,
                    targetPercent: s.targetAttendancePercent,
                  );
                  return SizedBox(
                    width: 175,
                    child: KakshaCard(
                      onTap: () => context.push('/classes/attendance/${s.id}'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            s.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${stats.currentPercent.toStringAsFixed(1)}% (${stats.attended}/${stats.totalConducted})',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: stats.isAboveOrAtTarget
                                      ? tokens.success
                                      : tokens.error,
                                ),
                          ),
                          Text(
                            stats.isAboveOrAtTarget
                                ? 'Safe bunks: ${stats.safeBunkCount}'
                                : 'Need ${stats.classesNeededForTarget} classes',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          if (visibleCards.contains('tasks')) ...[
            _SectionHeader(
              title: 'Pending Tasks (${pendingTasks.length})',
              actionLabel: 'All Tasks',
              onAction: () => context.go('/tasks'),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (pendingTasks.isEmpty)
              KakshaCard(
                child: Text(
                  'All caught up! Tap Add Task to plan your day.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else
              ...pendingTasks.take(4).map(
                    (task) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: KakshaCard(
                        onTap: () => context.push('/tasks/${task.id}'),
                        child: Row(
                          children: [
                            Checkbox(
                              value: task.isCompleted,
                              onChanged: (val) async {
                                final db = ref.read(appDatabaseProvider);
                                await (db.update(db.tasks)
                                      ..where((t) => t.id.equals(task.id)))
                                    .write(TasksCompanion(
                                  isCompleted: Value(val ?? true),
                                  updatedAt: Value(DateTime.now().toUtc()),
                                ));
                              },
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(task.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge),
                                  if (task.dueDateTime != null)
                                    Text(
                                      DateFormat('d MMM, h:mm a').format(
                                          task.dueDateTime!.toLocal()),
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            const SizedBox(height: AppSpacing.md),
          ],

          if (visibleCards.contains('exams')) ...[
            _SectionHeader(
              title: 'Upcoming Exams',
              actionLabel: 'View All',
              onAction: () => context.go('/exams'),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (upcomingExams.isEmpty)
              KakshaCard(
                child: Text(
                  'No upcoming exams added yet.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else
              ...upcomingExams.map((exam) {
                final daysLeft =
                    exam.examDateTime.toLocal().difference(now).inDays;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: KakshaCard(
                    onTap: () => context.push('/exams/${exam.id}'),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(exam.title,
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                              Text(
                                DateFormat('EEE, d MMM • h:mm a')
                                    .format(exam.examDateTime.toLocal()),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Chip(label: Text('${daysLeft < 0 ? 0 : daysLeft}d left')),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }

  Future<void> _markAttendance(
    WidgetRef ref,
    String subjectId,
    String slotId,
    String dateKey,
    String status,
  ) async {
    final db = ref.read(appDatabaseProvider);
    final now = DateTime.now().toUtc();
    final existing = await (db.select(db.attendanceLogs)
          ..where((t) => t.subjectId.equals(subjectId))
          ..where((t) => t.slotId.equals(slotId))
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
              slotId: Value(slotId),
              date: dateKey,
              status: status,
              updatedAt: now,
            ),
          );
    }
  }

  void _showCustomizeSheet(BuildContext context, WidgetRef ref) {
    const labels = {
      'progress': 'Daily Progress',
      'next_class': 'Next Upcoming Class',
      'timetable': "Today's Timetable",
      'attendance': 'Attendance Overview',
      'tasks': 'Pending Tasks',
      'exams': 'Upcoming Exams',
    };
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final visible = ref.watch(visibleDashboardCardsProvider);
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Customize Today Cards',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                ...labels.entries.map(
                  (e) => SwitchListTile(
                    title: Text(e.value),
                    value: visible.contains(e.key),
                    onChanged: (_) => ref
                        .read(visibleDashboardCardsProvider.notifier)
                        .toggle(e.key),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onTap,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}

class _AttBtn extends StatelessWidget {
  const _AttBtn({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : color,
          ),
        ),
      ),
    );
  }
}
