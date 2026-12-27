import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/day.dart';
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

  /// For each exercise, the last [count] workouts before this one that included
  /// it, newest first.
  Stream<Map<String, List<ExerciseSession>>> watchLastTimes(
    String workoutId, {
    required int count,
  }) => _database
      .customSelect(
        'SELECT * FROM ('
        '  SELECT s.*, w.performed_on, DENSE_RANK() OVER ('
        '    PARTITION BY s.exercise_id ORDER BY w.started_at DESC, w.id'
        '  ) AS recency'
        '  FROM workout_sets s'
        '  JOIN workout_sessions w ON w.id = s.session_id'
        '  WHERE s.deleted_at IS NULL AND w.deleted_at IS NULL'
        '    AND w.id <> ?1 AND w.started_at <'
        '      (SELECT started_at FROM workout_sessions WHERE id = ?1)'
        ') WHERE recency <= ?2 ORDER BY recency, set_number',
        variables: [Variable(workoutId), Variable(count)],
        readsFrom: {_sets, _sessions},
      )
      .watch()
      .map((rows) {
        final sessions = <String, List<ExerciseSession>>{};
        for (final row in rows) {
          final set = _toSet(_sets.map(row.data));
          final ofExercise = sessions[set.exerciseId] ??= [];
          if (ofExercise.length < row.read<int>('recency')) {
            final day = DateTime.parse(row.read<String>('performed_on'));
            ofExercise.add((day: day, sets: []));
          }
          ofExercise.last.sets.add(set);
        }
        return sessions;
      });

  /// The workouts from one day to another, both included, newest first.
  Stream<List<Workout>> watchBetween(DateTime from, DateTime to) =>
      _watch(_sessions.performedOn.isBetweenValues(dayKey(from), dayKey(to)));

  /// Returns the id of the new workout. Give a [day] to record one that was
  /// forgotten.
  Future<String> start({required String? routineId, DateTime? day}) async {
    final id = _uuid.v4();
    final start = day == null
        ? _now()
        : DateTime(day.year, day.month, day.day, 12);
    await _database
        .into(_sessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: id,
            routineId: Value(routineId),
            performedOn: dayKey(start),
            startedAt: start.toUtc(),
            changedAt: _changedAt,
          ),
        );
    return id;
  }

  /// Replaces the sets of an exercise. None removes it from the workout.
  Future<void> saveSets(
    String workoutId,
    String exerciseId,
    List<WorkoutSet> sets,
  ) => _database.transaction(() async {
    for (final set in sets) {
      await _database
          .into(_sets)
          .insertOnConflictUpdate(
            WorkoutSetsCompanion.insert(
              id: _setId(workoutId, exerciseId, set.number),
              sessionId: workoutId,
              exerciseId: exerciseId,
              setNumber: set.number,
              reps: set.reps,
              weightKg: set.weightKg,
              // It may have been removed before.
              deletedAt: const Value(null),
              changedAt: _changedAt,
            ),
          );
    }
    await _deleteSets(
      (s) =>
          s.sessionId.equals(workoutId) &
          s.exerciseId.equals(exerciseId) &
          s.setNumber.isNotIn([for (final set in sets) set.number]),
    );
  });

  Future<void> finish(Workout workout) {
    final now = _now();
    return (_database.update(
      _sessions,
    )..where((s) => s.id.equals(workout.id))).write(
      WorkoutSessionsCompanion(
        // How long it took is unknown when it was recorded later.
        finishedAt: Value(
          (workout.isActive(now) ? now : workout.startedAt).toUtc(),
        ),
        changedAt: _changedAt,
      ),
    );
  }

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
