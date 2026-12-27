import '../../../core/day.dart';
import '../../exercises/domain/exercise.dart';
import 'suggestions.dart';
import 'weight_steps.dart';
import 'workout.dart';
import 'workout_item.dart';

/// How many workouts in a row it takes to reach the goal.
const _timesInRow = 2;

/// After a longer pause it is better to start with the same weight.
const _maxPauseDays = 21;

/// The weight to try in [item], in its heaviest set. Null until the goal was
/// reached with the same one in the last workouts.
double? nextWeight(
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

  final kg = topWeight(goal);
  if (kg == 0) return null;
  final next = exercise.isAssisted
      // There the weight helps.
      ? lessWeight(kg, exercise.equipment)
      : moreWeight(kg, exercise.equipment);
  return next == kg ? null : next;
}
