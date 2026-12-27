import '../../routines/domain/routine.dart';
import 'workout.dart';
import 'workout_item.dart';

/// The routine that comes after the last one that was done.
Routine? nextRoutine(List<Routine> routines, List<Workout> latest) {
  if (routines.isEmpty) return null;
  for (final workout in latest) {
    if (workout.sets.isEmpty) continue;
    final index = routines.indexWhere((r) => r.id == workout.routineId);
    if (index >= 0) return routines[(index + 1) % routines.length];
  }
  return routines.first;
}

/// The goal of an exercise with the weights of [lastTime], set by set. Null when
/// there is no weight to go by.
List<WorkoutSet>? suggestedSets(
  WorkoutItem item, {
  required List<WorkoutSet> lastTime,
  required bool usesBodyWeight,
}) {
  if (lastTime.isEmpty && !usesBodyWeight) return null;
  return [
    for (var number = 1; number <= item.targetSets; number++)
      WorkoutSet(
        exerciseId: item.exerciseId,
        number: number,
        reps: item.targetReps,
        weightKg:
            (lastTime.where((set) => set.number == number).firstOrNull ??
                    lastTime.lastOrNull)
                ?.weightKg ??
            0,
      ),
  ];
}
