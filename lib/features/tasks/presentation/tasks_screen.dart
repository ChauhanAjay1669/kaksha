import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/helpers/task_recurrence.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';
import 'quick_add_task_sheet.dart';

enum TaskFilter { all, open, overdue, completed, today, upcoming }

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  TaskFilter _filter = TaskFilter.open;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(tasksStreamProvider).value ?? [];
    final subjects = ref.watch(subjectsStreamProvider).value ?? [];
    final subjectMap = {for (final s in subjects) s.id: s};
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));
    final tokens = context.kakshaColors;

    final filtered = tasks.where((t) {
      if (_search.isNotEmpty &&
          !t.title.toLowerCase().contains(_search.toLowerCase())) {
        return false;
      }
      final due = t.dueDateTime?.toLocal();
      return switch (_filter) {
        TaskFilter.all => true,
        TaskFilter.open => !t.isCompleted,
        TaskFilter.completed => t.isCompleted,
        TaskFilter.overdue =>
          !t.isCompleted && due != null && due.isBefore(now),
        TaskFilter.today => !t.isCompleted &&
            due != null &&
            !due.isBefore(todayStart) &&
            due.isBefore(tomorrowStart),
        TaskFilter.upcoming =>
          !t.isCompleted && due != null && !due.isBefore(tomorrowStart),
      };
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Tasks')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showQuickAddTaskSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Task'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search tasks...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              children: TaskFilter.values.map((f) {
                final label = f.name[0].toUpperCase() + f.name.substring(1);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? EmptyStateView(
                    icon: Icons.task_alt_rounded,
                    title: 'No tasks in ${_filter.name}',
                    subtitle: 'Tap Add Task to create assignments or study goals.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (ctx, i) {
                      final task = filtered[i];
                      final due = task.dueDateTime?.toLocal();
                      final isOverdue = !task.isCompleted &&
                          due != null &&
                          due.isBefore(now);
                      final subj = task.subjectId != null
                          ? subjectMap[task.subjectId]
                          : null;

                      return KakshaCard(
                        onTap: () => context.push('/tasks/${task.id}'),
                        child: Row(
                          children: [
                            Checkbox(
                              value: task.isCompleted,
                              onChanged: (val) =>
                                  _toggleTask(task, val ?? false),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    task.title,
                                    style: Theme.of(ctx)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          decoration: task.isCompleted
                                              ? TextDecoration.lineThrough
                                              : null,
                                          color: task.isCompleted
                                              ? tokens.secondaryText
                                              : tokens.mainText,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      if (due != null)
                                        Text(
                                          DateFormat('d MMM, h:mm a').format(due),
                                          style: Theme.of(ctx)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: isOverdue
                                                    ? tokens.error
                                                    : tokens.secondaryText,
                                              ),
                                        ),
                                      if (subj != null)
                                        Text(
                                          subj.name,
                                          style:
                                              Theme.of(ctx).textTheme.bodySmall,
                                        ),
                                      if (task.repeatRule != 'none')
                                        Text(
                                          'Repeats ${task.repeatRule}',
                                          style:
                                              Theme.of(ctx).textTheme.bodySmall,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (action) =>
                                  _handleMenu(ctx, task, action),
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                    value: 'duplicate',
                                    child: Text('Duplicate')),
                                PopupMenuItem(
                                    value: 'delete', child: Text('Delete')),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleTask(Task task, bool completed) async {
    final db = ref.read(appDatabaseProvider);
    final now = DateTime.now().toUtc();

    await db.transaction(() async {
      await (db.update(db.tasks)..where((t) => t.id.equals(task.id))).write(
        TasksCompanion(
          isCompleted: Value(completed),
          updatedAt: Value(now),
        ),
      );

      // Spawn next occurrence only when completing a recurring task,
      // and disable repeatRule on the completed instance to avoid duplicates.
      if (completed && task.repeatRule != 'none') {
        final baseDue = task.dueDateTime ?? now;
        final nextDue = TaskRecurrence.nextOccurrence(
          currentDue: baseDue,
          repeatRule: task.repeatRule,
          repeatConfigJson: task.repeatConfiguration,
        );
        if (nextDue != null) {
          await (db.update(db.tasks)..where((t) => t.id.equals(task.id))).write(
            const TasksCompanion(repeatRule: Value('none')),
          );
          await db.into(db.tasks).insert(
                TasksCompanion.insert(
                  id: const Uuid().v4(),
                  subjectId: Value(task.subjectId),
                  title: task.title,
                  notes: Value(task.notes),
                  dueDateTime: Value(nextDue),
                  priority: Value(task.priority),
                  repeatRule: Value(task.repeatRule),
                  repeatConfiguration: Value(task.repeatConfiguration),
                  createdAt: now,
                  updatedAt: now,
                ),
              );
        }
      }
    });
  }

  Future<void> _handleMenu(
      BuildContext context, Task task, String action) async {
    final db = ref.read(appDatabaseProvider);
    final now = DateTime.now().toUtc();
    if (action == 'duplicate') {
      await db.into(db.tasks).insert(
            TasksCompanion.insert(
              id: const Uuid().v4(),
              subjectId: Value(task.subjectId),
              title: '${task.title} (Copy)',
              notes: Value(task.notes),
              dueDateTime: Value(task.dueDateTime),
              priority: Value(task.priority),
              repeatRule: Value(task.repeatRule),
              createdAt: now,
              updatedAt: now,
            ),
          );
    } else if (action == 'delete') {
      await (db.delete(db.tasks)..where((t) => t.id.equals(task.id))).go();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted "${task.title}"'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () async {
                await db.into(db.tasks).insertOnConflictUpdate(task);
              },
            ),
          ),
        );
      }
    }
  }
}
