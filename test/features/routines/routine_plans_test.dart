import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/routines/domain/routine.dart';

import '../../support/pump_app.dart';

void main() {
  test('the plans only have exercises of the catalog', () {
    expect(testPlans, isNotEmpty);
    for (final routine in testPlans.expand((plan) => plan.routines)) {
      expect(routine.name.length, lessThanOrEqualTo(Routine.maxNameLength));
      expect(routine.exercises, isNotEmpty, reason: routine.name);
      for (final RoutineExercise(:exerciseId) in routine.exercises) {
        expect(
          testCatalog.familyOf(exerciseId),
          isNotNull,
          reason: '$exerciseId in ${routine.name}',
        );
      }
    }
  });

  test('using a plan twice creates different routines', () {
    final plan = testPlans.first;
    final ids = {
      for (final routine in [
        ...plan.createRoutines(),
        ...plan.createRoutines(),
      ]) ...[routine.id, for (final e in routine.exercises) e.id],
    };
    final perUse = plan.routines.fold(0, (n, r) => n + 1 + r.exercises.length);

    expect(ids, hasLength(perUse * 2));
  });
}
