import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/charts/chart_panel.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/core/day.dart';
import 'package:gymora/features/calendar/data/plan_repository.dart';
import 'package:gymora/features/progress/data/body_weight_repository.dart';
import 'package:gymora/features/progress/domain/body_weight.dart';
import 'package:gymora/features/progress/presentation/exercise_progress_screen.dart';
import 'package:gymora/features/progress/presentation/progress_text.dart';
import 'package:gymora/features/progress/presentation/weight_tile.dart';
import 'package:gymora/features/progress/presentation/weights_screen.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/workouts/data/workout_repository.dart';
import 'package:gymora/features/workouts/domain/workout.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/pump_app.dart';
import '../../support/test_database.dart';

void main() {
  late AppDatabase database;
  final today = DateTime.now().dateOnly;
  final monday = today.startOfWeek;

  setUp(() => database = createTestDatabase());
  tearDown(() => database.close());

  BodyWeightRepository repository() =>
      BodyWeightRepository(database, userId: testUser.id);

  // The database finishes some of its work outside the simulated clock.
  Future<void> weigh(WidgetTester tester, Map<DateTime, double> weights) =>
      tester.runAsync(() async {
        for (final MapEntry(key: day, value: kg) in weights.entries) {
          await repository().save(BodyWeight(day: day, kg: kg));
        }
      });

  Future<List<BodyWeight>> saved(WidgetTester tester) async =>
      (await tester.runAsync(() => repository().watchAll().first))!;

  Future<void> train(WidgetTester tester, Map<DateTime, double> squats) =>
      tester.runAsync(() async {
        final workouts = WorkoutRepository(database);
        for (final MapEntry(key: day, value: kg) in squats.entries) {
          final id = await workouts.start(routineId: null, day: day);
          await workouts.saveSets(id, 'Barbell_Squat', [
            for (var number = 1; number <= 4; number++)
              WorkoutSet(
                exerciseId: 'Barbell_Squat',
                number: number,
                reps: 8,
                weightKg: kg,
              ),
          ]);
        }
      });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    await pumpApp(
      tester,
      FakeAuthRepository(currentUser: testUser),
      database: database,
    );
    await tester.tap(find.text('Progreso'));
    await tester.pumpAndSettle();
  }

  /// Touches the chart near its start.
  Future<void> touchFirst(WidgetTester tester) async {
    final chart = find.descendant(
      of: find.byType(ChartPanel),
      matching: find.byType(GestureDetector),
    );
    await tester.ensureVisible(chart);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getTopLeft(chart) + const Offset(30, 60));
    await tester.pumpAndSettle();
  }

  testWidgets('writes down the first weight', (tester) async {
    await open(tester);
    expect(find.text('Tu peso'), findsOneWidget);
    await tap(tester, find.text('Anotar peso'));

    for (final wrong in ['', '7', '900']) {
      await tester.enterText(find.byType(TextField), wrong);
      await tap(tester, find.text('Guardar'));
      expect(
        find.text('Escribe un peso entre 20 y 400 kg.'),
        findsOneWidget,
        reason: wrong,
      );
    }
    await tester.enterText(find.byType(TextField), '72,4');
    await tap(tester, find.text('Guardar'));

    expect(await saved(tester), [BodyWeight(day: today, kg: 72.4)]);
    expect(find.text('72,4 kg'), findsNWidgets(2));
    expect(find.text('Hoy').hitTestable(), findsWidgets);
    expect(find.textContaining('La próxima semana'), findsOneWidget);
  });

  testWidgets('starts from the last weight and can choose another day', (
    tester,
  ) async {
    await weigh(tester, {today: 70});
    await open(tester);
    await tap(tester, find.text('Anotar peso').last);
    await tap(tester, find.byTooltip('Peso: más'));
    expect(find.text('70,1'), findsOneWidget);

    await tap(tester, find.text('Hoy').last);
    await tap(tester, find.byTooltip('Mes anterior'));
    await tap(tester, find.text('15'));
    await tap(tester, find.text('Aceptar'));
    expect(find.text('70'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '71.5');
    await tap(tester, find.text('Guardar'));

    expect(await saved(tester), [
      BodyWeight(day: today, kg: 70),
      BodyWeight(day: DateTime(today.year, today.month - 1, 15), kg: 71.5),
    ]);
  });

  testWidgets('shows the average of each week', (tester) async {
    await weigh(tester, {
      monday.plusDays(-14): 74,
      monday.plusDays(-10): 73,
      monday.plusDays(-7): 73,
      monday: 72,
    });
    await open(tester);
    expect(find.text('Promedio · Esta semana'), findsOneWidget);
    expect(find.textContaining('Bajaste 1,5 kg desde el '), findsOneWidget);

    await touchFirst(tester);
    expect(find.text('73,5 kg'), findsOneWidget);
    expect(
      find.text('Promedio · ${weekText(monday.plusDays(-14), today: today)}'),
      findsOneWidget,
    );
  });

  testWidgets('corrects and deletes a weight', (tester) async {
    await weigh(tester, {for (var i = 0; i < 5; i++) today.plusDays(-i): 70});
    await open(tester);
    expect(find.byType(WeightTile), findsNWidgets(3));
    await tap(tester, find.text('Ver todos'));
    expect(find.byType(WeightsScreen), findsOneWidget);

    await tap(tester, find.text('Ayer'));
    await tester.enterText(find.byType(TextField), '69');
    await tap(tester, find.text('Guardar'));
    expect((await saved(tester))[1].kg, 69);

    await tap(tester, find.text('Ayer'));
    await tap(tester, find.text('Borrar este peso'));
    expect(await saved(tester), hasLength(4));
    expect(find.text('Ayer'), findsNothing);
  });

  testWidgets('shows how often the user trains', (tester) async {
    final legs = Routine(name: 'Pierna');
    await tester.runAsync(() async {
      await RoutineRepository(database).save([legs]);
      await PlanRepository(
        database,
        userId: testUser.id,
      ).save({for (var i = 0; i < 4; i++) monday.plusDays(-21 + i): legs.id});
    });
    await train(tester, {
      monday.plusDays(-21): 40,
      monday.plusDays(-20): 40,
      today: 45,
    });
    await open(tester);
    await tap(tester, find.text('Mis entrenos'));
    expect(find.text('1 día'), findsOneWidget);
    expect(find.text('Esta semana'), findsNWidgets(2));

    await touchFirst(tester);
    expect(find.text('2 días'), findsOneWidget);
    expect(find.textContaining('Planeaste 4'), findsOneWidget);
  });

  testWidgets('shows what was lifted in an exercise', (tester) async {
    await train(tester, {monday.plusDays(-7): 40, today: 45});
    await open(tester);
    await tap(tester, find.text('Mis entrenos'));
    expect(find.text('45 kg'), findsOneWidget);

    await tap(tester, find.text('Sentadilla'));
    expect(find.byType(ExerciseProgressScreen), findsOneWidget);
    expect(find.textContaining('Subiste 5 kg desde el '), findsOneWidget);
    await touchFirst(tester);
    expect(find.text('40 kg'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('40 kg · 4 series de 8'),
      100,
      scrollable: find.byType(Scrollable).last,
    );

    await tap(tester, find.byType(BackButton));
    expect(find.text('Mis ejercicios'), findsOneWidget);
  });

  testWidgets('says what will appear before the first workout', (tester) async {
    await open(tester);
    await tap(tester, find.text('Mis entrenos'));
    expect(find.text('Tus entrenos'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'the progress is readable in ${brightness.name} mode with large text',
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

        await weigh(tester, {
          for (var i = 0; i < 9; i++) today.plusDays(-7 * i): 70 + i * 0.5,
        });
        await train(tester, {
          for (var i = 0; i < 9; i++) today.plusDays(-7 * i): 42.5 - i * 2.5,
        });
        await open(tester);
        await check('weight');
        await tap(tester, find.text('Ver todos'));
        await check('weights');
        await tap(tester, find.byType(BackButton));
        await tap(tester, find.text('Anotar peso'));
        await check('sheet');
        await tester.tapAt(const Offset(180, 20));
        await tester.pumpAndSettle();
        await tap(tester, find.text('Mis entrenos'));
        await check('training');
        await tap(tester, find.text('Sentadilla'));
        await check('exercise');
        semantics.dispose();
      },
    );
  }
}
