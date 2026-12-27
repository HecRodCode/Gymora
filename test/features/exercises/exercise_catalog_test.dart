import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/exercises/data/exercise_catalog.dart';
import 'package:gymora/features/exercises/domain/muscle.dart';

import '../../support/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Iterable<String> search(String query, {MuscleGroup? group}) => testCatalog
      .where((e) => e.matches(query: query, group: group))
      .map((e) => e.name);

  test('loads the catalog that ships with the app', () async {
    final catalog = await loadExerciseCatalog(rootBundle);

    expect(catalog, hasLength(testCatalog.length));
    expect(catalog.first.hasGuide, isTrue);
  });

  test('every guide is complete and its pictures exist', () {
    final guided = testCatalog.where((e) => e.hasGuide).toList();

    expect(guided, hasLength(26));
    for (final exercise in guided) {
      expect(exercise.steps, isNotEmpty, reason: exercise.id);
      expect(exercise.mistakes, isNotEmpty, reason: exercise.id);
      expect(exercise.illustrations, isNotEmpty, reason: exercise.id);
      for (final path in exercise.illustrations) {
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
    final pictures = Directory('assets/exercises/illustrations').listSync();
    expect(guided.expand((e) => e.illustrations), hasLength(pictures.length));
  });

  test('finds exercises without accents and in both languages', () {
    expect(search('extension triceps polea'), [
      'Extensión de tríceps en polea',
      'Extensión de tríceps sobre la cabeza en polea',
    ]);
    expect(search('  PLANK '), contains('Plancha'));
    expect(search('zzz'), isEmpty);
  });

  test('filters by the main muscle', () {
    final chest = testCatalog.where((e) => e.matches(group: MuscleGroup.chest));

    expect(chest, isNotEmpty);
    expect(chest.every((e) => e.primaryMuscles.contains(Muscle.chest)), isTrue);
    expect(
      search('press', group: MuscleGroup.chest),
      isNot(contains('Press de hombro con mancuernas')),
    );
  });
}
