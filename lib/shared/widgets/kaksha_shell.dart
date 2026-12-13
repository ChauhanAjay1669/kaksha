import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/providers/app_providers.dart';

class KakshaShell extends ConsumerWidget {
  const KakshaShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    (Icons.today_outlined, Icons.today_rounded, 'Today'),
    (Icons.calendar_view_week_outlined, Icons.calendar_view_week_rounded, 'Classes'),
    (Icons.check_circle_outline, Icons.check_circle_rounded, 'Tasks'),
    (Icons.assignment_outlined, Icons.assignment_rounded, 'Exams'),
    (Icons.menu_book_outlined, Icons.menu_book_rounded, 'Study'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.kakshaColors;
    final cs = Theme.of(context).colorScheme;
    final reducedMotion = ref.watch(reducedMotionProvider) ||
        MediaQuery.disableAnimationsOf(context);
    final currentIndex = navigationShell.currentIndex;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: tokens.surface,
          border: Border(top: BorderSide(color: tokens.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: List.generate(_destinations.length, (index) {
                final (icon, activeIcon, label) = _destinations[index];
                final selected = currentIndex == index;
                return Expanded(
                  child: InkWell(
                    onTap: () => navigationShell.goBranch(
                      index,
                      initialLocation: index == currentIndex,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: reducedMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          padding: EdgeInsets.symmetric(
                            horizontal: selected ? 16 : 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? tokens.selectedBg
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            selected ? activeIcon : icon,
                            size: 22,
                            color: selected ? cs.primary : tokens.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          label,
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: selected
                                    ? cs.primary
                                    : tokens.secondaryText,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
