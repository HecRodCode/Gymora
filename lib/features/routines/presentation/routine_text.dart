import '../../exercises/domain/exercise.dart';
import '../domain/routine.dart';

String routineSummary(Routine routine) {
  final count = routine.exercises.length;
  return '$count ${count == 1 ? 'ejercicio' : 'ejercicios'} · '
      '${_sets(routine.totalSets)}';
}

/// Such as "3 series de 10 por lado".
String targetText(RoutineExercise target, Exercise? exercise) => [
  '${_sets(target.sets)} de ${target.reps}',
  if (exercise?.tracksTime ?? false) 'segundos',
  if (exercise?.perSide ?? false) 'por lado',
].join(' ');

String _sets(int count) => '$count ${count == 1 ? 'serie' : 'series'}';
