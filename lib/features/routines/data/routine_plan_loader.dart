import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/routine.dart';
import '../domain/routine_plan.dart';

const routinePlansFile = 'assets/routines/plans_es.json';

/// Reads the plans that ship with the app.
Future<List<RoutinePlan>> loadRoutinePlans(AssetBundle bundle) async =>
    parseRoutinePlans(await bundle.loadString(routinePlansFile));

List<RoutinePlan> parseRoutinePlans(String json) => [
  for (final plan in jsonDecode(json) as List)
    RoutinePlan(
      name: plan['name'] as String,
      description: plan['description'] as String,
      routines: [
        for (final routine in plan['routines'] as List)
          Routine(
            name: routine['name'] as String,
            exercises: [
              for (final exercise in routine['exercises'] as List)
                RoutineExercise(
                  exerciseId: exercise['id'] as String,
                  sets: exercise['sets'] as int,
                  reps: exercise['reps'] as int,
                ),
            ],
          ),
      ],
    ),
];
