import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/features/exercises/domain/equipment.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/warm_up/presentation/warm_up_card.dart';
import 'package:gymora/features/workouts/data/workout_repository.dart';
import 'package:gymora/features/workouts/domain/training_settings.dart';
import 'package:gymora/features/workouts/domain/workout.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/pump_app.dart';
import '../../support/test_database.dart';

void main() {
  test('are the same after saving them', () {
    final settings = const TrainingSettings(
      timesToIncrease: 3,
      showsWarmUp: false,
    ).withStep(WeightKind.machine, 10).withStep(WeightKind.bar, 2.5);
    final saved = TrainingSettings.fromJson(settings.toJson());

    expect(saved.toJson(), settings.toJson());
    expect(saved.stepOf(Equipment.cable), 10);
    expect(saved.stepOf(Equipment.ezBar), 2.5);
    expect(saved.stepOf(Equipment.dumbbell), isNull);
    expect(
      saved.withStep(WeightKind.bar, null).stepOf(Equipment.barbell),
      null,
    );
  });

  test('has the usual ones for what was not saved', () {
    expect(
      TrainingSettings.fromJson(const {}).toJson(),
      const TrainingSettings().toJson(),
    );
  });

  group('in the app', () {
    late AppDatabase database;
    setUp(() => database = createTestDatabase());
    tearDown(() => database.close());

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    /// Opens the settings after doing the same squats twice.
    Future<void> open(WidgetTester tester) async {
      final legs = Routine(
        name: 'Pierna',
        exercises: [
          RoutineExercise(exerciseId: 'Barbell_Squat', sets: 1, reps: 8),
        ],
      );
      await tester.runAsync(() async {
        await RoutineRepository(database).save([legs]);
        for (final daysAgo in [7, 3]) {
          final day = DateTime.now().subtract(Duration(days: daysAgo));
          final repository = WorkoutRepository(database, now: () => day);
          final id = await repository.start(routineId: legs.id);
          await repository.saveSets(id, 'Barbell_Squat', const [
            WorkoutSet(
              exerciseId: 'Barbell_Squat',
              number: 1,
              reps: 8,
              weightKg: 40,
            ),
          ]);
          await repository.finish((await repository.watch(id).first)!);
        }
      });
      await pumpApp(
        tester,
        FakeAuthRepository(currentUser: testUser),
        database: database,
      );
      await tap(tester, tabNamed('Tu cuenta'));
      await tap(tester, find.text('Entrenamiento'));
    }

    Future<void> startWorkout(WidgetTester tester) async {
      await tap(tester, find.byType(BackButton));
      await tap(tester, tabNamed('Hoy'));
      await tap(tester, find.text('Empezar').first);
    }

    testWidgets('the buttons change the weight of the gym', (tester) async {
      await open(tester);
      await tap(tester, find.text('Barra'));
      await tap(tester, find.text('5 kg'));
      expect(find.text('5 kg'), findsOneWidget);
      await startWorkout(tester);

      expect(find.textContaining('2 veces seguidas'), findsOneWidget);
      await tap(tester, find.byTooltip('Más peso: Sentadilla'));
      expect(find.text('45 kg'), findsOneWidget);
    });

    testWidgets('more weight and the warm-up can be turned off', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, find.text('Avisarme'));
      await tap(tester, find.text('Nunca'));
      await tap(tester, find.byType(Switch));
      await startWorkout(tester);

      expect(find.text('40 kg'), findsOneWidget);
      expect(find.textContaining('Botón amarillo'), findsNothing);
      expect(find.byType(WarmUpCard), findsNothing);
    });

    for (final brightness in Brightness.values) {
      testWidgets('are readable in ${brightness.name} mode with large text', (
        tester,
      ) async {
        tester.platformDispatcher
          ..platformBrightnessTestValue = brightness
          ..textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final semantics = tester.ensureSemantics();
        await open(tester);
        tester.view.physicalSize = const Size(360, 2400);
        await tester.pumpAndSettle();

        for (final next in ['Mancuernas', null]) {
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          if (next != null) await tap(tester, find.text(next));
        }
        semantics.dispose();
      });
    }
  });
}
