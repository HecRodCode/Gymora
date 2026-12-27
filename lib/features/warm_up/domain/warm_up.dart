import '../../exercises/domain/equipment.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/exercise_catalog.dart';
import '../../exercises/domain/muscle.dart';
import '../../routines/domain/routine.dart';

/// Something to do before training.
class WarmUpStep {
  const WarmUpStep({
    required this.name,
    required this.amount,
    required this.text,
    required this.pictures,
    this.muscles = const {},
  });

  final String name;

  /// Such as "10 por pierna".
  final String amount;
  final String text;

  /// Asset paths, from the start of the movement to its end.
  final List<String> pictures;

  /// What it gets ready. None when it is good for any routine.
  final Set<MuscleGroup> muscles;
}

/// All there is to warm up with.
class WarmUp {
  const WarmUp({required this.cardio, required this.movements});

  static const _movements = 3;

  /// Enough for a muscle that already has a movement to go after the others.
  static const _repeated = 1000;

  final WarmUpStep cardio;
  final List<WarmUpStep> movements;

  /// What to do before [routine], without the light set.
  List<WarmUpStep> stepsFor(Routine routine, ExerciseCatalog catalog) => [
    cardio,
    ..._movementsFor(routine, catalog),
  ];

  /// The ones for the muscles with more sets. No muscle repeats while another is
  /// left without its own.
  List<WarmUpStep> _movementsFor(Routine routine, ExerciseCatalog catalog) {
    final pending = <MuscleGroup, double>{};
    for (final RoutineExercise(:exerciseId, :sets) in routine.exercises) {
      final group = _exerciseOf(
        exerciseId,
        catalog,
      )?.primaryMuscles.firstOrNull?.group;
      if (group != null) pending[group] = (pending[group] ?? 0) + sets;
    }
    double worth(WarmUpStep movement) => movement.muscles.fold(
      0,
      (total, muscle) => total + (pending[muscle] ?? 0),
    );

    final chosen = <WarmUpStep>{};
    while (chosen.length < _movements) {
      WarmUpStep? best;
      for (final movement in movements) {
        if (chosen.contains(movement) || worth(movement) == 0) continue;
        if (best == null || worth(movement) > worth(best)) {
          best = movement;
        }
      }
      if (best == null) break;
      chosen.add(best);
      for (final muscle in best.muscles) {
        if (pending[muscle] case final sets?) {
          pending[muscle] = sets / _repeated;
        }
      }
    }
    return movements.where(chosen.contains).toList();
  }
}

/// The first exercise of [routine] that can be done with less weight, to
/// practice it before the real sets.
Exercise? lightSetOf(Routine routine, ExerciseCatalog catalog) {
  for (final RoutineExercise(:exerciseId) in routine.exercises) {
    final exercise = _exerciseOf(exerciseId, catalog);
    if (exercise != null &&
        exercise.equipment != Equipment.bodyOnly &&
        !exercise.isAssisted &&
        !exercise.tracksTime) {
      return exercise;
    }
  }
  return null;
}

Exercise? _exerciseOf(String id, ExerciseCatalog catalog) =>
    catalog.familyOf(id)?.methodFor(id).exercise;
