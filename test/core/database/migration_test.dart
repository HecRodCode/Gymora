import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/features/calendar/data/plan_repository.dart';
import 'package:gymora/features/progress/data/body_weight_repository.dart';
import 'package:gymora/features/progress/domain/body_weight.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/workouts/data/workout_repository.dart';

void main() {
  test('keeps the routines of a phone with the first version', () async {
    final database = AppDatabase(
      NativeDatabase.memory(
        setup: (phone) => phone.execute('''
        CREATE TABLE routines (id TEXT NOT NULL, deleted_at TEXT NULL,
          changed_at INTEGER NULL, name TEXT NOT NULL,
          position INTEGER NOT NULL, PRIMARY KEY (id));
        CREATE TABLE routine_exercises (id TEXT NOT NULL, deleted_at TEXT NULL,
          changed_at INTEGER NULL, routine_id TEXT NOT NULL,
          exercise_id TEXT NOT NULL, position INTEGER NOT NULL,
          target_sets INTEGER NOT NULL, target_reps INTEGER NOT NULL,
          PRIMARY KEY (id));
        CREATE TABLE sync_cursors (table_name TEXT NOT NULL,
          updated_at TEXT NOT NULL, PRIMARY KEY (table_name));
        INSERT INTO routines VALUES ('r1', NULL, NULL, 'Pecho', 0);
        INSERT INTO routine_exercises
          VALUES ('e1', NULL, NULL, 'r1', 'Butterfly', 0, 3, 12);
        PRAGMA user_version = 1;
      '''),
      ),
    );
    addTearDown(database.close);

    final routine = (await RoutineRepository(database).watchAll().first).single;
    expect(routine.name, 'Pecho');
    expect(routine.exercises.single.exerciseId, 'Butterfly');

    final workouts = WorkoutRepository(database);
    await workouts.start(routineId: routine.id);
    expect(await workouts.watchLatest().first, hasLength(1));
    final day = DateTime(2026, 12, 28);
    final plan = PlanRepository(database, userId: 'user-1');
    await plan.save({day: routine.id});
    expect(await plan.watchBetween(day, day).first, {day: routine.id});
    final weights = BodyWeightRepository(database, userId: 'user-1');
    await weights.save(BodyWeight(day: day, kg: 72.4));
    expect((await weights.watchAll().first).single.kg, 72.4);
  });

  // Each version only added tables, so taking away the new ones goes back to it.
  for (final (version, newer) in [
    (2, ['planned_workouts', 'body_weights', 'progress_photos', 'settings']),
    (3, ['body_weights', 'progress_photos', 'settings']),
    (4, ['progress_photos', 'settings']),
    (5, ['settings']),
  ]) {
    test('keeps the workouts of a phone with version $version', () async {
      final file = File(
        '${Directory.systemTemp.createTempSync('gymora').path}/data.sqlite',
      );
      addTearDown(() => file.parent.deleteSync(recursive: true));
      final before = AppDatabase(NativeDatabase(file));
      final id = await WorkoutRepository(before).start(routineId: null);
      for (final table in newer) {
        await before.customStatement('DROP TABLE $table');
      }
      await before.customStatement('PRAGMA user_version = $version');
      await before.close();

      final after = AppDatabase(NativeDatabase(file));
      addTearDown(after.close);
      expect(
        (await WorkoutRepository(after).watchLatest().first).single.id,
        id,
      );
      expect(await after.select(after.plannedWorkouts).get(), isEmpty);
      expect(await after.select(after.bodyWeights).get(), isEmpty);
      expect(await after.select(after.progressPhotos).get(), isEmpty);
      expect(await after.select(after.settings).get(), isEmpty);
    });
  }
}
