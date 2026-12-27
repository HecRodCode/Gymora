import 'exercise_family.dart';

class ExerciseCatalog {
  ExerciseCatalog(this.families);

  /// Those that have a guide go first; each part is in alphabetical order.
  final List<ExerciseFamily> families;

  late final Map<String, ExerciseFamily> _byExercise = {
    for (final family in families)
      for (final method in family.methods) method.exercise.id: family,
  };

  /// The family that the exercise with this id belongs to.
  ExerciseFamily? familyOf(String exerciseId) => _byExercise[exerciseId];
}
