import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/workout_repository.dart';
import '../domain/workout.dart';

/// Null when nobody is signed in.
final workoutRepositoryProvider = Provider<WorkoutRepository?>((ref) {
  final database = ref.watch(databaseProvider);
  return database == null ? null : WorkoutRepository(database);
});

/// The most recent workouts, newest first.
final latestWorkoutsProvider = StreamProvider<List<Workout>>(
  (ref) =>
      ref.watch(workoutRepositoryProvider)?.watchLatest() ??
      Stream.value(const []),
);

final workoutProvider = StreamProvider.autoDispose.family<Workout?, String>(
  (ref, id) =>
      ref.watch(workoutRepositoryProvider)?.watch(id) ?? Stream.value(null),
);

/// What was lifted in each exercise before the workout with this id.
final lastTimeProvider = StreamProvider.autoDispose
    .family<Map<String, List<WorkoutSet>>, String>(
      (ref, id) =>
          ref.watch(workoutRepositoryProvider)?.watchLastTime(id) ??
          Stream.value(const {}),
    );

/// Newest first. Includes both ends.
final workoutsBetweenProvider = StreamProvider.autoDispose
    .family<List<Workout>, ({DateTime from, DateTime to})>(
      (ref, days) =>
          ref
              .watch(workoutRepositoryProvider)
              ?.watchBetween(days.from, days.to) ??
          Stream.value(const []),
    );
