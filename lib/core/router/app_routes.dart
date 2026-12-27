abstract final class AppRoutes {
  static const signIn = '/sign-in';
  static const verifyCode = '/sign-in/code';
  static const today = '/today';
  static const calendar = '/calendar';
  static const progress = '/progress';
  static const exercises = '/exercises';
  static const exercise = ':id';
  static const workout = 'workout/:id';
  static const nestedExercise = 'exercises/:exerciseId';
  static const week = 'week';
  static const plan = 'plans';
  static const newRoutine = 'routines/new';
  static const routine = 'routines/:id';
  static const editRoutine = 'edit';
  static const weight = 'weight';

  static String verifyCodeFor(String email) =>
      Uri(path: verifyCode, queryParameters: {'email': email}).toString();

  static String exerciseFor(String id) =>
      '$exercises/${Uri.encodeComponent(id)}';

  static String workoutFor(String id) => '$today/workout/$id';

  static String calendarWorkoutFor(String id) => '$calendar/workout/$id';

  /// An exercise over [parent]: its guide in a workout or a routine, and how it
  /// goes in [progress].
  static String exerciseIn(String parent, String exerciseId) =>
      '$parent/exercises/${Uri.encodeComponent(exerciseId)}';

  static const weekPlan = '$calendar/$week';
  static const plans = '$calendar/$plan';
  static const weights = '$progress/$weight';
  static const createRoutine = '$calendar/$newRoutine';

  /// [tab] is the one that opens it: [today] or [calendar].
  static String routineFor(String tab, String id) => '$tab/routines/$id';

  /// [routine] is the location of its screen.
  static String editRoutineFor(String routine) => '$routine/$editRoutine';

  /// The tab that a location is in, such as [calendar].
  static String tabOf(String location) => '/${location.split('/')[1]}';
}
