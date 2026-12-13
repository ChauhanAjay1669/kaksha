import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/kaksha_card.dart';

class StudyHubScreen extends ConsumerWidget {
  const StudyHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.kakshaColors;
    final cs = Theme.of(context).colorScheme;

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
