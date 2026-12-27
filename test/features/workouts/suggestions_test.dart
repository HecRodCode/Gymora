import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/workouts/domain/suggestions.dart';
import 'package:gymora/features/workouts/domain/workout.dart';
import 'package:gymora/features/workouts/domain/workout_item.dart';

WorkoutSet _set(int number, double weightKg, {String exercise = 'a'}) =>
    WorkoutSet(
      exerciseId: exercise,
      number: number,
      reps: 8,
      weightKg: weightKg,
    );

Workout _workout({String? routineId, List<WorkoutSet> sets = const []}) =>
    Workout(
      id: 'w',
      routineId: routineId,
      day: DateTime(2026),
      startedAt: DateTime(2026),
      finishedAt: null,
      sets: sets,
    );

void main() {
  group('next routine', () {
    final routines = [
      for (final id in ['1', '2', '3']) Routine(id: id, name: id),
    ];
    Workout done(String? id) => _workout(routineId: id, sets: [_set(1, 10)]);

    test('follows the last one and starts over at the end', () {
      expect(nextRoutine(routines, [])?.id, '1');
      expect(nextRoutine(routines, [done('1'), done('3')])?.id, '2');
      expect(nextRoutine(routines, [done('3')])?.id, '1');
      expect(nextRoutine(const [], []), isNull);
    });

    test('ignores empty workouts and deleted routines', () {
      final latest = [_workout(routineId: '3'), done('gone'), done('1')];
      expect(nextRoutine(routines, latest)?.id, '2');
    });
  });

  group('suggested sets', () {
    const item = WorkoutItem(exerciseId: 'a', targetSets: 3, targetReps: 10);
    List<double>? weights(
      List<double> lastTime, {
      bool usesBodyWeight = false,
    }) {
      final sets = suggestedSets(
        item,
        lastTime: [
          for (final (i, weight) in lastTime.indexed) _set(i + 1, weight),
        ],
        usesBodyWeight: usesBodyWeight,
      );
      expect(sets?.map((s) => (s.number, s.reps)) ?? const [], [
        if (sets != null)
          for (var number = 1; number <= 3; number++) (number, 10),
      ]);
      return sets?.map((set) => set.weightKg).toList();
    }

    test('repeat the last weights with the goal of the routine', () {
      expect(weights([40, 45, 50, 55]), [40, 45, 50]);
      expect(weights([40, 45]), [40, 45, 45]);
    });

    test('are unknown the first time, unless only the body is used', () {
      expect(weights([]), isNull);
      expect(weights([], usesBodyWeight: true), [0, 0, 0]);
      expect(weights([5], usesBodyWeight: true), [5, 5, 5]);
    });
  });

  test('a workout joins its routine and what was added', () {
    final routine = Routine(
      name: 'r',
      exercises: [
        RoutineExercise(exerciseId: 'a', sets: 3, reps: 8),
        RoutineExercise(exerciseId: 'b', sets: 2, reps: 10),
        RoutineExercise(exerciseId: 'a', sets: 1, reps: 12),
      ],
    );
    final workout = _workout(
      sets: [
        _set(1, 40),
        for (var i = 1; i < 4; i++) _set(i, 5, exercise: 'c'),
      ],
    );
    final items = workoutItems(routine: routine, workout: workout);

    expect(
      [for (final i in items) (i.exerciseId, i.targetSets, i.targetReps)],
      [('a', 4, 8), ('b', 2, 10), ('c', 3, 8)],
    );
    expect(workoutProgress(items, workout), (done: 2, total: 3));
    expect(items.last.isDoneIn(workout), isTrue);
    expect(items[1].isDoneIn(workout), isFalse);
  });
}
