import '../../../core/text_search.dart';
import 'exercise.dart';
import 'muscle.dart';

/// One way of doing an exercise, such as with a barbell or on a machine.
class ExerciseMethod {
  ExerciseMethod({required this.label, required this.exercise});

  final String label;
  final Exercise exercise;

  late final String _searchText = searchable(
    '$label ${exercise.name} ${exercise.englishName}',
  );
}

/// The same exercise done in different ways. Most have a single method.
class ExerciseFamily {
  ExerciseFamily({required this.name, required this.methods})
    : assert(methods.isNotEmpty);

  final String name;

  /// The first one is the default.
  final List<ExerciseMethod> methods;

  /// The method with this exercise, which must be in the family.
  ExerciseMethod methodFor(String exerciseId) =>
      methods.firstWhere((method) => method.exercise.id == exerciseId);

  late final String _searchText = searchable(name);

  /// The first method that fits the search, or null when none does.
  ExerciseMethod? find({String query = '', MuscleGroup? group}) {
    final words = searchable(query).split(' ');
    for (final method in methods) {
      final muscles = method.exercise.primaryMuscles;
      if (group != null && !muscles.any((m) => m.group == group)) continue;
      if (words.every(
        (word) =>
            _searchText.contains(word) || method._searchText.contains(word),
      )) {
        return method;
      }
    }
    return null;
  }
}
