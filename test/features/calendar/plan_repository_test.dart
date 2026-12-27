import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/features/calendar/data/plan_repository.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/routines/domain/routine.dart';

import '../../support/test_database.dart';

void main() {
  late AppDatabase database;
  late PlanRepository plan;
  final legs = Routine(name: 'Pierna');
  final back = Routine(name: 'Espalda');
  final monday = DateTime(2026, 12, 28);
  final tuesday = DateTime(2026, 12, 29);

  setUp(() async {
    database = createTestDatabase();
    plan = PlanRepository(database, userId: 'user-1');
    await RoutineRepository(database).save([legs, back]);
  });
  tearDown(() => database.close());

  Future<Map<DateTime, String>> saved() =>
      plan.watchBetween(monday, tuesday).first;

  test('plans, changes and clears days', () async {
    await plan.save({
      tuesday: back.id,
      monday: legs.id,
      DateTime(2027): legs.id,
    });
    expect((await saved()).entries.map((e) => (e.key, e.value)), [
      (monday, legs.id),
      (tuesday, back.id),
    ]);

    await plan.save({monday: null, tuesday: legs.id});
    expect(await saved(), {tuesday: legs.id});

    await plan.save({monday: back.id});
    expect(await saved(), {monday: back.id, tuesday: legs.id});
    expect(await database.select(database.plannedWorkouts).get(), hasLength(3));
  });

  test('forgets the days of a deleted routine', () async {
    await plan.save({monday: legs.id, tuesday: back.id});
    await RoutineRepository(database).delete(legs.id);
    expect(await saved(), {tuesday: back.id});
  });

  test('never shares ids between users', () async {
    await plan.save({monday: legs.id});
    await PlanRepository(database, userId: 'user-2').save({monday: legs.id});
    expect(await database.select(database.plannedWorkouts).get(), hasLength(2));
  });
}
