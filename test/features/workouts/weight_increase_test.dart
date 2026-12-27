import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/workouts/data/heavier_exercises_store.dart';
import 'package:gymora/features/workouts/domain/weight_increase.dart';
import 'package:gymora/features/workouts/domain/workout.dart';
import 'package:gymora/features/workouts/domain/workout_item.dart';
import 'package:gymora/features/workouts/presentation/workout_text.dart';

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

  /// The weights to try for a goal of 2 sets of 8.
  List<double>? heavier(String id, List<ExerciseSession> lastTimes) =>
      heavierSets(
        WorkoutItem(exerciseId: id, targetSets: 2, targetReps: 8),
        exercise: testCatalog.familyOf(id)!.methodFor(id).exercise,
        lastTimes: lastTimes,
        day: today,
      )?.map((set) => set.weightKg).toList();

  /// The next weight after doing everything twice with this one.
  double? after(String id, double kg) => heavier(id, [
    session(id, [(8, kg), (8, kg)]),
    session(id, [(8, kg), (8, kg)], daysAgo: 7),
  ])?.first;

  group('more weight', () {
    final done = session(_barbell, [(8, 40), (8, 40)]);

    test('comes after reaching the goal twice in a row', () {
      expect(heavier(_barbell, [done, done]), [42.5, 42.5]);
      expect(heavier(_barbell, [done]), isNull);
    });

    test('waits when some repetitions or sets were missing', () {
      final missing = [
        session(_barbell, [(8, 40), (7, 40)]),
        session(_barbell, [(8, 40)]),
      ];
      for (final other in missing) {
        expect(heavier(_barbell, [other, done]), isNull);
        expect(heavier(_barbell, [done, other]), isNull);
      }
    });

    test('waits for the new weight to be done twice too', () {
      final next = session(_barbell, [(8, 42.5), (8, 42.5)]);

      expect(heavier(_barbell, [next, done]), isNull);
      expect(heavier(_barbell, [next, next]), [45, 45]);
    });

    test('goes up in every set when they are different', () {
      final sets = session(_barbell, [(10, 40), (8, 50), (6, 60)]);

      expect(heavier(_barbell, [sets, sets]), [42.5, 52.5]);
    });

    test('is not for coming back after a long pause', () {
      final before = session(_barbell, [(8, 40), (8, 40)], daysAgo: 30);

      expect(heavier(_barbell, [before, before]), isNull);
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

  test('says what to do', () {
    String text(double kg, {bool isAssisted = false}) =>
        heavierText(session(_barbell, [(8, kg)]).sets, isAssisted: isAssisted);

    expect(text(42.5), 'Subir a 42,5 kg');
    expect(text(25, isAssisted: true), 'Bajar la ayuda a 25 kg');
    expect(text(0, isAssisted: true), 'Hacerlo sin ayuda');
  });

  test('what was chosen is only for its workout', () {
    final folder = Directory.systemTemp.createTempSync('gymora');
    addTearDown(() => folder.deleteSync(recursive: true));
    expect(HeavierExercisesStore(folder).read().of('1'), isEmpty);

    HeavierExercisesStore(folder)
        .write(const HeavierExercises(workoutId: '1', exerciseIds: {_barbell}));
    final saved = HeavierExercisesStore(folder).read();
    expect(saved.of('1'), {_barbell});
    expect(saved.of('2'), isEmpty);

    File('${folder.path}/heavier_exercises.json').writeAsStringSync('{');
    expect(HeavierExercisesStore(folder).read().of('1'), isEmpty);
  });
}
