abstract final class AppRoutes {
  static const signIn = '/sign-in';
  static const verifyCode = '/sign-in/code';
  static const today = '/today';
  static const calendar = '/calendar';
  static const progress = '/progress';
  static const exercises = '/exercises';
  static const account = '/account';
  static const exercise = ':id';
  static const reminder = 'reminders';
  static const training = 'training';
  static const workout = 'workout/:id';
  static const nestedExercise = 'exercises/:exerciseId';
  static const warmUp = 'warm-up/:routineId';
  static const week = 'week';
  static const plan = 'plans';
  static const newRoutine = 'routines/new';
  static const routine = 'routines/:id';
  static const editRoutine = 'edit';
  static const weight = 'weight';
  static const guide = 'photos/guide';
  static const camera = 'photos/new';
  static const comparison = 'photos/compare';
  static const photo = 'photos/:photoId';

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

  /// The warm-up of a routine over [parent]: a workout or the routine itself.
  static String warmUpIn(String parent, String routineId) =>
      '$parent/warm-up/$routineId';

  static const weekPlan = '$calendar/$week';
  static const plans = '$calendar/$plan';
  static const reminders = '$account/$reminder';
  static const trainingSettings = '$account/$training';
  static const weights = '$progress/$weight';

  /// Asks for the weight as soon as it opens.
  static const recordWeight = '$progress?$newWeight';
  static const newWeight = 'new-weight';
  static const photoGuide = '$progress/$guide';

  /// The ones that are missing this month.
  static const takePhotos = '$progress/$camera';
  static const comparePhotos = '$progress/$comparison';

  static String photoFor(String id) => '$progress/photos/$id';

  /// Only one, to replace it.
  static String retakePhoto(String pose) => '$takePhotos?pose=$pose';

  static const createRoutine = '$calendar/$newRoutine';

  /// [tab] is the one that opens it: [today] or [calendar].
  static String routineFor(String tab, String id) => '$tab/routines/$id';

  /// [routine] is the location of its screen.
  static String editRoutineFor(String routine) => '$routine/$editRoutine';

  /// The tab that a location is in, such as [calendar].
  static String tabOf(String location) => '/${location.split('/')[1]}';
}
