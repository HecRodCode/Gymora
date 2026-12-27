import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/day.dart';
import '../domain/body_weight.dart';

/// Saves what the user weighs. Every change is marked to be uploaded.
class BodyWeightRepository {
  BodyWeightRepository(this._database, {required this._userId});

  static const _uuid = Uuid();

  final AppDatabase _database;
  final String _userId;

  $BodyWeightsTable get _weights => _database.bodyWeights;

  /// Newest first.
  Stream<List<BodyWeight>> watchAll() {
    final query = _database.select(_weights)
      ..where((w) => w.deletedAt.isNull())
      ..orderBy([(w) => OrderingTerm.desc(w.measuredOn)]);
    return query
        .map(
          (row) =>
              BodyWeight(day: DateTime.parse(row.measuredOn), kg: row.weightKg),
        )
        .watch();
  }

  /// Replaces the one of that day.
  Future<void> save(BodyWeight weight) => _database
      .into(_weights)
      .insertOnConflictUpdate(
        BodyWeightsCompanion.insert(
          id: _idOf(weight.day),
          measuredOn: dayKey(weight.day),
          weightKg: weight.kg,
          // It may have been deleted before.
          deletedAt: const Value(null),
          changedAt: _changedAt,
        ),
      );

  Future<void> delete(DateTime day) =>
      (_database.update(
        _weights,
      )..where((w) => w.id.equals(_idOf(day)) & w.deletedAt.isNull())).write(
        BodyWeightsCompanion(
          deletedAt: Value(DateTime.now().toUtc()),
          changedAt: _changedAt,
        ),
      );

  /// Always the same for a day, because the server accepts only one row for
  /// each, even when it was saved on two phones.
  String _idOf(DateTime day) =>
      _uuid.v5(Namespace.oid.value, 'gymora/$_userId/weight/${dayKey(day)}');

  Value<int> get _changedAt => Value(DateTime.now().microsecondsSinceEpoch);
}
