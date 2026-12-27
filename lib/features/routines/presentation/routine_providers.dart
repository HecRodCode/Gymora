import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/routine_repository.dart';
import '../domain/routine.dart';

/// Null when nobody is signed in.
final routineRepositoryProvider = Provider<RoutineRepository?>((ref) {
  final database = ref.watch(databaseProvider);
  return database == null ? null : RoutineRepository(database);
});

final routinesProvider = StreamProvider<List<Routine>>(
  (ref) =>
      ref.watch(routineRepositoryProvider)?.watchAll() ??
      Stream.value(const []),
);
