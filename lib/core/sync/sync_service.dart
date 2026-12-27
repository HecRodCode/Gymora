import 'package:drift/drift.dart';

import '../database/app_database.dart';
import 'remote_tables.dart';

/// Uploads what changed on the phone and downloads what changed elsewhere. When
/// both changed the same row, the last one to be uploaded wins.
class SyncService {
  SyncService(this._database, this._remote);

  /// Rows saved at the same time can become visible a bit later than their
  /// `updated_at` says, so the last minute is always downloaded again.
  static const _overlap = Duration(minutes: 1);
  static const _localOnly = 'changed_at';

  final AppDatabase _database;
  final RemoteTables _remote;

  Future<void> run() async {
    for (final table in _database.syncedTables) {
      await _upload(table);
    }
    for (final table in _database.syncedTables) {
      await _download(table);
    }
  }

  Future<bool> hasPendingChanges() async {
    for (final table in _database.syncedTables) {
      final pending = await _database
          .customSelect(
            'SELECT 1 FROM ${table.actualTableName} '
            'WHERE $_localOnly IS NOT NULL LIMIT 1',
          )
          .get();
      if (pending.isNotEmpty) return true;
    }
    return false;
  }

  Future<void> _upload(TableInfo table) async {
    final name = table.actualTableName;
    while (true) {
      final rows = await _database
          .customSelect(
            'SELECT * FROM $name WHERE $_localOnly IS NOT NULL '
            'ORDER BY $_localOnly LIMIT ${RemoteTables.pageSize}',
          )
          .get();
      if (rows.isEmpty) return;
      await _remote.upload(name, [
        for (final row in rows) {...row.data}..remove(_localOnly),
      ]);
      await _database.transaction(() async {
        for (final row in rows) {
          // A row that changed during the upload keeps its newer mark.
          await _database.customUpdate(
            'UPDATE $name SET $_localOnly = NULL '
            'WHERE id = ? AND $_localOnly = ?',
            variables: [
              Variable(row.data['id']),
              Variable(row.data[_localOnly]),
            ],
          );
        }
      });
    }
  }

  Future<void> _download(TableInfo table) async {
    final name = table.actualTableName;
    final columns = [
      for (final column in table.$columns)
        if (column.name != _localOnly) column.name,
    ];
    final cursors = _database.syncCursors;
    final cursor = await (_database.select(
      cursors,
    )..where((c) => c.table_.equals(name))).getSingleOrNull();
    final since = cursor == null
        ? null
        : DateTime.parse(cursor.updatedAt).subtract(_overlap);

    for (var offset = 0; ; offset += RemoteTables.pageSize) {
      final rows = await _remote.download(
        name,
        columns: columns,
        since: since,
        offset: offset,
      );
      if (rows.isEmpty) return;
      await _database.transaction(() async {
        for (final row in rows) {
          await _apply(table, columns, row);
        }
        await _database
            .into(cursors)
            .insertOnConflictUpdate(
              SyncCursorsCompanion.insert(
                table_: name,
                updatedAt: rows.last['updated_at']! as String,
              ),
            );
      });
      if (rows.length < RemoteTables.pageSize) return;
    }
  }

  Future<void> _apply(TableInfo table, List<String> columns, Json row) {
    final name = table.actualTableName;
    return _database.customUpdate(
      'INSERT INTO $name (${columns.join(', ')}) '
      'VALUES (${columns.map((_) => '?').join(', ')}) '
      'ON CONFLICT (id) DO UPDATE SET '
      '${columns.map((c) => '$c = excluded.$c').join(', ')} '
      // What changed here is about to be uploaded.
      'WHERE $_localOnly IS NULL',
      variables: [for (final column in columns) Variable(row[column])],
      updates: {table},
    );
  }
}
