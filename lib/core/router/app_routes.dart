abstract final class AppRoutes {
  static const signIn = '/sign-in';
  static const verifyCode = '/sign-in/code';
  static const today = '/today';
  static const calendar = '/calendar';
  static const progress = '/progress';
  static const exercises = '/exercises';
  static const exercise = ':id';
  static const workout = 'workout/:id';
  static const workoutExercise = 'exercises/:exerciseId';
  static const week = 'week';
  static const plan = 'plans';
  static const newRoutine = 'routines/new';
  static const routine = 'routines/:id';
  static const editRoutine = 'edit';
  static const routineExercise = 'exercises/:exerciseId';

  static String verifyCodeFor(String email) =>
      Uri(path: verifyCode, queryParameters: {'email': email}).toString();

  static String exerciseFor(String id) =>
      '$exercises/${Uri.encodeComponent(id)}';

  static String workoutFor(String id) => '$today/workout/$id';

  static String calendarWorkoutFor(String id) => '$calendar/workout/$id';

  /// [workout] is the location of its screen, which opens from several tabs.
  static String workoutExerciseFor(String workout, String exerciseId) =>
      '$workout/exercises/${Uri.encodeComponent(exerciseId)}';

  static const weekPlan = '$calendar/$week';
  static const plans = '$calendar/$plan';
  static const createRoutine = '$calendar/$newRoutine';

  static String routineFor(String id) => '$calendar/routines/$id';

  static String editRoutineFor(String id) => '${routineFor(id)}/$editRoutine';

  static String routineExerciseFor(String id, String exerciseId) =>
      '${routineFor(id)}/exercises/${Uri.encodeComponent(exerciseId)}';
}
