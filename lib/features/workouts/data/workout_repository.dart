import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/workout.dart';

/// Saves the workouts on the phone. Every change is marked to be uploaded.
class WorkoutRepository {
  WorkoutRepository(this._database, {this._now = DateTime.now});

  static const _latestCount = 10;
  static const _uuid = Uuid();

  final AppDatabase _database;
  final DateTime Function() _now;

  $WorkoutSessionsTable get _sessions => _database.workoutSessions;
  $WorkoutSetsTable get _sets => _database.workoutSets;

  /// The most recent workouts, newest first.
  Stream<List<Workout>> watchLatest() {
    final latest = _database.selectOnly(_sessions)
      ..addColumns([_sessions.id])
      ..where(_sessions.deletedAt.isNull())
      ..orderBy([OrderingTerm.desc(_sessions.startedAt)])
      ..limit(_latestCount);
    return _watch(_sessions.id.isInQuery(latest));
  }

  Stream<Workout?> watch(String id) =>
      _watch(_sessions.id.equals(id)).map((workouts) => workouts.firstOrNull);

  /// For each exercise, its sets in the last workout before this one that
  /// included it.
  Stream<Map<String, List<WorkoutSet>>> watchLastTime(String workoutId) =>
      _database
          .customSelect(
            'SELECT * FROM ('
            '  SELECT s.*, RANK() OVER ('
            '    PARTITION BY s.exercise_id ORDER BY w.started_at DESC, w.id'
            '  ) AS recency'
            '  FROM workout_sets s'
            '  JOIN workout_sessions w ON w.id = s.session_id'
            '  WHERE s.deleted_at IS NULL AND w.deleted_at IS NULL'
            '    AND w.id <> ?1 AND w.started_at <'
            '      (SELECT started_at FROM workout_sessions WHERE id = ?1)'
            ') WHERE recency = 1 ORDER BY set_number',
            variables: [Variable(workoutId)],
            readsFrom: {_sets, _sessions},
          )
          .watch()
          .map((rows) {
            final sets = <String, List<WorkoutSet>>{};
            for (final row in rows) {
              final set = _toSet(_sets.map(row.data));
              (sets[set.exerciseId] ??= []).add(set);
            }
            return sets;
          });

  /// Returns the id of the new workout.
  Future<String> start({required String? routineId}) async {
    final id = _uuid.v4();
    final now = _now();
    await _database
        .into(_sessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: id,
            routineId: Value(routineId),
            performedOn: now.toIso8601String().substring(0, 10),
            startedAt: now.toUtc(),
            changedAt: _changedAt,
          ),
        );
    return id;
  }

  /// Adds the set, or replaces the one with the same number.
  Future<void> saveSet(String workoutId, WorkoutSet set) => _database
      .into(_sets)
      .insertOnConflictUpdate(
        WorkoutSetsCompanion.insert(
          id: _setId(workoutId, set.exerciseId, set.number),
          sessionId: workoutId,
          exerciseId: set.exerciseId,
          setNumber: set.number,
          reps: set.reps,
          weightKg: set.weightKg,
          // It may have been removed before.
          deletedAt: const Value(null),
          changedAt: _changedAt,
        ),
      );

  Future<void> removeSet(String workoutId, WorkoutSet set) => _deleteSets(
    (s) => s.id.equals(_setId(workoutId, set.exerciseId, set.number)),
  );

  Future<void> finish(String id) =>
      (_database.update(_sessions)..where((s) => s.id.equals(id))).write(
        WorkoutSessionsCompanion(
          finishedAt: Value(_now().toUtc()),
          changedAt: _changedAt,
        ),
      );

  Future<void> delete(String id) => _database.transaction(() async {
    await (_database.update(_sessions)..where((s) => s.id.equals(id))).write(
      WorkoutSessionsCompanion(
        deletedAt: Value(_now().toUtc()),
        changedAt: _changedAt,
      ),
    );
    await _deleteSets((s) => s.sessionId.equals(id));
  });

  Stream<List<Workout>> _watch(Expression<bool> filter) {
    final query =
        _database.select(_sessions).join([
            leftOuterJoin(
              _sets,
              _sets.sessionId.equalsExp(_sessions.id) &
                  _sets.deletedAt.isNull(),
            ),
          ])
          ..where(filter & _sessions.deletedAt.isNull())
          ..orderBy([
            OrderingTerm.desc(_sessions.startedAt),
            OrderingTerm.asc(_sessions.id),
            OrderingTerm.asc(_sets.setNumber),
          ]);
    return query.watch().map((results) {
      final workouts = <WorkoutSessionRow, List<WorkoutSet>>{};
      for (final result in results) {
        final sets = workouts.putIfAbsent(
          result.readTable(_sessions),
          () => [],
        );
        if (result.readTableOrNull(_sets) case final row?) {
          sets.add(_toSet(row));
        }
      }
      return [
        for (final MapEntry(key: row, value: sets) in workouts.entries)
          Workout(
            id: row.id,
            routineId: row.routineId,
            day: DateTime.parse(row.performedOn),
            startedAt: row.startedAt,
            finishedAt: row.finishedAt,
            sets: sets,
          ),
      ];
    });
  }

  Future<void> _deleteSets(
    Expression<bool> Function($WorkoutSetsTable) filter,
  ) => (_database.update(_sets)..where((s) => filter(s) & s.deletedAt.isNull()))
      .write(
        WorkoutSetsCompanion(
          deletedAt: Value(_now().toUtc()),
          changedAt: _changedAt,
        ),
      );

  /// Always the same for a set, so that marking it again brings its row back.
  /// The server accepts only one row for each set number.
  static String _setId(String workoutId, String exerciseId, int number) =>
      _uuid.v5(workoutId, '$exerciseId/$number');

  static WorkoutSet _toSet(WorkoutSetRow row) => WorkoutSet(
    exerciseId: row.exerciseId,
    number: row.setNumber,
    reps: row.reps,
    weightKg: row.weightKg,
  );

  Value<int> get _changedAt => Value(DateTime.now().microsecondsSinceEpoch);
}
