import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/core/theme/app_colors.dart';
import 'package:gymora/features/exercises/presentation/exercise_screen.dart';
import 'package:gymora/features/exercises/presentation/exercise_tile.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/routines/presentation/routine_screen.dart';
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
      if (sets case [final first, ...]) {
        await repository.saveSets(id, first.exerciseId, sets);
      }
      await repository.finish((await repository.watch(id).first)!);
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

  final lastLegs = (3, _legs, [_squat(1, 40), _squat(2, 40)]);
  final legsBefore = (7, _legs, [_squat(1, 40), _squat(2, 40)]);

  /// Starts the legs routine, which was also the last one that was done.
  Future<void> startLegs(
    WidgetTester tester, {
    List<(int, Routine, List<WorkoutSet>)>? done,
  }) async {
    await prepare(tester, done: done ?? [lastLegs]);
    await open(tester);
    await tap(tester, find.text('Pierna'));
    await tap(tester, find.text('Empezar'));
  }

  testWidgets('records the first workout', (tester) async {
    await prepare(tester);
    await open(tester);
    expect(find.text('Te toca'), findsOneWidget);
    await tap(tester, find.text('Empezar').first);
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(find.text('2 series de 8'), findsOneWidget);

    // There is no weight to repeat yet, so it asks for it.
    expect(find.text('Pon el peso'), findsOneWidget);
    await tap(tester, find.byTooltip('Marcar Sentadilla'));
    await tap(tester, find.text('Guardar'));
    expect(find.text('Anota el peso.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '42,5');
    await tap(tester, find.text('Guardar'));
    expect(find.text('42,5 kg · 2 series de 8'), findsOneWidget);

    // Nothing to ask when only the body is used.
    await tap(tester, find.byTooltip('Marcar Plancha'));
    await tap(tester, find.text('Terminar entrenamiento'));

    expect(find.text('Entrenamiento de hoy, listo'), findsOneWidget);
    expect(find.text('La próxima vez'), findsOneWidget);
    final workout = (await saved(tester)).single;
    expect(workout.finishedAt, isNotNull);
    expect(workout.setsOf('Barbell_Squat'), [_squat(1, 42.5), _squat(2, 42.5)]);
    expect(workout.setsOf('Plank').single.weightKg, 0);
  });

  testWidgets('marks everything at the end', (tester) async {
    await startLegs(tester);
    await tap(tester, find.text('Terminar entrenamiento'));
    expect(find.text('¿Hiciste todo?'), findsOneWidget);
    // With their weights, to see what is saved.
    final question = find.byType(AlertDialog);
    for (final text in ['Sentadilla', '40 kg', 'Plancha']) {
      expect(
        find.descendant(of: question, matching: find.text(text)),
        findsOneWidget,
      );
    }
    await tap(tester, find.text('Sí, marcar'));

    expect(find.text('Entrenamiento de hoy, listo'), findsOneWidget);
    final workout = (await saved(tester)).first;
    expect(workout.setsOf('Barbell_Squat'), [_squat(1, 40), _squat(2, 40)]);
    expect(workout.setsOf('Plank'), hasLength(1));
  });

  testWidgets('asks for the unknown weights at the end', (tester) async {
    await prepare(tester);
    await open(tester);
    await tap(tester, find.text('Empezar').first);
    await tap(tester, find.text('Terminar entrenamiento'));
    expect(find.text('Sin peso'), findsOneWidget);
    await tap(tester, find.text('Sí, marcar'));
    await tester.enterText(find.byType(TextField), '30');
    await tap(tester, find.text('Guardar'));

    expect(find.text('Entrenamiento de hoy, listo'), findsOneWidget);
    expect((await saved(tester)).single.sets, hasLength(3));
  });

  testWidgets('finishes with only what was done', (tester) async {
    await startLegs(tester);
    await tap(tester, find.byTooltip('Marcar Sentadilla'));
    await tap(tester, find.text('Terminar entrenamiento'));
    expect(find.text('¿Hiciste también lo que falta?'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Sentadilla'),
      ),
      findsNothing,
    );

    // Closing the question goes back to the workout.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutScreen), findsOneWidget);

    await tap(tester, find.text('Terminar entrenamiento'));
    await tap(tester, find.text('No'));
    expect(find.text('Entrenamiento de hoy, listo'), findsOneWidget);
    expect((await saved(tester)).first.sets, hasLength(2));
  });

  testWidgets('forgets a workout where nothing was done', (tester) async {
    await prepare(tester);
    await open(tester);
    await tap(tester, find.text('Empezar').first);
    await tap(tester, find.text('Terminar entrenamiento'));
    await tap(tester, find.text('No'));

    expect(find.text('Te toca'), findsOneWidget);
    expect(await saved(tester), isEmpty);
  });

  /// Whether the button stands out.
  bool isYellow(WidgetTester tester, String tooltip) {
    final button = find.ancestor(
      of: find.byTooltip(tooltip),
      matching: find.byType(IconButton),
    );
    final style = tester.widget<IconButton>(button.first).style;
    return style?.backgroundColor?.resolve({}) == AppColors.yellow;
  }

  testWidgets('changes the weight on the card', (tester) async {
    await startLegs(tester);
    expect(find.text('40 kg'), findsOneWidget);
    await tap(tester, find.byTooltip('Más peso: Sentadilla'));
    await tap(tester, find.byTooltip('Más peso: Sentadilla'));
    expect(find.text('45 kg'), findsOneWidget);
    await tap(tester, find.byTooltip('Menos peso: Sentadilla'));
    expect(find.text('42,5 kg'), findsOneWidget);

    // It is still there after leaving, for when everything is marked at the end.
    await tap(tester, find.byType(BackButton));
    await tap(tester, find.text('Continuar'));
    expect(find.text('42,5 kg'), findsOneWidget);
    await tap(tester, find.text('Terminar entrenamiento'));
    await tap(tester, find.text('Sí, marcar'));

    expect((await saved(tester)).first.setsOf('Barbell_Squat'), [
      _squat(1, 42.5),
      _squat(2, 42.5),
    ]);
  });

  testWidgets('writes the weight without marking the exercise', (tester) async {
    await prepare(tester);
    await open(tester);
    await tap(tester, find.text('Empezar').first);
    await tap(tester, find.text('Pon el peso'));
    await tester.enterText(find.byType(TextField), '35');
    await tap(tester, find.text('Guardar'));

    expect(find.text('35 kg'), findsOneWidget);
    expect((await saved(tester)).single.sets, isEmpty);
    await tap(tester, find.byTooltip('Marcar Sentadilla'));
    expect((await saved(tester)).single.sets, [_squat(1, 35), _squat(2, 35)]);
  });

  testWidgets('starts with a usual weight', (tester) async {
    await prepare(tester);
    await open(tester);
    await tap(tester, find.text('Empezar').first);
    await tap(tester, find.byTooltip('Más peso: Sentadilla'));

    expect(find.text('20 kg'), findsOneWidget);
    expect(find.byTooltip('Más peso: Plancha'), findsNothing);
  });

  testWidgets('says when to go up, until that weight is reached', (
    tester,
  ) async {
    await startLegs(tester, done: [legsBefore, lastLegs]);
    expect(find.textContaining('Botón amarillo'), findsOneWidget);
    expect(isYellow(tester, 'Más peso: Sentadilla'), isTrue);
    expect(isYellow(tester, 'Menos peso: Sentadilla'), isFalse);

    await tap(tester, find.byTooltip('Más peso: Sentadilla'));
    expect(find.text('42,5 kg'), findsOneWidget);
    expect(isYellow(tester, 'Más peso: Sentadilla'), isFalse);
  });

  testWidgets('does not say to go up after only one time', (tester) async {
    await startLegs(tester);

    expect(find.textContaining('Botón amarillo'), findsNothing);
    expect(isYellow(tester, 'Más peso: Sentadilla'), isFalse);
  });

  testWidgets('writes down sets that were different', (tester) async {
    await startLegs(tester);
    await tap(tester, find.text('Sentadilla'));
    expect(find.text('Última vez: 40 kg · 2 series de 8'), findsOneWidget);
    await tap(tester, find.byTooltip('Peso: más'));
    await tap(tester, find.text('Las series fueron distintas'));
    await tap(tester, find.byTooltip('Series: más'));

    // Weight and repetitions of each of the three sets.
    await tester.enterText(find.byType(TextField).at(3), '6');
    await tester.enterText(find.byType(TextField).at(4), '');
    await tap(tester, find.text('Guardar'));
    expect(find.text('Anota el peso de la serie 3.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(4), '45');
    await tap(tester, find.text('Guardar'));

    expect(find.text('42,5 kg × 8, 6 · 45 kg × 8'), findsOneWidget);
    expect((await saved(tester)).first.sets, [
      _squat(1, 42.5),
      _squat(2, 42.5, reps: 6),
      _squat(3, 45),
    ]);
  });

  testWidgets('removes an exercise that was not done', (tester) async {
    await startLegs(tester);
    await tap(tester, find.byTooltip('Marcar Sentadilla'));
    await tap(tester, find.byTooltip('Desmarcar Sentadilla'));
    expect((await saved(tester)).first.sets, isEmpty);

    await tap(tester, find.byTooltip('Marcar Sentadilla'));
    await tap(tester, find.text('Sentadilla'));
    await tap(tester, find.text('No lo hice'));
    expect((await saved(tester)).first.sets, isEmpty);
  });

  testWidgets('shows what a routine includes before starting it', (
    tester,
  ) async {
    await prepare(tester);
    await open(tester);
    await tap(tester, find.text('Ver ejercicios'));
    expect(find.byType(RoutineScreen), findsOneWidget);
    expect(find.text('2 series de 8'), findsOneWidget);
    expect(await saved(tester), isEmpty);

    // Its guides and the editor come back here, not to another tab.
    await tap(tester, find.text('Sentadilla'));
    expect(find.byType(ExerciseScreen), findsOneWidget);
    await tap(tester, find.byType(BackButton));
    await tap(tester, find.byTooltip('Editar rutina'));
    await tap(tester, find.byType(BackButton));
    await tap(tester, find.byType(BackButton));
    expect(find.text('Te toca'), findsOneWidget);

    await tap(tester, find.text('Espalda'));
    await tap(tester, find.text('Empezar'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect((await saved(tester)).single.routineId, _back.id);
  });

  testWidgets('continues a workout after leaving it', (tester) async {
    await startLegs(tester);
    await tap(tester, find.byTooltip('Marcar Sentadilla'));
    await tap(tester, find.byType(BackButton));

    expect(find.text('En curso'), findsOneWidget);
    expect(find.text('1 de 2 ejercicios'), findsOneWidget);
    await tap(tester, find.text('Continuar'));
    expect(find.byTooltip('Desmarcar Sentadilla'), findsOneWidget);
  });

  testWidgets('adds another exercise', (tester) async {
    await startLegs(tester);
    await tester.scrollUntilVisible(find.text('Agregar ejercicio'), 200);
    await tap(tester, find.text('Agregar ejercicio'));
    await tester.enterText(find.byType(TextField), 'goblet');
    await tester.pumpAndSettle();
    await tap(tester, find.byType(ExerciseTile));
    await tester.enterText(find.byType(TextField), '16');
    await tap(tester, find.text('Guardar'));

    expect(find.text('Goblet'), findsOneWidget);
    expect(find.text('16 kg · 3 series de 10'), findsOneWidget);
  });

  testWidgets('opens the guide and comes back', (tester) async {
    await startLegs(tester);
    for (final open in [
      () => tap(tester, find.bySemanticsLabel('Cómo se hace: Sentadilla')),
      () async {
        await tap(tester, find.text('Sentadilla'));
        await tap(tester, find.text('Cómo se hace'));
      },
    ]) {
      await open();
      expect(find.byType(ExerciseScreen), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutScreen), findsOneWidget);
    }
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

        await startLegs(tester, done: [legsBefore, lastLegs]);
        await check('nothing done');
        await tap(tester, find.byTooltip('Marcar Sentadilla'));
        await check('workout');
        await tap(tester, find.text('Sentadilla'));
        await check('sets');
        await tap(tester, find.text('Las series fueron distintas'));
        await check('different sets');
        await tap(tester, find.text('Guardar'));
        await tap(tester, find.byType(BackButton));
        await check('in progress');
        semantics.dispose();
      },
    );
  }
}
