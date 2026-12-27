import 'exercise_family.dart';
import 'muscle.dart';

class ExerciseCatalog {
  ExerciseCatalog(this.families);

  /// In alphabetical order.
  final List<ExerciseFamily> families;

  late final Map<String, ExerciseFamily> _byExercise = {
    for (final family in families)
      for (final method in family.methods) method.exercise.id: family,
  };

  /// Those that some exercise works as its main muscle.
  late final Set<MuscleGroup> muscleGroups = {
    for (final family in families)
      for (final method in family.methods)
        for (final muscle in method.exercise.primaryMuscles) muscle.group,
  };

  /// The family that the exercise with this id belongs to.
  ExerciseFamily? familyOf(String exerciseId) => _byExercise[exerciseId];
}
