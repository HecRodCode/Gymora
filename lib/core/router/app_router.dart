import 'package:go_router/go_router.dart';

import '../../features/calendar/calendar_screen.dart';
import '../../features/exercises/exercises_screen.dart';
import '../../features/progress/progress_screen.dart';
import '../../features/today/today_screen.dart';
import '../widgets/app_shell.dart';

abstract final class AppRoutes {
  static const today = '/today';
  static const calendar = '/calendar';
  static const progress = '/progress';
  static const exercises = '/exercises';
}

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.today,
    routes: [
      // The branch order must match the destinations in AppShell.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.today,
                builder: (context, state) => const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.calendar,
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.progress,
                builder: (context, state) => const ProgressScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.exercises,
                builder: (context, state) => const ExercisesScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
