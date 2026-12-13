import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/helpers/spaced_repetition.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';

class RevisionQueueScreen extends ConsumerWidget {
  const RevisionQueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    final now = DateTime.now().toUtc();

    return Scaffold(
      appBar: AppBar(title: const Text('Spaced Revision Queue')),
      body: StreamBuilder<List<SyllabusTopic>>(
        stream: (db.select(db.syllabusTopics)
              ..orderBy([(t) => OrderingTerm.asc(t.nextRevisionDate)]))
            .watch(),
        builder: (context, snap) {
          final allTopics = snap.data ?? [];
          final due = allTopics.where((t) {
            if (t.nextRevisionDate == null) return t.revisionStage == 0;
            return !t.nextRevisionDate!.isAfter(now);
          }).toList();

          if (due.isEmpty) {
            return const EmptyStateView(
              icon: Icons.check_circle_outline,
              title: 'Revision queue clear!',
              subtitle:
                  'Topics follow the Day 1 → Day 3 → Day 7 → Day 21 spaced repetition schedule.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: due.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (ctx, i) {
              final topic = due[i];
              return KakshaCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(topic.title,
                              style: Theme.of(ctx).textTheme.titleMedium),
                          Text(
                            'Current: ${SpacedRepetition.stageLabel(topic.revisionStage)}'
                            '${topic.lastRevisedAt != null ? ' • Last: ${DateFormat('d MMM').format(topic.lastRevisedAt!.toLocal())}' : ''}',
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final adv = SpacedRepetition.advance(
                          currentStage: topic.revisionStage,
                          revisedAtUtc: DateTime.now().toUtc(),
                        );
                        await (db.update(db.syllabusTopics)
                              ..where((s) => s.id.equals(topic.id)))
                            .write(SyllabusTopicsCompanion(
                          revisionStage: Value(adv.nextStage),
                          lastRevisedAt: Value(DateTime.now().toUtc()),
                          nextRevisionDate: Value(adv.nextRevisionUtc),
                        ));
                      },
                      child: const Text('Revised'),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
