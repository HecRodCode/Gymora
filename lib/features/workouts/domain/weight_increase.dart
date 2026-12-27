import '../../../core/day.dart';
import '../../exercises/domain/exercise.dart';
import 'suggestions.dart';
import 'training_settings.dart';
import 'weight_steps.dart';
import 'workout.dart';
import 'workout_item.dart';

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
  TrainingSettings settings = const TrainingSettings(),
}) {
  final times = settings.timesToIncrease;
  if (times == TrainingSettings.never ||
      lastTimes.length < times ||
      lastTimes.first.day.daysUntil(day) > _maxPauseDays) {
    return null;
  }
  final goal = suggestedSets(
    item,
    lastTime: lastTimes.first.sets,
    usesBodyWeight: false,
  )!;
  for (final (day: _, :sets) in lastTimes.take(times)) {
    for (final WorkoutSet(:number, :reps, :weightKg) in goal) {
      final done = sets.where((set) => set.number == number).firstOrNull;
      if (done == null || done.reps < reps || done.weightKg != weightKg) {
        return null;
      }
    }
  }

  final kg = topWeight(goal);
  if (kg == 0) return null;
  final equipment = exercise.equipment;
  final step = settings.stepOf(equipment);
  final next = exercise.isAssisted
      // There the weight helps.
      ? lessWeight(kg, equipment, step: step)
      : moreWeight(kg, equipment, step: step);
  return next == kg ? null : next;
}
