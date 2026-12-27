import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/core/files/photo_files.dart';
import 'package:gymora/core/sync/photo_sync.dart';
import 'package:gymora/core/sync/sync_service.dart';
import 'package:gymora/features/calendar/data/plan_repository.dart';
import 'package:gymora/features/photos/data/photo_repository.dart';
import 'package:gymora/features/photos/domain/progress_photo.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/workouts/data/workout_repository.dart';
import 'package:gymora/features/workouts/domain/workout.dart';

import '../../support/fake_remote_files.dart';
import '../../support/fake_remote_tables.dart';
import '../../support/test_database.dart';

class _Phone {
  _Phone(FakeRemoteTables remote, FakeRemoteFiles remoteFiles)
    : database = createTestDatabase() {
    addTearDown(database.close);
    final storage = Directory.systemTemp.createTempSync('gymora');
    addTearDown(() => storage.deleteSync(recursive: true));
    files = PhotoFiles(storage, userId: 'user-1');
    sync = SyncService(database, remote, PhotoSync(files, remoteFiles));
    photos = PhotoRepository(database, files);
    camera = File('${storage.path}/camera.jpg')..writeAsStringSync('picture');
    routines = RoutineRepository(database);
    workouts = WorkoutRepository(database);
    plan = PlanRepository(database, userId: 'user-1');
  }

  final AppDatabase database;
  late final PhotoFiles files;
  late final PhotoRepository photos;

  /// Where the camera leaves its pictures.
  late final File camera;
  late final SyncService sync;
  late final RoutineRepository routines;
  late final WorkoutRepository workouts;
  late final PlanRepository plan;

  Future<List<Routine>> saved() => routines.watchAll().first;

  Future<void> photograph() => photos.save([
    for (final pose in PhotoPose.values)
      TakenPhoto(pose: pose, takenAt: DateTime(2026, 12, 27, 7), file: camera),
  ]);

  /// What each saved photo contains, null when it is not on the phone.
  Future<List<String?>> pictures() async => [
    for (final photo in await photos.watchAll().first)
      if (photos.fileOf(photo) case final file)
        file.existsSync() ? file.readAsStringSync() : null,
  ];
}

void main() {
  late FakeRemoteTables remote;
  late FakeRemoteFiles remoteFiles;
  late _Phone phone;
  late _Phone otherPhone;

  setUp(() {
    remote = FakeRemoteTables();
    remoteFiles = FakeRemoteFiles();
    phone = _Phone(remote, remoteFiles);
    otherPhone = _Phone(remote, remoteFiles);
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

  test('takes the pictures to another phone and deletes them there', () async {
    await phone.photograph();
    await phone.sync.run();
    expect(remoteFiles.files.keys, everyElement(startsWith('user-1/')));
    await otherPhone.sync.run();
    expect(await otherPhone.pictures(), ['picture', 'picture', 'picture']);

    final deleted = (await otherPhone.photos.watchAll().first).first;
    await otherPhone.photos.delete(deleted);
    await otherPhone.sync.run();
    expect(remoteFiles.files, hasLength(2));
    await phone.sync.run();
    expect(await phone.pictures(), ['picture', 'picture']);
    expect(phone.photos.fileOf(deleted).existsSync(), isFalse);
  });

  test(
    'sends each picture once, and the rest of the data without them',
    () async {
      await phone.photograph();
      await phone.routines.save([routine]);
      remoteFiles.isOffline = true;
      await expectLater(phone.sync.run(), throwsException);
      expect(remote.rows('routines'), isNotEmpty);
      expect(remote.rows('progress_photos'), isEmpty);
      expect(await phone.sync.hasPendingChanges(), isTrue);

      remoteFiles.isOffline = false;
      await phone.sync.run();
      await phone.sync.run();
      expect(remoteFiles.uploads, 3);
      expect(remote.rows('progress_photos'), hasLength(3));
      expect(await phone.sync.hasPendingChanges(), isFalse);
    },
  );

  test('shows a photo only when its picture has arrived', () async {
    await phone.photograph();
    await phone.sync.run();
    remoteFiles.isOffline = true;
    await expectLater(otherPhone.sync.run(), throwsException);
    expect(await otherPhone.pictures(), isEmpty);

    remoteFiles.isOffline = false;
    await otherPhone.sync.run();
    expect(await otherPhone.pictures(), hasLength(3));
  });

  test('a lost picture does not stop the others', () async {
    await phone.photograph();
    await phone.sync.run();
    remoteFiles.files.remove(remoteFiles.files.keys.first);
    await otherPhone.sync.run();
    expect(
      await otherPhone.pictures(),
      unorderedEquals([null, 'picture', 'picture']),
    );
  });
}
