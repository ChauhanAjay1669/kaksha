import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/helpers/question_scorer.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';

class PracticeCategoriesScreen extends ConsumerStatefulWidget {
  const PracticeCategoriesScreen({super.key});

  @override
  ConsumerState<PracticeCategoriesScreen> createState() =>
      _PracticeCategoriesScreenState();
}

class _PracticeCategoriesScreenState
    extends ConsumerState<PracticeCategoriesScreen> {
  String _category = 'all';

  @override
  Widget build(BuildContext context) {
    final sets = ref.watch(questionSetsStreamProvider).value ?? [];
    final filtered = _category == 'all'
        ? sets
        : sets.where((s) => s.category == _category).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Practice Engine'),
        actions: [
          IconButton(
            tooltip: 'Review Incorrect',
            icon: const Icon(Icons.error_outline),
            onPressed: () => _openIncorrectReview(context),
          ),
          IconButton(
            tooltip: 'Admin Question Manager',
            icon: const Icon(Icons.admin_panel_settings_outlined),
            onPressed: () => _openAdminGate(context),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              children: const [
                ('all', 'All'),
                ('aptitude', 'Aptitude'),
                ('reasoning', 'Reasoning'),
                ('verbal', 'Verbal'),
                ('cs_core', 'CS Core'),
              ].map((item) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(item.$2),
                    selected: _category == item.$1,
                    onSelected: (_) => setState(() => _category = item.$1),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyStateView(
                    icon: Icons.quiz_outlined,
                    title: 'No question sets in this category',
                    subtitle: 'Import or select another category.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (ctx, i) {
                      final set = filtered[i];
                      return KakshaCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(set.title,
                                style: Theme.of(ctx).textTheme.titleMedium),
                            const SizedBox(height: 4),
                            Text(set.description,
                                style: Theme.of(ctx).textTheme.bodySmall),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                ElevatedButton(
                                  onPressed: () => Navigator.push(
                                    ctx,
                                    MaterialPageRoute(
                                      builder: (_) => QuizSessionScreen(
                                        questionSetId: set.id,
                                        title: set.title,
                                        timedMinutes: null,
                                      ),
                                    ),
                                  ),
                                  child: const Text('Practice'),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                OutlinedButton(
                                  onPressed: () => Navigator.push(
                                    ctx,
                                    MaterialPageRoute(
                                      builder: (_) => QuizSessionScreen(
                                        questionSetId: set.id,
                                        title: '${set.title} (Timed)',
                                        timedMinutes: 10,
                                      ),
                                    ),
                                  ),
                                  child: const Text('Timed Test (10m)'),
                                ),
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

  Future<void> _openIncorrectReview(BuildContext context) async {
    final db = ref.read(appDatabaseProvider);
    final incorrectAttempts = await (db.select(db.practiceAttempts)
          ..where((a) => a.isCorrect.equals(false))
          ..orderBy([(a) => OrderingTerm.desc(a.attemptedAt)]))
        .get();
    final ids = incorrectAttempts.map((a) => a.questionId).toSet().toList();
    if (!context.mounted) return;
    if (ids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No incorrect answers recorded yet!')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizSessionScreen(
          questionIds: ids,
          title: 'Incorrect Answers Review',
          timedMinutes: null,
        ),
      ),
    );
  }

  Future<void> _openAdminGate(BuildContext context) async {
    final pinCtrl = TextEditingController();
    final expectedPin = ref.read(preferencesServiceProvider).adminLocalPin;

    final allowed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Local Content Manager'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Note: This PIN is a local content-management lock only (default 1234), not a server authentication system.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Enter Local PIN'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(ctx, pinCtrl.text.trim() == expectedPin),
            child: const Text('Unlock'),
          ),
        ],
      ),
    );

    if (allowed == true && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AdminQuestionManagerScreen()),
      );
    } else if (allowed == false && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Incorrect PIN.')),
      );
    }
  }
}

class QuizSessionScreen extends ConsumerStatefulWidget {
  const QuizSessionScreen({
    super.key,
    this.questionSetId,
    this.questionIds,
    required this.title,
    this.timedMinutes,
    this.limit,
  });

  final String? questionSetId;
  final List<String>? questionIds;
  final String title;
  final int? timedMinutes;
  final int? limit;

  @override
  ConsumerState<QuizSessionScreen> createState() => _QuizSessionScreenState();
}

