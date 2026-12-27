import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/routines/domain/routine.dart';

import '../../support/test_database.dart';

void main() {
  late AppDatabase database;
  late RoutineRepository repository;

  setUp(() {
    database = createTestDatabase();
    repository = RoutineRepository(database);
  });
  tearDown(() => database.close());

  final squat = RoutineExercise(exerciseId: 'Barbell_Squat', sets: 4, reps: 8);
  final plank = RoutineExercise(exerciseId: 'Plank', sets: 3, reps: 30);
  final legs = Routine(name: 'Pierna', exercises: [squat, plank]);

  Future<List<Routine>> saved() => repository.watchAll().first;

  Future<void> markAsUploaded() async {
    await database.customStatement('UPDATE routines SET changed_at = NULL');
    await database.customStatement(
      'UPDATE routine_exercises SET changed_at = NULL',
    );
  }

  test('keeps routines in the order they were created', () async {
    await repository.save([Routine(name: 'B'), Routine(name: 'A')]);
    await repository.save([legs]);

    expect((await saved()).map((r) => r.name), ['B', 'A', 'Pierna']);
    expect((await saved()).last, legs);
  });

  test('replaces, reorders and removes exercises', () async {
    await repository.save([legs]);
    final edited = Routine(
      id: legs.id,
      name: 'Pierna y abdomen',
      exercises: [plank.copyWith(sets: 2), squat],
    );
    await repository.save([edited]);
    expect(await saved(), [edited]);

    final shorter = Routine(id: legs.id, name: edited.name, exercises: [squat]);
    await repository.save([shorter]);
    expect(await saved(), [shorter]);
  });

  test('only marks what changed for the next upload', () async {
    await repository.save([legs]);
    await markAsUploaded();

    await repository.save([legs]);
    expect(
      await database.select(database.routineExercises).get(),
      everyElement(
        isA<RoutineExerciseRow>().having((r) => r.changedAt, 'mark', isNull),
      ),
    );

    await repository.save([
      Routine(
        id: legs.id,
        name: legs.name,
        exercises: [squat.copyWith(reps: 10), plank],
      ),
    ]);
    final rows = await database.select(database.routineExercises).get();
    expect(rows.where((r) => r.changedAt != null).map((r) => r.id), [squat.id]);
    expect(
      (await database.select(database.routines).getSingle()).changedAt,
      isNull,
    );
  });

  test('deletes a routine but keeps its rows to tell the server', () async {
    await repository.save([legs]);
    await repository.delete(legs.id);

    expect(await saved(), isEmpty);
    final row = await database.select(database.routines).getSingle();
    expect(row.deletedAt, isNotNull);
    expect(row.changedAt, isNotNull);
  });

  test('fits the name in what the server accepts', () {
    expect(Routine(name: '  Pecho  ').name, 'Pecho');
    expect(Routine(name: '👨‍👩‍👧‍👦' * 20).name.runes, hasLength(60));
  });
}
