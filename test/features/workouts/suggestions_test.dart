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

  group('weight', () {
    double? suggest(int number, List<double> today, List<double> lastTime) {
      List<WorkoutSet> sets(List<double> weights) => [
        for (final (i, weight) in weights.indexed) _set(i + 1, weight),
      ];
      return suggestedWeight(
        number: number,
        today: sets(today),
        lastTime: sets(lastTime),
      );
    }

    test('repeats the last time, set by set', () {
      expect(suggest(1, [], [40, 45, 50]), 40);
      expect(suggest(2, [40], [40, 45, 50]), 45);
      expect(suggest(4, [40, 45, 50], [40, 45, 50]), 50);
    });

    test('follows today once it changes', () {
      expect(suggest(2, [42.5], [40, 40, 40]), 42.5);
      expect(suggest(3, [40, 40, 40], []), 40);
    });

    test('is unknown the first time', () => expect(suggest(1, [], []), isNull));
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
    expect(workoutProgress(items, workout), (done: 4, total: 9));
    expect(items.last.isDoneIn(workout), isTrue);
    expect(items.first.isDoneIn(workout), isFalse);
  });
}
