import 'dart:math' as math;

import '../../exercises/domain/equipment.dart';
import '../../exercises/domain/exercise.dart';
import 'workout.dart';
import 'workout_item.dart';

/// The next weight, [step] kilos more or what a gym usually has. From null, one
/// to start with.
double moreWeight(double? kg, Equipment? equipment, {double? step}) =>
    math.min(switch ((kg, equipment)) {
      // The bar alone.
      (null, Equipment.barbell) => 20,
      (null, Equipment.dumbbell) => 5,
      (null, _) => 10,
      (final kg?, _) when step != null => kg + step,
      (final kg?, Equipment.dumbbell) when kg < 10 => kg + 1,
      // Some gyms have them every 2 kg.
      (final kg?, Equipment.dumbbell) when kg % 2.5 != 0 => kg + 2,
      (final kg?, Equipment.machine || Equipment.cable) when kg >= 20 => kg + 5,
      (final kg?, _) => kg + 2.5,
    }, WorkoutSet.maxWeightKg);

/// The one before, down to no weight.
double lessWeight(double kg, Equipment? equipment, {double? step}) => math.max(
  kg -
      switch (equipment) {
        _ when step != null => step,
        Equipment.dumbbell when kg <= 10 => 1,
        Equipment.dumbbell when kg % 2.5 != 0 => 2,
        Equipment.machine || Equipment.cable when kg > 20 => 5,
        _ => 2.5,
      },
  0,
);

/// Whether there is a weight to ask for. The ones that only use the body may
/// have some extra.
bool usesWeight(Exercise? exercise, double? kg) =>
    (kg ?? 0) > 0 ||
    (exercise != null && exercise.equipment != Equipment.bodyOnly);

/// The one that stands for all the [sets].
double topWeight(List<WorkoutSet> sets) =>
    sets.map((set) => set.weightKg).reduce(math.max);

/// The [suggested] sets with [kg] in the heaviest one and the same difference in
/// the others. All the same when nothing was suggested.
List<WorkoutSet> setsWithWeight(
  double kg,
  WorkoutItem item, {
  required List<WorkoutSet>? suggested,
}) {
  final change = suggested == null ? 0.0 : kg - topWeight(suggested);
  return [
    for (var number = 1; number <= item.targetSets; number++)
      WorkoutSet(
        exerciseId: item.exerciseId,
        number: number,
        reps: item.targetReps,
        weightKg: suggested == null
            ? kg
            : math.max(suggested[number - 1].weightKg + change, 0),
      ),
  ];
}
