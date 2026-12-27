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
    await repository.saveSet(id, squat(2, 42.5));
    await repository.saveSet(id, squat(1, 40));
    expect((await saved(id))!.isActive(now), isTrue);

    now = now.add(const Duration(minutes: 50));
    await repository.finish(id);

    final workout = (await saved(id))!;
    expect(workout.routineId, 'r1');
    expect(workout.day, DateTime(2026, 12, 28));
    expect(workout.duration, const Duration(minutes: 50));
    expect(workout.isActive(now), isFalse);
    expect(workout.sets, [squat(1, 40), squat(2, 42.5)]);
  });

  test('keeps a single row for each set number', () async {
    final id = await repository.start(routineId: null);
    await repository.saveSet(id, squat(1, 40));
    await repository.removeSet(id, squat(1, 40));
    expect((await saved(id))!.sets, isEmpty);

    await repository.saveSet(id, squat(1, 45));
    expect((await saved(id))!.sets, [squat(1, 45)]);
    expect(await database.select(database.workoutSets).get(), hasLength(1));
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
    await repository.saveSet(id, squat(1, 40));
    await repository.delete(id);

    expect(await saved(id), isNull);
    expect(await repository.watchLatest().first, isEmpty);
    final row = await database.select(database.workoutSets).getSingle();
    expect(row.deletedAt, isNotNull);
  });

  test('finds what was lifted the last time', () async {
    Future<String> workout(int day, List<WorkoutSet> sets) async {
      now = DateTime(2026, 12, day, 18);
      final id = await repository.start(routineId: null);
      for (final set in sets) {
        await repository.saveSet(id, set);
      }
      return id;
    }

    const curl = WorkoutSet(
      exerciseId: 'Barbell_Curl',
      number: 1,
      reps: 10,
      weightKg: 20,
    );
    await workout(1, [squat(1, 30), squat(2, 30), curl]);
    await workout(5, [squat(1, 40), squat(2, 45)]);
    final deleted = await workout(8, [squat(1, 90)]);
    await repository.delete(deleted);
    final current = await workout(12, [squat(1, 50)]);
    await workout(15, [squat(1, 60)]);

    expect(await repository.watchLastTime(current).first, {
      'Barbell_Squat': [squat(1, 40), squat(2, 45)],
      'Barbell_Curl': [curl],
    });
  });
}
