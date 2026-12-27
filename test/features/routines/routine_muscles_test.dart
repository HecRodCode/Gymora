import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/exercises/domain/muscle.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/routines/domain/routine_muscles.dart';

import '../../support/pump_app.dart';

void main() {
  List<MuscleGroup> muscles(String name, Map<String, int> sets) => mainMuscles(
    Routine(
      name: name,
      exercises: [
        for (final MapEntry(key: id, value: count) in sets.entries)
          RoutineExercise(exerciseId: id, sets: count, reps: 10),
      ],
    ),
    testCatalog,
  );

  test('follow the name of the routine', () {
    expect(
      {
        for (final routine in testPlans.last.routines)
          routine.name: mainMuscles(routine, testCatalog),
      },
      {
        'Pecho y tríceps': [MuscleGroup.chest, MuscleGroup.triceps],
        'Cuádriceps y abdomen': [
          MuscleGroup.quadriceps,
          MuscleGroup.abdominals,
        ],
        'Espalda y bíceps': [MuscleGroup.back, MuscleGroup.biceps],
        'Glúteo, femoral y hombro': [
          MuscleGroup.glutes,
          MuscleGroup.hamstrings,
          MuscleGroup.shoulders,
        ],
      },
    );
  });

  test('are the ones with more sets when the name says nothing', () {
    const sets = {'Plank': 2, 'Barbell_Squat': 4, 'Face_Pull': 2};
    const expected = [
      MuscleGroup.quadriceps,
      MuscleGroup.abdominals,
      MuscleGroup.shoulders,
    ];
    expect(muscles('Día A', sets), expected);
    expect(muscles('Bíceps', sets), expected, reason: 'it has no biceps');
    expect(muscles('Abdomen fuerte', sets), [MuscleGroup.abdominals]);
    expect(muscles('Día A', {'gone': 3}), isEmpty);
  });

  test('all have a picture', () {
    for (final group in testCatalog.muscleGroups) {
      expect(File(group.picture).existsSync(), isTrue, reason: group.label);
    }
  });
}
