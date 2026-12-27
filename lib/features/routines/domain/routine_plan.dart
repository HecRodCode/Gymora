import 'routine.dart';

/// A group of routines to start with. They come from
/// `assets/routines/plans_es.json` and belong to the user once they are added.
class RoutinePlan {
  const RoutinePlan({
    required this.name,
    required this.description,
    required this.routines,
  });

  final String name;
  final String description;
  final List<Routine> routines;

  /// New routines to save, so that a plan can be used more than once.
  List<Routine> createRoutines() => [
    for (final Routine(:name, :exercises) in routines)
      Routine(
        name: name,
        exercises: [
          for (final RoutineExercise(:exerciseId, :sets, :reps) in exercises)
            RoutineExercise(exerciseId: exerciseId, sets: sets, reps: reps),
        ],
      ),
  ];
}
