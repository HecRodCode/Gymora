import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/routine.dart';

/// Saves the routines on the phone. Every change is marked to be uploaded.
class RoutineRepository {
  RoutineRepository(this._database);

  final AppDatabase _database;

  $RoutinesTable get _routines => _database.routines;
  $RoutineExercisesTable get _exercises => _database.routineExercises;

  Stream<List<Routine>> watchAll() {
    final query =
        _database.select(_routines).join([
            leftOuterJoin(
              _exercises,
              _exercises.routineId.equalsExp(_routines.id) &
                  _exercises.deletedAt.isNull(),
            ),
          ])
          ..where(_routines.deletedAt.isNull())
          ..orderBy([
            OrderingTerm.asc(_routines.position),
            OrderingTerm.asc(_routines.id),
            OrderingTerm.asc(_exercises.position),
            OrderingTerm.asc(_exercises.id),
          ]);
    return query.watch().map((results) {
      final routines = <RoutineRow, List<RoutineExercise>>{};
      for (final result in results) {
        final exercises = routines.putIfAbsent(
          result.readTable(_routines),
          () => [],
        );
        if (result.readTableOrNull(_exercises) case final row?) {
          exercises.add(_toExercise(row));
        }
      }
      return [
        for (final MapEntry(key: row, value: exercises) in routines.entries)
          Routine(id: row.id, name: row.name, exercises: exercises),
      ];
    });
  }

  /// Creates the routines, or replaces those that exist.
  Future<void> save(List<Routine> routines) => _database.transaction(() async {
    for (final routine in routines) {
      await _saveRoutine(routine);
      await _saveExercises(routine);
    }
  });

  Future<void> delete(String id) => _database.transaction(() async {
    await (_database.update(_routines)..where((r) => r.id.equals(id))).write(
      RoutinesCompanion(deletedAt: _now, changedAt: _changedAt),
    );
    await _deleteExercises((e) => e.routineId.equals(id));
  });

  Future<void> _saveRoutine(Routine routine) async {
    final saved = await (_database.select(
      _routines,
    )..where((r) => r.id.equals(routine.id))).getSingleOrNull();
    if (saved != null && saved.name == routine.name) return;
    await _database
        .into(_routines)
        .insertOnConflictUpdate(
          RoutinesCompanion.insert(
            id: routine.id,
            name: routine.name,
            position: saved?.position ?? await _nextPosition(),
            changedAt: _changedAt,
          ),
        );
  }

  Future<int> _nextPosition() async {
    final last = _routines.position.max();
    final row = await (_database.selectOnly(
      _routines,
    )..addColumns([last])).getSingle();
    return (row.read(last) ?? -1) + 1;
  }

  Future<void> _saveExercises(Routine routine) async {
    final saved = {
      for (final row in await (_database.select(
        _exercises,
      )..where((e) => e.routineId.equals(routine.id))).get())
        row.id: row,
    };
    for (final (position, exercise) in routine.exercises.indexed) {
      final row = saved[exercise.id];
      if (row != null &&
          row.position == position &&
          _toExercise(row) == exercise) {
        continue;
      }
      await _database
          .into(_exercises)
          .insertOnConflictUpdate(
            RoutineExercisesCompanion.insert(
              id: exercise.id,
              routineId: routine.id,
              exerciseId: exercise.exerciseId,
              position: position,
              targetSets: exercise.sets,
              targetReps: exercise.reps,
              changedAt: _changedAt,
            ),
          );
    }
    final kept = [for (final exercise in routine.exercises) exercise.id];
    await _deleteExercises(
      (e) => e.routineId.equals(routine.id) & e.id.isNotIn(kept),
    );
  }

  Future<void> _deleteExercises(
    Expression<bool> Function($RoutineExercisesTable) filter,
  ) =>
      (_database.update(
        _exercises,
      )..where((e) => filter(e) & e.deletedAt.isNull())).write(
        RoutineExercisesCompanion(deletedAt: _now, changedAt: _changedAt),
      );

  static RoutineExercise _toExercise(RoutineExerciseRow row) => RoutineExercise(
    id: row.id,
    exerciseId: row.exerciseId,
    sets: row.targetSets,
    reps: row.targetReps,
  );

  static Value<DateTime> get _now => Value(DateTime.now().toUtc());

  static Value<int> get _changedAt =>
      Value(DateTime.now().microsecondsSinceEpoch);
}
