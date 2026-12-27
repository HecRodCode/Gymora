import '../../../core/text_search.dart';
import '../../exercises/domain/exercise_catalog.dart';
import '../../exercises/domain/muscle.dart';
import 'routine.dart';

/// What a routine is about: the muscles in its name, or else the ones with more
/// sets. Only those that its exercises work.
List<MuscleGroup> mainMuscles(
  Routine routine,
  ExerciseCatalog catalog, {
  int max = 3,
}) {
  final sets = <MuscleGroup, int>{};
  for (final RoutineExercise(:exerciseId, sets: count) in routine.exercises) {
    final muscle = catalog
        .familyOf(exerciseId)
        ?.methodFor(exerciseId)
        .exercise
        .primaryMuscles
        .firstOrNull;
    if (muscle == null) continue;
    sets.update(muscle.group, (total) => total + count, ifAbsent: () => count);
  }

  final name = searchable(routine.name);
  final groups = sets.keys.toList();
  final named = [
    for (final group in groups)
      if (name.contains(_stem(group))) group,
  ]..sort((a, b) => name.indexOf(_stem(a)).compareTo(name.indexOf(_stem(b))));
  if (named.isNotEmpty) return named.take(max).toList();

  return (groups.toList()..sort((a, b) {
        final bySets = sets[b]!.compareTo(sets[a]!);
        return bySets != 0
            ? bySets
            : groups.indexOf(a).compareTo(groups.indexOf(b));
      }))
      .take(max)
      .toList();
}

/// Also finds "Femoral" for "Femorales".
String _stem(MuscleGroup group) =>
    searchable(group.label).replaceFirst(RegExp(r'e?s$'), '');
