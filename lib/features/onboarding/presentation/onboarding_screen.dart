import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _nameCtrl = TextEditingController();
  final _instCtrl = TextEditingController();
  final _courseCtrl = TextEditingController();
  final _semCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  String _usageType = 'college';
  bool _showOptional = false;
  bool _isSaving = false;

  static const _usageOptions = [
    ('school', 'School Student', Icons.backpack_outlined),
    ('college', 'College Student', Icons.school_outlined),
    ('placement', 'Placement Prep', Icons.work_outline),
    ('competitive', 'Competitive Exam Prep', Icons.emoji_events_outlined),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _instCtrl.dispose();
    _courseCtrl.dispose();
    _semCtrl.dispose();
    _yearCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool loadSample}) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final name = _nameCtrl.text.trim().isEmpty ? 'Student' : _nameCtrl.text.trim();
      final now = DateTime.now().toUtc();

      await db.into(db.userProfiles).insertOnConflictUpdate(
            UserProfilesCompanion.insert(
              id: const Uuid().v4(),
              displayName: name,
              usageType: _usageType,
              institutionName: Value(
                _instCtrl.text.trim().isEmpty ? null : _instCtrl.text.trim(),
              ),
              courseOrClass: Value(
                _courseCtrl.text.trim().isEmpty ? null : _courseCtrl.text.trim(),
              ),
              semester: Value(
                _semCtrl.text.trim().isEmpty ? null : _semCtrl.text.trim(),
              ),
              academicYear: Value(
                _yearCtrl.text.trim().isEmpty ? null : _yearCtrl.text.trim(),
              ),
              updatedAt: now,
            ),
          );

      await ref.read(seedServiceProvider).ensureBundledContentSeeded();
      if (loadSample) {
        await ref.read(seedServiceProvider).loadSampleWorkspace();
      }
      await ref.read(onboardingDoneProvider.notifier).complete();
      if (mounted) context.go('/today');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.kakshaColors;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: cs.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.auto_stories_rounded,
                      color: cs.onPrimary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kaksha',
                          style: Theme.of(context).textTheme.headlineMedium),
                      Text(
                        'Plan Smart. Learn Better. Grow Faster.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              Text(
                'Who are you?',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Choose your primary focus. You can change this anytime.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: AppSpacing.md,
                  mainAxisSpacing: AppSpacing.md,
                  childAspectRatio: 1.55,
                ),
                itemCount: _usageOptions.length,
                itemBuilder: (context, index) {
                  final (key, label, icon) = _usageOptions[index];
                  final selected = _usageType == key;
                  return KakshaCard(
                    color: selected ? tokens.selectedBg : tokens.surface,
                    onTap: () => setState(() => _usageType = key),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icon,
                          color: selected ? cs.primary : tokens.secondaryText,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: selected ? cs.primary : tokens.mainText,
                              ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              TextField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Your Name',
                  hintText: 'e.g. Aarav',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton.icon(
                onPressed: () => setState(() => _showOptional = !_showOptional),
                icon: Icon(_showOptional
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down),
                label: Text(_showOptional
                    ? 'Hide optional academic details'
                    : 'Add institution, course & semester (optional)'),
              ),
              if (_showOptional) ...[
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _instCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Institution Name (Optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _courseCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Course / Class (Optional)',
                    hintText: 'e.g. B.Tech CSE / Class 12',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _semCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Semester',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextField(
                        controller: _yearCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Academic Year',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      _isSaving ? null : () => _finish(loadSample: true),
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Load Sample Data & Explore'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed:
                      _isSaving ? null : () => _finish(loadSample: false),
                  child: const Text('Start Blank Workspace'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
