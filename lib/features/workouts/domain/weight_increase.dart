import 'dart:math' as math;

import '../../../core/day.dart';
import '../../exercises/domain/equipment.dart';
import '../../exercises/domain/exercise.dart';
import 'suggestions.dart';
import 'workout.dart';
import 'workout_item.dart';

/// How many workouts in a row it takes to reach the goal.
const _timesInRow = 2;

/// After a longer pause it is better to start with the same weight.
const _maxPauseDays = 21;

/// The goal of [item] with a bit more weight, set by set. Null until it was
/// reached with the same weight in the last workouts.
List<WorkoutSet>? heavierSets(
  WorkoutItem item, {
  required Exercise exercise,

  /// Newest first.
  required List<ExerciseSession> lastTimes,
  required DateTime day,
}) {
  if (lastTimes.length < _timesInRow ||
      lastTimes.first.day.daysUntil(day) > _maxPauseDays) {
    return null;
  }
  final goal = suggestedSets(
    item,
    lastTime: lastTimes.first.sets,
    usesBodyWeight: false,
  )!;
  for (final (day: _, :sets) in lastTimes.take(_timesInRow)) {
    for (final WorkoutSet(:number, :reps, :weightKg) in goal) {
      final done = sets.where((set) => set.number == number).firstOrNull;
      if (done == null || done.reps < reps || done.weightKg != weightKg) {
        return null;
      }
    }
  }

  final heavier = [
    for (final set in goal)
      WorkoutSet(
        exerciseId: set.exerciseId,
        number: set.number,
        reps: set.reps,
        weightKg: _heavier(set.weightKg, exercise),
      ),
  ];
  return goal.any((set) => set.weightKg == 0) ||
          heavier.any((set) => set.weightKg > WorkoutSet.maxWeightKg)
      ? null
      : heavier;
}

double _heavier(double kg, Exercise exercise) => exercise.isAssisted
    // There the weight helps.
    ? math.max(kg - _step(kg, exercise.equipment), 0)
    : kg + _step(kg, exercise.equipment);

/// The next weight that a gym usually has.
double _step(double kg, Equipment equipment) => switch (equipment) {
  Equipment.dumbbell when kg < 10 => 1,
  // Some gyms have them every 2 kg.
  Equipment.dumbbell when kg % 2.5 != 0 => 2,
  Equipment.machine || Equipment.cable when kg >= 20 => 5,
  _ => 2.5,
};
