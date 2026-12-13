import 'package:flutter/material.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/kaksha_card.dart';

/// Displays a lightweight 30-day study consistency heatmap.
class StudyStreakHeatmap extends StatelessWidget {
  const StudyStreakHeatmap({
    super.key,
    required this.minutesByDayKey,
    this.days = 28,
  });

  /// Map of `YYYY-MM-DD` -> focused minutes.
  final Map<String, int> minutesByDayKey;
  final int days;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tokens = context.kakshaColors;
    final now = DateTime.now();

    final cells = List.generate(days, (i) {
      final d = now.subtract(Duration(days: days - 1 - i));
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final mins = minutesByDayKey[key] ?? 0;
      return (key: key, mins: mins);
    });

    final activeDays = cells.where((c) => c.mins > 0).length;

    return KakshaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Study Streak Heatmap',
                  style: Theme.of(context).textTheme.titleMedium),
              Text('$activeDays / $days active days',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
            ),
            itemCount: cells.length,
            itemBuilder: (ctx, i) {
              final mins = cells[i].mins;
              final alpha = mins == 0
                  ? 0.0
                  : mins < 25
                      ? 0.3
                      : mins < 60
                          ? 0.6
                          : 1.0;
              return Tooltip(
                message: '${cells[i].key}: $mins min',
                child: Container(
                  decoration: BoxDecoration(
                    color: mins == 0
                        ? tokens.border.withValues(alpha: 0.45)
                        : cs.primary.withValues(alpha: alpha),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
