import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/features/exercises/presentation/exercise_screen.dart';
import 'package:gymora/features/exercises/presentation/exercise_tile.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/workouts/data/workout_repository.dart';
import 'package:gymora/features/workouts/domain/workout.dart';
import 'package:gymora/features/workouts/presentation/workout_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/pump_app.dart';
import '../../support/test_database.dart';

final _legs = Routine(
  name: 'Pierna',
  exercises: [
    RoutineExercise(exerciseId: 'Barbell_Squat', sets: 2, reps: 8),
    RoutineExercise(exerciseId: 'Plank', sets: 1, reps: 30),
  ],
);
final _back = Routine(
  name: 'Espalda',
  exercises: [RoutineExercise(exerciseId: 'Face_Pull', sets: 3, reps: 15)],
);

WorkoutSet _squat(int number, double weightKg, {int reps = 8}) => WorkoutSet(
  exerciseId: 'Barbell_Squat',
  number: number,
  reps: reps,
  weightKg: weightKg,
);

void main() {
  late AppDatabase database;

  setUp(() => database = createTestDatabase());
  tearDown(() => database.close());

  // The database finishes some of its work outside the simulated clock.
  Future<void> prepare(
    WidgetTester tester, {
    List<(int daysAgo, Routine, List<WorkoutSet>)> done = const [],
  }) => tester.runAsync(() async {
    await RoutineRepository(database).save([_legs, _back]);
    for (final (daysAgo, routine, sets) in done) {
      final day = DateTime.now().subtract(Duration(days: daysAgo));
      final repository = WorkoutRepository(database, now: () => day);
      final id = await repository.start(routineId: routine.id);
      for (final set in sets) {
        await repository.saveSet(id, set);
      }
      await repository.finish(id);
    }
  });

  Future<List<Workout>> saved(WidgetTester tester) async => (await tester
      .runAsync(() => WorkoutRepository(database).watchLatest().first))!;

  Future<void> open(WidgetTester tester) => pumpApp(
    tester,
    FakeAuthRepository(currentUser: testUser),
    database: database,
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('records the first workout', (tester) async {
    await prepare(tester);
    await open(tester);
    expect(find.text('Te toca'), findsOneWidget);
    await tap(tester, find.text('Empezar').first);
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(find.text('Meta: 2 series de 8'), findsOneWidget);

    // There is no weight to repeat yet, so it asks for it.
    await tap(tester, find.byTooltip('Marcar serie 1'));
    await tap(tester, find.text('Guardar serie'));
    expect(find.text('Anota el peso.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '42,5');
    await tap(tester, find.text('Guardar serie'));
    expect(find.byTooltip('Quitar serie 1'), findsOneWidget);

    // From then on, one tap is enough.
    expect(find.text('42,5 kg × 8'), findsNWidgets(2));
    await tap(tester, find.byTooltip('Marcar serie 2'));

    // The next exercise opens by itself and needs no weight.
    expect(find.text('Meta: 1 serie de 30 segundos'), findsOneWidget);
    await tap(tester, find.byTooltip('Marcar serie 1'));
    await tap(tester, find.text('Terminar entrenamiento'));

    expect(find.text('Entrenamiento de hoy, listo'), findsOneWidget);
    expect(find.text('La próxima vez'), findsOneWidget);
    final workout = (await saved(tester)).single;
    expect(workout.finishedAt, isNotNull);
    expect(workout.sets, hasLength(3));
    expect(workout.setsOf('Barbell_Squat'), [_squat(1, 42.5), _squat(2, 42.5)]);
    expect(workout.setsOf('Plank').single.weightKg, 0);
  });

  testWidgets('suggests what comes next and the last weights', (tester) async {
    await prepare(
      tester,
      done: [
        (5, _legs, [_squat(1, 40), _squat(2, 45, reps: 6)]),
        (
          2,
          _back,
          [
            const WorkoutSet(
              exerciseId: 'Face_Pull',
              number: 1,
              reps: 15,
              weightKg: 10,
            ),
          ],
        ),
      ],
    );
    await open(tester);
    await tap(tester, find.text('Empezar').first);

    expect(find.text('Última vez: 40 kg × 8 · 45 kg × 6'), findsOneWidget);
    expect(find.text('40 kg × 8'), findsOneWidget);
    expect(find.text('45 kg × 8'), findsOneWidget);
  });

  testWidgets('corrects and removes a set', (tester) async {
    await prepare(
      tester,
      done: [
        (3, _legs, [_squat(1, 40)]),
      ],
    );
    await open(tester);
    await tap(tester, find.text('Empezar').at(1));
    await tap(tester, find.byTooltip('Marcar serie 1'));

    await tap(tester, find.text('40 kg × 8').first);
    await tap(tester, find.byTooltip('Peso: más'));
    await tap(tester, find.byTooltip('Repeticiones: menos'));
    await tap(tester, find.text('Guardar serie'));
    expect((await saved(tester)).first.sets, [_squat(1, 42.5, reps: 7)]);

    await tap(tester, find.byTooltip('Quitar serie 1'));
    expect((await saved(tester)).first.sets, isEmpty);
  });

  testWidgets('continues a workout after leaving it', (tester) async {
    await prepare(
      tester,
      done: [
        (3, _legs, [_squat(1, 40)]),
      ],
    );
    await open(tester);
    await tap(tester, find.text('Empezar').at(1));
    await tap(tester, find.byTooltip('Marcar serie 1'));
    await tap(tester, find.byType(BackButton));

    expect(find.text('En curso'), findsOneWidget);
    expect(find.text('1 de 3 series'), findsOneWidget);
    await tap(tester, find.text('Continuar'));
    expect(find.byTooltip('Quitar serie 1'), findsOneWidget);
  });

  testWidgets('asks before finishing with sets left', (tester) async {
    await prepare(
      tester,
      done: [
        (3, _legs, [_squat(1, 40)]),
      ],
    );
    await open(tester);
    await tap(tester, find.text('Empezar').at(1));
    expect(find.text('Terminar entrenamiento'), findsNothing);
    await tap(tester, find.byTooltip('Marcar serie 1'));

    await tap(tester, find.text('Terminar entrenamiento'));
    expect(find.text('Te faltan 2 series.'), findsOneWidget);
    await tap(tester, find.text('Seguir entrenando'));
    expect(find.byType(WorkoutScreen), findsOneWidget);

    await tap(tester, find.text('Terminar entrenamiento'));
    await tap(tester, find.text('Terminar'));
    expect(find.text('Entrenamiento de hoy, listo'), findsOneWidget);
  });

  testWidgets('adds a set and another exercise', (tester) async {
    await prepare(
      tester,
      done: [
        (3, _legs, [_squat(1, 40)]),
      ],
    );
    await open(tester);
    await tap(tester, find.text('Empezar').at(1));
    await tap(tester, find.text('Agregar serie'));
    await tap(tester, find.byTooltip('Marcar serie 3'));
    expect((await saved(tester)).first.sets, [_squat(3, 40)]);

    await tap(tester, find.text('Agregar ejercicio'));
    await tester.enterText(find.byType(TextField), 'goblet');
    await tester.pumpAndSettle();
    await tap(tester, find.byType(ExerciseTile));
    expect(find.text('Goblet'), findsOneWidget);
    expect(find.text('Meta: 3 series de 10'), findsOneWidget);
  });

  testWidgets('opens the guide and comes back', (tester) async {
    await prepare(tester);
    await open(tester);
    await tap(tester, find.text('Empezar').first);
    await tap(tester, find.text('Cómo se hace'));
    expect(find.byType(ExerciseScreen), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Meta: 2 series de 8'), findsOneWidget);
  });

  testWidgets('deletes a workout started by mistake', (tester) async {
    await prepare(tester);
    await open(tester);
    await tap(tester, find.text('Empezar').first);
    await tap(tester, find.byTooltip('Borrar entrenamiento'));

    expect(find.text('Te toca'), findsOneWidget);
    expect(await saved(tester), isEmpty);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'a workout is readable in ${brightness.name} mode with large text',
      (tester) async {
        tester.platformDispatcher
          ..platformBrightnessTestValue = brightness
          ..textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final semantics = tester.ensureSemantics();
        Future<void> check(String screen) async {
          // Tall enough to measure everything at once.
          tester.view.physicalSize = const Size(360, 4000);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: screen);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        }

        await prepare(
          tester,
          done: [
            (3, _back, [_squat(1, 40)]),
          ],
        );
        await open(tester);
        await check('today');
        await tap(tester, find.text('Empezar').first);
        await tap(tester, find.byTooltip('Marcar serie 1'));
        await check('workout');
        await tap(tester, find.text('40 kg × 8').last);
        await check('set');
        await tap(tester, find.text('Guardar serie'));
        await tap(tester, find.byType(BackButton));
        await check('in progress');
        semantics.dispose();
      },
    );
  }
}
