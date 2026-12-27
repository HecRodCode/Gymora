import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_providers.dart';
import 'app_database.dart';

/// The database of the signed-in user, or null when nobody is.
final databaseProvider = Provider<AppDatabase?>((ref) {
  final userId = ref.watch(currentUserProvider.select((user) => user?.id));
  if (userId == null) return null;
  final database = AppDatabase.forUser(userId);
  ref.onDispose(database.close);
  return database;
});
