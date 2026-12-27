import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/exercises/data/exercise_catalog_loader.dart';
import 'package:gymora/features/exercises/domain/muscle.dart';
import 'package:gymora/features/exercises/domain/position_cue.dart';

import '../../support/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final exercises = [
    for (final family in testCatalog.families)
      for (final method in family.methods) method.exercise,
  ];
  final guided = exercises.where((e) => e.hasGuide).toList();

  /// Family name and method label of every result.
  Map<String, String> search(String query, {MuscleGroup? group}) => {
    for (final family in testCatalog.families)
      if (family.find(query: query, group: group) case final method?)
        family.name: method.label,
  };

  test('loads the catalog that ships with the app', () async {
    final catalog = await loadExerciseCatalog(rootBundle);

    expect(catalog.families, hasLength(testCatalog.families.length));
    expect(catalog.families.first.hasGuide, isTrue);
  });

  test('lists every exercise once', () {
    // 897 from the catalog and 6 of our own.
    expect(exercises, hasLength(903));
    expect({for (final e in exercises) e.id}, hasLength(903));
  });

  test('every guide is complete and its pictures exist', () {
    expect(guided, hasLength(72));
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

  test('every method in a family has a guide and its own label', () {
    for (final family in testCatalog.families.where((f) => f.hasGuide)) {
      final methods = family.methods;
      expect(methods.every((m) => m.exercise.hasGuide), isTrue);
      expect({for (final m in methods) m.label}, hasLength(methods.length));
    }
  });

  test('every position mark can be drawn over its picture', () {
    expect(guided.every((e) => e.position.isNotEmpty), isTrue);
    for (final cue in guided.expand((e) => e.position)) {
      final points = switch (cue.mark) {
        CueMark.ring => 1,
        CueMark.line || CueMark.arrow => 2,
        CueMark.angle => 3,
      };
      expect(cue.points, hasLength(points), reason: cue.text);
      for (final point in cue.points) {
        expect(point.dx, inInclusiveRange(0, 1), reason: cue.text);
        expect(point.dy, inInclusiveRange(0, 1), reason: cue.text);
      }
    }
  });

  test('finds exercises without accents and in both languages', () {
    expect(search('extension triceps polea').keys.take(2), [
      'Extensión de tríceps',
      'Extensión de tríceps sobre la cabeza',
    ]);
    expect(search('  PLANK '), containsPair('Plancha', 'Antebrazos'));
    expect(search('zzz'), isEmpty);
  });

  test('opens the method that fits the search', () {
    expect(search('curl femoral'), {'Curl femoral': 'Sentado'});
    expect(search('curl femoral acostado'), {'Curl femoral': 'Acostado'});
  });

  test('filters by the main muscle', () {
    final chest = search('', group: MuscleGroup.chest).keys;

    expect(chest, contains('Press de banca'));
    expect(chest, isNot(contains('Press de hombro')));
  });

  test('knows the family of each exercise', () {
    final family = testCatalog.familyOf('Lying_Leg_Curls');

    expect(family?.name, 'Curl femoral');
    expect(testCatalog.familyOf('zzz'), isNull);
  });
}
