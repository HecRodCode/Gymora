import 'package:supabase_flutter/supabase_flutter.dart';

import 'remote_tables.dart';

class SupabaseRemoteTables implements RemoteTables {
  const SupabaseRemoteTables(this._client);

  /// With a weak signal it is better to give up and try again later.
  static const _timeout = Duration(seconds: 20);

  final SupabaseClient _client;

  @override
  Future<void> upload(String table, List<Json> rows) =>
      _client.from(table).upsert(rows).timeout(_timeout);

  @override
  Future<List<Json>> download(
    String table, {
    required List<String> columns,
    required DateTime? since,
    required int offset,
  }) {
    var query = _client
        .from(table)
        .select([...columns, 'updated_at'].join(','));
    if (since != null) {
      query = query.gte('updated_at', since.toUtc().toIso8601String());
    }
    return query
        .order('updated_at', ascending: true)
        .order('id', ascending: true)
        .range(offset, offset + RemoteTables.pageSize - 1)
        .timeout(_timeout);
  }
}
