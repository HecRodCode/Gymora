import 'package:gymora/core/sync/remote_tables.dart';

/// Tables in memory that stamp `updated_at` like the server does.
class FakeRemoteTables implements RemoteTables {
  final _tables = <String, Map<String, Json>>{};
  DateTime _clock = DateTime.utc(2026);

  bool isOffline = false;
  int uploads = 0;

  /// Runs while an upload is on its way.
  Future<void> Function()? duringUpload;

  Map<String, Json> rows(String table) => _tables[table] ?? const {};

  @override
  Future<void> upload(String table, List<Json> rows) async {
    if (isOffline) throw Exception('No connection');
    uploads++;
    await duringUpload?.call();
    _clock = _clock.add(const Duration(minutes: 5));
    for (final row in rows) {
      (_tables[table] ??= {}).update(
        row['id']! as String,
        (saved) => {...saved, ...row, 'updated_at': _clock.toIso8601String()},
        ifAbsent: () => {...row, 'updated_at': _clock.toIso8601String()},
      );
    }
  }

  @override
  Future<List<Json>> download(
    String table, {
    required List<String> columns,
    required DateTime? since,
    required int offset,
  }) async {
    if (isOffline) throw Exception('No connection');
    DateTime updatedAt(Json row) =>
        DateTime.parse(row['updated_at']! as String);
    final found =
        rows(table).values
            .where((row) => since == null || !updatedAt(row).isBefore(since))
            .toList()
          ..sort((a, b) => updatedAt(a).compareTo(updatedAt(b)));
    return [
      for (final row in found.skip(offset).take(RemoteTables.pageSize))
        {
          for (final column in [...columns, 'updated_at']) column: row[column],
        },
    ];
  }
}
