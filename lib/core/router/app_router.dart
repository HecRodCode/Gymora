import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/account/account_screen.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/auth/presentation/verify_code_screen.dart';
import '../../features/calendar/calendar_screen.dart';
import '../../features/calendar/presentation/week_plan_screen.dart';
import '../../features/exercises/presentation/exercise_screen.dart';
import '../../features/exercises/presentation/exercises_screen.dart';
import '../../features/photos/domain/progress_photo.dart';
import '../../features/photos/presentation/photo_camera_screen.dart';
import '../../features/photos/presentation/photo_comparison_screen.dart';
import '../../features/photos/presentation/photo_guide_screen.dart';
import '../../features/photos/presentation/photo_screen.dart';
import '../../features/progress/presentation/exercise_progress_screen.dart';
import '../../features/progress/presentation/weights_screen.dart';
import '../../features/progress/progress_screen.dart';
import '../../features/reminders/presentation/reminders_screen.dart';
import '../../features/routines/presentation/plans_screen.dart';
import '../../features/routines/presentation/routine_editor_screen.dart';
import '../../features/routines/presentation/routine_screen.dart';
import '../../features/today/today_screen.dart';
import '../../features/warm_up/presentation/warm_up_screen.dart';
import '../../features/workouts/presentation/start_workout_button.dart';
import '../../features/workouts/presentation/training_settings_screen.dart';
import '../../features/workouts/presentation/workout_screen.dart';
import '../widgets/app_shell.dart';
import 'app_routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final userChanges = ValueNotifier(ref.read(currentUserProvider));
  ref.listen(currentUserProvider, (_, user) => userChanges.value = user);

  // Its screens cover the navigation bar.
  final rootNavigator = GlobalKey<NavigatorState>();

  // Opens from today and from any day in the calendar.
  GoRoute workout() => GoRoute(
    path: AppRoutes.workout,
    parentNavigatorKey: rootNavigator,
    builder: (context, state) => WorkoutScreen(id: state.pathParameters['id']!),
    routes: [
      GoRoute(
        path: AppRoutes.nestedExercise,
        parentNavigatorKey: rootNavigator,
        builder: (context, state) =>
            ExerciseScreen(id: state.pathParameters['exerciseId']!),
      ),
      GoRoute(
        path: AppRoutes.warmUp,
        parentNavigatorKey: rootNavigator,
        builder: (context, state) =>
            WarmUpScreen(routineId: state.pathParameters['routineId']!),
      ),
    ],
  );

  // From today it can also be started.
  GoRoute routine({Widget Function(String id)? action}) => GoRoute(
    path: AppRoutes.routine,
    builder: (context, state) {
      final id = state.pathParameters['id']!;
      return RoutineScreen(id: id, action: action?.call(id));
    },
    routes: [
      GoRoute(
        path: AppRoutes.editRoutine,
        parentNavigatorKey: rootNavigator,
        builder: (context, state) =>
            RoutineEditorScreen(id: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.nestedExercise,
        builder: (context, state) =>
            ExerciseScreen(id: state.pathParameters['exerciseId']!),
      ),
      GoRoute(
        path: AppRoutes.warmUp,
        builder: (context, state) =>
            WarmUpScreen(routineId: state.pathParameters['routineId']!),
      ),
    ],
  );

  final router = GoRouter(
    navigatorKey: rootNavigator,
    initialLocation: AppRoutes.today,
    refreshListenable: userChanges,
    redirect: (context, state) {
      final isSignedIn = userChanges.value != null;
      final isSigningIn = state.matchedLocation.startsWith(AppRoutes.signIn);
      if (!isSignedIn && !isSigningIn) return AppRoutes.signIn;
      if (isSignedIn && isSigningIn) return AppRoutes.today;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyCode,
        redirect: (context, state) =>
            state.uri.queryParameters.containsKey('email')
            ? null
            : AppRoutes.signIn,
        builder: (context, state) =>
            VerifyCodeScreen(email: state.uri.queryParameters['email']!),
      ),
      // The branch order must match the destinations in AppShell.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.calendar,
                builder: (context, state) => const CalendarScreen(),
                routes: [
                  workout(),
                  GoRoute(
                    path: AppRoutes.week,
                    parentNavigatorKey: rootNavigator,
                    builder: (context, state) => const WeekPlanScreen(),
                  ),
                  GoRoute(
                    path: AppRoutes.plan,
                    builder: (context, state) => const PlansScreen(),
                  ),
                  GoRoute(
                    path: AppRoutes.newRoutine,
                    parentNavigatorKey: rootNavigator,
                    builder: (context, state) => const RoutineEditorScreen(),
                  ),
                  routine(),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.progress,
                builder: (context, state) => ProgressScreen(
                  asksForWeight: state.uri.queryParameters.containsKey(
                    AppRoutes.newWeight,
                  ),
                ),
                routes: [
                  GoRoute(
                    path: AppRoutes.weight,
                    builder: (context, state) => const WeightsScreen(),
                  ),
                  GoRoute(
                    path: AppRoutes.guide,
                    parentNavigatorKey: rootNavigator,
                    builder: (context, state) => const PhotoGuideScreen(),
                  ),
                  GoRoute(
                    path: AppRoutes.camera,
                    parentNavigatorKey: rootNavigator,
                    builder: (context, state) => PhotoCameraScreen(
                      pose: PhotoPose.values
                          .asNameMap()[state.uri.queryParameters['pose']],
                    ),
                  ),
                  GoRoute(
                    path: AppRoutes.comparison,
                    parentNavigatorKey: rootNavigator,
                    builder: (context, state) => const PhotoComparisonScreen(),
                  ),
                  GoRoute(
                    path: AppRoutes.photo,
                    parentNavigatorKey: rootNavigator,
                    builder: (context, state) =>
                        PhotoScreen(id: state.pathParameters['photoId']!),
                  ),
                  GoRoute(
                    path: AppRoutes.nestedExercise,
                    builder: (context, state) => ExerciseProgressScreen(
                      id: state.pathParameters['exerciseId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.today,
                builder: (context, state) => const TodayScreen(),
                routes: [
                  workout(),
                  routine(action: (id) => StartWorkoutButton(routineId: id)),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.exercises,
                builder: (context, state) => const ExercisesScreen(),
                routes: [
                  GoRoute(
                    path: AppRoutes.exercise,
                    builder: (context, state) =>
                        ExerciseScreen(id: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.account,
                builder: (context, state) => const AccountScreen(),
                routes: [
                  GoRoute(
                    path: AppRoutes.reminder,
                    parentNavigatorKey: rootNavigator,
                    builder: (context, state) => const RemindersScreen(),
                  ),
                  GoRoute(
                    path: AppRoutes.training,
                    parentNavigatorKey: rootNavigator,
                    builder: (context, state) => const TrainingSettingsScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    userChanges.dispose();
  });
  return router;
});
