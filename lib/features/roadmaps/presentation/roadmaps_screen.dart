import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';
import '../../practice/presentation/practice_screen.dart';

class RoadmapsScreen extends ConsumerWidget {
  const RoadmapsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roadmaps = ref.watch(roadmapsStreamProvider).value ?? [];

    return Scaffold(
      appBar: AppBar(title: const Text('Interactive Roadmaps')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createCustomRoadmap(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Custom Roadmap'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: roadmaps.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (ctx, i) {
          final rm = roadmaps[i];
          return KakshaCard(
            onTap: () => Navigator.push(
              ctx,
              MaterialPageRoute(
                builder: (_) => RoadmapDetailScreen(roadmap: rm),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(rm.title,
                          style: Theme.of(ctx).textTheme.titleMedium),
                    ),
                    Chip(label: Text('${rm.totalSteps} steps')),
                  ],
                ),
                const SizedBox(height: 4),
                Text(rm.description, style: Theme.of(ctx).textTheme.bodySmall),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _createCustomRoadmap(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Custom Roadmap'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description'),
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
              final title = titleCtrl.text.trim();
              if (title.isEmpty) return;
              final db = ref.read(appDatabaseProvider);
              await db.into(db.roadmaps).insert(
                    RoadmapsCompanion.insert(
                      id: const Uuid().v4(),
                      title: title,
                      description: descCtrl.text.trim(),
                      category: 'custom',
                      isCustom: const Value(true),
                      updatedAt: DateTime.now().toUtc(),
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class RoadmapDetailScreen extends ConsumerWidget {
  const RoadmapDetailScreen({super.key, required this.roadmap});

  final Roadmap roadmap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);

    return Scaffold(
      appBar: AppBar(title: Text(roadmap.title)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addStepDialog(context, db),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<RoadmapStep>>(
        stream: (db.select(db.roadmapSteps)
              ..where((s) => s.roadmapId.equals(roadmap.id))
              ..orderBy([(s) => OrderingTerm.asc(s.sortOrder)]))
            .watch(),
        builder: (context, snap) {
          final steps = snap.data ?? [];
          final done = steps.where((s) => s.isCompleted).length;
          final progress = steps.isEmpty ? 0.0 : done / steps.length;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              KakshaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${(progress * 100).toStringAsFixed(0)}% Completed ($done/${steps.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    LinearProgressIndicator(value: progress, minHeight: 8),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ...steps.map(
                (step) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: KakshaCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              value: step.isCompleted,
                              onChanged: (v) async {
                                await (db.update(db.roadmapSteps)
                                      ..where((s) => s.id.equals(step.id)))
                                    .write(RoadmapStepsCompanion(
                                  isCompleted: Value(v ?? false),
                                ));
                              },
                            ),
                            Expanded(
                              child: Text(
                                '${step.sortOrder + 1}. ${step.title}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                step.isBookmarked
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                              ),
                              onPressed: () async {
                                await (db.update(db.roadmapSteps)
                                      ..where((s) => s.id.equals(step.id)))
                                    .write(RoadmapStepsCompanion(
                                  isBookmarked: Value(!step.isBookmarked),
                                ));
                              },
                            ),
                          ],
                        ),
                        if (step.description.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(left: 48, bottom: 6),
                            child: Text(step.description,
                                style: Theme.of(context).textTheme.bodySmall),
                          ),
                        if (step.relatedQuestionSetId != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 40),
                            child: TextButton.icon(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => QuizSessionScreen(
                                    questionSetId: step.relatedQuestionSetId,
                                    title: step.title,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Practice Related Questions'),
                            ),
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
    );
  }

  Future<void> _addStepDialog(BuildContext context, AppDatabase db) async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Roadmap Step'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Step Title'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description'),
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
              final t = titleCtrl.text.trim();
              if (t.isEmpty) return;
              final existing = await (db.select(db.roadmapSteps)
                    ..where((s) => s.roadmapId.equals(roadmap.id)))
                  .get();
              await db.into(db.roadmapSteps).insert(
                    RoadmapStepsCompanion.insert(
                      id: const Uuid().v4(),
                      roadmapId: roadmap.id,
                      title: t,
                      description: descCtrl.text.trim(),
                      sortOrder: existing.length,
                    ),
                  );
              await (db.update(db.roadmaps)
                    ..where((r) => r.id.equals(roadmap.id)))
                  .write(RoadmapsCompanion(
                totalSteps: Value(existing.length + 1),
              ));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
