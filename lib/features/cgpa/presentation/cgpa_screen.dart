import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/helpers/cgpa_calculator.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';

class CgpaScreen extends ConsumerStatefulWidget {
  const CgpaScreen({super.key});

  @override
  ConsumerState<CgpaScreen> createState() => _CgpaScreenState();
}

class _CgpaScreenState extends ConsumerState<CgpaScreen> {
  CgpaPreset _preset = CgpaPreset.generic10;

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final semesters = ref.watch(semestersStreamProvider).value ?? [];
    final tokens = context.kakshaColors;

    return Scaffold(
      appBar: AppBar(title: const Text('SGPA & CGPA Calculator')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addSemesterDialog(context, db),
        icon: const Icon(Icons.add),
        label: const Text('Add Semester'),
      ),
      body: StreamBuilder<List<SemesterCourse>>(
        stream: db.select(db.semesterCourses).watch(),
        builder: (context, snap) {
          final allCourses = snap.data ?? [];
          final summaryInputs = semesters.map((sem) {
            final courses = allCourses
                .where((c) => c.semesterId == sem.id)
                .map((c) => CourseGradeInput(
                      credits: c.credits,
                      gradePoints: c.gradePoints,
                    ))
                .toList();
            final totalCredits =
                courses.fold(0.0, (sum, c) => sum + c.credits);
            final sgpa = CgpaCalculator.calculateSgpa(courses);
            return SemesterSummaryInput(sgpa: sgpa, totalCredits: totalCredits);
          }).toList();

          final cgpa = CgpaCalculator.calculateCgpa(summaryInputs);
          final percent = CgpaCalculator.convertToPercentage(cgpa, _preset);

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              KakshaCard(
                color: tokens.selectedBg,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cumulative CGPA',
                        style: Theme.of(context).textTheme.labelMedium),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          cgpa.toStringAsFixed(2),
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                        Text(
                          '${percent.toStringAsFixed(1)}%',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<CgpaPreset>(
                      initialValue: _preset,
                      decoration: const InputDecoration(
                        labelText: 'University Conversion Method',
                      ),
                      items: CgpaPreset.values
                          .map((p) => DropdownMenuItem(
                                value: p,
                                child: Text(p.label),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _preset = v);
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _preset.formulaDescription,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (semesters.isEmpty)
                const EmptyStateView(
                  icon: Icons.school_outlined,
                  title: 'No semesters added',
                  subtitle: 'Add a semester and its courses to calculate SGPA & CGPA.',
                )
              else
                ...List.generate(semesters.length, (i) {
                  final sem = semesters[i];
                  final info = summaryInputs[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: KakshaCard(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SemesterDetailScreen(
                            semester: sem,
                            preset: _preset,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(sem.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium),
                                Text(
                                  '${info.totalCredits.toStringAsFixed(1)} credits',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'SGPA ${info.sgpa.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await (db.delete(db.semesters)
                                    ..where((s) => s.id.equals(sem.id)))
                                  .go();
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  Future<void> _addSemesterDialog(
      BuildContext context, AppDatabase db) async {
    final nameCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Semester'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'e.g. Semester 5'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final now = DateTime.now().toUtc();
              await db.into(db.semesters).insert(
                    SemestersCompanion.insert(
                      id: const Uuid().v4(),
                      name: name,
                      calculationPreset: Value(_preset.dbKey),
                      createdAt: now,
                      updatedAt: now,
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class SemesterDetailScreen extends ConsumerWidget {
  const SemesterDetailScreen({
    super.key,
    required this.semester,
    required this.preset,
  });

  final Semester semester;
  final CgpaPreset preset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    final gradeMap = CgpaCalculator.gradeMapForPreset(preset);

    return Scaffold(
      appBar: AppBar(title: Text(semester.name)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addCourseDialog(context, db, gradeMap),
        icon: const Icon(Icons.add),
        label: const Text('Add Course'),
      ),
      body: StreamBuilder<List<SemesterCourse>>(
        stream: (db.select(db.semesterCourses)
              ..where((c) => c.semesterId.equals(semester.id)))
            .watch(),
        builder: (context, snap) {
          final courses = snap.data ?? [];
          final sgpa = CgpaCalculator.calculateSgpa(
            courses
                .map((c) => CourseGradeInput(
                      credits: c.credits,
                      gradePoints: c.gradePoints,
                    ))
                .toList(),
          );
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              KakshaCard(
                child: Text(
                  'SGPA: ${sgpa.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ...courses.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: KakshaCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.courseName,
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                              Text('${c.credits} credits • Grade ${c.grade}',
                                  style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await (db.delete(db.semesterCourses)
                                  ..where((row) => row.id.equals(c.id)))
                                .go();
                          },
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

  Future<void> _addCourseDialog(
    BuildContext context,
    AppDatabase db,
    Map<String, double> gradeMap,
  ) async {
    final nameCtrl = TextEditingController();
    final creditCtrl = TextEditingController(text: '4');
    var selectedGrade = gradeMap.keys.first;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Course'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Course Name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: creditCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Credits'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: selectedGrade,
                decoration: const InputDecoration(labelText: 'Grade'),
                items: gradeMap.keys
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedGrade = v);
                },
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
                final credits = double.tryParse(creditCtrl.text) ?? 0;
                if (name.isEmpty || credits <= 0) return;
                await db.into(db.semesterCourses).insert(
                      SemesterCoursesCompanion.insert(
                        id: const Uuid().v4(),
                        semesterId: semester.id,
                        courseName: name,
                        credits: credits,
                        grade: selectedGrade,
                        gradePoints: gradeMap[selectedGrade] ?? 0,
                      ),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }
}
