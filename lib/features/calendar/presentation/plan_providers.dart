import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/plan_repository.dart';

/// Null when nobody is signed in.
final planRepositoryProvider = Provider<PlanRepository?>((ref) {
  final database = ref.watch(databaseProvider);
  final userId = ref.watch(currentUserProvider.select((user) => user?.id));
  return database == null || userId == null
      ? null
      : PlanRepository(database, userId: userId);
});

/// The id of the routine of each planned day, in order. Includes both ends.
final plannedProvider = StreamProvider.autoDispose
    .family<Map<DateTime, String>, ({DateTime from, DateTime to})>(
      (ref, days) =>
          ref.watch(planRepositoryProvider)?.watchBetween(days.from, days.to) ??
          Stream.value(const {}),
    );
