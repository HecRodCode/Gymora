import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/exercises/domain/muscle.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/warm_up/data/warm_up_loader.dart';
import 'package:gymora/features/warm_up/domain/warm_up.dart';

import '../../support/pump_app.dart';

Routine _routine(Map<String, int> sets) => Routine(
  name: 'Rutina',
  exercises: [
    for (final MapEntry(key: id, value: count) in sets.entries)
      RoutineExercise(exerciseId: id, sets: count, reps: 10),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  List<String> namesFor(Map<String, int> sets) => [
    for (final step in testWarmUp.stepsFor(_routine(sets), testCatalog))
      step.name,
  ];
  String? lightSet(Map<String, int> sets) =>
      lightSetOf(_routine(sets), testCatalog)?.id;

  test('loads the warm-up that ships with the app', () async {
    final warmUp = await loadWarmUp(rootBundle);

    expect(warmUp.movements, hasLength(testWarmUp.movements.length));
  });

  test('every step is complete and its pictures exist', () {
    final steps = [testWarmUp.cardio, ...testWarmUp.movements];
    for (final step in steps) {
      expect(step.pictures, hasLength(2), reason: step.name);
      for (final path in step.pictures) {
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
    expect(testWarmUp.movements.every((m) => m.muscles.isNotEmpty), isTrue);

    final used = {for (final step in steps) ...step.pictures};
    for (final file in Directory('assets/exercises/warm_up').listSync()) {
      expect(used, contains(file.path));
    }
  });

  test('every ready-made routine has its cardio and three movements', () {
    for (final routine in testPlans.expand((plan) => plan.routines)) {
      final steps = testWarmUp.stepsFor(routine, testCatalog);
      expect(steps, hasLength(4), reason: routine.name);
      expect(steps.first, testWarmUp.cardio);
      expect(lightSetOf(routine, testCatalog), isNotNull, reason: routine.name);
    }
  });

  test('chooses the movements for the muscles of the day', () {
    expect(namesFor({'Barbell_Squat': 4, 'Standing_Calf_Raises': 3}), [
      'Camina o pedalea suave',
      'Sentadilla sin peso',
      'Rodilla al frente',
    ]);
    expect(namesFor({'Face_Pull': 3, 'Wide-Grip_Lat_Pulldown': 3}).skip(1), [
      'Círculos con los brazos',
      'Abre y cruza los brazos',
      'Junta los omóplatos',
    ]);
  });

  test('gives every muscle its turn', () {
    final steps = testWarmUp.stepsFor(
      _routine({
        'Dumbbell_Bench_Press': 6,
        'Leg_Press': 2,
        'Romanian_Deadlift': 2,
      }),
      testCatalog,
    );

    expect(
      {for (final step in steps) ...step.muscles},
      containsAll([
        MuscleGroup.chest,
        MuscleGroup.quadriceps,
        MuscleGroup.hamstrings,
      ]),
    );
  });

  test('without muscles to get ready there is only cardio', () {
    expect(namesFor({'Plank': 3}), ['Camina o pedalea suave']);
    expect(namesFor({'deleted': 3}), ['Camina o pedalea suave']);
  });

  test('the light set is of the first exercise that uses weight', () {
    expect(lightSet({'Plank': 3, 'Leg_Press': 3}), 'Leg_Press');
    // More weight helps there, so half of it would be harder.
    expect(
      lightSet({'Dips_-_Triceps_Version': 3, 'Triceps_Pushdown': 3}),
      'Triceps_Pushdown',
    );
    expect(lightSet({'Plank': 3}), isNull);
  });
}
