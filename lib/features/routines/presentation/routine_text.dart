import '../../exercises/domain/exercise.dart';
import '../domain/routine.dart';

String routineSummary(Routine routine) =>
    '${exerciseCount(routine.exercises.length)} · '
    '${setCount(routine.totalSets)}';

String exerciseCount(int count) =>
    '$count ${count == 1 ? 'ejercicio' : 'ejercicios'}';

/// Such as "3 series de 10 por lado".
String targetText(RoutineExercise target, Exercise? exercise) =>
    goalText(sets: target.sets, reps: target.reps, exercise: exercise);

String goalText({
  required int sets,
  required int reps,
  required Exercise? exercise,
}) => [
  '${setCount(sets)} de $reps',
  if (exercise?.tracksTime ?? false) 'segundos',
  if (exercise?.perSide ?? false) 'por lado',
].join(' ');

String setCount(int count) => '$count ${count == 1 ? 'serie' : 'series'}';
