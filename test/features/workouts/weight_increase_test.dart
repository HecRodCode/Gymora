import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/exercises/domain/equipment.dart';
import 'package:gymora/features/workouts/data/chosen_weights_store.dart';
import 'package:gymora/features/workouts/domain/weight_increase.dart';
import 'package:gymora/features/workouts/domain/weight_steps.dart';
import 'package:gymora/features/workouts/domain/workout.dart';
import 'package:gymora/features/workouts/domain/workout_item.dart';

import '../../support/pump_app.dart';

const _barbell = 'Barbell_Squat';
const _dumbbell = 'Dumbbell_Bench_Press';
const _machine = 'Leg_Press';
const _assisted = 'Dips_-_Triceps_Version';

void main() {
  final today = DateTime(2027, 2, 15);

  /// One workout with these sets.
  ExerciseSession session(
    String id,
    List<(int reps, double kg)> sets, {
    int daysAgo = 3,
  }) => (
    day: DateTime(2027, 2, 15 - daysAgo),
    sets: [
      for (final (index, (reps, kg)) in sets.indexed)
        WorkoutSet(exerciseId: id, number: index + 1, reps: reps, weightKg: kg),
    ],
  );

  /// The weight to try for a goal of 2 sets of 8.
  double? next(String id, List<ExerciseSession> lastTimes) => nextWeight(
    WorkoutItem(exerciseId: id, targetSets: 2, targetReps: 8),
    exercise: testCatalog.familyOf(id)!.methodFor(id).exercise,
    lastTimes: lastTimes,
    day: today,
  );

  /// The next weight after doing everything twice with this one.
  double? after(String id, double kg) => next(id, [
    session(id, [(8, kg), (8, kg)]),
    session(id, [(8, kg), (8, kg)], daysAgo: 7),
  ]);

  group('more weight', () {
    final done = session(_barbell, [(8, 40), (8, 40)]);

    test('comes after reaching the goal twice in a row', () {
      expect(next(_barbell, [done, done]), 42.5);
      expect(next(_barbell, [done]), isNull);
    });

    test('waits when some repetitions or sets were missing', () {
      final missing = [
        session(_barbell, [(8, 40), (7, 40)]),
        session(_barbell, [(8, 40)]),
      ];
      for (final other in missing) {
        expect(next(_barbell, [other, done]), isNull);
        expect(next(_barbell, [done, other]), isNull);
      }
    });

    test('waits for the new weight to be done twice too', () {
      final raised = session(_barbell, [(8, 42.5), (8, 42.5)]);

      expect(next(_barbell, [raised, done]), isNull);
      expect(next(_barbell, [raised, raised]), 45);
    });

    test('is the one of the heaviest set', () {
      final sets = session(_barbell, [(10, 40), (8, 50), (6, 60)]);

      expect(next(_barbell, [sets, sets]), 52.5);
    });

    test('is not for coming back after a long pause', () {
      final before = session(_barbell, [(8, 40), (8, 40)], daysAgo: 30);

      expect(next(_barbell, [before, before]), isNull);
    });

    test('is the next one that a gym usually has', () {
      expect(after(_dumbbell, 6), 7);
      expect(after(_dumbbell, 10), 12.5);
      expect(after(_dumbbell, 12), 14);
      expect(after(_machine, 15), 17.5);
      expect(after(_machine, 40), 45);
    });

    test('is less help on an assisted machine', () {
      expect(after(_assisted, 30), 25);
      expect(after(_assisted, 2), 0);
      expect(after(_assisted, 0), isNull);
    });

    test('is not offered without weight or over the limit', () {
      expect(after('Bodyweight_Squat', 0), isNull);
      expect(after(_barbell, WorkoutSet.maxWeightKg), isNull);
    });
  });

  group('the steps of the buttons', () {
    test('start with a usual weight', () {
      expect(moreWeight(null, Equipment.barbell), 20);
      expect(moreWeight(null, Equipment.dumbbell), 5);
      expect(moreWeight(null, Equipment.machine), 10);
    });

    test('come back to the same weight', () {
      for (final (kg, equipment) in [
        (40.0, Equipment.barbell),
        (6.0, Equipment.dumbbell),
        (10.0, Equipment.dumbbell),
        (12.0, Equipment.dumbbell),
        (15.0, Equipment.cable),
        (20.0, Equipment.machine),
      ]) {
        final more = moreWeight(kg, equipment);
        expect(more, greaterThan(kg));
        expect(lessWeight(more, equipment), kg, reason: '$kg $equipment');
      }
    });

    test('stay between nothing and the limit', () {
      expect(lessWeight(1, Equipment.barbell), 0);
      expect(
        moreWeight(WorkoutSet.maxWeightKg, Equipment.barbell),
        WorkoutSet.maxWeightKg,
      );
    });
  });

  test('changing the weight keeps the difference between sets', () {
    const item = WorkoutItem(
      exerciseId: _barbell,
      targetSets: 2,
      targetReps: 8,
    );
    List<double> weights(double kg, {List<WorkoutSet>? suggested}) => [
      for (final set in setsWithWeight(kg, item, suggested: suggested))
        set.weightKg,
    ];
    final different = session(_barbell, [(8, 40), (8, 50)]).sets;

    expect(weights(30), [30, 30]);
    expect(weights(55, suggested: different), [45, 55]);
    expect(weights(5, suggested: different), [0, 5]);
  });

  test('the chosen weights are only for their workout', () {
    final folder = Directory.systemTemp.createTempSync('gymora');
    addTearDown(() => folder.deleteSync(recursive: true));
    expect(ChosenWeightsStore(folder).read().of('1'), isEmpty);

    ChosenWeightsStore(folder)
        .write(const ChosenWeights(workoutId: '1', weights: {_barbell: 42.5}));
    final saved = ChosenWeightsStore(folder).read();
    expect(saved.of('1'), {_barbell: 42.5});
    expect(saved.of('2'), isEmpty);

    File('${folder.path}/chosen_weights.json').writeAsStringSync('{');
    expect(ChosenWeightsStore(folder).read().of('1'), isEmpty);
  });
}
