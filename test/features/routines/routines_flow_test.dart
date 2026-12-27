import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/features/exercises/presentation/exercise_screen.dart';
import 'package:gymora/features/exercises/presentation/exercise_tile.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/routines/presentation/plans_screen.dart';
import 'package:gymora/features/routines/presentation/routine_editor_screen.dart';
import 'package:gymora/features/routines/presentation/routine_exercise_tile.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_remote_tables.dart';
import '../../support/pump_app.dart';
import '../../support/test_database.dart';

void main() {
  late AppDatabase database;
  late RoutineRepository repository;
  late FakeRemoteTables remote;

  setUp(() {
    database = createTestDatabase();
    repository = RoutineRepository(database);
    remote = FakeRemoteTables();
  });
  tearDown(() => database.close());

  Future<void> openCalendar(WidgetTester tester) async {
    await pumpApp(
      tester,
      FakeAuthRepository(currentUser: testUser),
      database: database,
      remote: remote,
    );
    await tester.tap(find.text('Calendario'));
    await tester.pumpAndSettle();
  }

  /// Lists do not build what is far from the screen.
  Future<void> reach(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isNotEmpty) return;
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await reach(tester, finder);
    await Scrollable.maybeOf(tester.element(finder))?.position
        .ensureVisible(tester.renderObject(finder), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> usePlan(WidgetTester tester, String name) async {
    await tap(tester, find.text('Elegir un plan'));
    final button = find.descendant(
      of: find.ancestor(of: find.text(name), matching: find.byType(PlanCard)),
      matching: find.text('Usar este plan'),
    );
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tap(tester, button);
  }

  // The database finishes some of its work outside the simulated clock.
  Future<List<Routine>> saved(WidgetTester tester) async =>
      (await tester.runAsync(() => repository.watchAll().first))!;

  Future<void> save(WidgetTester tester, List<Routine> routines) =>
      tester.runAsync(() => repository.save(routines));

  Routine routine(String name) => Routine(
    name: name,
    exercises: [
      RoutineExercise(exerciseId: 'Barbell_Squat', sets: 4, reps: 8),
      RoutineExercise(exerciseId: 'Plank', sets: 3, reps: 30),
      RoutineExercise(exerciseId: 'One-Arm_Dumbbell_Row', sets: 1, reps: 10),
    ],
  );

  testWidgets('starts with the plan and opens the guide of an exercise', (
    tester,
  ) async {
    await openCalendar(tester);
    await usePlan(tester, '4 días · Por grupos musculares');
    expect(await saved(tester), hasLength(4));
    expect(find.text('Elegir un plan'), findsNothing);

    await tap(tester, find.text('Pecho y tríceps'));
    expect(find.text('6 ejercicios · 18 series'), findsOneWidget);

    await tap(tester, find.text('Press de banca'));
    expect(find.byType(ExerciseScreen), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('6 ejercicios · 18 series'), findsOneWidget);
  });

  testWidgets('adds another plan to the routines there are', (tester) async {
    await save(tester, [routine('Mixta')]);
    await openCalendar(tester);
    await tap(tester, find.text('Ver planes'));
    await tap(tester, find.text('Usar este plan').first);

    expect(find.text('Mixta'), findsOneWidget);
    expect((await saved(tester)).map((r) => r.name), [
      'Mixta',
      for (final r in testPlans.first.routines) r.name,
    ]);
  });

  testWidgets('says how much to do of each exercise', (tester) async {
    await save(tester, [routine('Mixta')]);
    await openCalendar(tester);
    await tap(tester, find.text('Mixta'));

    expect(find.text('4 series de 8'), findsOneWidget);
    expect(find.text('3 series de 30 segundos'), findsOneWidget);
    expect(find.text('1 serie de 10 por lado'), findsOneWidget);
  });

  testWidgets('creates a routine', (tester) async {
    await openCalendar(tester);
    await tap(tester, find.text('Crear rutina'));

    await tap(tester, find.text('Guardar'));
    expect(find.text('Ponle un nombre a tu rutina.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Pierna');

    await tap(tester, find.text('Agregar ejercicio'));
    await tester.enterText(find.byType(TextField), 'curl femoral');
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(ExerciseTile, 'Curl femoral'));

    await tap(tester, find.widgetWithText(ChoiceChip, 'Acostado'));
    await tap(tester, find.byTooltip('Series: más'));
    await tap(tester, find.byTooltip('Repeticiones: menos'));
    await tap(tester, find.text('Listo'));
    expect(find.text('4 series de 9'), findsOneWidget);

    await tap(tester, find.text('Guardar'));
    expect(find.text('Planear la semana'), findsOneWidget);
    final created = (await saved(tester)).single;
    expect(created.name, 'Pierna');
    final RoutineExercise(:exerciseId, :sets, :reps) = created.exercises.single;
    expect((exerciseId, sets, reps), ('Lying_Leg_Curls', 4, 9));
  });

  testWidgets('reorders and removes exercises', (tester) async {
    final original = routine('Mixta');
    await save(tester, [original]);
    await openCalendar(tester);
    await tap(tester, find.text('Mixta'));
    await tap(tester, find.byTooltip('Editar rutina'));

    await tester.timedDrag(
      find.byIcon(Icons.drag_handle).first,
      const Offset(0, 220),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(RoutineExerciseTile, 'Plancha'));
    await tap(tester, find.text('Quitar de la rutina'));
    await tap(tester, find.text('Guardar'));

    expect(find.byType(RoutineEditorScreen), findsNothing);
    final [squat, _, row] = original.exercises;
    expect((await saved(tester)).single.exercises, [row, squat]);
  });

  testWidgets('asks before losing changes', (tester) async {
    await save(tester, [routine('Mixta')]);
    await openCalendar(tester);
    await tap(tester, find.text('Mixta'));
    await tap(tester, find.byTooltip('Editar rutina'));
    await tester.enterText(find.byType(TextField), 'Otra');
    await tester.pumpAndSettle();

    await tap(tester, find.byType(BackButton));
    await tap(tester, find.text('Seguir editando'));
    expect(find.text('Otra'), findsOneWidget);

    await tap(tester, find.byType(BackButton));
    await tap(tester, find.text('Salir'));
    expect(find.text('Mixta'), findsOneWidget);
    expect((await saved(tester)).single.name, 'Mixta');
  });

  testWidgets('leaves without asking when nothing changed', (tester) async {
    await save(tester, [routine('Mixta')]);
    await openCalendar(tester);
    await tap(tester, find.text('Mixta'));
    await tap(tester, find.byTooltip('Editar rutina'));

    await tap(tester, find.byType(BackButton));
    expect(find.byTooltip('Editar rutina'), findsOneWidget);
  });

  testWidgets('deletes a routine after confirming', (tester) async {
    await save(tester, [routine('Mixta'), routine('Pecho')]);
    await openCalendar(tester);
    await tap(tester, find.text('Mixta'));
    await tap(tester, find.byTooltip('Editar rutina'));

    await tap(tester, find.byTooltip('Eliminar rutina'));
    await tap(tester, find.text('Eliminar'));

    expect(find.text('Mixta'), findsNothing);
    expect(find.text('Pecho'), findsOneWidget);
    expect(await saved(tester), hasLength(1));
  });

  testWidgets('uploads a change soon, or when the connection returns', (
    tester,
  ) async {
    await openCalendar(tester);
    remote.isOffline = true;
    await usePlan(tester, '4 días · Por grupos musculares');
    await tester.pump(const Duration(seconds: 3));
    expect(remote.rows('routines'), isEmpty);

    remote.isOffline = false;
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(remote.rows('routines'), hasLength(4));
    expect(remote.rows('routine_exercises'), hasLength(24));

    await save(tester, [routine('Mixta')]);
    await tester.pump(const Duration(seconds: 3));
    expect(remote.rows('routines'), hasLength(5));
  });

  testWidgets('brings the saved routines on a new phone', (tester) async {
    await openCalendar(tester);
    await usePlan(tester, '4 días · Por grupos musculares');
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());

    final newPhone = createTestDatabase();
    addTearDown(newPhone.close);
    await pumpApp(
      tester,
      FakeAuthRepository(currentUser: testUser),
      database: newPhone,
      remote: remote,
    );
    await tester.tap(find.text('Calendario'));
    await tester.pumpAndSettle();
    await reach(tester, find.text('Espalda y bíceps'));
    expect(find.text('Espalda y bíceps'), findsOneWidget);
    expect(find.text('Elegir un plan'), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'routines are readable in ${brightness.name} mode with large text',
      (tester) async {
        tester.platformDispatcher
          ..platformBrightnessTestValue = brightness
          ..textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final semantics = tester.ensureSemantics();
        Future<void> check(String screen) async {
          expect(tester.takeException(), isNull, reason: screen);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        }

        await save(tester, testPlans.last.createRoutines());
        await openCalendar(tester);
        await check('list');
        await tester.scrollUntilVisible(find.text('Ver planes'), 200);
        await tap(tester, find.text('Ver planes'));
        await check('plans');
        await tap(tester, find.byType(BackButton));
        await tester.scrollUntilVisible(
          find.text('Pecho y tríceps'),
          -200,
          scrollable: find.byType(Scrollable).last,
        );
        await tap(tester, find.text('Pecho y tríceps'));
        await check('routine');
        await tap(tester, find.byTooltip('Editar rutina'));
        await check('editor');
        await tap(tester, find.byType(RoutineExerciseTile).first);
        await check('sheet');
        semantics.dispose();
      },
    );
  }
}