class _QuizSessionScreenState extends ConsumerState<QuizSessionScreen> {
  List<Question> _questions = [];
  bool _loading = true;
  int _index = 0;
  final Map<int, int> _selected = {};
  bool _submitted = false;
  bool _negativeMarking = false;
  Timer? _timer;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    final db = ref.read(appDatabaseProvider);
    List<Question> list;
    if (widget.questionSetId != null) {
      list = await (db.select(db.questions)
            ..where((q) => q.questionSetId.equals(widget.questionSetId!)))
          .get();
    } else if (widget.questionIds != null) {
      list = await (db.select(db.questions)
            ..where((q) => q.id.isIn(widget.questionIds!)))
          .get();
    } else {
      list = await db.select(db.questions).get();
      list.shuffle();
    }
    if (widget.limit != null && list.length > widget.limit!) {
      list = list.take(widget.limit!).toList();
    }
    if (!mounted) return;
    setState(() {
      _questions = list;
      _loading = false;
      if (widget.timedMinutes != null && list.isNotEmpty) {
        _secondsLeft = widget.timedMinutes! * 60;
        _timer = Timer.periodic(const Duration(seconds: 1), (t) {
          if (_secondsLeft <= 1) {
            t.cancel();
            _submitQuiz();
          } else {
            setState(() => _secondsLeft--);
          }
        });
      }
    });
  }

  Future<void> _submitQuiz() async {
    if (_submitted || _questions.isEmpty) return;
    _timer?.cancel();
    final db = ref.read(appDatabaseProvider);
    final batchId = const Uuid().v4();
    final now = DateTime.now().toUtc();

    await db.transaction(() async {
      for (var i = 0; i < _questions.length; i++) {
        final sel = _selected[i];
        if (sel == null) continue;
        final q = _questions[i];
        final correct = (jsonDecode(q.correctAnswerJson) as List).first as int;
        await db.into(db.practiceAttempts).insert(
              PracticeAttemptsCompanion.insert(
                id: const Uuid().v4(),
                questionId: q.id,
                sessionBatchId: Value(batchId),
                selectedAnswerJson: jsonEncode([sel]),
                isCorrect: sel == correct,
                attemptedAt: now,
              ),
            );
      }
    });

    if (mounted) setState(() => _submitted = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: const EmptyStateView(
          icon: Icons.quiz_outlined,
          title: 'No questions available',
          subtitle: 'Add questions or choose another set.',
        ),
      );
    }

    if (_submitted) {
      return _buildResults(context);
    }

    final q = _questions[_index];
    final options = (jsonDecode(q.optionsJson) as List).cast<String>();
    final correctIdx = (jsonDecode(q.correctAnswerJson) as List).first as int;
    final selectedIdx = _selected[_index];
    final isPracticeMode = widget.timedMinutes == null;
    final tokens = context.kakshaColors;

    return Scaffold(
      appBar: AppBar(
        title: Text('${_index + 1}/${_questions.length} • ${widget.title}'),
        actions: [
          if (widget.timedMinutes != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(
                  '${(_secondsLeft ~/ 60).toString().padLeft(2, '0')}:${(_secondsLeft % 60).toString().padLeft(2, '0')}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          IconButton(
            tooltip: 'Bookmark',
            icon: Icon(
              q.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
            ),
            onPressed: () async {
              final db = ref.read(appDatabaseProvider);
              await (db.update(db.questions)..where((row) => row.id.equals(q.id)))
                  .write(QuestionsCompanion(
                isBookmarked: Value(!q.isBookmarked),
              ));
              setState(() {
                _questions[_index] = q.copyWith(isBookmarked: !q.isBookmarked);
              });
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Row(
            children: [
              Chip(label: Text(q.topic)),
              const SizedBox(width: 8),
              Chip(label: Text(q.difficulty.toUpperCase())),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(q.questionText, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.lg),
          ...List.generate(options.length, (i) {
            final isSelected = selectedIdx == i;
            Color? bg;
            if (isPracticeMode && selectedIdx != null) {
              if (i == correctIdx) {
                bg = tokens.success.withValues(alpha: 0.16);
              } else if (isSelected) {
                bg = tokens.error.withValues(alpha: 0.16);
              }
            } else if (isSelected) {
              bg = tokens.selectedBg;
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: KakshaCard(
                color: bg,
                onTap: () => setState(() => _selected[_index] = i),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      child: Text(String.fromCharCode(65 + i)),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: Text(options[i])),
                  ],
                ),
              ),
            );
          }),
          if (isPracticeMode && selectedIdx != null) ...[
            const SizedBox(height: AppSpacing.md),
            KakshaCard(
              color: tokens.selectedBg,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Explanation',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(q.explanation),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          ExpansionTile(
            title: const Text('Advanced Scoring Options'),
            children: [
              SwitchListTile(
                title: const Text('Enable Negative Marking'),
                value: _negativeMarking,
                onChanged: (v) => setState(() => _negativeMarking = v),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              if (_index > 0)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _index--),
                    child: const Text('Previous'),
                  ),
                ),
              if (_index > 0) const SizedBox(width: AppSpacing.md),
              Expanded(
                child: ElevatedButton(
                  onPressed: _index < _questions.length - 1
                      ? () => setState(() => _index++)
                      : _submitQuiz,
                  child: Text(
                      _index < _questions.length - 1 ? 'Next' : 'Finish'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResults(BuildContext context) {
    final inputs = List.generate(_questions.length, (i) {
      final q = _questions[i];
      final sel = _selected[i];
      final correct = (jsonDecode(q.correctAnswerJson) as List).first as int;
      return QuestionScoreInput(
        marks: q.marks,
        negativeMarks: q.negativeMarks,
        isAttempted: sel != null,
        isCorrect: sel == correct,
      );
    });
    final summary = QuestionScorer.evaluate(
      inputs,
      applyNegativeMarking: _negativeMarking,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Test Results')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          KakshaCard(
            child: Column(
              children: [
                Text(
                  '${summary.rawScore.toStringAsFixed(2)} / ${summary.maxScore.toStringAsFixed(0)}',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Accuracy: ${summary.accuracyPercent.toStringAsFixed(1)}% • '
                  'Correct: ${summary.correct} • Wrong: ${summary.incorrect} • Skipped: ${summary.unattempted}',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

class AdminQuestionManagerScreen extends ConsumerWidget {
  const AdminQuestionManagerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sets = ref.watch(questionSetsStreamProvider).value ?? [];
    final db = ref.watch(appDatabaseProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Question Manager'),
        actions: [
          IconButton(
            tooltip: 'Import JSON',
            icon: const Icon(Icons.upload_file),
            onPressed: () async {
              final files = await FilePicker.pickFiles(
                type: FileType.custom,
                allowedExtensions: ['json'],
              );
              if (files.isEmpty) return;
              try {
                final f = files.first;
                if (f.path == null) return;
                final text = await File(f.path!).readAsString();
                final decoded = jsonDecode(text) as List<dynamic>;
                final now = DateTime.now().toUtc();
                await db.transaction(() async {
                  for (final item in decoded) {
                    final m = item as Map<String, dynamic>;
                    final setId = m['id'] as String? ?? const Uuid().v4();
                    final qs = m['questions'] as List<dynamic>;
                    await db.into(db.questionSets).insertOnConflictUpdate(
                          QuestionSetsCompanion.insert(
                            id: setId,
                            title: m['title'] as String,
                            category: m['category'] as String,
                            topic: m['topic'] as String,
                            totalQuestions: Value(qs.length),
                            updatedAt: now,
                          ),
                        );
                    for (final q in qs) {
                      final qm = q as Map<String, dynamic>;
                      await db.into(db.questions).insertOnConflictUpdate(
                            QuestionsCompanion.insert(
                              id: qm['id'] as String? ?? const Uuid().v4(),
                              questionSetId: setId,
                              questionText: qm['questionText'] as String,
                              optionsJson: jsonEncode(qm['options']),
                              correctAnswerJson: jsonEncode([qm['correctIndex']]),
                              explanation: qm['explanation'] as String,
                              topic: qm['topic'] as String,
                            ),
                          );
                    }
                  }
                });
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Question set imported.')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Invalid JSON: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: sets.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (ctx, i) {
          final s = sets[i];
          return KakshaCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.title, style: Theme.of(ctx).textTheme.titleMedium),
                      Text('${s.category} • ${s.totalQuestions} questions',
                          style: Theme.of(ctx).textTheme.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await (db.delete(db.questionSets)
                          ..where((r) => r.id.equals(s.id)))
                        .go();
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
