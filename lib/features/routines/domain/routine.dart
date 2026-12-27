import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// A workout: the exercises to do and how much of each.
@immutable
class Routine {
  Routine({String? id, required String name, this.exercises = const []})
    : id = id ?? _uuid.v4(),
      name = _clean(name);

  /// Limits that the server also checks.
  static const maxNameLength = 60;

  final String id;
  final String name;
  final List<RoutineExercise> exercises;

  int get totalSets =>
      exercises.fold(0, (total, exercise) => total + exercise.sets);

  /// The server counts code points, and some emoji have several.
  static String _clean(String name) =>
      String.fromCharCodes(name.trim().runes.take(maxNameLength)).trim();

  @override
  bool operator ==(Object other) =>
      other is Routine &&
      other.id == id &&
      other.name == name &&
      listEquals(other.exercises, exercises);

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(exercises));
}

@immutable
class RoutineExercise {
  RoutineExercise({
    String? id,
    required this.exerciseId,
    required this.sets,
    required this.reps,
  }) : assert(sets >= 1 && sets <= maxSets),
       assert(reps >= 1 && reps <= maxReps),
       id = id ?? _uuid.v4();

  static const maxSets = 20;
  static const maxReps = 100;

  /// Goals of an exercise that was just added.
  static const defaultSets = 3;
  static const defaultReps = 10;
  static const defaultSeconds = 30;

  final String id;

  /// The exact method in the catalog, such as the one with dumbbells.
  final String exerciseId;
  final int sets;

  /// Seconds when the exercise is measured in time.
  final int reps;

  RoutineExercise copyWith({String? exerciseId, int? sets, int? reps}) =>
      RoutineExercise(
        id: id,
        exerciseId: exerciseId ?? this.exerciseId,
        sets: sets ?? this.sets,
        reps: reps ?? this.reps,
      );

  @override
  bool operator ==(Object other) =>
      other is RoutineExercise &&
      other.id == id &&
      other.exerciseId == exerciseId &&
      other.sets == sets &&
      other.reps == reps;

  @override
  int get hashCode => Object.hash(id, exerciseId, sets, reps);
}
