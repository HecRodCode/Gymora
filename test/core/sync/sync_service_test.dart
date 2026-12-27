import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/core/sync/sync_service.dart';
import 'package:gymora/features/calendar/data/plan_repository.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/workouts/data/workout_repository.dart';
import 'package:gymora/features/workouts/domain/workout.dart';

import '../../support/fake_remote_tables.dart';
import '../../support/test_database.dart';

class _Phone {
  _Phone(FakeRemoteTables remote) : database = createTestDatabase() {
    addTearDown(database.close);
    sync = SyncService(database, remote);
    routines = RoutineRepository(database);
    workouts = WorkoutRepository(database);
    plan = PlanRepository(database, userId: 'user-1');
  }

  final AppDatabase database;
  late final SyncService sync;
  late final RoutineRepository routines;
  late final WorkoutRepository workouts;
  late final PlanRepository plan;

  Future<List<Routine>> saved() => routines.watchAll().first;
}

void main() {
  late FakeRemoteTables remote;
  late _Phone phone;
  late _Phone otherPhone;

  setUp(() {
    remote = FakeRemoteTables();
    phone = _Phone(remote);
    otherPhone = _Phone(remote);
  });

  final routine = Routine(
    name: 'Espalda',
    exercises: [
      RoutineExercise(exerciseId: 'Face_Pull', sets: 3, reps: 15),
      RoutineExercise(exerciseId: 'Barbell_Curl', sets: 3, reps: 10),
    ],
  );
  Routine renamed(String name) =>
      Routine(id: routine.id, name: name, exercises: routine.exercises);

  test('uploads changes once and never the local mark', () async {
    await phone.routines.save([routine]);
    expect(await phone.sync.hasPendingChanges(), isTrue);

    await phone.sync.run();
    await phone.sync.run();

    expect(remote.uploads, 2, reason: 'one per table');
    expect(remote.rows('routines')[routine.id], {
      'id': routine.id,
      'name': 'Espalda',
      'position': 0,
      'deleted_at': null,
      'updated_at': isNotNull,
    });
    expect(await phone.sync.hasPendingChanges(), isFalse);
  });

  test('brings routines, changes and deletions to another phone', () async {
    await phone.routines.save([routine]);
    await phone.sync.run();
    await otherPhone.sync.run();
    expect(await otherPhone.saved(), [routine]);

    await otherPhone.routines.save([renamed('Espalda y bíceps')]);
    await otherPhone.sync.run();
    await phone.sync.run();
    expect((await phone.saved()).single.name, 'Espalda y bíceps');

    await phone.routines.delete(routine.id);
    await phone.sync.run();
    await otherPhone.sync.run();
    expect(await otherPhone.saved(), isEmpty);
  });

  test('brings workouts to another phone', () async {
    const set = WorkoutSet(
      exerciseId: 'Face_Pull',
      number: 1,
      reps: 15,
      weightKg: 12.5,
    );
    final id = await phone.workouts.start(routineId: routine.id);
    await phone.workouts.saveSets(id, set.exerciseId, [set]);
    await phone.workouts.finish((await phone.workouts.watch(id).first)!);
    await phone.sync.run();
    await otherPhone.sync.run();

    final here = (await phone.workouts.watch(id).first)!;
    final there = (await otherPhone.workouts.watch(id).first)!;
    expect(there.sets, [set]);
    expect(there.day, here.day);
    expect(there.startedAt, here.startedAt);
    expect(there.finishedAt, here.finishedAt);
  });

  test('a day planned on two phones has a single row', () async {
    final day = DateTime(2026, 12, 28);
    final other = Routine(name: 'Pierna');
    await phone.routines.save([routine, other]);
    await phone.sync.run();
    await otherPhone.sync.run();

    await phone.plan.save({day: routine.id});
    await otherPhone.plan.save({day: other.id});
    await phone.sync.run();
    await otherPhone.sync.run();
    await phone.sync.run();

    expect(remote.rows('planned_workouts'), hasLength(1));
    for (final plan in [phone.plan, otherPhone.plan]) {
      expect(await plan.watchBetween(day, day).first, {day: other.id});
    }
  });

  test('keeps changes made offline until there is a connection', () async {
    remote.isOffline = true;
    await phone.routines.save([routine]);
    await expectLater(phone.sync.run(), throwsException);
    expect(await phone.saved(), [routine]);
    expect(await phone.sync.hasPendingChanges(), isTrue);

    remote.isOffline = false;
    await phone.sync.run();
    await otherPhone.sync.run();
    expect(await otherPhone.saved(), [routine]);
  });

  test('does not lose a change made during the upload', () async {
    await phone.routines.save([routine]);
    remote.duringUpload = () async {
      remote.duringUpload = null;
      await phone.routines.save([renamed('Nuevo')]);
    };
    await phone.sync.run();

    expect((await phone.saved()).single.name, 'Nuevo');
    expect(remote.rows('routines')[routine.id]!['name'], 'Nuevo');
  });

  test('downloads more than one page', () async {
    await phone.routines.save([
      for (var i = 0; i < 1100; i++) Routine(name: 'Rutina $i'),
    ]);
    await phone.sync.run();
    await otherPhone.sync.run();

    expect(await otherPhone.saved(), hasLength(1100));
  });
}
