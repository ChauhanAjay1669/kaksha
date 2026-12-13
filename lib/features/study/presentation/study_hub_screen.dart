import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';
import '../../focus/presentation/study_streak_heatmap.dart';

class StudyHubScreen extends ConsumerWidget {
  const StudyHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.kakshaColors;
    final cs = Theme.of(context).colorScheme;
    final db = ref.watch(appDatabaseProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Study & Placement')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          KakshaCard(
            color: tokens.selectedBg,
            onTap: () => context.push('/study/practice/quick-drill'),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: cs.primary,
                  child: Icon(Icons.bolt_rounded, color: cs.onPrimary),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Start 10-Question Quick Drill',
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        'Offline Aptitude, Reasoning, Verbal & CS Core practice',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _HubTile(
            icon: Icons.timer_outlined,
            title: 'Focus Mode & App Blocker',
            subtitle: 'Pomodoro timer, Growing Tree, Strict Mode & DND',
            onTap: () => context.push('/study/focus'),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HubTile(
            icon: Icons.quiz_outlined,
            title: 'Practice Question Bank',
            subtitle: 'Topic Practice, Timed Tests, Incorrect Review & Bookmarks',
            onTap: () => context.push('/study/practice'),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HubTile(
            icon: Icons.route_outlined,
            title: 'Interactive Roadmaps',
            subtitle: 'Placement, Python, Data Analyst, Web Dev & Custom Paths',
            onTap: () => context.push('/study/roadmaps'),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HubTile(
            icon: Icons.menu_book_outlined,
            title: 'Cheatsheets & Formulas',
            subtitle: 'Offline Markdown notes, pin favorites & large-font revision',
            onTap: () => context.push('/study/cheatsheets'),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HubTile(
            icon: Icons.school_outlined,
            title: 'SGPA & CGPA Calculator',
            subtitle: 'Generic 10-pt, VTU, Anna University & custom formulas',
            onTap: () => context.push('/study/cgpa'),
          ),
          const SizedBox(height: AppSpacing.md),
          StreamBuilder<List<FocusSession>>(
            stream: db.select(db.focusSessions).watch(),
            builder: (context, snap) {
              final sessions = snap.data ?? [];
              final map = <String, int>{};
              for (final s in sessions) {
                final d = s.startTime.toLocal();
                final key =
                    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
                map[key] = (map[key] ?? 0) + s.durationMinutes;
              }
              return StudyStreakHeatmap(minutesByDayKey: map);
            },
          ),
        ],
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return KakshaCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 28, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
