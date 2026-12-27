import 'package:drift/drift.dart';

import '../database/app_database.dart';
import 'photo_sync.dart';
import 'remote_tables.dart';

/// Uploads what changed on the phone and downloads what changed elsewhere. When
/// both changed the same row, the last one to be uploaded wins.
class SyncService {
  SyncService(this._database, this._remote, this._photos);

  /// Rows saved at the same time can become visible a bit later than their
  /// `updated_at` says, so the last minute is always downloaded again.
  static const _overlap = Duration(minutes: 1);
  static const _localOnly = 'changed_at';

  final AppDatabase _database;
  final RemoteTables _remote;
  final PhotoSync _photos;

  Future<void> run() async {
    final photos = _database.progressPhotos;
    final others = _database.syncedTables.where((table) => table != photos);
    for (final table in others) {
      await _upload(table);
    }
    for (final table in others) {
      await _download(table);
    }
    // At the end, because with a weak signal the pictures may not get through.
    // One by one, so that the ones that did are not sent again.
    await _upload(photos, atOnce: 1, before: _photos.upload);
    await _download(photos, before: _photos.download);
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

  Future<void> _upload(
    TableInfo table, {
    int atOnce = RemoteTables.pageSize,
    Future<void> Function(List<Json> rows)? before,
  }) async {
    final name = table.actualTableName;
    while (true) {
      final rows = await _database
          .customSelect(
            'SELECT * FROM $name WHERE $_localOnly IS NOT NULL '
            'ORDER BY $_localOnly LIMIT $atOnce',
          )
          .get();
      if (rows.isEmpty) return;
      final changed = [
        for (final row in rows) {...row.data}..remove(_localOnly),
      ];
      await before?.call(changed);
      await _remote.upload(name, changed);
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

  Future<void> _download(
    TableInfo table, {
    Future<void> Function(List<Json> rows)? before,
  }) async {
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
      await before?.call(rows);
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
