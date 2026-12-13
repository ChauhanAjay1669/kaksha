import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/helpers/spaced_repetition.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';

class ExamDetailScreen extends ConsumerStatefulWidget {
  const ExamDetailScreen({super.key, required this.examId});

  final String examId;

  @override
  ConsumerState<ExamDetailScreen> createState() => _ExamDetailScreenState();
}

class _ExamDetailScreenState extends ConsumerState<ExamDetailScreen> {
  final _topicCtrl = TextEditingController();

  @override
  void dispose() {
    _topicCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final exams = ref.watch(examsStreamProvider).value ?? [];
    final exam = exams.where((e) => e.id == widget.examId).firstOrNull;
    final tokens = context.kakshaColors;

    if (exam == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Exam Details')),
        body: const Center(child: Text('Exam not found.')),
      );
    }

    final daysLeft = exam.examDateTime.toLocal().difference(DateTime.now()).inDays;

    return Scaffold(
      appBar: AppBar(
        title: Text(exam.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              await (db.delete(db.exams)..where((e) => e.id.equals(exam.id)))
                  .go();
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          KakshaCard(
            color: tokens.selectedBg,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEE, d MMM yyyy • h:mm a')
                          .format(exam.examDateTime.toLocal()),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Max Marks: ${exam.maxMarks.toInt()} • Weightage: ${exam.weightagePercent.toInt()}%',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                Text(
                  '${daysLeft < 0 ? 0 : daysLeft}d',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Syllabus & Spaced Repetition',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _topicCtrl,
                  decoration: const InputDecoration(hintText: 'Add syllabus topic...'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ElevatedButton(
                onPressed: () async {
                  final t = _topicCtrl.text.trim();
                  if (t.isEmpty) return;
                  await db.into(db.syllabusTopics).insert(
                        SyllabusTopicsCompanion.insert(
                          id: const Uuid().v4(),
                          examId: exam.id,
                          title: t,
                        ),
                      );
                  _topicCtrl.clear();
                },
                child: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          StreamBuilder<List<SyllabusTopic>>(
            stream: (db.select(db.syllabusTopics)
                  ..where((s) => s.examId.equals(exam.id))
                  ..orderBy([(s) => OrderingTerm.asc(s.sortOrder)]))
                .watch(),
            builder: (context, snap) {
              final topics = snap.data ?? [];
              final completed = topics.where((t) => t.isCompleted).length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (topics.isNotEmpty) ...[
                    LinearProgressIndicator(
                      value: completed / topics.length,
                      minHeight: 8,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$completed of ${topics.length} topics completed',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  ...topics.map(
                    (topic) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: KakshaCard(
                        child: Row(
                          children: [
                            Checkbox(
                              value: topic.isCompleted,
                              onChanged: (v) async {
                                await (db.update(db.syllabusTopics)
                                      ..where((s) => s.id.equals(topic.id)))
                                    .write(SyllabusTopicsCompanion(
                                  isCompleted: Value(v ?? false),
                                ));
                              },
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(topic.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge),
                                  Text(
                                    'Revision: ${SpacedRepetition.stageLabel(topic.revisionStage)}'
                                    '${topic.nextRevisionDate != null ? ' • Next: ${DateFormat('d MMM').format(topic.nextRevisionDate!.toLocal())}' : ''}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () async {
                                final now = DateTime.now().toUtc();
                                final adv = SpacedRepetition.advance(
                                  currentStage: topic.revisionStage,
                                  revisedAtUtc: now,
                                );
                                await (db.update(db.syllabusTopics)
                                      ..where((s) => s.id.equals(topic.id)))
                                    .write(SyllabusTopicsCompanion(
                                  revisionStage: Value(adv.nextStage),
                                  lastRevisedAt: Value(now),
                                  nextRevisionDate: Value(adv.nextRevisionUtc),
                                ));
                              },
                              child: const Text('Revise'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Mock Test History',
                  style: Theme.of(context).textTheme.titleMedium),
              TextButton.icon(
                onPressed: () => _showAddMockDialog(context, db, exam.id),
                icon: const Icon(Icons.add),
                label: const Text('Log Mock'),
              ),
            ],
          ),
          StreamBuilder<List<MockTestLog>>(
            stream: (db.select(db.mockTestLogs)
                  ..where((m) => m.examId.equals(exam.id))
                  ..orderBy([(m) => OrderingTerm.asc(m.testDate)]))
                .watch(),
            builder: (context, snap) {
              final mocks = snap.data ?? [];
              if (mocks.isEmpty) {
                return KakshaCard(
                  child: Text(
                    'No mock tests logged yet.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                );
              }
              return Column(
                children: [
                  KakshaCard(
                    child: SizedBox(
                      height: 110,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: mocks.map((m) {
                          final ratio = (m.score / m.maxScore).clamp(0.0, 1.0);
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    '${(ratio * 100).toInt()}%',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    height: 60 * ratio + 6,
                                    decoration: BoxDecoration(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    m.testName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showAddMockDialog(
    BuildContext context,
    AppDatabase db,
    String examId,
  ) async {
    final nameCtrl = TextEditingController();
    final scoreCtrl = TextEditingController();
    final maxCtrl = TextEditingController(text: '100');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Mock Test'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Test Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: scoreCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Score Obtained'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: maxCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Max Score'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final score = double.tryParse(scoreCtrl.text) ?? 0;
              final maxS = double.tryParse(maxCtrl.text) ?? 100;
              if (name.isEmpty || maxS <= 0) return;
              final acc = ((score / maxS) * 100).clamp(0.0, 100.0);
              await db.into(db.mockTestLogs).insert(
                    MockTestLogsCompanion.insert(
                      id: const Uuid().v4(),
                      examId: examId,
                      testName: name,
                      score: score,
                      maxScore: maxS,
                      accuracyPercent: acc,
                      testDate: DateTime.now().toUtc(),
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
