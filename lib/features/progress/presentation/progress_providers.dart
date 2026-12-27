import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/day.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../../workouts/domain/workout.dart';
import '../../workouts/presentation/workout_providers.dart';
import '../data/body_weight_repository.dart';
import '../domain/body_weight.dart';
import '../domain/training_progress.dart';

/// Null when nobody is signed in.
final bodyWeightRepositoryProvider = Provider<BodyWeightRepository?>((ref) {
  final database = ref.watch(databaseProvider);
  final userId = ref.watch(currentUserProvider.select((user) => user?.id));
  return database == null || userId == null
      ? null
      : BodyWeightRepository(database, userId: userId);
});

/// Newest first.
final bodyWeightsProvider = StreamProvider<List<BodyWeight>>(
  (ref) =>
      ref.watch(bodyWeightRepositoryProvider)?.watchAll() ??
      Stream.value(const []),
);

/// The workouts of the year that ends on a day, newest first.
final yearWorkoutsProvider = Provider.autoDispose
    .family<AsyncValue<List<Workout>>, DateTime>(
      (ref, today) => ref.watch(
        workoutsBetweenProvider((from: today.plusDays(-364), to: today)),
      ),
    );

/// How each exercise went in the year that ends on a day, the most recent
/// first.
final exerciseProgressProvider = Provider.autoDispose
    .family<AsyncValue<List<ExerciseProgress>>, DateTime>((ref, today) {
      final catalog = ref.watch(exerciseCatalogProvider);
      final workouts = ref.watch(yearWorkoutsProvider(today));
      return switch (catalog) {
        AsyncValue(:final value?) => workouts.whenData(
          (workouts) => exerciseProgress(workouts, value),
        ),
        AsyncValue(:final error?, :final stackTrace?) => AsyncError(
          error,
          stackTrace,
        ),
        _ => const AsyncLoading(),
      };
    });
