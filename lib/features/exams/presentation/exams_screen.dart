import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';

class ExamsScreen extends ConsumerWidget {
  const ExamsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exams = ref.watch(examsStreamProvider).value ?? [];
    final subjects = ref.watch(subjectsStreamProvider).value ?? [];
    final subjectMap = {for (final s in subjects) s.id: s};
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exams & Prep'),
        actions: [
          IconButton(
            tooltip: 'Revision Queue',
            icon: const Icon(Icons.history_edu_outlined),
            onPressed: () => context.push('/exams/revisions'),
          ),
          IconButton(
            tooltip: 'Internal Marks Calculator',
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () => context.push('/exams/internal-marks'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddExamSheet(context, ref, subjects),
        icon: const Icon(Icons.add),
        label: const Text('Add Exam'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: KakshaCard(
                    onTap: () => context.push('/exams/revisions'),
                    child: const Row(
                      children: [
                        Icon(Icons.replay_circle_filled_outlined),
                        SizedBox(width: 8),
                        Expanded(child: Text('Revision Queue')),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: KakshaCard(
                    onTap: () => context.push('/exams/internal-marks'),
                    child: const Row(
                      children: [
                        Icon(Icons.percent_rounded),
                        SizedBox(width: 8),
                        Expanded(child: Text('Internal Marks')),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: exams.isEmpty
                ? const EmptyStateView(
                    icon: Icons.assignment_outlined,
                    title: 'No exams scheduled',
                    subtitle:
                        'Add upcoming exams to track syllabus topics, spaced revisions, and mock scores.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: exams.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (ctx, i) {
                      final exam = exams[i];
                      final localDate = exam.examDateTime.toLocal();
                      final days = localDate.difference(now).inDays;
                      final subj = exam.subjectId != null
                          ? subjectMap[exam.subjectId]
                          : null;

                      return KakshaCard(
                        onTap: () => context.push('/exams/${exam.id}'),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(exam.title,
                                      style: Theme.of(ctx)
                                          .textTheme
                                          .titleMedium),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${subj != null ? '${subj.name} • ' : ''}'
                                    '${DateFormat('EEE, d MMM • h:mm a').format(localDate)}',
                                    style: Theme.of(ctx).textTheme.bodySmall,
                                  ),
                                  if (exam.venue != null &&
                                      exam.venue!.isNotEmpty)
                                    Text('Venue: ${exam.venue}',
                                        style:
                                            Theme.of(ctx).textTheme.bodySmall),
                                ],
                              ),
                            ),
                            Chip(
                              label: Text(
                                days < 0 ? 'Past' : '${days}d left',
                              ),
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

  Future<void> _showAddExamSheet(
    BuildContext context,
    WidgetRef ref,
    List<Subject> subjects,
  ) async {
    final titleCtrl = TextEditingController();
    final venueCtrl = TextEditingController();
    final marksCtrl = TextEditingController(text: '100');
    String? subjectId = subjects.firstOrNull?.id;
    DateTime examDate = DateTime.now().add(const Duration(days: 7));

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Exam', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Exam Title *'),
              ),
              const SizedBox(height: AppSpacing.md),
              if (subjects.isNotEmpty)
                DropdownButtonFormField<String?>(
                  initialValue: subjectId,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('General')),
                    ...subjects.map(
                      (s) => DropdownMenuItem(value: s.id, child: Text(s.name)),
                    ),
                  ],
                  onChanged: (v) => setModalState(() => subjectId = v),
                ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: examDate,
                          firstDate: DateTime.now()
                              .subtract(const Duration(days: 30)),
                          lastDate:
                              DateTime.now().add(const Duration(days: 730)),
                        );
                        if (picked != null) {
                          setModalState(() {
                            examDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              9,
                              0,
                            );
                          });
                        }
                      },
                      child: Text(DateFormat('d MMM yyyy').format(examDate)),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextField(
                      controller: marksCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Max Marks'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: venueCtrl,
                decoration: const InputDecoration(labelText: 'Venue (Optional)'),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final title = titleCtrl.text.trim();
                    if (title.isEmpty) return;
                    final maxM = double.tryParse(marksCtrl.text) ?? 100.0;
                    final now = DateTime.now().toUtc();
                    final examId = const Uuid().v4();
                    await ref.read(appDatabaseProvider).into(
                          ref.read(appDatabaseProvider).exams,
                        ).insert(
                          ExamsCompanion.insert(
                            id: examId,
                            subjectId: Value(subjectId),
                            title: title,
                            examDateTime: examDate.toUtc(),
                            venue: Value(venueCtrl.text.trim().isEmpty
                                ? null
                                : venueCtrl.text.trim()),
                            maxMarks: Value(maxM > 0 ? maxM : 100.0),
                            createdAt: now,
                            updatedAt: now,
                          ),
                        );
                    if (ref
                        .read(preferencesServiceProvider)
                        .notificationsEnabled) {
                      await NotificationService.instance.scheduleExamReminders(
                        examId: examId,
                        title: title,
                        examLocal: examDate,
                      );
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save Exam'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
