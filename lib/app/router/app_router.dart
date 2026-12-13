import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/attendance/presentation/attendance_detail_screen.dart';
import '../../features/cgpa/presentation/cgpa_screen.dart';
import '../../features/cheatsheets/presentation/cheatsheets_screen.dart';
import '../../features/classes/presentation/classes_screen.dart';
import '../../features/dashboard/presentation/today_dashboard_screen.dart';
import '../../features/exams/presentation/exam_detail_screen.dart';
import '../../features/exams/presentation/exams_screen.dart';
import '../../features/exams/presentation/internal_marks_screen.dart';
import '../../features/exams/presentation/revision_queue_screen.dart';
import '../../features/focus/presentation/focus_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/practice/presentation/practice_screen.dart';
import '../../features/roadmaps/presentation/roadmaps_screen.dart';
import '../../features/settings/presentation/cloud_sync_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/study/presentation/study_hub_screen.dart';
import '../../features/tasks/presentation/task_detail_screen.dart';
import '../../features/tasks/presentation/tasks_screen.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/kaksha_shell.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final onboardingDone = ref.watch(onboardingDoneProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: onboardingDone ? '/today' : '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return KakshaShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (context, state) => const TodayDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/classes',
                builder: (context, state) => const ClassesScreen(),
                routes: [
                  GoRoute(
                    path: 'attendance/:subjectId',
                    builder: (context, state) => AttendanceDetailScreen(
                      subjectId: state.pathParameters['subjectId']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'simulator',
                        builder: (context, state) => AttendanceDetailScreen(
                          subjectId: state.pathParameters['subjectId']!,
                          initialSimulator: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tasks',
                builder: (context, state) => const TasksScreen(),
                routes: [
                  GoRoute(
                    path: ':taskId',
                    builder: (context, state) => TaskDetailScreen(
                      taskId: state.pathParameters['taskId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/exams',
                builder: (context, state) => const ExamsScreen(),
                routes: [
                  GoRoute(
                    path: 'revisions',
                    builder: (context, state) => const RevisionQueueScreen(),
                  ),
                  GoRoute(
                    path: 'internal-marks',
                    builder: (context, state) => const InternalMarksScreen(),
                  ),
                  GoRoute(
                    path: ':examId',
                    builder: (context, state) => ExamDetailScreen(
                      examId: state.pathParameters['examId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/study',
                builder: (context, state) => const StudyHubScreen(),
                routes: [
                  GoRoute(
                    path: 'practice',
                    builder: (context, state) =>
                        const PracticeCategoriesScreen(),
                    routes: [
                      GoRoute(
                        path: 'quick-drill',
                        builder: (context, state) => const QuizSessionScreen(
                          title: 'Quick Drill (10 Qs)',
                          limit: 10,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'roadmaps',
                    builder: (context, state) => const RoadmapsScreen(),
                  ),
                  GoRoute(
                    path: 'cheatsheets',
                    builder: (context, state) => const CheatsheetsScreen(),
                  ),
                  GoRoute(
                    path: 'cgpa',
                    builder: (context, state) => const CgpaScreen(),
                  ),
                  GoRoute(
                    path: 'focus',
                    builder: (context, state) => const FocusScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'sync',
            builder: (context, state) => const CloudSyncScreen(),
          ),
        ],
      ),
    ],
  );
});
