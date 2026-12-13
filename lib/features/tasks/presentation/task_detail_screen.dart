import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';

class TaskDetailScreen extends ConsumerStatefulWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _subtaskCtrl = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    _subtaskCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final tasks = ref.watch(tasksStreamProvider).value ?? [];
    final task = tasks.where((t) => t.id == widget.taskId).firstOrNull;

    if (task == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Task Details')),
        body: const Center(child: Text('Task not found.')),
      );
    }

    if (!_loaded) {
      _titleCtrl.text = task.title;
      _notesCtrl.text = task.notes ?? '';
      _loaded = true;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Details'),
        actions: [
          TextButton(
            onPressed: () async {
              final t = _titleCtrl.text.trim();
              if (t.isEmpty) return;
              await (db.update(db.tasks)..where((row) => row.id.equals(task.id)))
                  .write(TasksCompanion(
                title: Value(t),
                notes: Value(_notesCtrl.text.trim().isEmpty
                    ? null
                    : _notesCtrl.text.trim()),
                updatedAt: Value(DateTime.now().toUtc()),
              ));
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _notesCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Notes'),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Subtasks', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _subtaskCtrl,
                  decoration: const InputDecoration(hintText: 'Add a subtask...'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ElevatedButton(
                onPressed: () async {
                  final st = _subtaskCtrl.text.trim();
                  if (st.isEmpty) return;
                  await db.into(db.subtasks).insert(
                        SubtasksCompanion.insert(
                          id: const Uuid().v4(),
                          taskId: task.id,
                          title: st,
                        ),
                      );
                  _subtaskCtrl.clear();
                },
                child: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          StreamBuilder<List<Subtask>>(
            stream: (db.select(db.subtasks)
                  ..where((s) => s.taskId.equals(task.id))
                  ..orderBy([(s) => OrderingTerm.asc(s.sortOrder)]))
                .watch(),
            builder: (context, snap) {
              final list = snap.data ?? [];
              return Column(
                children: list
                    .map(
                      (sub) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: KakshaCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          child: Row(
                            children: [
                              Checkbox(
                                value: sub.isDone,
                                onChanged: (v) async {
                                  await (db.update(db.subtasks)
                                        ..where((s) => s.id.equals(sub.id)))
                                      .write(SubtasksCompanion(
                                          isDone: Value(v ?? false)));
                                },
                              ),
                              Expanded(child: Text(sub.title)),
                              IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () async {
                                  await (db.delete(db.subtasks)
                                        ..where((s) => s.id.equals(sub.id)))
                                      .go();
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
