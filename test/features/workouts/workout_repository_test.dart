import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/features/workouts/data/workout_repository.dart';
import 'package:gymora/features/workouts/domain/workout.dart';

import '../../support/test_database.dart';

WorkoutSet squat(int number, double weightKg, {int reps = 8}) => WorkoutSet(
  exerciseId: 'Barbell_Squat',
  number: number,
  reps: reps,
  weightKg: weightKg,
);

const curl = WorkoutSet(
  exerciseId: 'Barbell_Curl',
  number: 1,
  reps: 10,
  weightKg: 20,
);

void main() {
  late AppDatabase database;
  late WorkoutRepository repository;
  late DateTime now;

  setUp(() {
    database = createTestDatabase();
    now = DateTime(2026, 12, 28, 18);
    repository = WorkoutRepository(database, now: () => now);
  });
  tearDown(() => database.close());

  Future<Workout?> saved(String id) => repository.watch(id).first;

  test('records a workout from start to finish', () async {
    final id = await repository.start(routineId: 'r1');
    await repository.saveSets(id, 'Barbell_Squat', [
      squat(1, 40),
      squat(2, 42.5),
    ]);
    expect((await saved(id))!.isActive(now), isTrue);

    now = now.add(const Duration(minutes: 50));
    await repository.finish((await saved(id))!);

    final workout = (await saved(id))!;
    expect(workout.routineId, 'r1');
    expect(workout.day, DateTime(2026, 12, 28));
    expect(workout.duration, const Duration(minutes: 50));
    expect(workout.isActive(now), isFalse);
    expect(workout.sets, [squat(1, 40), squat(2, 42.5)]);
  });

  test('replaces the sets and keeps a row for each number', () async {
    final id = await repository.start(routineId: null);
    Future<void> save(List<WorkoutSet> sets) =>
        repository.saveSets(id, 'Barbell_Squat', sets);
    await repository.saveSets(id, 'Barbell_Curl', [curl]);
    await save([squat(1, 40), squat(2, 40), squat(3, 40)]);
    await save([squat(1, 45), squat(2, 45)]);
    expect((await saved(id))!.setsOf('Barbell_Squat'), [
      squat(1, 45),
      squat(2, 45),
    ]);

    await save([]);
    expect((await saved(id))!.sets, [curl]);

    await save([squat(1, 50), squat(2, 50), squat(3, 50)]);
    expect((await saved(id))!.setsOf('Barbell_Squat'), hasLength(3));
    expect(await database.select(database.workoutSets).get(), hasLength(4));
  });

  test('records a day that was forgotten', () async {
    final day = DateTime(2026, 12, 21);
    final id = await repository.start(routineId: 'r1', day: day);
    await repository.saveSets(id, 'Barbell_Squat', [squat(1, 40)]);
    await repository.finish((await saved(id))!);

    final workout = (await saved(id))!;
    expect(workout.day, day);
    expect(workout.isActive(now), isFalse);
    expect(workout.duration, Duration.zero);
  });

  test('finds the workouts of a month', () async {
    for (final day in [
      DateTime(2026, 11, 30),
      DateTime(2026, 12),
      DateTime(2026, 12, 31),
      DateTime(2027),
    ]) {
      await repository.start(routineId: null, day: day);
    }
    final december = await repository
        .watchBetween(DateTime(2026, 12), DateTime(2026, 12, 31))
        .first;
    expect(december.map((workout) => workout.day.day), [31, 1]);
  });

  test('a late workout stays on the day it started', () async {
    now = DateTime(2026, 12, 28, 23, 30);
    final id = await repository.start(routineId: null);
    now = DateTime(2026, 12, 29, 0, 30);

    final workout = (await saved(id))!;
    expect(workout.isOn(DateTime(2026, 12, 28)), isTrue);
    expect(workout.isActive(now), isTrue);
    expect(workout.isActive(DateTime(2026, 12, 29, 18)), isFalse);
  });

  test('deletes a workout with its sets', () async {
    final id = await repository.start(routineId: null);
    await repository.saveSets(id, 'Barbell_Squat', [squat(1, 40)]);
    await repository.delete(id);

    expect(await saved(id), isNull);
    expect(await repository.watchLatest().first, isEmpty);
    final row = await database.select(database.workoutSets).getSingle();
    expect(row.deletedAt, isNotNull);
  });

  test('finds what was lifted the last times', () async {
    Future<String> workout(int day, List<WorkoutSet> sets) async {
      now = DateTime(2026, 12, day, 18);
      final id = await repository.start(routineId: null);
      for (final exercise in {for (final set in sets) set.exerciseId}) {
        await repository.saveSets(id, exercise, [
          for (final set in sets)
            if (set.exerciseId == exercise) set,
        ]);
      }
      return id;
    }

    await workout(1, [squat(1, 30), squat(2, 30), curl]);
    await workout(5, [squat(1, 40), squat(2, 45)]);
    final deleted = await workout(8, [squat(1, 90)]);
    await repository.delete(deleted);
    final current = await workout(12, [squat(1, 50)]);
    await workout(15, [squat(1, 60)]);

    final lastTimes = await repository.watchLastTimes(current, count: 2).first;
    expect(lastTimes.keys, unorderedEquals(['Barbell_Squat', 'Barbell_Curl']));
    final squats = lastTimes['Barbell_Squat']!;
    expect(squats.map((s) => s.day.day), [5, 1]);
    expect(squats.first.sets, [squat(1, 40), squat(2, 45)]);
    expect(squats.last.sets, [squat(1, 30), squat(2, 30)]);
    // The day it was not done does not count.
    expect(lastTimes['Barbell_Curl']!.single.day.day, 1);

    final onlyLast = await repository.watchLastTimes(current, count: 1).first;
    expect(onlyLast['Barbell_Squat'], hasLength(1));
  });
}
