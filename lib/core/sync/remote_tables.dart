typedef Json = Map<String, Object?>;

/// The user's tables on the server.
abstract interface class RemoteTables {
  /// Creates the rows, or replaces the given columns of those that exist.
  Future<void> upload(String table, List<Json> rows);

  /// Up to [pageSize] rows, oldest change first, that changed at [since] or
  /// later. Every row includes its `updated_at`.
  Future<List<Json>> download(
    String table, {
    required List<String> columns,
    required DateTime? since,
    required int offset,
  });

  static const pageSize = 500;
}
