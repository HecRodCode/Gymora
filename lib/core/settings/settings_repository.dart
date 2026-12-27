import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../features/auth/presentation/auth_providers.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';

/// Null when nobody is signed in.
final settingsRepositoryProvider = Provider<SettingsRepository?>((ref) {
  final database = ref.watch(databaseProvider);
  final userId = ref.watch(currentUserProvider.select((user) => user?.id));
  return database == null || userId == null
      ? null
      : SettingsRepository(database, userId: userId);
});

/// Keeps the settings in the account, one row for each group. Every change is
/// marked to be uploaded.
class SettingsRepository {
  SettingsRepository(this._database, {required this._userId});

  static const _uuid = Uuid();

  final AppDatabase _database;
  final String _userId;

  /// The values of a group, or null when nothing was chosen.
  Stream<Map<String, Object?>?> watch(String name) =>
      (_database.select(_database.settings)
            ..where((s) => s.id.equals(_idOf(name)) & s.deletedAt.isNull()))
          .watchSingleOrNull()
          .map(
            (row) => row == null
                ? null
                : jsonDecode(row.value) as Map<String, Object?>,
          );

  Future<void> save(String name, Map<String, Object?> values) => _database
      .into(_database.settings)
      .insertOnConflictUpdate(
        SettingsCompanion.insert(
          id: _idOf(name),
          name: name,
          value: jsonEncode(values),
          deletedAt: const Value(null),
          changedAt: Value(DateTime.now().microsecondsSinceEpoch),
        ),
      );

  /// Always the same for a group, because the server accepts only one row for
  /// each, even when it was saved on two phones.
  String _idOf(String name) =>
      _uuid.v5(Namespace.oid.value, 'gymora/$_userId/setting/$name');
}
