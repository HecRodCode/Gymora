import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/files/photo_files_provider.dart';
import '../data/chosen_weights_store.dart';
import '../data/workout_repository.dart';
import '../domain/workout.dart';
import 'training_settings_provider.dart';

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
    .family<Map<String, List<ExerciseSession>>, String>((ref, id) {
      final times = ref.watch(
        trainingSettingsProvider.select((s) => s.timesToIncrease),
      );
      return ref
              .watch(workoutRepositoryProvider)
              // At least the last one, which has the weights.
              ?.watchLastTimes(id, count: math.max(times, 1)) ??
          Stream.value(const {});
    });

/// The weights that the user changed in the last workout.
final chosenWeightsProvider =
    NotifierProvider<ChosenWeightsNotifier, ChosenWeights>(
      ChosenWeightsNotifier.new,
    );

class ChosenWeightsNotifier extends Notifier<ChosenWeights> {
  late ChosenWeightsStore _store;

  @override
  ChosenWeights build() {
    _store = ChosenWeightsStore(ref.watch(storageProvider));
    return _store.read();
  }

  void choose(String workoutId, String exerciseId, double kg) {
    state = ChosenWeights(
      workoutId: workoutId,
      weights: {...state.of(workoutId), exerciseId: kg},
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
