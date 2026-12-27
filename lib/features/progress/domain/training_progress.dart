import 'dart:math' as math;

import '../../../core/day.dart';
import '../../exercises/domain/exercise_catalog.dart';
import '../../workouts/domain/workout.dart';

/// How many days the user trained in a week.
typedef TrainedWeek = ({DateTime monday, int days});

/// The last weeks since the first workout, oldest first.
List<TrainedWeek> trainedWeeks(
  List<Workout> workouts, {
  required DateTime today,
  int min = 4,
  int max = 8,
}) {
  final days = {
    for (final workout in workouts)
      if (workout.sets.isNotEmpty) workout.day,
  };
  if (days.isEmpty) return const [];

  final current = today.startOfWeek;
  final first = days.reduce((a, b) => a.isBefore(b) ? a : b).startOfWeek;
  final count = (first.daysUntil(current) ~/ DateTime.daysPerWeek + 1).clamp(
    min,
    max,
  );
  return [
    for (var i = count - 1; i >= 0; i--)
      if (current.plusDays(-i * DateTime.daysPerWeek) case final monday)
        (
          monday: monday,
          days: days.where((day) => day.startOfWeek == monday).length,
        ),
  ];
}

/// The sets of an exercise in one workout.
typedef ExerciseSession = ({DateTime day, List<WorkoutSet> sets});

/// How an exercise has gone over time.
class ExerciseProgress {
  const ExerciseProgress({
    required this.exerciseId,
    required this.sessions,
    this.isAssisted = false,
  });

  final String exerciseId;

  /// Oldest first.
  final List<ExerciseSession> sessions;

  /// The machine helps, so that less weight is harder.
  final bool isAssisted;

  /// Otherwise it only uses the body, and what counts is how long or how many.
  bool get usesWeight =>
      sessions.any((session) => session.sets.any((set) => set.weightKg > 0));

  /// Kilos, or repetitions or seconds when it does not use weight.
  double bestOf(ExerciseSession session) => session.sets
      .map((set) => usesWeight ? set.weightKg : set.reps.toDouble())
      .reduce(usesWeight && isAssisted ? math.min : math.max);
}

/// The progress of each exercise that was done, the most recent first and by
/// name when they are from the same day.
List<ExerciseProgress> exerciseProgress(
  List<Workout> workouts,
  ExerciseCatalog catalog,
) {
  final newestFirst = [...workouts]
    ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  final sessions = <String, List<ExerciseSession>>{};
  for (final workout in newestFirst) {
    final sets = <String, List<WorkoutSet>>{};
    for (final set in workout.sets) {
      (sets[set.exerciseId] ??= []).add(set);
    }
    for (final MapEntry(key: id, value: sets) in sets.entries) {
      (sessions[id] ??= []).add((day: workout.day, sets: sets));
    }
  }
  String nameOf(ExerciseProgress progress) =>
      catalog.familyOf(progress.exerciseId)?.name ?? '';
  return [
    for (final MapEntry(key: id, value: sessions) in sessions.entries)
      ExerciseProgress(
        exerciseId: id,
        sessions: sessions.reversed.toList(),
        isAssisted:
            catalog.familyOf(id)?.methodFor(id).exercise.isAssisted ?? false,
      ),
  ]..sort((a, b) {
    final byDay = b.sessions.last.day.compareTo(a.sessions.last.day);
    return byDay != 0 ? byDay : nameOf(a).compareTo(nameOf(b));
  });
}
