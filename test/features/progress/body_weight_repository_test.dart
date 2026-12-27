import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/features/progress/data/body_weight_repository.dart';
import 'package:gymora/features/progress/domain/body_weight.dart';

import '../../support/test_database.dart';

void main() {
  late AppDatabase database;
  late BodyWeightRepository repository;
  final monday = DateTime(2026, 12, 21);
  final thursday = DateTime(2026, 12, 24);

  setUp(() {
    database = createTestDatabase();
    repository = BodyWeightRepository(database, userId: 'user-1');
  });
  tearDown(() => database.close());

  test('keeps one weight for each day, newest first', () async {
    await repository.save(BodyWeight(day: monday, kg: 72.4));
    await repository.save(BodyWeight(day: thursday, kg: 72));
    await repository.save(BodyWeight(day: monday, kg: 72.8));

    expect(await repository.watchAll().first, [
      BodyWeight(day: thursday, kg: 72),
      BodyWeight(day: monday, kg: 72.8),
    ]);
  });

  test('brings back the row of a deleted day', () async {
    await repository.save(BodyWeight(day: monday, kg: 72.4));
    await repository.delete(monday);
    expect(await repository.watchAll().first, isEmpty);

    await repository.save(BodyWeight(day: monday, kg: 71));
    expect(await repository.watchAll().first, [
      BodyWeight(day: monday, kg: 71),
    ]);
    // The server accepts a single row for each day.
    expect(await database.select(database.bodyWeights).get(), hasLength(1));
  });

  test('two users never share a row', () async {
    final other = BodyWeightRepository(database, userId: 'user-2');
    await repository.save(BodyWeight(day: monday, kg: 72));
    await other.save(BodyWeight(day: monday, kg: 60));
    expect(await database.select(database.bodyWeights).get(), hasLength(2));
  });
}
