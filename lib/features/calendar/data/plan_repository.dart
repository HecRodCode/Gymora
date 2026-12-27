import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/day.dart';

/// Saves which routine goes on each day. Every change is marked to be uploaded.
class PlanRepository {
  PlanRepository(this._database, {required this._userId});

  static const _uuid = Uuid();

  final AppDatabase _database;
  final String _userId;

  $PlannedWorkoutsTable get _planned => _database.plannedWorkouts;

  /// The id of the routine of each day that has one, from one day to another,
  /// both included and in order.
  Stream<Map<DateTime, String>> watchBetween(DateTime from, DateTime to) {
    final routines = _database.routines;
    final query =
        _database.select(_planned).join([
            innerJoin(
              routines,
              routines.id.equalsExp(_planned.routineId) &
                  routines.deletedAt.isNull(),
              useColumns: false,
            ),
          ])
          ..where(
            _planned.deletedAt.isNull() &
                _planned.plannedOn.isBetweenValues(dayKey(from), dayKey(to)),
          )
          ..orderBy([OrderingTerm.asc(_planned.plannedOn)]);
    return query.watch().map(
      (results) => {
        for (final row in results.map((r) => r.readTable(_planned)))
          DateTime.parse(row.plannedOn): row.routineId,
      },
    );
  }

  /// Sets the routine of each of those days, or clears it with null.
  Future<void> save(Map<DateTime, String?> days) =>
      _database.transaction(() async {
        for (final MapEntry(key: day, value: routineId) in days.entries) {
          await (routineId == null ? _clear(day) : _plan(day, routineId));
        }
      });

  Future<void> _plan(DateTime day, String routineId) => _database
      .into(_planned)
      .insertOnConflictUpdate(
        PlannedWorkoutsCompanion.insert(
          id: _idOf(day),
          routineId: routineId,
          plannedOn: dayKey(day),
          // It may have been cleared before.
          deletedAt: const Value(null),
          changedAt: _changedAt,
        ),
      );

  Future<void> _clear(DateTime day) =>
      (_database.update(
        _planned,
      )..where((p) => p.id.equals(_idOf(day)) & p.deletedAt.isNull())).write(
        PlannedWorkoutsCompanion(
          deletedAt: Value(DateTime.now().toUtc()),
          changedAt: _changedAt,
        ),
      );

  /// Always the same for a day, because the server accepts only one row for
  /// each, even when it was planned on two phones.
  String _idOf(DateTime day) =>
      _uuid.v5(Namespace.oid.value, 'gymora/$_userId/${dayKey(day)}');

  Value<int> get _changedAt => Value(DateTime.now().microsecondsSinceEpoch);
}
