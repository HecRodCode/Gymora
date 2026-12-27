import '../../routines/domain/routine.dart';
import 'workout.dart';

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

/// The weight to start set [number] with: the same as [lastTime], unless
/// [today] is already going differently. Null when there is nothing to go by.
double? suggestedWeight({
  required int number,
  required List<WorkoutSet> today,
  required List<WorkoutSet> lastTime,
}) {
  WorkoutSet? find(int number) =>
      lastTime.where((set) => set.number == number).firstOrNull;

  final expected = (find(number) ?? lastTime.lastOrNull)?.weightKg;
  final before = today.where((set) => set.number < number).lastOrNull;
  if (before == null) return expected;
  return find(before.number)?.weightKg == before.weightKg
      ? expected
      : before.weightKg;
}
