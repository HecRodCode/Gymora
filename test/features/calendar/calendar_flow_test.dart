import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/core/day.dart';
import 'package:gymora/features/calendar/data/plan_repository.dart';
import 'package:gymora/features/calendar/presentation/day_text.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/workouts/data/workout_repository.dart';
import 'package:gymora/features/workouts/domain/workout.dart';
import 'package:gymora/features/workouts/presentation/workout_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/pump_app.dart';
import '../../support/test_database.dart';

final _abs = Routine(
  name: 'Abdomen',
  exercises: [RoutineExercise(exerciseId: 'Plank', sets: 3, reps: 30)],
);
final _legs = Routine(
  name: 'Pierna',
  exercises: [RoutineExercise(exerciseId: 'Barbell_Squat', sets: 2, reps: 8)],
);

void main() {
  late AppDatabase database;
  final today = DateTime.now().dateOnly;
  final yesterday = today.plusDays(-1);
  final tomorrow = today.plusDays(1);

  setUp(() => database = createTestDatabase());
  tearDown(() => database.close());

  PlanRepository plan() => PlanRepository(database, userId: testUser.id);

  // The database finishes some of its work outside the simulated clock.
  Future<void> prepare(
    WidgetTester tester, {
    Map<DateTime, String?> planned = const {},
    List<DateTime> doneAbs = const [],
  }) => tester.runAsync(() async {
    await RoutineRepository(database).save([_abs, _legs]);
    await plan().save(planned);
    final workouts = WorkoutRepository(database);
    for (final day in doneAbs) {
      final id = await workouts.start(routineId: _abs.id, day: day);
      await workouts.saveSets(id, 'Plank', const [
        WorkoutSet(exerciseId: 'Plank', number: 1, reps: 30, weightKg: 0),
      ]);
    }
  });

  Future<Map<DateTime, String>> planned(WidgetTester tester) async =>
      (await tester.runAsync(
        () => plan().watchBetween(today, today.plusDays(400)).first,
      ))!;

  Future<List<Workout>> workouts(WidgetTester tester) async => (await tester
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

  Future<void> openCalendar(WidgetTester tester) async {
    await open(tester);
    await tester.tap(find.text('Calendario'));
    await tester.pumpAndSettle();
  }

  Future<void> select(WidgetTester tester, DateTime day) async {
    if (day.month != today.month) {
      final name = day.isBefore(today) ? 'Mes anterior' : 'Mes siguiente';
      await tap(tester, find.byTooltip(name));
    }
    await tap(tester, find.byKey(ValueKey(day)));
  }

  testWidgets('plans the week from the suggestion', (tester) async {
    await prepare(tester);
    await openCalendar(tester);
    await tap(tester, find.text('Planear la semana'));

    // Two routines go on Monday and Thursday.
    expect(find.text('Descanso'), findsNWidgets(5));
    await tap(tester, find.text('Miércoles'));
    await tap(tester, find.text('Pierna').last);
    await tap(tester, find.text('Jueves'));
    await tap(tester, find.text('Descanso').last);
    await tap(tester, find.text('Guardar semana'));

    final days = await planned(tester);
    expect(days, hasLength(24), reason: 'twice a week for 12 weeks');
    for (final MapEntry(key: day, value: routineId) in days.entries) {
      expect((
        day.weekday,
        routineId,
      ), anyOf((DateTime.monday, _abs.id), (DateTime.wednesday, _legs.id)));
    }

    // It starts from what is planned the next time.
    await tap(tester, find.text('Planear la semana'));
    expect(find.text('Descanso'), findsNWidgets(5));
    expect(find.text('Toca un día para cambiarlo.'), findsOneWidget);
    await tap(tester, find.text('Lunes'));
    await tap(tester, find.text('Descanso').last);
    await tap(tester, find.text('Repetir cada semana'));
    await tap(tester, find.text('Guardar semana'));
    expect(await planned(tester), hasLength(23));
  });

  testWidgets('changes a single day', (tester) async {
    await prepare(tester, planned: {tomorrow: _abs.id});
    await openCalendar(tester);
    await select(tester, tomorrow);
    expect(find.text(dayTitle(tomorrow)), findsOneWidget);
    await tap(tester, find.text('Cambiar'));
    await tap(tester, find.text('Pierna').last);
    expect(await planned(tester), {tomorrow: _legs.id});

    await tap(tester, find.text('Cambiar'));
    await tap(tester, find.text('Descanso'));
    expect(await planned(tester), isEmpty);
    expect(find.text('Descanso.'), findsOneWidget);
    expect(find.text('Planear este día'), findsOneWidget);
  });

  testWidgets('shows what was done', (tester) async {
    await prepare(tester, doneAbs: [yesterday]);
    final semantics = tester.ensureSemantics();
    await openCalendar(tester);
    await select(tester, yesterday);

    expect(
      find.bySemanticsLabel('${dayTitle(yesterday)}, cumplido'),
      findsOneWidget,
    );
    expect(find.text('1 ejercicio · 1 serie'), findsOneWidget);
    await tap(tester, find.text('1 ejercicio · 1 serie'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(find.text('1 serie de 30 segundos'), findsOneWidget);
    expect(find.text(dayTitle(yesterday)), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('records a planned day that was forgotten', (tester) async {
    await prepare(tester, planned: {yesterday: _abs.id});
    await openCalendar(tester);
    await select(tester, yesterday);
    await tap(tester, find.text('Sí lo hice, registrar'));
    await tap(tester, find.text('Guardar entrenamiento'));
    await tap(tester, find.text('Sí, marcar'));

    expect(find.text('Cumplido'), findsNWidgets(2), reason: 'and the legend');
    final workout = (await workouts(tester)).single;
    expect(workout.day, yesterday);
    expect(workout.sets, hasLength(3));
  });

  testWidgets('records another routine and leaves no empty days', (
    tester,
  ) async {
    await prepare(tester);
    await openCalendar(tester);
    await select(tester, yesterday);
    await tap(tester, find.text('Registrar entrenamiento'));
    expect(
      find.byType(NavigationBar).hitTestable(),
      findsNothing,
      reason: 'it would cover the last routines',
    );
    await tap(tester, find.text('Pierna').last);
    expect(find.byType(WorkoutScreen), findsOneWidget);

    await tap(tester, find.byType(BackButton));
    expect(await workouts(tester), isEmpty);
    expect(find.text('No hay nada registrado.'), findsOneWidget);
  });

  testWidgets('today follows the plan', (tester) async {
    await prepare(
      tester,
      planned: {today: _legs.id, tomorrow: _abs.id},
      doneAbs: [today.plusDays(-2)],
    );
    await open(tester);
    expect(find.text('Te toca'), findsOneWidget);
    await tap(tester, find.text('Empezar').first);
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Pierna')),
      findsOneWidget,
    );
  });

  testWidgets('today can be for resting', (tester) async {
    await prepare(tester, planned: {tomorrow: _legs.id});
    await open(tester);
    expect(find.text('Hoy descansas'), findsOneWidget);
    expect(find.text('Vuelves mañana con esta rutina:'), findsOneWidget);
    expect(find.text('¿Entrenaste ayer?'), findsNothing);
  });

  testWidgets('today asks about yesterday', (tester) async {
    await prepare(tester, planned: {yesterday: _abs.id, tomorrow: _legs.id});
    await open(tester);
    expect(find.text('Abdomen quedó sin registrar.'), findsOneWidget);
    await tap(tester, find.text('Registrar el de ayer'));
    await tap(tester, find.text('Guardar entrenamiento'));
    await tap(tester, find.text('Sí, marcar'));

    expect(find.text('¿Entrenaste ayer?'), findsNothing);
    expect((await workouts(tester)).single.day, yesterday);
  });

  testWidgets('goes from one month to another', (tester) async {
    await prepare(tester);
    await openCalendar(tester);
    final next = DateTime(today.year, today.month + 1);
    await tap(tester, find.byTooltip('Mes siguiente'));
    expect(find.text(monthTitle(next)), findsOneWidget);
    expect(find.text(dayTitle(next)), findsOneWidget);

    await tap(tester, find.byTooltip('Mes anterior'));
    expect(find.text(monthTitle(today)), findsOneWidget);
    expect(find.text('No tienes nada planeado.'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'the calendar is readable in ${brightness.name} mode with large text',
      (tester) async {
        tester.platformDispatcher
          ..platformBrightnessTestValue = brightness
          ..textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final semantics = tester.ensureSemantics();
        Future<void> check(String screen) async {
          // Tall enough to measure everything at once.
          tester.view.physicalSize = const Size(360, 5000);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: screen);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        }

        await prepare(
          tester,
          planned: {yesterday: _legs.id, today: _legs.id, tomorrow: _abs.id},
          doneAbs: [today.plusDays(-2)],
        );
        await open(tester);
        await check('today');
        await tester.tap(find.text('Calendario'));
        await check('calendar');
        await tap(tester, find.text('Planear la semana'));
        await check('week');
        await tap(tester, find.text('Lunes'));
        await check('routines');
        semantics.dispose();
      },
    );
  }
}
