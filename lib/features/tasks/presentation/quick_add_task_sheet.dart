import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/services/notification_service.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';

Future<void> showQuickAddTaskSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _QuickAddTaskSheet(),
  );
}

class _QuickAddTaskSheet extends ConsumerStatefulWidget {
  const _QuickAddTaskSheet();

  @override
  ConsumerState<_QuickAddTaskSheet> createState() => _QuickAddTaskSheetState();
}

class _QuickAddTaskSheetState extends ConsumerState<_QuickAddTaskSheet> {
  final _titleCtrl = TextEditingController();
  String? _subjectId;
  DateTime? _dueDateTime = DateTime.now().add(const Duration(hours: 3));
  String _priority = 'medium';
  String _repeatRule = 'none';

  @override
  void initState() {
    super.initState();
    _priority = ref.read(preferencesServiceProvider).defaultTaskPriority;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    final db = ref.read(appDatabaseProvider);
    final now = DateTime.now().toUtc();
    final taskId = const Uuid().v4();
    await db.into(db.tasks).insert(
          TasksCompanion.insert(
            id: taskId,
            subjectId: Value(_subjectId),
            title: title,
            dueDateTime: Value(_dueDateTime?.toUtc()),
            priority: Value(_priority),
            repeatRule: Value(_repeatRule),
            createdAt: now,
            updatedAt: now,
          ),
        );
    if (_dueDateTime != null &&
        ref.read(preferencesServiceProvider).notificationsEnabled) {
      await NotificationService.instance.scheduleTaskReminder(
        taskId: taskId,
        title: title,
        dueLocal: _dueDateTime!,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(subjectsStreamProvider).value ?? [];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quick Add Task', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _titleCtrl,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: const InputDecoration(
              hintText: 'e.g. Complete OS Lab Report',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  avatar: const Icon(Icons.event_outlined, size: 18),
                  label: Text(
                    _dueDateTime == null
                        ? 'No Due Date'
                        : DateFormat('d MMM, h:mm a').format(_dueDateTime!),
                  ),
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _dueDateTime ?? DateTime.now(),
                      firstDate: DateTime.now().subtract(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                    );
                    if (date == null || !context.mounted) return;
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(
                        _dueDateTime ?? DateTime.now(),
                      ),
                    );
                    setState(() {
                      _dueDateTime = DateTime(
                        date.year,
                        date.month,
                        date.day,
                        time?.hour ?? 18,
                        time?.minute ?? 0,
                      );
                    });
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text('Priority: ${_priority.toUpperCase()}'),
                  selected: _priority == 'high',
                  onSelected: (_) {
                    setState(() {
                      _priority = switch (_priority) {
                        'low' => 'medium',
                        'medium' => 'high',
                        _ => 'low',
                      };
                    });
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text('Repeat: $_repeatRule'),
                  selected: _repeatRule != 'none',
                  onSelected: (_) {
                    setState(() {
                      _repeatRule = switch (_repeatRule) {
                        'none' => 'daily',
                        'daily' => 'weekly',
                        _ => 'none',
                      };
                    });
                  },
                ),
                if (subjects.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  DropdownButton<String?>(
                    value: _subjectId,
                    hint: const Text('Subject'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('No Subject')),
                      ...subjects.map(
                        (s) => DropdownMenuItem(value: s.id, child: Text(s.name)),
                      ),
                    ],
                    onChanged: (v) => setState(() => _subjectId = v),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _save,
              child: const Text('Add Task'),
            ),
          ),
        ],
      ),
    );
  }
}
