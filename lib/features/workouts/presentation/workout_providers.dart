import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/files/photo_files_provider.dart';
import '../data/heavier_exercises_store.dart';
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

/// What was lifted in each exercise before the workout with this id, newest
/// first.
final lastTimesProvider = StreamProvider.autoDispose
    .family<Map<String, List<ExerciseSession>>, String>(
      (ref, id) =>
          ref.watch(workoutRepositoryProvider)?.watchLastTimes(id) ??
          Stream.value(const {}),
    );

/// The exercises that the user does with more weight in a workout.
final heavierExercisesProvider =
    NotifierProvider<HeavierExercisesNotifier, HeavierExercises>(
      HeavierExercisesNotifier.new,
    );

class HeavierExercisesNotifier extends Notifier<HeavierExercises> {
  late HeavierExercisesStore _store;

  @override
  HeavierExercises build() {
    _store = HeavierExercisesStore(ref.watch(storageProvider));
    return _store.read();
  }

  void choose(String workoutId, String exerciseId, {required bool isHeavier}) {
    final ids = state.of(workoutId);
    state = HeavierExercises(
      workoutId: workoutId,
      exerciseIds: isHeavier
          ? {...ids, exerciseId}
          : ({...ids}..remove(exerciseId)),
    );
    _store.write(state);
  }
}

/// Newest first. Includes both ends.
final workoutsBetweenProvider = StreamProvider.autoDispose
    .family<List<Workout>, ({DateTime from, DateTime to})>(
      (ref, days) =>
          ref
              .watch(workoutRepositoryProvider)
              ?.watchBetween(days.from, days.to) ??
          Stream.value(const []),
    );
