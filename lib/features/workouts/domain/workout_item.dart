import 'dart:math' as math;

import '../../routines/domain/routine.dart';
import 'workout.dart';

/// An exercise to do in a workout and its goal.
class WorkoutItem {
  const WorkoutItem({
    required this.exerciseId,
    required this.targetSets,
    required this.targetReps,
  });

  final String exerciseId;
  final int targetSets;

  /// Seconds when the exercise is measured in time.
  final int targetReps;

  /// The sets of an exercise are saved together, so any means that it is done.
  bool isDoneIn(Workout workout) => workout.setsOf(exerciseId).isNotEmpty;
}

/// What a workout includes: the exercises of its [routine], those [added] on
/// the go, and any other that already has sets.
List<WorkoutItem> workoutItems({
  required Routine? routine,
  required Workout workout,
  List<WorkoutItem> added = const [],
}) {
  final items = <String, WorkoutItem>{};
  for (final RoutineExercise(:exerciseId, :sets, :reps)
      in routine?.exercises ?? const <RoutineExercise>[]) {
    // Sets are counted by exercise, so a repeated one is done in one go.
    final repeated = items[exerciseId];
    items[exerciseId] = WorkoutItem(
      exerciseId: exerciseId,
      targetSets: math.min(
        (repeated?.targetSets ?? 0) + sets,
        WorkoutSet.maxNumber,
      ),
      targetReps: repeated?.targetReps ?? reps,
    );
  }
  for (final item in added) {
    items.putIfAbsent(item.exerciseId, () => item);
  }
  for (final WorkoutSet(:exerciseId, :reps) in workout.sets) {
    items.putIfAbsent(
      exerciseId,
      () => WorkoutItem(
        exerciseId: exerciseId,
        targetSets: workout.setsOf(exerciseId).length,
        targetReps: reps,
      ),
    );
  }
  return items.values.toList();
}

/// Exercises done and exercises in total.
({int done, int total}) workoutProgress(
  List<WorkoutItem> items,
  Workout workout,
) => (
  done: items.where((item) => item.isDoneIn(workout)).length,
  total: items.length,
);
