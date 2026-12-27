import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/routines/domain/starter_plan.dart';

import '../../support/pump_app.dart';

void main() {
  test('the starter plan only has exercises of the catalog', () {
    final plan = createStarterPlan();

    expect(plan, hasLength(4));
    for (final exercise in plan.expand((routine) => routine.exercises)) {
      expect(
        testCatalog.familyOf(exercise.exerciseId),
        isNotNull,
        reason: exercise.exerciseId,
      );
    }
  });
}
