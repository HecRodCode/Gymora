import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/core/day.dart';
import 'package:gymora/features/calendar/data/plan_repository.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/routines/presentation/routine_screen.dart';
import 'package:gymora/features/warm_up/presentation/warm_up_card.dart';
import 'package:gymora/features/warm_up/presentation/warm_up_screen.dart';
import 'package:gymora/features/workouts/presentation/workout_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/pump_app.dart';
import '../../support/test_database.dart';

final _legs = Routine(
  name: 'Pierna',
  exercises: [
    RoutineExercise(exerciseId: 'Barbell_Squat', sets: 4, reps: 8),
    RoutineExercise(exerciseId: 'Seated_Leg_Curl', sets: 3, reps: 12),
    RoutineExercise(exerciseId: 'Standing_Calf_Raises', sets: 3, reps: 12),
  ],
);

void main() {
  late AppDatabase database;

  setUp(() => database = createTestDatabase());
  tearDown(() => database.close());

  Future<void> open(WidgetTester tester, {DateTime? planned}) async {
    // The database finishes some of its work outside the simulated clock.
    await tester.runAsync(() async {
      await RoutineRepository(database).save([_legs]);
      if (planned != null) {
        await PlanRepository(
          database,
          userId: testUser.id,
        ).save({planned: _legs.id});
      }
    });
    await pumpApp(
      tester,
      FakeAuthRepository(currentUser: testUser),
      database: database,
    );
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('can be seen before going to the gym', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    await open(tester);
    await tap(tester, find.text('Pierna'));
    await tap(tester, find.text('Calentamiento'));
    tester.view.physicalSize = const Size(360, 3000);
    await tester.pumpAndSettle();

    expect(find.byType(WarmUpScreen), findsOneWidget);
    expect(find.text('1. Camina o pedalea suave'), findsOneWidget);
    expect(find.text('5. Sentadilla'), findsOneWidget);
    expect(find.text('10 veces con la barra sola'), findsOneWidget);

    await tap(tester, find.byType(BackButton));
    expect(find.byType(RoutineScreen), findsOneWidget);
  });

  testWidgets('comes first in the workout and has nothing to mark', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, find.text('Empezar').first);
    expect(
      tester.getTopLeft(find.byType(WarmUpCard)).dy,
      lessThan(tester.getTopLeft(find.text('Sentadilla')).dy),
    );

    await tap(tester, find.text('Calentamiento'));
    expect(find.byType(WarmUpScreen), findsOneWidget);
    await tap(tester, find.byType(BackButton));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(find.byType(WarmUpCard), findsOneWidget);
  });

  testWidgets('is not offered for a day that went by', (tester) async {
    await open(tester, planned: DateTime.now().dateOnly.plusDays(-1));
    await tap(tester, find.text('Registrar el de ayer'));

    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(find.byType(WarmUpCard), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'the warm-up is readable in ${brightness.name} mode with large text',
      (tester) async {
        tester.platformDispatcher
          ..platformBrightnessTestValue = brightness
          ..textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final semantics = tester.ensureSemantics();
        Future<void> check(String screen) async {
          tester.view.physicalSize = const Size(360, 4000);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: screen);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        }

        await open(tester);
        await tap(tester, find.text('Pierna'));
        await check('routine');
        await tap(tester, find.text('Calentamiento'));
        await check('warm-up');
        semantics.dispose();
      },
    );
  }
}
